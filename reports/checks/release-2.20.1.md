# Release 2.20.1 (2026-11-29, PC, Claude)

Karl authorized publishing in chat on 2026-11-29 ("push this version and release").

- Candidate: `main` at the 2.20.1 release commit (TOC 2.20.1, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP).
  Contents since `v2.20.0`: Gear Planner data for Forever build 1.60.1.71139 and a full Forever source refetch
  (3390187), 22 more Forever drop creatures placed by hand (3db0203), Forever's own boss list for unplaced drops
  (788f0f9), one character record per character when Forever returns no realm, with Gear Planner sets moved and
  goal IDs kept (4ef5946), item icons from appearances and five Forever dungeon entrance pins (babc3b1).
- Not in the candidate: the untracked CurseForge drafts and the eye icon report in `reports/`.
- `python tools/check.py`: exit 0, 134 sessions (includes the new blank-realm record tests on both clients).
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`): no problems found, annotations loaded (14,028 events).
- `tools/copycheck.py`: every rule 0 found.
- Package: no new Lua files or runtime assets; `tools/realm-merge-tests.lua` is under `tools/`, outside the package.
  The ZIP is built only by the tag workflow.
- Native: the record merge ran in Karl's live Forever client (save written 12:45): no blank-realm records left,
  16 records, Gordon level 25 with his 6 sets, Ricola's 6 sets. A dry run on a copy of that save beforehand gave the
  same result. Not checked in game: the five dungeon pins (from player guides), the item icons, the boss places.
- Performance: `CharKey` scans the roster only when the game returns an empty realm, and keeps the answer for the
  session; item records without an icon ask the client once when drawn. No native measurement.
- Gallery: no shot shows the changed parts in a way that needs a retake (the Gear Planner shot uses Classic items
  that already had icons). Description: its latest releases list needs 2.20.1. Not updated.
