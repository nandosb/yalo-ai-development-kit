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

2. **Navigate to the repository path** and scan the codebase:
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

3. **Generate `CLAUDE.md`** at the repository root with the following sections:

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

4. **Write the file** to `<repo-path>/CLAUDE.md`.

5. **Report** what was generated and any areas where the scan was uncertain
   (e.g. "Could not determine test coverage threshold — please add manually").

## Important

- Do NOT invent information. If you can't determine something from the codebase,
  mark it as `TODO: <describe what's needed>` in the output.
- If a `CLAUDE.md` already exists, read it first and ask the user whether to
  overwrite or merge.