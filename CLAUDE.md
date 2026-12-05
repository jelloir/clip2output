# Claude Code Conventions — clip2output

Conventions for Claude Code sessions in this repo. This file holds **instructions**. It
is not a project encyclopedia (see *Do not duplicate status*).

## Project profile

| Item | Value |
|---|---|
| Owner (sets scope, approves merges and architecture) | James (`jelloir`) |
| Others who work here | none |
| What it is | A KWin effect (C++, one source file) that confines a window to the output a client claims for it over D-Bus: in paint, in input (a `hitTest` vtable hook) and in the geometry Plasma is told. Written for karousel-per-screen, but generic |
| Goals | 1. Never crash or lock up KWin. 2. A window nobody claimed behaves exactly as in stock KWin. 3. A claimed window is drawn, clicked and attributed only on its owner's screen |
| Repo | `jelloir/clip2output` (public) — default branch `main` |
| Issue policy (see *Work tracking*) | backlog-only. **GitHub Issues are turned off on this repo**, as on karousel-per-screen: ask the owner before turning them on. Until then, open items and Handoffs go in `docs/findings.md` § *Open*, and decisions in the PR description and `docs/SETTLED.md` |
| Merge rule | PR required, 0 approvals. The repo is public, so `scripts/github-setup.sh` enforces it with a GitHub ruleset |
| What a merge to the default branch triggers | nothing |
| Preview for the owner to look at | none |
| Verify commands | `dpkg-buildpackage -b -us -uc` in a clean chroot of the target release (it compiles the effect) and `lintian` with no `E:` or `W:` tags; then load the built `.so` into a headless `kwin_wayland --virtual` session with its own session bus (`QT_PLUGIN_PATH` at the extracted `.deb`) and check `loadEffect`, `buildStamp()` and `inputClippingStatus()` with a window open. Pixels at the seam only on real hardware (README *Limits*) |
| Run it locally | the `.deb` (README *Debian package*), or README *Build*, *Install*, *Enable* |

**Repo map:**

| Path | What it is |
|---|---|
| `clip2output.cpp` | The whole effect |
| `CMakeLists.txt` | The build |
| `metadata.json` | KWin plugin metadata, embedded into the `.so` |
| `install.sh` | Installs a local build without crashing a running KWin |
| `debian/` | The Debian package (native, one binary package); `debian/rules` pins `libkwin6` to the KWin it was built against |
| `tools/` | `repro-unclaimed-move.sh`: checks an unclaimed window moved to another screen is still clickable |
| `docs/verification.md` | The measurements behind the README's claims |
| `docs/SETTLED.md` | Decisions taken and approaches rejected |
| `docs/findings.md` | Open questions and smaller findings, with evidence |

**Sister repo (the only client):** `~/GitHub/karousel-per-screen`
(`jelloir/karousel-per-screen`, branch `per-screen-carousels`). It claims windows from
`src/lib/world/clip.ts`, `src/lib/layout/Column.ts` and
`src/lib/world/clientState/Tiled.ts`, and its README carries the user-facing install
steps for this effect: keep them in step with this README.

**Loading caveat:** this file is loaded only when Claude Code is *launched* in this repo
or a subfolder. A session that `cd`s in later must Read this file before changing
anything.

## Working with the owner

The owner directs the work and may not read code. Adjust to that:

- **Plain language first.** Lead with what changes for the user or the system and what
  the risk is. Technical detail comes after, for reference. Define a term the first
  time it appears if the owner is unlikely to know it.
- **Recommend; don't survey.** When a decision is needed, give one recommendation and
  the reason, plus the main alternative in one line. Ask one decision at a time.
- **Do the git and GitHub work yourself.** Never hand the owner a list of git commands
  or send them to the GitHub website for something `gh` can do. If something needs
  them (a login, a browser check), say exactly what to do and what they should see.
- **Say how to undo it.** When reporting a change, state in one line how it would be
  reversed ("revert the merge", "delete the branch").
- **Be honest about coverage.** Say what you verified and what you could not. Never
  imply a check you did not run.
- Owners sometimes dictate by voice: read transcription slips from context.
- **One issue per chat.** James starts a fresh session for each issue to keep context
  small. Start from that issue's latest *Handoff* comment, finish or hand off before the
  session ends, and don't drift into other issues: file what you find instead.

## Start of every session

The `session-start` hook prints the current branch, uncommitted work, and the open
issues and pull requests. That list is **the project's shared memory**: other people,
and other Claude sessions, have put things there that this session does not know.

1. **Find the issue for the work** before starting it: scan the list, then
   `gh issue list --search "<keywords>"`. Read it in full, comments included
   (`gh issue view <n> --comments`). A *Handoff* comment says where the last session
   stopped; pick up from it.
2. **Read `docs/SETTLED.md`** for the area you are touching. It records decisions
   already taken, approaches **built and then removed** (a fresh session will otherwise
   re-propose them, persuasively), and claims elsewhere in the repo known to be wrong.
3. Read any doc the repo map names for that area. For anything measured in a running
   KWin, that includes `docs/verification.md`.

Applies in planning too, not only before code.

## Work tracking — GitHub Issues are the memory

Claude Code sessions do not share memory with each other or across people. **GitHub
Issues do.** Anything a future session must know goes on an issue, or into the repo
(see *Keeping the record*), never only into chat.

**The profile sets the issue policy:**

- **every-change** (recommended whenever more than one person works here): every piece
  of work has an issue before work begins. Assign yourself
  (`gh issue edit <n> --add-assignee @me`) so others can see it is taken. Small,
  immediate fixes may be done first and filed in the same session, but they are filed.
- **backlog-only** (fine for a one-person repo): work that starts and finishes in one
  session with the owner in the loop needs no issue; the commit is the record.

**Under either policy, file an issue when:**

- **A finding surfaces that this task will not fix, and it threatens a goal** in the
  profile's **Goals**: KWin crashes or locks up, a window nobody claimed behaves
  differently from stock KWin, or a claimed window is drawn, clicked or attributed on
  the wrong screen. One issue per finding; don't bundle. A smaller finding (cosmetic,
  log noise, a rare slow path, a test-rig quirk) goes in `docs/findings.md` § *Open*
  with its evidence, not on an issue.
- **The work will not finish this session**, or lands partial, deferred or superseded.
- **It is planned scope** the owner wants on the backlog before anyone starts it.

**Leave a Handoff comment** on the issue whenever a session stops before the work is
merged: branch name, what is done, what is not, the next step, and anything learned
that the next session would otherwise rediscover. This is what lets a different
person, or a fresh session, carry on. Outside `/feature`, the `/handoff` skill writes it.

**Decisions made in conversation go onto the issue** before implementing. A decision
that lives only in chat is gone next session.

Rules:

- Use the forms in `.github/ISSUE_TEMPLATE/` (bug / enhancement / task). Cite code as
  `path:line`, separate **confirmed** from **suspected**, record what was **rejected
  and why**, and give a **definition of done** naming an observable check.
- Reference the issue in the PR body (`Closes #<n>`) so it closes on merge. If it
  cannot close, say why **in a comment on the issue**.
- **Never delete an issue.** Close as `wontfix` / `duplicate` / `invalid` with a reason.
- ⚠ **A closing keyword beside an issue number closes it on merge, even negated.**
  "Does not close #54" closes #54. Write `close` / `fix` / `resolve` (any tense) next to
  `#<n>` only when the merge should close it; otherwise write "Part of #<n>".
- **Treat an accepted-risk note on an issue as binding.** Don't re-propose a fix that
  was built and removed.

**Labels** (`gh label list`): one of each axis that applies. Type: `bug`,
`enhancement`, `task`, `chore`, `documentation`. Severity: `sev:P0` wrong in production
today, `sev:P1` broken or breaks on deploy, `sev:P2` debt or cosmetic. Status:
`blocked` (waiting on someone outside), `needs-decision` (waiting on the owner),
`tracking` (parent of several issues), `in-progress`.

### Do not duplicate status

| Artifact | Carries | Must NOT carry |
|---|---|---|
| Issue | Status, progress, decisions taken, handoffs | — |
| This file | Conventions, rules, constraints | A backlog, a changelog, per-item status |
| `docs/SETTLED.md` | Settled decisions, corrections for stale claims | Status |
| README, specs, runbooks | How it is built and run | Status or a backlog |
| `git log` | What changed, and when | — |

**Do not create a status file** (`STATE.md`, `PROGRESS.md`, `TODO.md`, `NOTES.md` and
the like). They grow into a changelog that duplicates `git log` and goes stale. When
something feels homeless, it is almost always status (→ an issue) or history
(→ `git log`).

This file is loaded every session, so every line costs on every task. When something
is a project fact rather than an instruction, put it in the doc that owns the subject
and leave a one-line **tripwire** here: "before changing Y, read X, because Z". A bare
"see X" does not fire.

## Keeping the record

In the same task that causes it:

| When a task… | Update |
|---|---|
| changes a convention, rule or constraint | **this file** |
| settles a question, or rejects an approach after building it | `docs/SETTLED.md` § *Settled* |
| reveals a doc states something false | `docs/SETTLED.md` § *Corrections*, and fix the source if cheap |
| changes how something is built or run | the README or the owning doc |
| makes progress on a tracked item | the **issue** |

**Corrections live in the repo, not in Claude's memory.** Per-machine memory is not
shared with the team. When the owner corrects a fact or convention, capture it here or
in `docs/SETTLED.md` in the same change.

## Branch workflow

```
feat|fix|docs|chore/<short-name>  ──push──>  origin  ──PR──>  default branch  ──>  whatever the profile says it triggers
```

- **Every change on its own branch, cut from an up-to-date default branch.**
  (`git checkout <default> && git pull --ff-only && git checkout -b fix/<name>`.)
  Never commit on the default branch. GitHub refuses direct pushes to it, and the
  `branch-guard` hook stops the commit locally.
- **One concern per branch**, merged within days. A branch that grows a second concern
  gets split. Follow-up fixes for the *same* work are new commits on the *same* branch.
- **Do not commit until the owner confirms** the round is right. Report the branch name
  when it is ready to look at. If a preview exists, hand over its URL.
- **Commit messages:** `type: summary` in the imperative, under about 72 characters
  (`fix: handle empty input on the signup form`), type matching the branch prefix. The
  body says *why*; the diff shows what. Reference the issue.
- **Before every commit**, review `git status` and `git diff --staged`: nothing
  unintended, no secrets, no large generated or binary files.
- **Push the branch and open the PR when the owner is happy with the round**:
  `gh pr create --fill --body "Closes #<n>"` (use the PR template's sections). The PR
  is where the change is reviewed and where CI runs.
- **Merging is the owner's call.** Never merge unasked, and never merge because the work
  looks ready. When they say merge: `gh pr merge --merge --delete-branch`, then
  `git checkout <default> && git pull --ff-only`. If the profile requires approvals,
  someone other than the author must approve first; say who is needed.
- ⚠ If a merge triggers a deploy, a merge **is** a release. Say so when asking for the
  go-ahead.
- **History on shared branches is never rewritten.** No `reset --hard`, rebase or force
  push on the default branch or a branch someone else uses; undo with `git revert` on a
  new branch. Force-pushing your own unmerged branch is fine.
- **Merge commits only** (the GitHub settings enforce this). Each branch stays intact
  and revertable as one unit.
- **Ask before deleting a branch** that is not yet merged.

## Working modes

Identify which one you are in. The `/feature` skill runs execution and refinement.

- **Planning**: discussion and design before a branch exists. Push back on
  over-scoping. For anything larger than one session, end with a written plan on the
  issue: the branch name, steps grounded in real file paths, what not to touch,
  acceptance criteria, and the docs to update.
- **Execution**: implementing an agreed plan. Stay inside its scope. If the plan is
  wrong, flag it rather than reinterpreting it.
- **Refinement**: fixes after an implementation. Latitude to fix the identified issue
  and directly adjacent problems, verify, and report without round-tripping.

⚠ **In every mode:** if the work grows into a design change, touches a new area, or
would restructure something, **stop and surface a short proposal** instead of
implementing. Prefer the smallest change that resolves the issue.

**Plan before touching the blast radius.** Get the owner's approval on an approach
before editing: CI and deploy config, dependency manifests, auth or credential
handling, database schemas and migrations, public interfaces other code depends on,
and anything that deletes data. Size is not the test: a one-line change to a deploy
workflow plans; a long docs rewrite does not.

## Verify before reporting

Not done until the profile's **verify commands** pass for the affected areas. Name what
you ran and what came back; "it builds" is not a definition of done. If something was
skipped or could not run here, say so plainly.

- Exercise the change for real (run it, hit the endpoint, load the page) rather than
  reasoning about it. For anything visual, take a screenshot and look at it.
- When fixing a bug in code that has tests, add a test that fails before the fix and
  passes after it.
- A script that deletes, overwrites or deploys gets a dry-run mode, and is run against
  a scratch copy first.
- Findings outside this branch's scope → an issue, not a silent fix.

## CI/CD

- **Ask before adding or changing a workflow** in `.github/workflows/`. A minimal useful
  CI is one workflow that runs the verify commands on every PR; start there.
- CI is reported, not ignored: check it with `gh pr checks`, and read a failure with
  `gh run view <id> --log-failed`.
- Deploys come from the default branch only, never from a laptop or a feature branch
  (a preview excepted).

## Secrets and repo hygiene

- **Secrets never enter git.** Keep them in `.env` (git-ignored) locally and in the CI
  provider's secret store for pipelines. Commit a `.env.example` with the names and
  dummy values. Do not read `.env` files; ask for the variable names if you need them.
- ⚠ If a secret is ever committed or pushed, **treat it as leaked**: tell the owner at
  once and rotate it. Deleting it in a later commit does not remove it from history.
- Keep `.gitignore` right for the stack. Commit lockfiles.
- The README says, at minimum: what this is, how to set it up, how to run it, how to
  verify it. Update it in the same change that makes it wrong.

## Environment and installs

- Installing dev tooling **on this machine** is fine when the task needs it, but show
  the owner the exact command first if it needs `sudo`. Prefer the OS package manager,
  then an official signed source. Avoid `curl | sh`.
- ⚠ That covers the machine, not the repo. A new dependency in a manifest
  (`package.json`, `requirements.txt`, a workflow) is inherited by everyone and gets
  flagged first.
- Do not stop or restart running services the owner may be using; ask if unsure.

## Things to flag, not silently fix

- Inconsistencies in docs or other authoritative files.
- A new top-level dependency.
- Anything that would put a credential into a committed file.
- Edits to generated files, vendored code, or files someone else authors: find the
  source instead.

**Flagged in a summary is not recorded.** Anything that threatens a goal also gets an
issue, anything smaller a line in `docs/findings.md`; a finding that exists only in chat
is lost when the session ends.

## Code style

- Match the surrounding code's naming, idiom and comment density.
- Cite code as `path:line`.
- Reproduce agreed word lists, data tables and copy exactly between iterations.
- Keep responses brief; cut filler.

## Project-specific rules

- **Nothing in the effect knows about Karousel.** Code comments, names and the D-Bus
  interface stay generic; don't reintroduce the name.
- **Never guess an owner for a window nobody claimed.** Before changing how ownership is
  assigned, read `docs/SETTLED.md` (*Unclaimed windows are never touched*): a guess was
  built and made dialogs invisible and unclickable.
- **The D-Bus interface is a public interface.** karousel-per-screen calls
  `setOwner(String(internalId), outputName)` on `/ClipToOutput`. Renaming a method, the
  path or the interface, or changing an argument type, breaks it silently (calls to a
  missing method are no-ops): plan it, and change both repos together.
- **Before changing the vtable hook** (`hookHitTest`, `writeVtableSlot`, the
  destructor), read the README's *Input clipping* list: every slot must be put back
  before the library is unmapped, or KWin crashes on the next hit test.
- **The package installs only with the KWin it was built against.** `debian/rules` pins
  `libkwin6` to that upstream version, because the effect reads the `hitTest` vtable slot
  out of KWin's private headers at build time: a `.so` on another KWin patches the wrong
  slot. Don't loosen the pin; build a package per KWin instead.
- **A release adds a `debian/changelog` entry in its PR and tags `vX.Y.Z` on that
  merge**, at James's word, with the `.deb` built in a clean chroot of the target Debian
  release attached, and the KWin it is for named in the release notes. Tag it with
  `gh release create vX.Y.Z --target <full merge SHA>`: the `branch-guard` hook blocks
  pushing a tag from `main`, and a short SHA gives HTTP 422.
- **Never overwrite an installed `.so` in place** (`cp` over it): it corrupts the mapping
  in the running KWin and crashes it. Write a new file and rename it (`install.sh` does).
  A new build only runs after a re-login; `buildStamp()` says which one is live.
- **Commits are authored and committed as**
  `jelloir <1227295+jelloir@users.noreply.github.com>` (set repo-locally; a fresh clone
  needs it set again). Never push `backup/pre-author-rewrite`, and never
  `git push --all` or `--tags`: it carries an old address.
- **Documentation lives in the repo only, never as a claude.ai artifact** (James,
  2026-11-21).
- **Mark unverified claims as unverified**, in docs and in reports. A measurement goes in
  `docs/verification.md` with how it was taken.
