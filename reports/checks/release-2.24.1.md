# Release 2.24.1 (2026-12-21, PC, Claude)

Karl authorized publishing in chat on 2026-12-21 ("Publish 2.24.1").

## Candidate

`main` at the 2.24.1 release commit (TOC, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP). Runtime changes since `v2.24.0`:

- logging out no longer overwrites a character's saved gear, professions and gold with nothing;
- a set's items already worn are checked off when it is added, and the open Gear Planner follows gear changes;
- Protection Warrior sets at 30, 50 and 60 plan a sword or mace, offered to copies already added.

## Checks

- `python tools/check.py`: exit 0, 140 sessions, on the final text.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`): no problems found, annotations loaded (14,028 events).
- Package: no runtime files added or removed, every TOC file is tracked, `.pkgmeta` and the workflow unchanged since v2.24.0. The ZIP is built only by the tag workflow.

## Native review

- Confirmed by Karl on live Forever: the worn circlet checks off, and another character's gear survives logout.
- Not seen in game: the three new Protection Warrior weapons and their update offer. Classic Era was not tested in game.

## Performance and store page

- Adding or editing a set counts only that set's items; random-bonus sets also read bag names once. After a scan the
  open planner repaints its checks only. Logout does less work than before. No per-frame paths changed. Not measured
  in game.
- Gallery: nothing to update, no layout changed.
- Description: ready in `reports/CurseForge-description-2.24.1.md`, not posted.

## Publication

- Tag `v2.24.1` is on 2b58e0b. Release workflow run #39: success.
- GitHub release v2.24.1 has two files:
  - `ForeverGoalTracker-v2.24.1.zip`: 64.1 MB, 674 files (680 entries with folders, as in 2.24.0), intact. Its TOC says
    2.24.1, all 30 TOC files match the tag, and nothing from tools or reports is in it.
  - `release.json`: Classic Era 11509 and Forever 16001.
- CurseForge: the upload step succeeded; public availability not confirmed. Karl to confirm the file there.
