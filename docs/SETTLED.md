# Settled

Decisions this project has already made, and corrections for things written elsewhere
that are wrong. **Read the entry for an area before proposing a change to it.** A fresh
Claude session does not remember why something was decided, and will otherwise
re-propose an approach that was already built and removed.

This file is not a status file: status lives in `docs/findings.md` § *Open* (Issues are
off on this repo), history in `git log`.

## Settled

<!--
One entry per decision. Template:

### <Short title> (YYYY-MM-DD)
**Decision:** what was decided.
**Why:** the reason, and the evidence.
**Rejected:** what else was tried or considered, and why not. Do not re-propose these
without new evidence.
-->

### Unclaimed windows are never touched (2026-08)
**Decision:** a window is clipped only after a client claims it with `setOwner`. A window
nobody claimed is never clipped, hit-tested differently or re-published.
**Why:** an earlier version guessed an owner for every window from its centre at first
paint. The guess never followed a programmatic move (KWin placing a dialog, an app moving
itself, *Window to Next Screen*), so the window was drawn and clickable only on the screen
it had left. Spectacle's save dialog ended up there, and a modal dialog in that state
locks its whole application. `tools/repro-unclaimed-move.sh` checks it stays fixed. The
`spectacle-floating` window rule that worked round it is no longer needed.
**Rejected:** guessing an owner for unclaimed windows, at first paint or later.

### Ownership is sticky; only a claim or a user drag changes it (2026-08)
**Decision:** ownership does not follow a window's position. It changes on another
`setOwner` call, or on the drop of an interactive drag (owner = the screen under the
window's centre). When the owning output disappears, the claim is dropped (fail open) and
the client re-claims after it has moved the window.
**Why:** a scrolling tiler parks columns past the seam on purpose; following KWin's
centre-based output would re-home them to the neighbour, which is the bug this effect
exists to fix.

### Screen attribution keeps x and changes the width (2026-08)
**Decision:** the rectangle published to Plasma keeps the window's real top-left corner
wherever possible and changes only the width (and height) so the centre lands on the
owner. Columns parked past the right edge are pinned one pixel apart, in order.
**Why:** Plasma attributes a window to the screen holding its centre, and a
position-ordered task manager sorts on x. Moving x makes parked columns tie and scrambles
the panel. The width is deliberately false; see `docs/findings.md` § *Open* on guarding it.
**Rejected:** clamping the corner to the owner's edge (ties and reorders tasks);
publishing the honest rectangle (the button lands on the wrong panel).

### One source for both KWin API generations, switched by a feature test (2026-08)
**Decision:** `__has_include("core/region.h")` selects the 6.7 or the 6.3/6.5 API.
**Why:** 6.3.6's `config-kwin.h` does not define `PROJECT_VERSION_MAJOR`/`MINOR`, so a
version comparison silently evaluates to zero and picks a branch by accident.
**Rejected:** `#if` on the KWin version.

### Its own repository, not part of a tiler's tree (2026-08-25)
**Decision:** the effect lives here, generic, and Karousel (karousel-per-screen) talks to
it over D-Bus and works without it.
**Why:** nothing in it is Karousel-specific, and upstream Karousel should not have to
carry a C++ effect that patches KWin's vtable. The in-tree copy is only in the retired
karousel-per-screen tree.

## Corrections

<!-- "X in <file> says Y; that is wrong because Z (date)." Fix the source when cheap. -->
