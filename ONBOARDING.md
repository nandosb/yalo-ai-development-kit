# Onboarding Guide

Welcome! This guide walks you through setting up the AI SDLC toolkit on your
machine. Total time: ~15 minutes.

## Prerequisites

- [ ] Claude Code installed (see https://claude.com/claude-code)
- [ ] Claude Code authenticated (run `claude` once to sign in)
- [ ] Node.js (v18+) and npm installed — required for the Playwright MCP server
- [ ] Git SSH access to your team's repositories
- [ ] Your team's **Linear team name** (ask your EM if unsure)
- [ ] A **Notion page URL** where AI-generated documents should go
      (ask your PM or EM — this is usually a team or project page)

## Step 1 — Clone the Kit Repository

```bash
git clone <kit-repo-url>
```

You only need to do this once. This repo is the source of truth for all
skills and agents.

## Step 2 — Create Your Project Directory

Create a directory for your project and copy the toolkit into it:

```bash
mkdir -p ~/code/yalo/commerce
cp -R yalo-ai-development-kit/.claude ~/code/yalo/commerce/.claude
```

Remove the local settings file (you'll create your own if needed):

```bash
rm -f ~/code/yalo/commerce/.claude/settings.local.json
```

## Step 3 — Clone Your Repositories

Clone the repos you work on as siblings inside the project directory:

```bash
cd ~/code/yalo/commerce
git clone git@github.com:yalo-ai/api-gateway.git
git clone git@github.com:yalo-ai/commerce-service.git
```

## Step 4 — Create `workspace.yaml`

Create a `workspace.yaml` at the project root. Use the template from the kit
repo as a starting point:

```bash
cp yalo-ai-development-kit/workspace.yaml ~/code/yalo/commerce/workspace.yaml
```

Then edit it with your team's values:

```yaml
linear:
  team: "Commerce"              # Your Linear team name

notion:
  home_directory: "https://www.notion.so/yalo/YOUR-PAGE-ID"

repositories:
  - name: "api-gateway"
    path: "./api-gateway"       # Relative path to the sibling clone

  - name: "commerce-service"
    path: "./commerce-service"
```

**Important:** Repository paths must be relative (e.g. `./api-gateway`), not
absolute. They are resolved from the project directory.

## Step 5 — Start Claude Code

```bash
cd ~/code/yalo/commerce
claude
```

Always start Claude Code from the project root — the directory containing
`workspace.yaml` and `.claude/`.

## Step 6 — Authenticate MCP Servers

On first use, each remote MCP server will prompt you to authenticate:

| Server | Type | Purpose |
|--------|------|---------|
| Notion | Remote (OAuth) | Read/write PRDs, Scoping Docs, Jot Downs |
| Linear | Remote (OAuth) | Read/write issues and projects |
| Figma  | Remote (OAuth) | Read design files (for Data UI Inventory) |
| Playwright | Local (npx) | Browser automation for testing and inspection |

Run `/mcp` inside Claude Code to check connection status. Follow the
authentication links for any disconnected remote servers.

Remote server credentials are stored locally — you only need to authenticate
once. Playwright runs locally via `npx` and requires no authentication. On
first use it will automatically download browser binaries (~150 MB).

## Step 7 — Initialize Your Repositories

For each repo in your `workspace.yaml`, run:

```
/init-claude-context api-gateway
/init-claude-context commerce-service
```

This scans each repo and generates a `CLAUDE.md` file that the AI uses
to understand the codebase. Without it, skills produce lower-quality output.

## Step 8 — Verify Everything Works

Try generating a simple PRD:

```
/generate-prd Add a health check endpoint to the API gateway
```

If Claude Code reads your `workspace.yaml`, connects to Notion, and asks
clarifying questions, your setup is complete.

## Updating the Toolkit

When the team announces toolkit updates:

```bash
cd yalo-ai-development-kit
git pull
```

Then re-copy `.claude/` to each of your project directories:

```bash
# Back up your local settings if you have any
cp ~/code/yalo/commerce/.claude/settings.local.json /tmp/settings.local.json.bak 2>/dev/null

# Re-copy from the kit
rm -rf ~/code/yalo/commerce/.claude
cp -R yalo-ai-development-kit/.claude ~/code/yalo/commerce/.claude

# Restore your local settings
cp /tmp/settings.local.json.bak ~/code/yalo/commerce/.claude/settings.local.json 2>/dev/null
```

Your `workspace.yaml` is not affected — it lives at the project root, not
inside `.claude/`.

## Multiple Projects

You can have multiple project directories for different work contexts:

```
~/code/yalo/commerce/       # Commerce team repos
~/code/yalo/platform/       # Platform team repos
~/code/yalo/iris/           # IRIS project repos
```

Each gets its own `.claude/` copy and `workspace.yaml`.

## Troubleshooting

**"Cannot find workspace.yaml"**
You are not in your project directory. Run `claude` from the directory
containing `workspace.yaml`, not from inside a repo.

**MCP server not connected**
Run `/mcp` and re-authenticate. Tokens can expire.

**Playwright MCP fails to start**
Ensure Node.js (v18+) is installed: `node --version`. The Playwright MCP runs
via `npx` and will auto-download browser binaries on first use. If it fails,
try running `npx @playwright/mcp@latest` manually to see the error.

**Skills not showing up**
Make sure `.claude/skills/` exists in your project directory. Re-copy
from the kit repo if needed.

**"Repository not found in workspace.yaml"**
The repo name you passed to a skill doesn't match any `name` entry in
your `workspace.yaml`. Check spelling and ensure the repo is listed.

**Relative path errors**
Make sure repos are cloned as direct children of the project directory,
and that `workspace.yaml` uses `./repo-name` paths.

## Getting Help

- Toolkit issues: file in the `yalo-ai-development-kit` repo
- Skill bugs: include the skill name and error output
- Setup problems: include your OS version and Claude Code version
