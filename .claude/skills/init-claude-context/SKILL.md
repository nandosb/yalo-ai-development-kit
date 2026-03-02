---
name: init-claude-context
description: Generate a CLAUDE.md context file for a repository defined in workspace.yaml
disable-model-invocation: true
---

# /init-claude-context

Generate a `CLAUDE.md` file for a repository so that all other skills and agents
have the context they need to work effectively in that codebase.

## Input

$ARGUMENTS — The repository name as defined in `workspace.yaml` (e.g. `api-gateway`).

## Procedure

1. **Load workspace.yaml** from the monorepo root. Find the repository entry
   matching $ARGUMENTS. Abort if not found.

2. **Check for existing CLAUDE.md files** in the repository:

   a. **If `<repo-path>/CLAUDE.md` exists at the root** (legacy location):
      - Read its contents.
      - Tell the user: "I found a `CLAUDE.md` at the repository root. Claude
        Code now reads project instructions from `.claude/CLAUDE.md` instead.
        I recommend moving it there."
      - Ask the user to choose:
        1. **Move and update** — move the existing content into
           `<repo-path>/.claude/CLAUDE.md`, merge with any new findings from
           the codebase scan, and delete the root file.
        2. **Move as-is** — move the existing file to
           `<repo-path>/.claude/CLAUDE.md` without changes, and delete the
           root file.
        3. **Keep both** — generate a new `.claude/CLAUDE.md` and leave the
           root file untouched (the user will reconcile manually).
      - Proceed according to the user's choice.

   b. **If `<repo-path>/.claude/CLAUDE.md` already exists** (current location):
      - Read it and ask the user whether to overwrite or merge.

   c. **If neither exists**, proceed to step 3.

3. **Navigate to the repository path** and scan the codebase:
   - Read `README.md`, `Makefile`, `Dockerfile`, `docker-compose.yml`,
     `package.json`, `go.mod`, `tsconfig.json`, or equivalent config files.
   - Identify the primary language, framework, and major dependencies.
   - Scan the directory structure to understand the architecture pattern
     (e.g. Clean Architecture, hexagonal, MVC, monolith, microservice).
   - Identify the test framework, test directory structure, and how tests
     are executed.
   - Look for linter configs (`.eslintrc`, `.golangci.yml`, `.prettierrc`).
   - Look for CI config (`.github/workflows/`, `Jenkinsfile`, etc.).
   - Read existing code to identify naming conventions, error handling patterns,
     and logging patterns.

4. **Generate `CLAUDE.md`** with the following sections:

```markdown
# <repo-name>

## Overview
One-paragraph description of what this service does and its role in the system.

## Tech Stack
- Language: ...
- Framework: ...
- Database: ...
- Key dependencies: ...

## Architecture
Description of the architecture pattern. Directory structure overview.
Key modules and their responsibilities.

## Coding Conventions
- Naming: ...
- Error handling pattern: ...
- Logging pattern: ...
- File organization: ...

## Testing
- Test framework: ...
- How to run tests: ...
- Test file naming convention: ...
- Coverage requirements: ...
- Mocking patterns: ...

## Building & Running
- Build command: ...
- Run locally: ...
- Docker: ...

## Linting
- Linter: ...
- Run command: ...
- Config location: ...

## API Patterns
- Route definition pattern: ...
- Request/response conventions: ...
- Authentication/authorization approach: ...

## Important Context
Anything else an AI agent needs to know to write good code in this repo.
Things that would surprise someone new. Non-obvious decisions.
```

5. **Ensure the `.claude/` directory exists** inside the repository. Create it
   if it does not exist.

6. **Write the file** to `<repo-path>/.claude/CLAUDE.md`.

7. **If the user chose "Move and update" or "Move as-is" in step 2a**, delete
   the old `<repo-path>/CLAUDE.md` file.

8. **Report** what was generated and any areas where the scan was uncertain
   (e.g. "Could not determine test coverage threshold — please add manually").
   If a root-level `CLAUDE.md` was moved, confirm: "Moved `CLAUDE.md` from
   repository root to `.claude/CLAUDE.md`."

## Important

- Do NOT invent information. If you can't determine something from the codebase,
  mark it as `TODO: <describe what's needed>` in the output.
- The target location is always `<repo-path>/.claude/CLAUDE.md`. Claude Code
  reads project instructions from the `.claude/` directory.
- If a legacy `CLAUDE.md` exists at the repository root, always inform the user
  and recommend migration to `.claude/CLAUDE.md`.