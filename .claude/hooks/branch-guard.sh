#!/usr/bin/env bash
# branch-guard.sh — Claude Code PreToolUse hook: refuse history-writing git commands
# on a protected branch, so "never author on main" survives a slip.
#
# This is a tripwire, not a wall. It reads the branch checked out, at the moment the
# command is evaluated, in the directory the command targets (the session directory
# unless a `cd <dir>` or `git -C <dir>` says otherwise), so a refspec push at main, a `checkout && merge` inside one
# command, and `gh pr merge` all pass it untouched. That is deliberate: the merge is
# the owner's call and needs a path through. See CLAUDE.md § "Branch workflow".
#
# Install: shipped in each project at .claude/hooks/ and registered in the project's
#          .claude/settings.json, so it works for anyone who clones the repo. The
#          kit's scripts/install-user-hook.sh can also register it for every repo on a
#          machine (covers sessions launched outside the repo).
#
# The real wall is server-side: scripts/github-setup.sh makes GitHub refuse direct
# pushes to the default branch. This hook catches the slip earlier, at commit time.
#
# Allowed on a protected branch: a checkout with no commits yet, and the unforced
# first push of a repo that has never seen a remote branch (see first_push).
#
# Contract: reads the PreToolUse JSON event on stdin. Exit 0 = allow.
#           Exit 2 = block, and stderr is fed back to Claude as the reason.
#
# Configure protected branches per-repo with a `.claude-protected-branches` file at
# the repo root (one branch name or glob per line, `#` comments allowed), or globally
# with CLAUDE_PROTECTED_BRANCHES (space-separated). Default: main master.

set -uo pipefail

DEFAULT_PROTECTED="main master"

payload=$(cat)

# jq is the only dependency; without it, fail open rather than blocking all work.
command -v jq >/dev/null 2>&1 || exit 0

tool=$(printf '%s' "$payload" | jq -r '.tool_name // empty')
[ "$tool" = "Bash" ] || exit 0

cmd=$(printf '%s' "$payload" | jq -r '.tool_input.command // empty')
[ -n "$cmd" ] || exit 0

cwd=$(printf '%s' "$payload" | jq -r '.cwd // empty')
[ -n "$cwd" ] || cwd=$PWD

# A history-writing git invocation. `-C <dir>` is matched so that form is checked
# against <dir> rather than slipping past.
GIT_WRITE_RE='(^|[[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+|[[:space:]]+-[^[:space:]]+)*[[:space:]]+(commit|push|merge|revert|cherry-pick)([[:space:]]|$)'
GIT_PUSH_RE='(^|[[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+|[[:space:]]+-[^[:space:]]+)*[[:space:]]+push([[:space:]]|$)'
GIT_FORCE_RE='(^|[[:space:]])(-f|--force[^[:space:]]*|\+[^[:space:]]+)([[:space:]]|$)'
GIT_C_RE='(^|[[:space:]])git([[:space:]]+-[^[:space:]]+)*[[:space:]]+-C[[:space:]]+([^[:space:]]+)'

# Heredoc bodies are text, not commands: drop them before looking for git.
strip_heredocs() {
  awk '
    end != "" { t = $0; if (dash) sub(/^\t+/, "", t); if (t == end) end = ""; next }
    { print
      line = $0; gsub(/<<</, "", line)
      if (match(line, /<<-?[ \t]*["'\'']?[A-Za-z_][A-Za-z0-9_]*/)) {
        tag = substr(line, RSTART, RLENGTH); dash = (tag ~ /^<<-/)
        sub(/^<<-?[ \t]*["'\'']?/, "", tag); end = tag } }'
}

# Resolve $2 against $1. Prints nothing when the result is not a directory, which
# leaves the caller on the directory it already had: a false block, never a false allow.
resolve_dir() {
  local d=${2//[\"\']/}
  case "$d" in
    /*) ;;
    "~"*) d=$HOME${d#\~} ;;
    *) d=$1/$d ;;
  esac
  [ -d "$d" ] && printf '%s' "$d"
}

# The first push of a brand new repo: this checkout has never seen a remote branch
# (no refs/remotes at all) and the push is not forced. Local only, no network call.
# A remote that does have history rejects a plain push as non-fast-forward, so this
# cannot overwrite anything; a forced push never qualifies.
first_push() { # dir segment
  [[ $2 =~ $GIT_PUSH_RE ]] || return 1
  [[ $2 =~ $GIT_FORCE_RE ]] && return 1
  [ -z "$(git -C "$1" for-each-ref --count=1 refs/remotes 2>/dev/null)" ]
}

# Exit 2 with the explanation if the branch checked out in $1 is protected.
# $2 is the command segment, for the first-push allowance.
check_dir() {
  local dir=$1 seg=$2 branch root protected pat
  branch=$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null) || return 0
  [ -n "$branch" ] && [ "$branch" != "HEAD" ] || return 0
  first_push "$dir" "$seg" && return 0

  root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || echo "$dir")

  protected="${CLAUDE_PROTECTED_BRANCHES:-}"
  if [ -z "$protected" ] && [ -f "$root/.claude-protected-branches" ]; then
    protected=$(grep -vE '^\s*(#|$)' "$root/.claude-protected-branches" | tr '\n' ' ')
  fi
  [ -n "$protected" ] || protected="$DEFAULT_PROTECTED"

  for pat in $protected; do
    # shellcheck disable=SC2254  # glob match is intentional
    case "$branch" in
      $pat) blocked "$branch" ;;
    esac
  done
}

blocked() {
  local branch=$1
  cat >&2 <<MSG
BLOCKED by branch-guard.sh: you are on the protected branch '$branch'.

Nothing is authored on '$branch' (CLAUDE.md section "Branch workflow"). Every change
happens on its own branch:
  git checkout -b <feat|fix|docs|chore|perf>/<short-description>
then re-run the command. Staged or uncommitted work comes with you.

Merging is a separate step and it is the owner's call. When they ask for it:
  gh pr create --fill && gh pr merge --merge --delete-branch
That does not trip this hook, so there is never a reason to work around it.

This hook is a tripwire against a slip, not a wall. Do not go around it.
MSG
  exit 2
}

# Walk the command one simple command at a time, following `cd <dir>` so that a git
# command is judged by the checkout it targets, not by the session directory.
# The payload carries no better signal than .cwd, and this splitting is quote-blind,
# so it stays deliberately shallow: anything it cannot resolve is judged against the
# directory it already had.
dir=$cwd
while IFS= read -r seg; do
  seg="${seg#"${seg%%[![:space:]\(\{]*}"}"

  if [[ $seg =~ ^cd[[:space:]]+([^[:space:]]+) ]]; then
    next=$(resolve_dir "$dir" "${BASH_REMATCH[1]}") && dir=$next
    continue
  fi

  # Only care about commands that write history.
  printf '%s' "$seg" | grep -Eq "$GIT_WRITE_RE" || continue

  # --dry-run never changes anything.
  [[ $seg == *--dry-run* ]] && continue

  target=$dir
  if [[ $seg =~ $GIT_C_RE ]]; then
    next=$(resolve_dir "$dir" "${BASH_REMATCH[3]}") && target=$next
  fi
  check_dir "$target" "$seg"
done < <(printf '%s\n' "$cmd" | strip_heredocs | sed -E 's/(&&|\|\||[;|&])/\n/g')

exit 0
