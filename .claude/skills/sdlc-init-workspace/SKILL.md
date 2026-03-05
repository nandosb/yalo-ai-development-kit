---
name: sdlc-init-workspace
description: Interactive setup wizard that configures workspace.yaml and verifies MCP server connectivity
disable-model-invocation: true
---

# /sdlc-init-workspace

Interactive setup wizard for configuring your workspace. Walks through
`workspace.yaml` to fill in missing values, verifies MCP server connectivity,
and reports a summary of your workspace status.

This skill is **idempotent** — run it as many times as you want. It only asks
about fields that are missing or still using placeholder values. It always
reports MCP status and a full workspace summary.

## Input

No arguments required. This skill is a guided wizard.

## Procedure

### Phase 1 — Read and Assess

1. **Read `workspace.yaml`** from the project root directory. If the file does
   not exist, STOP and tell the user:

   "No `workspace.yaml` found in the current directory. Make sure you are
   running Claude Code from your project root — the directory that contains
   `workspace.yaml` and `.claude/`. See ONBOARDING.md for initial setup."

2. **Classify every configurable field** as one of:
   - **Configured** — has a real, non-placeholder value
   - **Needs setup** — contains a placeholder or is missing

   Placeholder detection rules:
   - `linear.team`: placeholder if the value is `YOUR_TEAM_NAME` or empty
   - `notion.home_directory`: placeholder if the value contains `YOUR-PAGE-ID`
     or is empty
   - `repositories`: placeholder if the list only contains the default template
     examples (`api-gateway`, `commerce-service`, `web-app` all with default
     paths and no actual directories on disk)

   Do NOT assess `notion.templates`, `safety`, `workspace.name`, or
   `workspace.version` — those are managed externally and must not be changed.

### Phase 2 — Configure Missing Fields Only

3. **If ALL fields are already configured, skip to Phase 3.** Do not ask the
   user to re-confirm values that are already set.

4. **For each field that needs setup, ask the user:**

   **Linear team** (only if placeholder):
   "What is your Linear team name? This is the team where your issues live
   (e.g. 'Platform', 'Commerce', 'Growth'). Ask your Engineering Manager if
   you are unsure."

   **Notion home directory** (only if placeholder):
   "What is the Notion page URL or page ID where AI-generated documents
   should be created? This is usually your team's or project's main page
   in Notion. Ask your PM or Engineering Manager if you are unsure."
   Accept either a full Notion URL or a page ID (UUID).

   **Repositories** (only if placeholder):
   "Which repositories do you work on? Give me the name and relative path
   for each one (e.g. `api-gateway ./api-gateway`). These should be cloned
   as sibling directories inside this project folder."

   Ask all missing fields in a single interaction — do not ask one at a time.

5. **If any values were collected, update `workspace.yaml`.** When writing:
   - Preserve all comments in the file
   - Preserve `workspace` section (name, version) — do not modify
   - Preserve `notion.templates` section — do not modify
   - Preserve `safety` section — do not modify
   - Only update the specific fields that had placeholder values

### Phase 3 — Verify MCP Status (Always Runs)

6. **Tell the user what is about to happen:**
   "I'll now check MCP server connectivity. If a server is not yet
   authenticated, your browser may open for sign-in — this is normal and
   expected."

7. **Check Linear MCP.** Attempt to call the Linear `list_teams` tool
   (limit 5).
   - **If successful:** Record status as "Connected". Show the teams found.
     If the configured `linear.team` value appears in the results, note:
     "Your team '<name>' was found in Linear." If it does NOT appear, warn:
     "Your team '<name>' was not found. Available teams: [list]."
   - **If it fails:** Record status as "Not connected". Do NOT retry or
     block. Note: "Linear will prompt for sign-in the first time you use a
     skill that needs it (/sdlc-generate-task-breakdown, /sdlc-implement-task)."

8. **Check Notion MCP.** Attempt to fetch the configured
   `notion.home_directory` page using the Notion MCP.
   - **If successful:** Record status as "Connected". Show the page title.
   - **If the page is not found but auth succeeded:** Record as "Connected
     (page not found)". Warn: "Connected to Notion, but the configured home
     page could not be found. Double-check the URL or page ID."
   - **If it fails:** Record status as "Not connected". Note: "Notion will
     prompt for sign-in the first time you use a skill that needs it. Most
     skills require Notion, so you will want to set this up soon."

9. **Check Figma MCP.** Figma is optional — it is only needed for
   `/sdlc-generate-data-ui-inventory`.
   - Ask: "Figma is optional (only needed for /sdlc-generate-data-ui-inventory).
     Would you like to test Figma connectivity now, or skip it?"
   - **If the user wants to test:** Ask for a Figma file URL and attempt to
     fetch it. Report success or failure.
   - **If skipped:** Record status as "Skipped (optional)".

10. **Note Playwright status.** Playwright is a local MCP that runs via npx.
    It does not require authentication. Record status as "Available (local)".
    Tell the user: "Playwright runs locally and does not need authentication.
    It will download browser binaries (~150 MB) on first use."

### Phase 4 — Summary (Always Runs)

11. **Display the workspace configuration summary:**

    ```
    workspace.yaml
    ─────────────────────────────────────────
    Linear team:       <value>
    Notion home page:  <value>
    Repositories:      <repo1>, <repo2>, ...
    ```

12. **Display the MCP status table:**

    ```
    MCP Server Status
    ─────────────────────────────────────────────────────────────────
    Server       Status          Skills that need it
    ─────────────────────────────────────────────────────────────────
    Linear       <status>        /sdlc-generate-task-breakdown,
                                 /sdlc-implement-task
    Notion       <status>        /sdlc-generate-prd, /sdlc-generate-scoping-doc,
                                 /sdlc-generate-jotdown,
                                 /sdlc-generate-data-ui-inventory,
                                 /sdlc-generate-task-breakdown
    Figma        <status>        /sdlc-generate-data-ui-inventory
    Playwright   Available       (local, no auth needed)
    ```

13. **Display the repository status table.** For each configured repository,
    check:
    - Does the directory exist on disk?
    - Does `.claude/CLAUDE.md` exist in the repository?
    - Does `.claude/ARCHITECTURE.md` exist in the repository?
    - Does a legacy `CLAUDE.md` file exist at the repository root?

    ```
    Repositories
    ──────────────────────────────────────────────────────────────────────────────
    Repository          Path             Exists   CLAUDE.md              ARCH.md
    ──────────────────────────────────────────────────────────────────────────────
    api-gateway         ./api-gateway    Yes      No                     No
    commerce-service    ./commerce-svc   Yes      .claude/CLAUDE.md      Yes
    web-app             ./web-app        Yes      CLAUDE.md (root!)      No
    ```

    If a repository has `CLAUDE.md` at the root but NOT in `.claude/`,
    show a warning: "Legacy location — run `/sdlc-init-claude-context <repo>`
    to move it to `.claude/CLAUDE.md`."

14. **Display actionable next steps** based on what is still pending:

    - If any MCP is not connected: "Authenticate <server> by running any
      skill that uses it, or run `/sdlc-init-workspace` again after signing in."
    - If any repository directory is missing: "Clone the missing
      repositories into your project directory:
      `git clone git@github.com:yalo-ai/<repo>.git`"
    - If any repository is missing `.claude/CLAUDE.md`: "Run
      `/sdlc-init-claude-context <repo>` to generate codebase context, or
      `/sdlc-init-claude-context --all` to generate for all repos in parallel."
    - If any repository has a legacy root-level `CLAUDE.md`: "Run
      `/sdlc-init-claude-context <repo>` to migrate it to `.claude/CLAUDE.md`."
    - If everything is green: "You are all set! Try
      `/sdlc-generate-prd <your feature idea>` to create your first PRD."

15. **Display metrics status:**

    Check if `~/.claude/metrics/events/` exists and contains files.

    ```
    Metrics
    ─────────────────────────────────────────
    Status:          Active (hooks configured)
    Events logged:   <N> events across <M> days
    Storage:         ~/.claude/metrics/events/
    ```

    If no events directory exists: "No events logged yet. Metrics are
    collected automatically starting with your next session."

    If `jq` is not installed, warn: "jq is not installed. Metrics
    collection is disabled. Install with `brew install jq`."

    Always display: "Run `/sdlc-metrics` to see usage reports."

## Important

- This skill modifies ONLY `workspace.yaml`. It must NEVER modify anything
  inside `.claude/` (settings.json, settings.local.json, skills, agents).
- The `notion.templates` section must NEVER be changed. Those template IDs
  are shared across the organization.
- The `safety` section must NEVER be changed by this skill.
- The `workspace.name` and `workspace.version` fields must NEVER be changed.
- This skill is **strictly idempotent**. On repeat runs, only prompt for
  fields that are still placeholders or missing. Never re-ask a field that
  already has a real value. Always run Phase 3 (MCP checks) and Phase 4
  (summary) regardless.
- Keep language clear and non-technical. This is the first skill most users
  will encounter. Say "your browser will open for sign-in" rather than
  "the OAuth flow will initiate."
- If the user seems confused about where to find their Linear team name or
  Notion page URL, suggest they ask their Engineering Manager or PM.
- When writing workspace.yaml, preserve the file's comment structure. The
  comments serve as documentation for engineers who read the file directly.
- MCP checks should not block the wizard. If a check fails, report it and
  move on. The user can authenticate later.
