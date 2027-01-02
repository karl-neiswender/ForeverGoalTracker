# Release 2.26.0 (2027-01-01, PC, Claude)

Karl authorized publishing in chat on 2027-01-01 ("Good, release it").

## Candidate

`main` at the 2.26.0 release commit (TOC, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP). Since `v2.25.1`:

- New goal `linkens_sword` on both clients, with 10 map spots, 11 quest links and the Uncommon Weapon category;
- `GearSources.lua`: 143 items and recipe items gain a Forever source (6,007 to 6,150). Still Forever build 1.60.1.71619;
- five raid creatures get their raid's map pin: Vor'danaar Sentinel, Deathvenom Spider, Vor'danaar Huntress, Frost Elemental
  (Barrow Deeps) and Frostsaber (Hyjal Summit).

## Checks (on the final runtime files)

- `python tools/check.py`: exit 0, 142 sessions.
- `python tools/copycheck.py`: nothing found.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`): no problems found, annotations loaded (14,028 events).
- Package: no runtime files added or removed, every TOC file is tracked, `.pkgmeta` and the workflow unchanged since v2.25.1.
  The ZIP is built only by the tag workflow.

## Native review

- Karl answered "Good" when asked how Linken's Sword looked in game (Forever). Individual map pins were not reported on.
- Classic Era was not tested in game.

## Performance and store page

- Only data and one goal were added; no code paths changed. Not measured in game.
- Gallery: nothing to update, no layout changed.
- Description: ready in `reports/CurseForge-description-2.26.0.md`, not posted.

## Publication

- Tag `v2.26.0` is on 7c72ee3. Release workflow run #42: success.
- GitHub release v2.26.0 has `ForeverGoalTracker-v2.26.0.zip` (64.2 MB, 675 files, intact) and `release.json`
  (Classic Era 11509, Forever 16001). Every file matches the tag, all 31 TOC files are there, and nothing from tools or
  reports is in it.
- CurseForge: the packager step succeeded; public availability not confirmed. Karl to confirm the file there.
