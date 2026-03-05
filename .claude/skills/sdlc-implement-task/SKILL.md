---
name: sdlc-implement-task
description: Implement a Linear issue by orchestrating the Coding, Test, and Documentator agents
disable-model-invocation: true
---

# /sdlc-implement-task

Implement a Linear issue by orchestrating the Coding Agent, Test Agent, and
Documentator Agent. This is the entry point for the autonomous coding loop.

## Input

$ARGUMENTS — A Linear issue identifier (e.g. `YAL-123`).

## Procedure

1. **Load workspace.yaml** from the monorepo root. Load safety boundaries.

2. **Fetch the Linear issue** via the Linear MCP. Read:
   - Title, description, acceptance criteria
   - Parent issue (for broader context)
   - Sub-issues (list them with their status)
   - Dependencies (ensure they are completed — abort if not)
   - Labels (to identify target repository and language)

3. **Confirm with the user** before proceeding. Present a summary using
   `AskUserQuestion`:
   - **Issue ID and title**
   - **Description** (first ~3 sentences or acceptance criteria)
   - **Status and priority**
   - **Sub-issues** (list each with ID, title, and status)
   - **Dependencies** (list any, noting if they are completed or not)
   - **Labels**

   Ask: "Do you want to proceed with implementing this issue?"
   Options:
   - "Yes, implement it" — continue to step 4.
   - "No, cancel" — abort gracefully with no changes.

   If the user cancels, stop execution and inform them that no changes were
   made. Do NOT proceed to any subsequent steps.

4. **Identify the target repository** from the issue description or labels.
   Validate it exists in workspace.yaml. Abort if not found.

5. **Navigate to the repository** and read its `CLAUDE.md`.

6. **Validate safety boundaries:**
   - Check that the implementation won't require modifying restricted paths.
   - Check that estimated changes are within `max_files_per_pr` and
     `max_lines_per_pr` limits.
   - If boundaries would be violated, report to user and abort.

7. **Pull latest from remote and create a working branch:**
   ```
   git fetch origin
   git checkout main
   git pull origin main
   git checkout -b ai/<issue-id>-<slugified-title>
   ```

8. **Spawn the Coding Agent** as a sub-agent via Task:

   Pass to the Coding Agent:
   - The Linear issue details (title, description, acceptance criteria)
   - The repository path and CLAUDE.md content
   - The workspace safety boundaries
   - Instruction: "Implement the changes and write tests. Do not submit a PR."

   Read the Coding Agent instructions from `.claude/agents/coding-agent.md`.

9. **Spawn the Test Agent** as a sub-agent via Task:

   Pass to the Test Agent:
   - The changes made by the Coding Agent (files modified)
   - The repository path and CLAUDE.md content
   - The acceptance criteria from the Linear issue

   Read the Test Agent instructions from `.claude/agents/test-agent.md`.

10. **Handle Test Agent feedback:**
   - If the Test Agent reports **PASS**: proceed to step 11.
   - If the Test Agent reports **FAIL**: pass the feedback back to a new
     Coding Agent Task for iteration. Maximum 3 iteration cycles.
     If still failing after 3 cycles, report to user and abort.

11. **Spawn the Documentator Agent** as a sub-agent via Task:

    Pass to the Documentator Agent:
    - The changes made (files modified, new endpoints, schema changes)
    - The repository path and CLAUDE.md content

    Read the Documentator Agent instructions from
    `.claude/agents/documentator-agent.md`.

12. **Commit all changes:**
    ```
    git add -A
    git commit -m "<type>(<scope>): <description>

    Implements <LINEAR-ISSUE-ID>

    <bullet summary of changes>"
    ```
    Follow the repo's commit convention from CLAUDE.md if one exists.

13. **Report to the user:**
    - Summary of changes made
    - Test results (pass/fail counts, coverage)
    - Files modified (list)
    - Number of iteration cycles needed
    - Ready for human review: `git diff main..HEAD`

14. **Update the Linear issue** status to "In Review" via the Linear MCP.

## Important

- This skill orchestrates. It does NOT write code itself.
- Each sub-agent runs in a sandboxed Task. The orchestrator passes context
  in and reads results out.
- If any step fails unrecoverably, update the Linear issue with a comment
  explaining what happened, set status to "Blocked", and report to the user.
- Never push to remote or create a PR automatically. The human decides when
  to push.