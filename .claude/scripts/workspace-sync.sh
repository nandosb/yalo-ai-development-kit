#!/usr/bin/env bash
# workspace-sync.sh — Scan parent directory and git-update all repositories
#
# Iterates over all first-level subdirectories in the parent folder,
# identifies git repos, and pulls the latest changes for each one.
#
# Usage:
#   .claude/scripts/workspace-sync.sh              # pull all repos
#   .claude/scripts/workspace-sync.sh --fetch-only  # fetch without merging
#   .claude/scripts/workspace-sync.sh --status       # show status only

set -euo pipefail

# ─── Colors ───────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
  BOLD='\033[1m'
  GREEN='\033[0;32m'
  YELLOW='\033[0;33m'
  RED='\033[0;31m'
  CYAN='\033[0;36m'
  DIM='\033[2m'
  RESET='\033[0m'
else
  BOLD="" GREEN="" YELLOW="" RED="" CYAN="" DIM="" RESET=""
fi

# ─── Resolve scan directory ──────────────────────────────────────────
# Script lives in .claude/scripts/, project root is two levels up,
# and we scan the parent of that (where sibling repos live).
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCAN_DIR="$(dirname "$PROJECT_ROOT")"

# ─── Parse flags ──────────────────────────────────────────────────────
MODE="pull"  # pull | fetch | status
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fetch-only) MODE="fetch"; shift ;;
    --status)     MODE="status"; shift ;;
    -h|--help)
      echo "Usage: workspace-sync.sh [--fetch-only | --status]"
      echo ""
      echo "  (default)      Pull latest changes on each repo's current branch"
      echo "  --fetch-only   Fetch from remotes without merging"
      echo "  --status       Show repo status only (no network operations)"
      echo ""
      echo "Scans all first-level subdirectories in: \$PROJECT_ROOT/.."
      exit 0
      ;;
    *) echo -e "${RED}Unknown flag:${RESET} $1"; exit 1 ;;
  esac
done

# ─── Discover git repos ──────────────────────────────────────────────
REPOS=()
for dir in "$SCAN_DIR"/*/; do
  [[ -d "$dir/.git" ]] && REPOS+=("$dir")
done

if [[ ${#REPOS[@]} -eq 0 ]]; then
  echo -e "${YELLOW}No git repositories found in ${SCAN_DIR}${RESET}"
  exit 0
fi

# ─── Header ───────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}Workspace Sync${RESET}  ${DIM}(${SCAN_DIR})${RESET}"
echo -e "${DIM}$(printf '─%.0s' {1..60})${RESET}"
echo -e "  Repositories: ${#REPOS[@]}"
echo -e "  Mode:         ${CYAN}${MODE}${RESET}"
echo -e "${DIM}$(printf '─%.0s' {1..60})${RESET}"
echo ""

# ─── Counters ─────────────────────────────────────────────────────────
OK=0
SKIPPED=0
FAILED=0
UPDATED=0

# ─── Process each repository ─────────────────────────────────────────
for repo_dir in "${REPOS[@]}"; do
  repo_name="$(basename "$repo_dir")"

  printf "  %-30s " "$repo_name"

  # Get current branch
  branch="$(git -C "$repo_dir" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "detached")"

  if [[ "$MODE" == "status" ]]; then
    dirty="$(git -C "$repo_dir" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
    behind="$(git -C "$repo_dir" rev-list --count HEAD..@{upstream} 2>/dev/null || echo "?")"
    ahead="$(git -C "$repo_dir" rev-list --count @{upstream}..HEAD 2>/dev/null || echo "?")"

    status_parts=()
    [[ "$dirty" != "0" ]] && status_parts+=("${YELLOW}${dirty} dirty${RESET}")
    [[ "$ahead" != "0" && "$ahead" != "?" ]] && status_parts+=("${CYAN}${ahead} ahead${RESET}")
    [[ "$behind" != "0" && "$behind" != "?" ]] && status_parts+=("${YELLOW}${behind} behind${RESET}")

    if [[ ${#status_parts[@]} -eq 0 ]]; then
      echo -e "${GREEN}OK${RESET}    ${DIM}($branch)${RESET}"
    else
      echo_parts="${status_parts[*]}"
      echo -e "${GREEN}OK${RESET}    ${DIM}($branch)${RESET}  $echo_parts"
    fi
    ((OK++))
    continue
  fi

  # Check for uncommitted changes that would block a pull
  if [[ "$MODE" == "pull" ]]; then
    dirty="$(git -C "$repo_dir" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
    if [[ "$dirty" != "0" ]]; then
      echo -e "${YELLOW}DIRTY${RESET} ${DIM}($branch, $dirty uncommitted files — skipping pull)${RESET}"
      ((SKIPPED++))
      continue
    fi
  fi

  # Fetch or pull
  if [[ "$MODE" == "fetch" ]]; then
    if git -C "$repo_dir" fetch --all --prune --quiet 2>/dev/null; then
      echo -e "${GREEN}FETCH${RESET} ${DIM}($branch)${RESET}"
      ((OK++))
    else
      echo -e "${RED}FAIL${RESET}  ${DIM}($branch — fetch failed)${RESET}"
      ((FAILED++))
    fi
  else
    before="$(git -C "$repo_dir" rev-parse HEAD 2>/dev/null)"
    if git -C "$repo_dir" pull --rebase --quiet 2>/dev/null; then
      after="$(git -C "$repo_dir" rev-parse HEAD 2>/dev/null)"
      if [[ "$before" != "$after" ]]; then
        commits="$(git -C "$repo_dir" rev-list --count "$before..$after" 2>/dev/null || echo "?")"
        echo -e "${GREEN}PULL${RESET}  ${DIM}($branch, +${commits} commits)${RESET}"
        ((UPDATED++))
      else
        echo -e "${GREEN}OK${RESET}    ${DIM}($branch, already up to date)${RESET}"
      fi
      ((OK++))
    else
      echo -e "${RED}FAIL${RESET}  ${DIM}($branch — pull failed, check manually)${RESET}"
      ((FAILED++))
    fi
  fi
done

# ─── Summary ──────────────────────────────────────────────────────────
echo ""
echo -e "${DIM}$(printf '─%.0s' {1..60})${RESET}"
echo -e "  ${GREEN}OK: $OK${RESET}  ${YELLOW}Skipped: $SKIPPED${RESET}  ${RED}Failed: $FAILED${RESET}  Updated: $UPDATED"
echo ""

[[ $FAILED -gt 0 ]] && exit 1
exit 0
