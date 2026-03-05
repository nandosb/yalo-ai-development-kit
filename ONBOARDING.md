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

Copy the template configuration to your project root:

```bash
cp yalo-ai-development-kit/workspace.yaml ~/code/yalo/commerce/workspace.yaml
```

## Step 5 — Run the Setup Wizard

Start Claude Code from your project root and run the setup wizard:

```bash
cd ~/code/yalo/commerce
claude
```

```
/sdlc-init-workspace
```

The wizard will:
1. **Configure `workspace.yaml`** — ask for your Linear team name, Notion home
   page URL, and repository list (only asks for values that are missing)
2. **Verify MCP servers** — test connectivity to Linear, Notion, and Figma. If
   a server is not yet authenticated, your browser will open for sign-in
3. **Show a summary** — report what is configured, what MCP servers are
   connected, and what to do next

You can run `/sdlc-init-workspace` again at any time to check your workspace status.
It is idempotent — it only asks about missing values and always reports status.

## Step 6 — Initialize Your Repositories

For each repo in your `workspace.yaml`, run:

```
/sdlc-init-claude-context api-gateway
/sdlc-init-claude-context commerce-service
```

This scans each repo and generates a `CLAUDE.md` file that the AI uses
to understand the codebase. Without it, skills produce lower-quality output.

## Step 7 — Verify Everything Works

Try generating a simple PRD:

```
/sdlc-generate-prd Add a health check endpoint to the API gateway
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
