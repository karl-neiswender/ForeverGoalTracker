# Release 2.25.0 (2026-12-22, PC, Claude)

Karl authorized publishing in chat on 2026-12-22 ("release it").

## Candidate

`main` at the 2.25.0 release commit (TOC, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP). Runtime changes since `v2.24.1`:

- gear source checks on ready-made sets, raid gear at level 60 on Forever, crafted gear by learned profession (`GearFallbacks.lua` is new);
- better items in ready-made sets at levels 20 to 60, offered to copies already added;
- every character's professions are saved at login;
- the planner and View Set redraw the character once per arriving item.

## Checks

- `python tools/check.py`: exit 0, 140 sessions, on the final text.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`): no problems found, annotations loaded (14,028 events). It first flagged a
  fallback function in `Cat.Allowed` that didn't declare its argument; fixed.
- Offline stress of the window: 4,225 random clicks over nine classes and both factions, no Lua errors, at most 22 item lookups a click.
- Package: one runtime file added (`GearFallbacks.lua`), none removed, every TOC file is tracked, `.pkgmeta` and the workflow
  unchanged since v2.24.1. The ZIP is built only by the tag workflow.

## Native review

- Karl clicked through the new checks on live Forever and was disconnected once (13:55:49). No cause was found: no crash report, and
  Windows logged running out of TCP ports 33 seconds later, which it has also done regularly before this feature. The redraw guard
  was added afterwards as a precaution. Karl released without reporting a result for the guard or a visual review.
- Not confirmed in game: the look of the check column, long source lines, empty slot rows. Classic Era was not tested in game.

## Performance and store page

- A set fills in about 10 ms the first time and under 1 ms after, offline. No per-frame paths changed. Not measured in game.
- Gallery: nothing to update, the planner shot (`03-gear-planner`) doesn't show the ready-made sets window.
- Description: ready in `reports/CurseForge-description-2.25.0.md`, not posted.

## Publication

- Recorded after the tag.
