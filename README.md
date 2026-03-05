# Yalo AI Development Kit

An agentic AI-powered Software Development Lifecycle (SDLC) toolkit built on
[Claude Code](https://claude.com/claude-code). It transforms product ideas into
shipped code through a structured pipeline of AI skills and agents — from PRD
generation through implementation, testing, and documentation.

## Goal

Achieve **3x engineering productivity** by systematically integrating AI into
every stage of software delivery. Humans remain in control: they make decisions,
review outputs, and approve artifacts at every stage. AI handles the toil.

## How It Works

The toolkit has three building blocks:

| Component | Location | Purpose |
|-----------|----------|---------|
| **Skills** | `.claude/skills/` | Slash commands you invoke in Claude Code (e.g. `/sdlc-generate-prd`) |
| **Agents** | `.claude/agents/` | Autonomous sub-agents spawned by skills (Coding, Test, Documentator) |
| **workspace.yaml** | Root | Central config: allowed repos, Linear team, Notion home, safety boundaries |

Skills produce **artifacts** (documents in Notion, issues in Linear, code in
GitHub). Each artifact feeds into the next skill in the pipeline. Every
transition has a **human checkpoint** — the AI never proceeds on incomplete or
unreviewed work.

## The Pipeline

```
/sdlc-init-workspace ──────────────────────► Configured workspace.yaml
    │                                    MCP servers verified
    │                                    (run once per project)
    ▼
Feature Idea
    │
    ▼
/sdlc-generate-prd ──────────────────────► PRD (Notion)
    │                                  11 sections, numbered IDs (G-x, REQ-xx, OQ-x)
    │                                  Human reviews & resolves all TBDs
    ▼
/sdlc-generate-scoping-doc ──────────────► Scoping Doc (Notion)
    │                                  Context, Problem, Solution, Milestones, Risks
    │                                  Human reviews & resolves all TBDs
    ▼
┌─────────────────────────────────────────────────────┐
│  Two parallel tracks (both feed into the Jot Down): │
│                                                     │
│  /sdlc-generate-data-ui-inventory ──► Data UI Inventory   │
│       (for features with UI)     Components DB,      │
│                                  Payloads, Figma     │
│                                                     │
│  /sdlc-generate-jotdown ────────────► Jot Down (Notion)   │
│       (for all features)         DB changes, APIs,   │
│                                  System design       │
└─────────────────────────────────────────────────────┘
    │                                  Human reviews & resolves all TBDs
    ▼
/sdlc-generate-task-breakdown ───────────► Linear Issues
    │                                  Parent epic + sub-issues with PERT estimates,
    │                                  dependencies, and sequencing
    ▼
/sdlc-implement-task [LINEAR-ID] ────────► Code + Tests + Docs (GitHub branch)
    │
    │   ┌──────────────────────────────────────────┐
    │   │  Coding Agent → writes code + tests      │
    │   │  Test Agent   → validates (up to 3 loops)│
    │   │  Documentator → updates docs             │
    │   └──────────────────────────────────────────┘
    │
    ▼
Human Review ───────────────────────► PR merged
```

## Skills Reference

### `/sdlc-init-workspace`

Interactive setup wizard that configures `workspace.yaml` and verifies MCP
server connectivity. **Run this first** when setting up a new project directory.
Idempotent — only asks for missing values, always reports status.

**Input:** None (interactive wizard)
**Output:** Updated `workspace.yaml`, MCP connectivity report, next steps

---

### `/sdlc-init-claude-context <repo-name>`

Scans a repository and generates a `CLAUDE.md` file with codebase context,
architecture decisions, coding conventions, and testing patterns. Run this
on every repo before using pipeline skills.

**Input:** Repository name from `workspace.yaml`
**Output:** `CLAUDE.md` at the repo root

---

### `/sdlc-generate-prd <feature description>`

Generates a Product Requirements Document in Notion. Asks clarifying questions
about business case, personas, scope, and success metrics before writing.

**Input:** Natural language feature description
**Output:** Notion page with 11 sections and numbered IDs (G-x, REQ-xx, US-xx, OQ-x)

---

### `/sdlc-generate-scoping-doc <PRD Notion URL>`

Generates an engineering Scoping Document from a PRD. Reads the target repos'
`CLAUDE.md` files to ground the scoping in the actual codebase.

**Input:** Notion URL of a completed PRD
**Output:** Notion page with Context, Problem, Solution, Milestones, Risks, Affected Services
**Validation gate:** Stops if the PRD has unresolved `TBD`, `NEEDS HUMAN INPUT`, or open `OQ-x` items.

---

### `/sdlc-generate-data-ui-inventory <PRD Notion URL>`

Generates a Data UI Inventory cataloging all frontend components, their data
payloads, and implementation tasks. Uses Figma MCP to pull design data
directly from the linked Figma file.

**Input:** Notion URL of a completed PRD (must include a Figma link in Section 6)
**Output:** Notion page with Overview, Observations, Screenshots, inline Components database, Payloads, Open Questions, Tasks
**Validation gate:** Stops if source documents have unresolved items or missing Figma link.

---

### `/sdlc-generate-jotdown <Scoping Doc Notion URL>`

Generates a Jot Down Implementation Spec — the detailed technical blueprint
that coding agents use. Includes database model changes, API specs, system
design, service interactions, and deployment stages.

**Input:** Notion URL of a completed Scoping Document
**Output:** Notion page with 9 technical sections
**Validation gate:** Stops if the Scoping Doc or PRD have unresolved items.

---

### `/sdlc-generate-task-breakdown <Jot Down Notion URL>`

Decomposes a Jot Down into Linear issues with PERT estimates, dependency
sequencing, and critical path analysis. Asks the user to select a Linear
project before creating any issues.

**Input:** Notion URL of a completed Jot Down
**Output:** Parent Linear issue (epic) + sub-issues with estimates and dependencies
**Validation gate:** Stops if any source document (Jot Down, Scoping Doc, PRD) has unresolved items.

---

### `/sdlc-implement-task <LINEAR-ID>`

Orchestrates the autonomous coding loop. Spawns three agents in sequence:

1. **Coding Agent** — Implements the code changes and writes tests
2. **Test Agent** — Validates coverage, edge cases, lint, and test results. If failures are found, feeds back to the Coding Agent (up to 3 iterations)
3. **Documentator Agent** — Updates README, API docs, inline docs, and changelog

**Input:** Linear issue identifier (e.g. `YAL-123`)
**Output:** Git branch with code, tests, and docs ready for human review

---

### `/sdlc-metrics`

Display usage metrics from local telemetry data collected during Claude Code
sessions. Shows session counts, skill usage rankings, agent activity, tool
frequency, MCP call counts, failure rates, and context pressure.

**Input:** Optional flags: `--today`, `--session`, `--days N`, `--skill <name>`, `--failures`
**Output:** Formatted summary tables in the terminal
**Prerequisite:** `jq` must be installed (`brew install jq`)

---

### `/sdlc-workspace-sync`

Scan the parent directory and git-update all sibling repositories. Discovers
every first-level git repo automatically — no workspace.yaml needed.

**Input:** Optional flags: `--fetch-only`, `--status`
**Output:** Per-repo status table showing branch, pull result, and dirty-file warnings

## Setup — Project Directory Model

Each engineer creates a **project directory** that contains the toolkit
alongside the repositories they work on:

```
~/code/yalo/commerce/           <-- run `claude` from here
├── .claude/                    <-- copied from this kit repo
│   ├── skills/
│   ├── agents/
│   ├── settings.json
│   └── CLAUDE.md
├── workspace.yaml              <-- your project config (editable)
├── api-gateway/                <-- git clone
├── commerce-service/           <-- git clone
└── payments-service/           <-- git clone
```

> For a detailed step-by-step walkthrough, see [ONBOARDING.md](ONBOARDING.md).

### Prerequisites

- [Claude Code](https://claude.com/claude-code) installed and authenticated
- Node.js (v18+) and npm — required for the Playwright MCP server
- [jq](https://jqlang.github.io/jq/) — required for metrics collection (`brew install jq`)
- Git SSH access to your team's repositories
- Your team's Linear team name and Notion home page URL
- (Optional) Figma account for `/sdlc-generate-data-ui-inventory`

### Quick Start

```bash
# 1. Clone the kit repo (one-time)
git clone <this-repo-url>

# 2. Create your project directory
mkdir -p ~/code/yalo/commerce
cp -R yalo-ai-development-kit/.claude ~/code/yalo/commerce/.claude
rm -f ~/code/yalo/commerce/.claude/settings.local.json
cp yalo-ai-development-kit/workspace.yaml ~/code/yalo/commerce/workspace.yaml

# 3. Clone your repos as siblings
cd ~/code/yalo/commerce
git clone git@github.com:yalo-ai/api-gateway.git
git clone git@github.com:yalo-ai/commerce-service.git

# 4. Start Claude Code and run the setup wizard
cd ~/code/yalo/commerce
claude
```

```
/sdlc-init-workspace
```

The wizard will configure your `workspace.yaml` (Linear team, Notion home
page, repositories) and verify MCP server connectivity. It will guide you
through sign-in for any MCP servers that need authentication.

After setup, initialize your repos and start building:

```
/sdlc-init-claude-context api-gateway
/sdlc-init-claude-context commerce-service
/sdlc-generate-prd We need to add a bulk export feature for campaign analytics...
```

### MCP Server Authentication

On first use, each MCP server will prompt you to authenticate:

| Server | Type | Purpose |
|--------|------|---------|
| Notion | Remote (OAuth) | Read/write documents |
| Linear | Remote (OAuth) | Read/write issues |
| Figma  | Remote (OAuth) | Read design files |
| Playwright | Local (npx) | Browser automation |

Run `/mcp` inside Claude Code to check connection status. Remote servers
require one-time OAuth authentication. Playwright runs locally via `npx`
and auto-downloads browser binaries on first use (~150 MB, no auth needed).

### Updating the Toolkit

When the kit repo has new skills or improvements:

```bash
cd yalo-ai-development-kit
git pull

# Re-copy .claude/ to your project (preserving workspace.yaml)
cp ~/code/yalo/commerce/.claude/settings.local.json /tmp/settings.local.json.bak 2>/dev/null
rm -rf ~/code/yalo/commerce/.claude
cp -R .claude ~/code/yalo/commerce/.claude
cp /tmp/settings.local.json.bak ~/code/yalo/commerce/.claude/settings.local.json 2>/dev/null
```

Your `workspace.yaml` is never affected — it lives at the project root.

### Multiple Projects

Engineers can have multiple project directories:

```
~/code/yalo/commerce/       # Commerce team repos
~/code/yalo/platform/       # Platform team repos
~/code/yalo/iris/           # IRIS project repos
```

Each gets its own `.claude/` copy and `workspace.yaml`.

### What You Can Edit

| File | Editable? | Purpose |
|------|-----------|---------|
| `workspace.yaml` | Yes | Your project configuration |
| `.claude/settings.local.json` | Yes | Personal permission overrides |
| Everything else in `.claude/` | No | Managed by kit repo, overwritten on update |

## Validation Gates

Every skill that consumes an upstream document validates it before proceeding.
If any of these markers are found, the skill **stops** and lists every
unresolved item:

- `NEEDS HUMAN INPUT`
- Unresolved Open Questions (`OQ-x` without answers)
- `TBD`, `TODO`, `[placeholder]`, `[to be defined]`
- Empty or stub sections
- Missing Figma links (for Data UI Inventory)
- Incomplete API specs or undefined schemas (for Task Breakdown)

This ensures garbage never flows downstream. Fix the items in Notion, then
re-run the skill.

## Safety Boundaries

Defined in `workspace.yaml` under the `safety` key:

- **Restricted paths** — Files/directories agents must never modify
- **Mandatory human review** — File patterns (e.g. `.env*`) that always require human review
- **PR size limits** — Maximum files (`max_files_per_pr: 20`) and lines (`max_lines_per_pr: 500`) per PR

Agents enforce these limits and abort if they would be violated.

## Project Structure

### Kit Repository (source of truth)

```
yalo-ai-development-kit/
├── workspace.yaml                    # Template configuration
├── README.md
├── ONBOARDING.md                     # Step-by-step setup guide
├── .claude/
│   ├── CLAUDE.md                     # Instructions for Claude Code
│   ├── settings.json                 # MCP servers + permissions + hooks
│   ├── scripts/
│   │   ├── metrics-logger.sh        # Telemetry hook handler
│   │   └── workspace-sync.sh       # Git-update all workspace repos
│   ├── templates/
│   │   └── metrics-config.yaml      # Metrics config template (for future HTTP transport)
│   ├── skills/
│   │   ├── init-workspace/          # Setup wizard for workspace + MCPs
│   │   ├── init-claude-context/      # Generate CLAUDE.md for a repo
│   │   ├── generate-prd/            # PRD generation
│   │   ├── generate-scoping-doc/    # Scoping Doc generation
│   │   ├── generate-data-ui-inventory/ # Frontend UI inventory
│   │   ├── generate-jotdown/        # Jot Down implementation spec
│   │   ├── generate-task-breakdown/ # Linear issue creation
│   │   ├── implement-task/          # Autonomous coding loop
│   │   ├── metrics/                 # Usage metrics reporting
│   │   └── workspace-sync/         # Git-update all sibling repos
│   └── agents/
│       ├── coding-agent.md          # Writes code + tests
│       ├── test-agent.md            # Validates implementation
│       ├── documentator-agent.md    # Updates documentation
│       └── codebase-scanner.md      # Scans repos for CLAUDE.md + ARCHITECTURE.md
```

### Engineer's Project Directory (working copy)

```
~/code/yalo/commerce/
├── workspace.yaml                    # Project-specific config (editable)
├── .claude/                          # Copied from kit repo (do not edit)
│   ├── CLAUDE.md
│   ├── settings.json
│   ├── settings.local.json           # Personal overrides (editable)
│   ├── skills/
│   └── agents/
├── api-gateway/                      # git clone
├── commerce-service/                 # git clone
└── payments-service/                 # git clone
```

## Maturity Model

Teams progress through three stages per-service:

| Stage | Role of AI | Human Role | Graduation Criteria |
|-------|-----------|------------|---------------------|
| **1 — Assistant** | Helps humans work faster | Full control | CLAUDE.md in all repos, baseline metrics |
| **2 — Collaborator** | Generates first drafts | Reviews and approves | 90%+ CI pass rate, 80%+ test coverage |
| **3 — Autonomous** | Handles routine work E2E | Exceptions and strategy | 98% PR approval without modification, 90%+ coverage |

## License

Internal use only. See your organization's policies for details.
