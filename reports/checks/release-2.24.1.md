# Release 2.24.1 candidate (2026-12-21, PC, Claude)

Karl asked in chat on 2026-12-21 to prepare this release. Tagging and publishing still need his go-ahead.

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
