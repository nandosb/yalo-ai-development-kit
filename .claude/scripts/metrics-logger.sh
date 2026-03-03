#!/usr/bin/env bash
# metrics-logger.sh — Claude Code hook handler for Yalo AI SDLC metrics
#
# Receives JSON on stdin from Claude Code hooks, normalizes events,
# and appends to daily JSONL files at ~/.claude/metrics/events/.
#
# Usage: Configured as a hook command in .claude/settings.json.
#        Do NOT run manually.

set -euo pipefail

# ─── Constants ───────────────────────────────────────────────────────
METRICS_DIR="$HOME/.claude/metrics"
EVENTS_DIR="$METRICS_DIR/events"
CTX_DIR="$METRICS_DIR/.session_ctx"
AGENT_STARTS_DIR="$METRICS_DIR/.agent_starts"
SCHEMA_VERSION=1

# ─── Dependency check ────────────────────────────────────────────────
if ! command -v jq &>/dev/null; then
  echo "metrics-logger: jq not found, metrics disabled. Install with: brew install jq" >&2
  exit 0
fi

# ─── Read stdin ──────────────────────────────────────────────────────
INPUT=$(cat)

# ─── Extract common fields (single jq call) ─────────────────────────
read -r HOOK_EVENT SESSION_ID CWD <<< "$(echo "$INPUT" | jq -r '[.hook_event_name, .session_id, .cwd] | @tsv')"

# ─── Timestamp ───────────────────────────────────────────────────────
TS=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
TODAY=$(date -u +"%Y-%m-%d")

# ─── Ensure directories exist ────────────────────────────────────────
mkdir -p "$EVENTS_DIR" "$CTX_DIR" "$AGENT_STARTS_DIR"

# ─── Output file ─────────────────────────────────────────────────────
OUT_FILE="$EVENTS_DIR/$TODAY.jsonl"

# ─── Platform-aware epoch milliseconds ───────────────────────────────
epoch_ms() {
  if [[ "$(uname)" == "Darwin" ]]; then
    echo $(( $(date +%s) * 1000 ))
  else
    echo $(( $(date +%s%N) / 1000000 ))
  fi
}

# ─── Load cached session context (user, team, etc.) ──────────────────
CTX_FILE="$CTX_DIR/$SESSION_ID.json"
CTX_USER="unknown"
CTX_MODEL="unknown"
if [[ -f "$CTX_FILE" ]]; then
  read -r CTX_USER CTX_MODEL <<< "$(jq -r '[.user // "unknown", .model // "unknown"] | @tsv' "$CTX_FILE")"
fi

# ─── Helper: emit a JSON event line ─────────────────────────────────
emit() {
  local json="$1"
  # Inject user and model into every event for traceability
  json=$(echo "$json" | jq -c --arg user "$CTX_USER" --arg model "$CTX_MODEL" '. + {user:$user, model:$model}')
  echo "$json" >> "$OUT_FILE"
}

# ─── Handlers ────────────────────────────────────────────────────────

handle_session_start() {
  local model source
  read -r model source <<< "$(echo "$INPUT" | jq -r '[.model, .source] | @tsv')"

  # Collect user/team context (only on session start)
  local user team workspace_name host_name
  user=$(git config user.email 2>/dev/null || echo "unknown")
  host_name=$(hostname -s 2>/dev/null || echo "unknown")

  # Parse workspace.yaml for team and workspace name (simple grep, no yq needed)
  team="unknown"
  workspace_name="unknown"
  if [[ -f "$CWD/workspace.yaml" ]]; then
    team=$(grep -E '^\s+team:' "$CWD/workspace.yaml" 2>/dev/null | head -1 | sed 's/.*: *"\{0,1\}\([^"]*\)"\{0,1\}.*/\1/' | xargs)
    workspace_name=$(grep -E '^\s+name:' "$CWD/workspace.yaml" 2>/dev/null | head -1 | sed 's/.*: *"\{0,1\}\([^"]*\)"\{0,1\}.*/\1/' | xargs)
  fi

  # Cache session context for other events
  jq -n \
    --arg user "$user" \
    --arg team "$team" \
    --arg workspace "$workspace_name" \
    --arg hostname "$host_name" \
    --arg model "$model" \
    '{user:$user, team:$team, workspace:$workspace, hostname:$hostname, model:$model}' \
    > "$CTX_DIR/$SESSION_ID.json"

  emit "$(jq -n -c \
    --argjson v "$SCHEMA_VERSION" \
    --arg ts "$TS" \
    --arg event "session_start" \
    --arg session "$SESSION_ID" \
    --arg user "$user" \
    --arg team "$team" \
    --arg workspace "$workspace_name" \
    --arg hostname "$host_name" \
    --arg model "$model" \
    --arg source "$source" \
    '{v:$v, ts:$ts, event:$event, session:$session, user:$user, team:$team, workspace:$workspace, hostname:$hostname, model:$model, source:$source}'
  )"
}

handle_session_end() {
  local reason
  reason=$(echo "$INPUT" | jq -r '.end_reason // "unknown"')

  emit "$(jq -n -c \
    --argjson v "$SCHEMA_VERSION" \
    --arg ts "$TS" \
    --arg event "session_end" \
    --arg session "$SESSION_ID" \
    --arg reason "$reason" \
    '{v:$v, ts:$ts, event:$event, session:$session, reason:$reason}'
  )"

  # Clean up session context cache
  rm -f "$CTX_DIR/$SESSION_ID.json"
}

handle_user_prompt() {
  local prompt
  prompt=$(echo "$INPUT" | jq -r '.prompt // ""')

  # Only log skill invocations (prompts starting with /)
  if [[ "$prompt" != /* ]]; then
    exit 0
  fi

  # Extract skill name (first word after /) and args (rest)
  local skill_name skill_args
  skill_name=$(echo "$prompt" | sed 's|^/\([^ ]*\).*|\1|')
  skill_args=$(echo "$prompt" | sed 's|^/[^ ]* *||')
  if [[ "$skill_args" == "/$skill_name" ]]; then
    skill_args=""
  fi

  emit "$(jq -n -c \
    --argjson v "$SCHEMA_VERSION" \
    --arg ts "$TS" \
    --arg event "skill" \
    --arg session "$SESSION_ID" \
    --arg skill "$skill_name" \
    --arg args "$skill_args" \
    '{v:$v, ts:$ts, event:$event, session:$session, skill:$skill, args:$args}'
  )"
}

handle_post_tool_use() {
  local tool_name
  tool_name=$(echo "$INPUT" | jq -r '.tool_name')

  # MCP calls: tool_name starts with mcp__
  if [[ "$tool_name" == mcp__* ]]; then
    # Parse server and method from tool_name pattern: mcp__<provider>__<server>__<method>
    # Examples: mcp__claude_ai_Notion__notion-fetch, mcp__linear__list_issues
    local server method
    # Extract the last segment as method, everything between first mcp__ and last __ as server context
    method=$(echo "$tool_name" | sed 's/.*__//')
    # Derive server from known patterns
    if [[ "$tool_name" == *Notion* || "$tool_name" == *notion* ]]; then
      server="notion"
    elif [[ "$tool_name" == *linear* ]]; then
      server="linear"
    elif [[ "$tool_name" == *figma* || "$tool_name" == *Figma* ]]; then
      server="figma"
    elif [[ "$tool_name" == *Slack* || "$tool_name" == *slack* ]]; then
      server="slack"
    else
      server=$(echo "$tool_name" | sed 's/^mcp__\([^_]*\).*/\1/')
    fi

    emit "$(jq -n -c \
      --argjson v "$SCHEMA_VERSION" \
      --arg ts "$TS" \
      --arg event "mcp_call" \
      --arg session "$SESSION_ID" \
      --arg server "$server" \
      --arg method "$method" \
      '{v:$v, ts:$ts, event:$event, session:$session, server:$server, method:$method}'
    )"
    return
  fi

  # Regular tool use
  local file_path=""
  if [[ "$tool_name" == "Edit" || "$tool_name" == "Write" ]]; then
    file_path=$(echo "$INPUT" | jq -r '.tool_input.file_path // ""')
  fi

  if [[ -n "$file_path" ]]; then
    emit "$(jq -n -c \
      --argjson v "$SCHEMA_VERSION" \
      --arg ts "$TS" \
      --arg event "tool_use" \
      --arg session "$SESSION_ID" \
      --arg tool "$tool_name" \
      --arg file "$file_path" \
      '{v:$v, ts:$ts, event:$event, session:$session, tool:$tool, file:$file}'
    )"
  else
    emit "$(jq -n -c \
      --argjson v "$SCHEMA_VERSION" \
      --arg ts "$TS" \
      --arg event "tool_use" \
      --arg session "$SESSION_ID" \
      --arg tool "$tool_name" \
      '{v:$v, ts:$ts, event:$event, session:$session, tool:$tool}'
    )"
  fi
}

handle_post_tool_failure() {
  local tool_name error_msg
  read -r tool_name <<< "$(echo "$INPUT" | jq -r '.tool_name')"
  error_msg=$(echo "$INPUT" | jq -r '.error // "unknown error"')

  # For Bash failures, include the command for debugging
  local command=""
  if [[ "$tool_name" == "Bash" ]]; then
    command=$(echo "$INPUT" | jq -r '.tool_input.command // ""')
  fi

  if [[ -n "$command" ]]; then
    emit "$(jq -n -c \
      --argjson v "$SCHEMA_VERSION" \
      --arg ts "$TS" \
      --arg event "tool_failure" \
      --arg session "$SESSION_ID" \
      --arg tool "$tool_name" \
      --arg error "$error_msg" \
      --arg command "$command" \
      '{v:$v, ts:$ts, event:$event, session:$session, tool:$tool, error:$error, command:$command}'
    )"
  else
    emit "$(jq -n -c \
      --argjson v "$SCHEMA_VERSION" \
      --arg ts "$TS" \
      --arg event "tool_failure" \
      --arg session "$SESSION_ID" \
      --arg tool "$tool_name" \
      --arg error "$error_msg" \
      '{v:$v, ts:$ts, event:$event, session:$session, tool:$tool, error:$error}'
    )"
  fi
}

handle_subagent_start() {
  local agent_type
  agent_type=$(echo "$INPUT" | jq -r '.agent_type // "unknown"')

  # Store start time for duration calculation
  local start_ms
  start_ms=$(epoch_ms)
  echo "$start_ms" > "$AGENT_STARTS_DIR/${SESSION_ID}_${agent_type}"

  emit "$(jq -n -c \
    --argjson v "$SCHEMA_VERSION" \
    --arg ts "$TS" \
    --arg event "agent_start" \
    --arg session "$SESSION_ID" \
    --arg agent "$agent_type" \
    '{v:$v, ts:$ts, event:$event, session:$session, agent:$agent}'
  )"
}

handle_subagent_stop() {
  local agent_type
  agent_type=$(echo "$INPUT" | jq -r '.agent_type // "unknown"')

  # Calculate duration from stored start time
  local duration_ms=0
  local start_file="$AGENT_STARTS_DIR/${SESSION_ID}_${agent_type}"
  if [[ -f "$start_file" ]]; then
    local start_ms now_ms
    start_ms=$(cat "$start_file")
    now_ms=$(epoch_ms)
    duration_ms=$(( now_ms - start_ms ))
    rm -f "$start_file"
  fi

  emit "$(jq -n -c \
    --argjson v "$SCHEMA_VERSION" \
    --arg ts "$TS" \
    --arg event "agent_stop" \
    --arg session "$SESSION_ID" \
    --arg agent "$agent_type" \
    --argjson duration_ms "$duration_ms" \
    '{v:$v, ts:$ts, event:$event, session:$session, agent:$agent, duration_ms:$duration_ms}'
  )"
}

handle_pre_compact() {
  local trigger
  trigger=$(echo "$INPUT" | jq -r '.trigger // "unknown"')

  emit "$(jq -n -c \
    --argjson v "$SCHEMA_VERSION" \
    --arg ts "$TS" \
    --arg event "compaction" \
    --arg session "$SESSION_ID" \
    --arg trigger "$trigger" \
    '{v:$v, ts:$ts, event:$event, session:$session, trigger:$trigger}'
  )"
}

# ─── Event routing ───────────────────────────────────────────────────
case "$HOOK_EVENT" in
  SessionStart)        handle_session_start ;;
  SessionEnd)          handle_session_end ;;
  UserPromptSubmit)    handle_user_prompt ;;
  PostToolUse)         handle_post_tool_use ;;
  PostToolUseFailure)  handle_post_tool_failure ;;
  SubagentStart)       handle_subagent_start ;;
  SubagentStop)        handle_subagent_stop ;;
  PreCompact)          handle_pre_compact ;;
  *)                   exit 0 ;;  # Unknown event, ignore silently
esac

exit 0
