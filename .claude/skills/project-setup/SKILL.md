---
name: project-setup
description: First-session setup for a repo that has just received the Claude repo kit — fill the CLAUDE.md project profile, write the README basics, and check GitHub protection is on. Use when CLAUDE.md still has {{PLACEHOLDER}} text, or when asked to "set up", "finish setting up" or "check the setup of" this project.
---

# Project setup

Goal: by the end, `CLAUDE.md` describes this repo accurately, the README says how to
run it, GitHub enforces the merge rules, and all of it is merged through a PR. Talk to
the owner in plain language throughout; they may not be a developer.

## 1. Check the tools

Run these and fix what fails before going further. Give the owner the exact command for
anything that needs them (a login, a `sudo` password).

```bash
git --version && gh --version && jq --version
gh auth status                       # must be logged in; scopes should include repo, workflow
git config user.name && git config user.email
git remote -v                        # should point at github.com
```

If there is no GitHub remote yet, ask the owner which org or account it belongs in,
then: `gh repo create <org>/<name> --private --source . --push`.

## 2. Learn the project

If the repo has code, inspect it: languages, frameworks, package manifests, test
runner, build and run scripts, CI config, deploy config, existing docs. If it is empty,
ask the owner what they want to build, in a few plain questions (what it does, who
uses it, where it will run). Recommend a stack only if they ask or have no preference.

## 3. Fill the profile

Draft every `{{…}}` in `CLAUDE.md`. Recommended defaults:

- **Issue policy:** `every-change` if anyone besides the owner works here, else
  `backlog-only`.
- **Merge rule:** PR required, 0 approvals for a solo project; 1 approval when others
  can review and a merge reaches real users.
- **Verify commands:** only commands you have actually run successfully. If none exist
  yet, say "none yet" and file an issue to add them.
- **Repo map:** top-level folders only, one line each.
- **Project-specific rules:** leave the placeholder note out entirely unless the owner
  gives you a rule; don't invent rules.

Delete rows that don't apply rather than writing "n/a". Remove the *First session*
note. Also replace `{{REPO}}` in `.github/ISSUE_TEMPLATE/config.yml` with `owner/name`
(and `main` in its links, if the default branch differs); GitHub ignores the file
while a link is invalid. **Show the owner the filled profile in plain language and get their OK before
saving.**

## 4. Baseline files

Create only what is missing:

- `README.md`: what it is, how to set up, how to run, how to verify.
- `.gitignore` for the stack, which must include `.env` and `.env.*` (but not
  `.env.example`).
- `.env.example` if the project uses environment variables.
- `docs/SETTLED.md` exists from the kit; leave it as the empty skeleton.

## 5. GitHub settings

```bash
scripts/github-setup.sh --check
```

If anything is missing, explain it in one line each, and with the owner's OK run
`scripts/github-setup.sh` (add `--approvals 1` if the profile says so). Report what
it says it could not apply. The most common one is branch protection on a free
private repo: say plainly that `main` is then protected only by the local hook and
these conventions, and recommend moving the repo into the organisation account.

## 6. Land it

From here on the normal rules apply. Work on a branch (`chore/project-setup`), commit,
push, open a PR, and merge when the owner says so. If the repo has no commits at all
yet, the first scaffold commit and first push go straight onto `main`; the hook allows
that once, and everything after it goes through PRs.

Finish by telling the owner, in three or four lines, how to work from now on: open
Claude Code in this folder, say what they want, and Claude will find or file the issue,
work on a branch, show them the result, and merge when they say so.
