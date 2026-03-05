# Yalo AI Software Development Life Cycle (SDLC)

This `.claude/` folder contains the skills, agents, and settings that power
Yalo's Agentic AI Software Development Lifecycle. It is distributed from the
`yalo-ai-development-kit` repository and copied into each engineer's project
directory.

## Project Directory Layout

```
~/code/yalo/<project>/          <-- run `claude` from here
├── .claude/                    <-- this folder (copied from the kit repo)
│   ├── skills/                 <-- slash commands (/sdlc-generate-prd, etc.)
│   ├── agents/                 <-- sub-agents (coding, test, documentator)
│   ├── settings.json           <-- MCP servers + permissions
│   └── CLAUDE.md               <-- this file
├── workspace.yaml              <-- project config (editable)
├── repo-a/                     <-- git clone (sibling)
└── repo-b/                     <-- git clone (sibling)
```

## How This Works

- **Skills** live in `.claude/skills/` and are invoked as slash commands.
- **Agents** live in `.claude/agents/` and are spawned as sub-agents via `Task`.
- **workspace.yaml** at the project root defines the workspace boundary:
  allowed repos, Linear team, Notion home, and safety constraints.
- **Repositories** are cloned as sibling directories and referenced by
  relative paths in workspace.yaml (e.g. `./api-gateway`).

## Critical Rules

1. **Always read `workspace.yaml` first.** Every skill and agent must load it
   before doing any work.
2. **Never operate outside the defined repositories.** The `repositories` list
   in workspace.yaml is the hard boundary.
3. **Never modify restricted paths.** See `safety.restricted_paths`.
4. **Always read the target repo's `.claude/CLAUDE.md`** before writing any
   code. That file contains architecture decisions, conventions, and test
   patterns specific to that codebase. (Legacy repos may still have
   `CLAUDE.md` at the root — check there as a fallback.)
5. **Sub-agents are spawned via Task**, not as separate CLI invocations.
   The parent skill is responsible for orchestration.

## Workspace Configuration

See `workspace.yaml` for:
- Linear team name and project
- Notion home directory for documents
- List of allowed repositories with relative paths
- Safety boundaries and restricted paths

## File Ownership

Do NOT modify files inside `.claude/` directly. They are managed by the
`yalo-ai-development-kit` repo and will be overwritten when you update.

User-editable files:
- `workspace.yaml` (project root) — your project configuration
- `.claude/settings.local.json` — your personal permission overrides
