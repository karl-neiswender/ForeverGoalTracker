# Release 2.21.0 (2026-12-03, PC, Claude)

Karl authorized publishing in chat on 2026-12-03 ("okay this is good now. commit, push and release").

- Candidate: `main` at the 2.21.0 release commit (TOC 2.21.0, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP).
  Contents since `v2.20.1`: 19 dungeon weapons confirmed on Forever (aba4f9b), random bonuses on green items
  (b6984c6), a Forever item source refresh (8f465ff), the Blessing of Kalimdor set on Forever (02f9def), dice rolls,
  profession warnings, recipe sources and Auction House prices (70327c8), named vendors per faction with Merchant's
  Favor prices, creature zones from QuestieDB, recipe source fixes and cleaner steps (c86b02b).
- The release commit also removes the recipe scroll icon, unused since the recipe line lost its icon.
- Not in the candidate: the untracked CurseForge drafts and the eye icon and warning icon reports in `reports/`.
- `python tools/check.py`: exit 0, 134 sessions (includes the new Gear Planner step tests).
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`): no problems found, annotations loaded (14,028 events).
- `tools/copycheck.py`: every rule 0 found.
- Package: one new Lua file, `GearBonuses.lua`, listed in the TOC; new runtime asset `Media/icons/warning-white.tga`.
  `tools/npczones.py` and `tools/npc-zones.csv` are under `tools/`, outside the package. The ZIP is built only by
  the tag workflow.
- Native: Karl reviewed the gear set steps in his live Forever client from screenshots during the session (line
  height, icon alignment, enchant rows, recipe lines). Not checked in game: every recipe and drop source; about 270
  drop sources still have no zone (mostly Forever's new creatures), and about 148 recipes read "source unknown".
- Open question from Karl: he recalls the Forever helm plans dropping from Edwin VanCleef; every source we have says
  vendor (Stondry Darkhammer / Gor'mak, 30 Merchant's Favor). Left as vendor until seen in game.
- Performance: step text is built when a set's steps are drawn; Auction House prices are read from the price addon
  on draw. No native measurement.
- Gallery: the Gear Planner shot predates the dice button and the new step lines (named vendors, recipe lines,
  Needs warnings); it is still accurate but a retake would show the release. Not retaken. Description: its latest
  releases list needs 2.21.0. Not updated.
