#!/usr/bin/env bash
# Apply (or check) the GitHub settings this project's CLAUDE.md relies on.
#
#   scripts/github-setup.sh [--repo owner/name] [--approvals N] [--check] [--dry-run]
#                           [--no-labels] [--no-security]
#
# What it sets, all idempotent (re-running updates rather than duplicates):
#   1. Merge settings: merge commits only (squash and rebase off), PR title as the merge
#      commit title, head branches deleted on merge.
#   2. A branch ruleset "protect-default-branch" on the default branch: no direct push
#      (changes land by pull request), no force push, no deletion, review conversations
#      resolved before merge, N approvals (default 0), merge commits only. The bypass
#      list is empty, so it applies to admins too. An admin can still edit the ruleset
#      in an emergency.
#   3. The starter label set (type / severity / status / resolution).
#   4. Security features: Dependabot alerts and security fixes, secret scanning and
#      push protection. Some need a paid plan on private repos, and GitHub accepts the
#      request without turning them on, so the result is read back and reported as it
#      is. Failures are reported, not fatal.
#
# --check   report what is and is not in place, change nothing; exit 1 if anything is missing
# --dry-run print the API calls instead of making them
#
# Needs: gh (logged in, admin on the repo), jq. Run it AFTER the first push: a brand
# new repo needs its default branch to exist before it can be protected.

set -euo pipefail

RULESET_NAME="protect-default-branch"
repo="" approvals=0 check=0 dry=0 labels=1 security=1

while [ $# -gt 0 ]; do
  case "$1" in
    --repo) repo=$2; shift 2 ;;
    --approvals) approvals=$2; shift 2 ;;
    --check) check=1; shift ;;
    --dry-run) dry=1; shift ;;
    --no-labels) labels=0; shift ;;
    --no-security) security=0; shift ;;
    -h|--help) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1 (try --help)" >&2; exit 2 ;;
  esac
done

case "$approvals" in ''|*[!0-9]*) echo "--approvals must be a number" >&2; exit 2 ;; esac

for c in gh jq; do
  command -v "$c" >/dev/null || { echo "$c is required. Run the kit's scripts/doctor.sh (or see its docs/wsl-setup.md)." >&2; exit 1; }
done
gh auth status >/dev/null 2>&1 || { echo "gh is not logged in. Run: gh auth login" >&2; exit 1; }

[ -n "$repo" ] || repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null) \
  || { echo "Could not tell which GitHub repo this is. Pass --repo owner/name." >&2; exit 1; }

info=$(gh repo view "$repo" --json defaultBranchRef,visibility,viewerPermission,isInOrganization)
default=$(jq -r '.defaultBranchRef.name // empty' <<<"$info")
visibility=$(jq -r '.visibility' <<<"$info")
perm=$(jq -r '.viewerPermission' <<<"$info")
in_org=$(jq -r '.isInOrganization' <<<"$info")

echo "Repo: $repo ($(tr '[:upper:]' '[:lower:]' <<<"$visibility"), default branch: ${default:-none yet})"

if [ -z "$default" ]; then
  echo "The repo has no commits on GitHub yet. Push the first commit, then re-run this." >&2
  exit 1
fi
if [ "$perm" != "ADMIN" ] && [ $check = 0 ]; then
  echo "You need admin rights on $repo to change its settings (you have: $perm)." >&2
  echo "Ask an org owner to run this, or to make you an admin of the repo." >&2
  exit 1
fi

ok=0 missing=0 warned=0
pass() { printf '  ✓ %s\n' "$1"; ok=$((ok+1)); }
fail() { printf '  ✗ %s\n' "$1"; missing=$((missing+1)); }
warn() { printf '  ! %s\n' "$1"; warned=$((warned+1)); }

# api METHOD PATH [gh api args...]: in dry-run, print instead of calling.
api() {
  local method=$1 path=$2; shift 2
  if [ $dry = 1 ]; then echo "  [dry-run] gh api -X $method $path $*"; return 0; fi
  gh api -X "$method" "repos/$repo$path" "$@"
}

plan_hint() {
  if [ "$visibility" = "PRIVATE" ] && [ "$in_org" = "false" ]; then
    echo "    A private repo on a personal free account cannot use rulesets. Transfer it to"
    echo "    the organisation (repo Settings → General → Transfer ownership) or upgrade the"
    echo "    account. Until then only the local hook guards '$default'."
  else
    echo "    The account's plan may not include this for private repos. Check the org's"
    echo "    plan, or ask an org owner."
  fi
}

# report_scanning REPO_JSON: report secret scanning and push protection as GitHub has them.
report_scanning() {
  local ss pp hint="could not be turned on"
  [ "$visibility" = PUBLIC ] || hint="needs GitHub Secret Protection on private repos"
  ss=$(jq -r '.security_and_analysis.secret_scanning.status // "unavailable"' <<<"$1")
  pp=$(jq -r '.security_and_analysis.secret_scanning_push_protection.status // "unavailable"' <<<"$1")
  [ "$ss" = enabled ] && pass "secret scanning on" || warn "secret scanning: $ss ($hint)"
  [ "$pp" = enabled ] && pass "push protection on (GitHub blocks pushes containing secrets)" \
    || warn "push protection: $pp ($hint)"
}

ruleset_json() {
  jq -n --arg name "$RULESET_NAME" --argjson n "$approvals" '{
    name: $name,
    target: "branch",
    enforcement: "active",
    bypass_actors: [],
    conditions: { ref_name: { include: ["~DEFAULT_BRANCH"], exclude: [] } },
    rules: [
      { type: "deletion" },
      { type: "non_fast_forward" },
      { type: "pull_request", parameters: {
          required_approving_review_count: $n,
          dismiss_stale_reviews_on_push: ($n > 0),
          require_code_owner_review: false,
          require_last_push_approval: false,
          required_review_thread_resolution: true,
          allowed_merge_methods: ["merge"]
      } }
    ]
  }'
}

# ---------------------------------------------------------------------------
check_all() {
  local r rules
  r=$(gh api "repos/$repo")
  echo "Merge settings:"
  [ "$(jq .allow_merge_commit <<<"$r")" = true ] && pass "merge commits allowed" || fail "merge commits are off"
  [ "$(jq .allow_squash_merge <<<"$r")" = false ] && pass "squash merge off" || fail "squash merge is on"
  [ "$(jq .allow_rebase_merge <<<"$r")" = false ] && pass "rebase merge off" || fail "rebase merge is on"
  [ "$(jq .delete_branch_on_merge <<<"$r")" = true ] && pass "branches deleted on merge" || fail "branches are not deleted on merge"

  echo "Protection of '$default' (effective rules, including any set by the org):"
  if rules=$(gh api "repos/$repo/rules/branches/$default" 2>/dev/null); then
    for t in pull_request non_fast_forward deletion; do
      if jq -e --arg t "$t" 'any(.[]; .type == $t)' <<<"$rules" >/dev/null; then
        case $t in
          pull_request) pass "changes must come by pull request ($(jq '[.[]|select(.type=="pull_request")][0].parameters.required_approving_review_count' <<<"$rules") approvals required)" ;;
          non_fast_forward) pass "force push blocked" ;;
          deletion) pass "deletion blocked" ;;
        esac
      else
        case $t in
          pull_request) fail "direct pushes to '$default' are allowed (no pull request rule)" ;;
          non_fast_forward) fail "force push to '$default' is allowed" ;;
          deletion) fail "'$default' can be deleted" ;;
        esac
      fi
    done
  else
    fail "could not read branch rules"; plan_hint
  fi

  if [ $labels = 1 ]; then
    echo "Labels:"
    local have need=(bug enhancement task chore documentation sev:P0 sev:P1 sev:P2 blocked needs-decision tracking in-progress)
    have=$(gh label list --repo "$repo" --limit 200 --json name --jq '.[].name')
    local absent=()
    for l in "${need[@]}"; do grep -qxF "$l" <<<"$have" || absent+=("$l"); done
    [ ${#absent[@]} = 0 ] && pass "starter labels present" || fail "missing labels: ${absent[*]}"
  fi

  if [ $security = 1 ]; then
    echo "Security:"
    gh api "repos/$repo/vulnerability-alerts" >/dev/null 2>&1 && pass "Dependabot alerts on" || fail "Dependabot alerts off"
    report_scanning "$r"
  fi

  echo
  if [ $missing = 0 ]; then echo "All required settings are in place."; else
    echo "$missing required setting(s) missing. Run scripts/github-setup.sh to apply."; fi
  [ $missing = 0 ]
}

if [ $check = 1 ]; then check_all; exit $?; fi

# ---------------------------------------------------------------------------
echo "Merge settings:"
api PATCH "" --silent \
  -F allow_merge_commit=true -F allow_squash_merge=false -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true -F allow_update_branch=true \
  -f merge_commit_title=PR_TITLE -f merge_commit_message=PR_BODY \
  && pass "merge commits only; branches deleted on merge" \
  || fail "could not change the merge settings"

echo "Protection of '$default':"
existing=$(gh api "repos/$repo/rulesets?includes_parents=false" \
  --jq ".[] | select(.name == \"$RULESET_NAME\") | .id" 2>/dev/null || true)
body=$(ruleset_json)
if [ -n "$existing" ]; then
  method=PUT path="/rulesets/$existing"
else
  method=POST path="/rulesets"
fi
if [ $dry = 1 ]; then
  api "$method" "$path" --input - ; echo "$body" | sed 's/^/    /'
elif err=$(echo "$body" | gh api -X "$method" "repos/$repo$path" --input - --silent 2>&1); then
  pass "ruleset '$RULESET_NAME': PR required ($approvals approvals), no force push, no deletion"
else
  fail "could not apply the ruleset: $(head -c 300 <<<"$err")"
  plan_hint
fi

if [ $labels = 1 ]; then
  echo "Labels:"
  label() { # name description color
    if [ $dry = 1 ]; then echo "  [dry-run] gh label create $1"; return; fi
    gh label create "$1" --description "$2" --color "$3" --force --repo "$repo" >/dev/null
  }
  label bug            "Something behaves incorrectly"                    d73a4a
  label enhancement    "New capability, or a change by design"            a2eeef
  label task           "Concrete work that is not a bug or a feature"     c5def5
  label chore          "Cleanup, dependencies, housekeeping"              ededed
  label documentation  "Docs only"                                        0075ca
  label sev:P0         "Wrong in production today"                        b60205
  label sev:P1         "Broken, or breaks on deploy"                      d93f0b
  label sev:P2         "Debt or cosmetic"                                 fbca04
  label blocked        "Waiting on someone outside the team"              000000
  label needs-decision "Needs a call from the owner"                      fbca04
  label tracking       "Parent issue coordinating child issues"           fef2c0
  label in-progress    "Someone is working on this now"                   0e8a16
  label duplicate      "Already exists"                                   cfd3d7
  label wontfix        "Will not be worked on"                            ffffff
  label invalid        "Not a real issue"                                 e4e669
  pass "starter labels created or updated"
fi

if [ $security = 1 ]; then
  echo "Security:"
  api PUT /vulnerability-alerts --silent 2>/dev/null && pass "Dependabot alerts on" \
    || warn "could not turn on Dependabot alerts"
  api PUT /automated-security-fixes --silent 2>/dev/null && pass "Dependabot security fixes on" \
    || warn "could not turn on Dependabot security fixes"
  # GitHub answers 200 even when the plan leaves a feature off, so trust the read-back,
  # not the response.
  api PATCH "" --silent --input - 2>/dev/null \
    <<<'{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}' \
    || true
  [ $dry = 1 ] || report_scanning "$(gh api "repos/$repo")"
fi

echo
if [ $dry = 1 ]; then echo "Dry run: nothing was changed."; exit 0; fi
echo "Done. Verify with: scripts/github-setup.sh --check"
[ $missing = 0 ]
