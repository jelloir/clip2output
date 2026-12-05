#!/usr/bin/env bash
# session-start.sh — Claude Code SessionStart hook. Prints a short briefing that is
# added to Claude's context at the start of every session in this repo: the branch,
# uncommitted work, and the open issues and PRs, which are the project's shared memory
# (CLAUDE.md § "Work tracking").
#
# Registered in .claude/settings.json. Never fails the session: anything unavailable
# (no gh, no network, not logged in) is reported in one line and skipped.

set -uo pipefail

cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
git rev-parse --git-dir >/dev/null 2>&1 || exit 0

limit=15
t() { timeout 8 "$@"; }   # keep a slow network from stalling session start

echo "## Session briefing (from .claude/hooks/session-start.sh)"
echo

branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null \
  || echo "detached at $(git rev-parse --short HEAD 2>/dev/null)")
default=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')
default=${default:-main}
echo "Branch: \`$branch\` (default branch: \`$default\`)"
if [ "$branch" = "$default" ] && git rev-parse --verify -q HEAD >/dev/null; then
  echo "On the default branch: cut a branch before changing anything."
fi

dirty=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
[ "$dirty" -gt 0 ] && echo "Uncommitted changes: $dirty file(s) — ask the owner before discarding any."

if grep -qs '{{' CLAUDE.md .github/ISSUE_TEMPLATE/config.yml; then
  echo
  echo "⚠ Setup is unfinished ({{PLACEHOLDER}} text in CLAUDE.md or the issue forms): run /project-setup before other work."
fi

echo
if ! command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI (gh) is not installed, so open issues could not be listed. Tell the owner: the kit's scripts/doctor.sh says how to fix it."
  exit 0
fi
if ! t gh auth status >/dev/null 2>&1; then
  echo "GitHub CLI is not logged in, so open issues could not be listed. Ask the owner to run: gh auth login"
  exit 0
fi

mine=$(t gh issue list --assignee @me --state open --limit "$limit" \
  --json number,title,labels \
  --jq '.[] | "- #\(.number) \(.title)" + (if (.labels|length)>0 then " [" + ([.labels[].name]|join(", ")) + "]" else "" end)' 2>/dev/null)
all=$(t gh issue list --state open --limit "$limit" \
  --json number,title,labels,assignees \
  --jq '.[] | "- #\(.number) \(.title)" + (if (.labels|length)>0 then " [" + ([.labels[].name]|join(", ")) + "]" else "" end) + (if (.assignees|length)>0 then " — " + ([.assignees[].login]|join(", ")) else "" end)' 2>/dev/null)
prs=$(t gh pr list --state open --limit 10 \
  --json number,title,headRefName,author \
  --jq '.[] | "- PR #\(.number) \(.title) (`\(.headRefName)`, \(.author.login))"' 2>/dev/null)

if [ -n "$mine" ]; then echo "### Open issues assigned to you"; echo "$mine"; echo; fi
if [ -n "$all" ]; then
  echo "### Open issues (newest $limit)"; echo "$all"
else
  echo "No open issues (or they could not be fetched)."
fi
if [ -n "$prs" ]; then echo; echo "### Open pull requests"; echo "$prs"; fi
echo
echo "Before starting work: find or file the issue, and read its comments for a Handoff."
exit 0
