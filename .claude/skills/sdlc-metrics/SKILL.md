---
name: sdlc-metrics
description: Display usage metrics from local telemetry collected during Claude Code sessions
disable-model-invocation: true
---

# /sdlc-metrics

Display usage metrics and telemetry data from local JSONL event logs collected
by the metrics-logger hook. Shows session counts, skill usage, agent activity,
tool frequency, MCP call counts, failure rates, and context pressure.

## Input

$ARGUMENTS — Optional flags to filter the report:

- No arguments — last 7 days (default)
- `--today` — today's events only
- `--session` — most recent session only
- `--days N` — last N days
- `--skill <name>` — events related to a specific skill
- `--failures` — show only failure events and error analysis

Multiple flags can be combined: `--days 14 --failures`

## Procedure

### 1. Check prerequisites

Verify that `jq` is available:
```bash
command -v jq
```
If not found, tell the user: "The `/sdlc-metrics` skill requires jq. Install it
with `brew install jq` (macOS) or `apt install jq` (Linux)." Then stop.

Check that `~/.claude/metrics/events/` exists and contains `.jsonl` files.
If no files found, display:
```
No metrics data found.

Metrics are collected automatically during Claude Code sessions.
If this is your first session, data will appear after your next
interaction.
```
Then stop.

### 2. Determine date range

Based on the flags in $ARGUMENTS:

- **No flags / `--days 7`**: List JSONL files for the last 7 days.
- **`--today`**: Use only today's file (`YYYY-MM-DD.jsonl`).
- **`--days N`**: List files for the last N days.
- **`--session`**: Read all files, filter to the most recent `session_id`
  (find the latest `session_start` event).

Compute the list of files to process. Use Bash:
```bash
# Example for last 7 days
find ~/.claude/metrics/events/ -name "*.jsonl" -mtime -7 -type f | sort
```

### 3. Load and aggregate events

Use Bash with `jq` to read the JSONL files and compute aggregates.
Concatenate the relevant files:
```bash
cat ~/.claude/metrics/events/2026-03-*.jsonl
```

If `--skill <name>` is specified, first find sessions that contain a `skill`
event matching the name, then filter all events to those sessions.

If `--failures` is specified, filter to `event == "tool_failure"` only.

### 4. Display the report

Generate and display these sections. Use Bash + jq for each aggregation,
then format as plain text tables.

#### Sessions overview

```bash
# Count unique sessions and date range
cat <files> | jq -s '[.[] | select(.event=="session_start")] | length'
```

Display:
```
Metrics Report (<start-date> to <end-date>)
══════════════════════════════════════════════════════════════════

Sessions: <N>
```

#### Skill usage

```bash
cat <files> | jq -s '
  [.[] | select(.event=="skill")]
  | group_by(.skill)
  | map({skill: .[0].skill, count: length})
  | sort_by(-.count)'
```

Display:
```
Skill Usage
──────────────────────────────────────────
Skill                        Invocations
──────────────────────────────────────────
/sdlc-generate-prd                8
/sdlc-implement-task              5
/sdlc-init-claude-context         3
```

#### Agent activity

```bash
cat <files> | jq -s '
  [.[] | select(.event=="agent_stop")]
  | group_by(.agent)
  | map({
      agent: .[0].agent,
      spawns: length,
      avg_duration_ms: ([.[].duration_ms] | add / length),
    })'
```

Display:
```
Agent Activity
──────────────────────────────────────────────────────────
Agent               Spawns    Avg Duration
──────────────────────────────────────────────────────────
coding-agent        5         45.2s
test-agent          5         32.1s
codebase-scanner    3         18.7s
```

#### Tool frequency (top 10)

```bash
cat <files> | jq -s '
  [.[] | select(.event=="tool_use")]
  | group_by(.tool)
  | map({tool: .[0].tool, count: length})
  | sort_by(-.count)
  | .[:10]'
```

Display:
```
Tool Frequency (Top 10)
──────────────────────────────────────────
Tool                         Uses
──────────────────────────────────────────
Read                         342
Grep                         187
Edit                         89
```

#### MCP server calls

```bash
cat <files> | jq -s '
  [.[] | select(.event=="mcp_call")]
  | group_by(.server)
  | map({server: .[0].server, count: length})
  | sort_by(-.count)'
```

Display:
```
MCP Server Calls
──────────────────────────────────────────
Server               Calls
──────────────────────────────────────────
notion               24
linear               18
figma                3
```

#### Failures

```bash
cat <files> | jq -s '
  [.[] | select(.event=="tool_failure")] | length'
# Also compute total tool_use events for rate calculation
```

Display:
```
Failures
──────────────────────────────────────────
Total failures:      7
Failure rate:        2.1%

Top Errors:
1. Bash: "exit code 1" (4x)
2. Edit: "old_string not found" (2x)
```

#### Context pressure

```bash
cat <files> | jq -s '
  [.[] | select(.event=="compaction")]
  | {total: length, auto: [.[] | select(.trigger=="auto")] | length, manual: [.[] | select(.trigger=="manual")] | length}'
```

Display:
```
Context Pressure
──────────────────────────────────────────
Compactions:         3 (2 auto, 1 manual)
```

### 5. Display data location

At the end of every report:
```
Data: ~/.claude/metrics/events/
Tip:  Run /sdlc-metrics --today for today's activity only.
```

## Important

- This skill is **read-only**. It NEVER modifies any files.
- This skill does NOT require any MCP servers.
- All aggregation is done via Bash + jq commands.
- If jq is not installed, instruct the user to install it and stop.
- Display numbers as-is — do not editorialize or judge usage patterns.
- If a section has zero events (e.g. no MCP calls), display "None" instead
  of an empty table.
- The `--session` flag should show a more detailed per-event timeline
  instead of aggregated tables, since it covers a single session.
