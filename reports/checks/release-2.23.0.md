# Release 2.23.0 (2026-12-17, PC, Claude)

Karl authorized publishing in chat on 2026-12-17 ("release this version to curse forge").

- Candidate: `main` at the 2.23.0 release commit (TOC 2.23.0, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP), 31 commits
  since `v2.22.1`: ready-made Gear Planner sets (level 20 and 30 for every class and spec on Forever, both
  factions), the New menu, the Source filter, spec choice and icons, single-school spell damage, Wowhead imports
  keeping random bonuses, the Umbrinoth hint, the pop-out Show menu, and three Forever source refreshes.
- Codex's uncommitted Venomhide Ravasaur and Frostsaber work stays out of this release; the checks ran on a
  separate worktree holding only the committed candidate.
- `python tools/check.py`: exit 0, 136 sessions.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`), on the final text: no problems found, annotations loaded
  (14,028 events).
- `tools/copycheck.py`: every rule 0 found.
- Package: new runtime files are the two Horde Feral banners (.blp) and `Media/icons/map-location-grey.tga`;
  their masters and source PNG are excluded by `.pkgmeta`, which is unchanged. Banner credit is in Core.lua.
  The ZIP is built only by the tag workflow.
- Native: Karl viewed the level 30 sets and Feral art in game on Forever on 2026-12-17. Other new UI was
  checked by the automated suite only.
- Performance: set lists are built once on demand; no per-frame paths changed. No native measurement.
- Gallery: the Gear Planner gained the New menu, Ready-made sets window and Source filter; a Gear Planner shot
  showing them would be worth a retake. Not retaken. Description: its latest releases list still needs 2.21.0
  to 2.23.0. Not updated.
