# Release 2.25.1 (2026-12-26, PC, Claude)

Karl authorized publishing in chat on 2026-12-26 ("release 2.25.1").

## Candidate

`main` at the 2.25.1 release commit (TOC, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP). Data only since `v2.25.0`, no code changes:

- `GearData.lua` rebuilt for Forever build 1.60.1.71619 with the December 22 hotfixes: 3 new items, 2 changed;
- `GearSources.lua` fully refetched: Forever sources 5,994 to 6,007. 163 gear items gain a place, 97 of them from creatures
  the addon did not place already. (Commit 41aaa5b says "about 200"; 163 is the counted number.)

## Checks

- `python tools/check.py`: exit 0, 140 sessions, on the final text.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`): no problems found, annotations loaded (14,028 events).
- Package: no runtime files added or removed, every TOC file is tracked, `.pkgmeta` and the workflow unchanged since v2.25.0.
  The ZIP is built only by the tag workflow.

## Native review

- Nothing in this release was confirmed in game. Classic Era was not tested in game.

## Performance and store page

- No code paths changed. Not measured in game.
- Gallery: nothing to update, no layout changed.
- Description: ready in `reports/CurseForge-description-2.25.1.md`, not posted.

## Publication

- Tag `v2.25.1` is on 7d813e9. Release workflow run #41: success.
- GitHub release v2.25.1 has `ForeverGoalTracker-v2.25.1.zip` (64.2 MB, 675 files, intact) and `release.json`
  (Classic Era 11509, Forever 16001). All 31 TOC files match the tag, and nothing from tools or reports is in it.
- CurseForge: the packager step succeeded; public availability not confirmed. Karl to confirm the file there.
