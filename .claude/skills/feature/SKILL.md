---
name: feature
description: Run the feature/bugfix loop for this repo — issue, triage, branch, design, implement, verify, hand over, merge on the owner's word. Use for any change to the code, config or docs in this repo.
---

# Feature / bugfix loop

Work the task through the stages below. `CLAUDE.md` is authoritative and applies
throughout; Read it first if it is not loaded this session. If it still contains
`{{PLACEHOLDER}}` text, stop and run `/project-setup` first.

GitHub Issues are this project's shared memory (`CLAUDE.md` § *Work tracking*). Stages
0 and 6 exist to keep that true. Don't skip them because a change feels small.

## Stage 0 — Issue

1. **Look first.** `gh issue list --search "<keywords>"` (also `--state closed`): the
   work may already be filed, with context, prior analysis, a Handoff comment, or an
   accepted-risk note that changes the approach.
2. **If it exists:** `gh issue view <n> --comments`. Read all of it. Resume from the
   latest Handoff comment if there is one. If someone else is assigned and it looks
   active, tell the owner before starting; two people on one issue collide.
3. **If it doesn't**, and the profile's issue policy is **every-change** (or the work
   will outlast this session): create it with the matching form in
   `.github/ISSUE_TEMPLATE/`, labelled on each axis that applies.
4. Assign yourself and mark it: `gh issue edit <n> --add-assignee @me --add-label in-progress`.

Report it in one line before proceeding: "Working #23".

**Findings that are not this task** and threaten a goal (`CLAUDE.md` § *Work
tracking*) get **their own issue, filed in this session**; smaller ones get a line in
`docs/findings.md` § *Open*. Don't bundle them into the current one, and don't leave
them only in the summary.

## Stage 1 — Triage

Classify by what the change touches, not how big it feels:

- **LIGHT**: only docs, comments, or a single config value with no logic change.
- **FULL**: anything else, and always anything in `CLAUDE.md` § *Plan before touching
  the blast radius* (CI/deploy, dependencies, auth or credentials, schemas, public
  interfaces, data deletion).

Ambiguous → ask the owner (one question: light / full). State the verdict in one line
("Triage: full, touches the signup API") so the owner can override.

## Stage 2 — Branch (always)

```bash
git checkout <default> && git pull --ff-only && git checkout -b <type>/<short-name>
```

Types: `feat`, `fix`, `docs`, `chore`. If a branch for this issue already exists
(Handoff comment, or `git branch -a | grep <n>`), check it out and continue there
instead.

## Stage 3 — Design (FULL only)

Enter plan mode. Explore the relevant code, present the approach in plain language,
and get the owner's approval before editing. Check here, not later:

- **Which part of the system owns this change?** If the fix lands in a generated file,
  vendored code, or a file someone else authors, the design is wrong; find the source.
- **Rejected options.** Record what was considered and discarded, and why, on the
  issue. A lost "why not" gets rebuilt.

Decisions made in conversation go **onto the issue** before implementing.

## Stage 4 — Implement

All work on the branch. Record the change where that kind of change belongs, in the
same task (`CLAUDE.md` § *Keeping the record*). Do not create a status file.

## Stage 5 — Verify and review

- Run the profile's **verify commands** for the affected areas. Exercise the change for
  real; screenshot anything visual. Name what you ran and what came back, and what you
  skipped and why.
- **FULL:** run `/code-review` on the diff and fix confirmed findings on the branch. For
  changes to auth, credentials, payments, data deletion or deploys, also spawn a
  fresh-context subagent to review the branch adversarially.
- Out-of-scope findings → their own issues, or `docs/findings.md` (Stage 0 rule).

## Stage 6 — Hand over, then merge on the owner's word

1. **Report in plain language:** what changed for the user, the risk, how it was
   verified, how to undo it, then the branch name, issue number and `path:line` cites.
2. **Do not commit until the owner has checked the work.** Ask.
3. On their OK: commit (`type: summary`, issue referenced), push, and open the PR:
   `gh pr create --fill --body "Closes #<n>"`, filling the PR template's sections.
   If there is a preview, hand over its URL and say which branch is on it.
4. **Merge only when the owner says merge.** Never because it looks ready. If the merge
   deploys, say so when asking. Then:
   ```bash
   gh pr merge --merge --delete-branch && git checkout <default> && git pull --ff-only
   ```
   If approvals are required and missing, say who needs to approve; don't work round it.
5. **Stopping before merge?** Leave a **Handoff** comment on the issue:
   ```bash
   gh issue comment <n> --body "**Handoff** — branch \`<branch>\` (pushed: yes/no)
   Done: …
   Not done: …
   Next step: …
   Learned: …"
   ```
6. **Partial, deferred or superseded?** Comment on the issue saying so and why, and
   remove `in-progress`. Don't leave it silently open or close it without a reason.
7. Never delete a branch that is not merged without asking.
