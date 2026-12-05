---
name: handoff
description: End a session cleanly so the next one can pick up — put the work somewhere safe, write a Handoff comment on the right issue (or file one), and file any loose findings. Use when the owner says "wrap up", "hand off", "stop here", "pick this up later" or similar, especially after exploration or planning with no /feature loop running.
---

# Handoff

Goal: when this session ends, everything a future session needs is on GitHub, not in
this chat. `CLAUDE.md` is authoritative and applies throughout (§ *Work tracking*,
§ *Branch workflow*); Read it first if it is not loaded this session.

If a `/feature` loop is running, its Stage 6 covers this; follow that instead.

## 1. Take stock

```bash
git status --short && git branch --show-current
git log --oneline @{upstream}..HEAD 2>/dev/null || echo "branch not pushed"
gh issue list --assignee @me --state open
```

From that and the conversation, list for yourself: the work in hand, what was
decided, what was found, and what is still open.

## 2. Find the issue

The issue this work belongs to: the one named in the conversation, the branch name,
or the assigned list above. Otherwise search: `gh issue list --search "<keywords>"`
(also `--state closed`).

**None?** File one with the matching form in `.github/ISSUE_TEMPLATE/`, labelled on
each axis that applies. Work that outlasts the session is filed under either issue
policy. Several unrelated threads mean several issues, one each.

Confirm the issue with the owner in one line ("Handing off to #23 — right one?")
before writing to it.

## 3. Make the work safe

- **Uncommitted changes:** say what they are and ask the owner to choose: commit them
  to the branch and push (recommended, so another person or machine can carry on), or
  leave them local and say so in the Handoff. Never commit without that OK.
- **On the default branch with changes?** Move them to a branch first
  (`git checkout -b <type>/<short-name>`); never commit there.
- **Nothing on disk** (pure exploration or planning)? Skip this step.

## 4. Record decisions and the plan

Decisions made in conversation go on the issue now, as their own comment, with what
was rejected and why. A planning session ends with a written plan on the issue
(`CLAUDE.md` § *Working modes*): branch name, steps grounded in real file paths, what
not to touch, acceptance criteria, the docs to update.

## 5. Write the Handoff comment

```bash
gh issue comment <n> --body "**Handoff** — branch \`<branch, or none>\` (pushed: yes/no)
Done: …
Not done: …
Next step: …
Learned: …"
```

- **Next step** is one concrete action a fresh session can start on without asking.
- **Learned** is what the next session would otherwise rediscover: dead ends, gotchas,
  `path:line` cites, commands that worked. Write "nothing new" rather than pad it.
- Uncommitted work left on this machine goes under **Not done**, with the path.

Then the labels: remove `in-progress` unless the owner is carrying on with it
themselves, and add `blocked` or `needs-decision` if that is what it waits on.

## 6. File the loose ends

Every finding from this session that isn't the issue's work and threatens a goal gets
its own issue now; a smaller one gets a line in `docs/findings.md` § *Open*
(`CLAUDE.md` § *Work tracking*). A finding left only in this chat is lost.

## 7. Report

In plain language, short: which issue holds the handoff (link it), where the work is
(branch, pushed or not), any new issues filed, and how to resume: open Claude Code in
this repo and say "pick up #<n>".
