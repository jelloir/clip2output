# Findings

Verified facts, refuted assumptions and open items, each with evidence. The measurements
behind the README's claims are in `docs/verification.md`.

GitHub Issues are turned off on this repo, so open items live in § *Open* below. The
older backlog in `~/GitHub/backups/karousel-issues/ISSUES.md` (#6–#9) is folded in here:
#6 (prove a 6.7.4 build) and #9 (try it with KWin 6.7's per-output desktops) are done,
see `docs/verification.md` and the `outputChanged` pin in `clip2output.cpp`.

## Open

### The `hitTest` vtable patch stands in for a missing KWin API
KWin gives effects paint hooks but no input hook: `Window::hitTest()` is called from
`InputRedirection::findToplevel()`, the drag-and-drop filter and `Workspace.windowAt()`,
none of which go through `effects` (read in both 6.3.6 and 6.7.4 `input.cpp`). The effect
therefore patches the vtable slot (README *Input clipping*). The real fix is a KWin
addition, such as an `Effect` hit-test override; that is proposed on KDE's GitLab
(`invent.kde.org/plasma/kwin`), not here. Not raised as of the 2026-08-22 backlog note.

### The deliberate width lie in screen attribution has no test
`attributedGeometry()` / `fitCentre()` publish a false width on purpose (`docs/SETTLED.md`
*Screen attribution keeps x and changes the width*). Nothing fails if someone "fixes" it
back to the honest rectangle, which brings back task buttons on the wrong panel. Done
would be a check that x is unchanged and the published centre lands on the owner, for
example from `screenAttributionStatus()`.

### KWin warns that `metadata.json` states an `Id`
Loading the effect in KWin 6.3.6 logs, twice: `kf.coreaddons: The plugin ".../clip2output.so"
explicitly states an 'Id' in the embedded metadata. This value should be removed, the resulting
pluginId will not be affected by it` (headless test session, 2026-12-05). Harmless: the id comes
from the file name either way. Removing `"Id"` from `metadata.json` silences it; not yet tried on
6.7.
