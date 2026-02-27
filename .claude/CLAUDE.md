# Yalo AI Software Development Life Cycle (SDLC)    

This repository contains the skills (commands) and agent definitions that power
Yalo's Agentic AI Software Development Lifecycle.

## How This Works

- **Skills** live in `.claude/skills/` and are invoked as slash commands.
- **Agents** live in `.claude/agents/` and are spawned as sub-agents via `Task`.
- **workspace.yaml** at the root defines the workspace boundary: allowed repos,
  Linear team, Notion home, and safety constraints.

## Critical Rules

1. **Always read `workspace.yaml` first.** Every skill and agent must load it
   before doing any work.
2. **Never operate outside the defined repositories.** The `repositories` list
   in workspace.yaml is the hard boundary.
3. **Never modify restricted paths.** See `safety.restricted_paths`.
4. **Always read the target repo's `CLAUDE.md`** before writing any code.
   That file contains architecture decisions, conventions, and test patterns
   specific to that codebase.
5. **Sub-agents are spawned via Task**, not as separate CLI invocations.
   The parent skill is responsible for orchestration.

## Workspace Configuration

See `workspace.yaml` for:
- Linear team name
- Notion home directory for documents
- List of allowed repositories with paths and languages
- Safety boundaries and restricted paths