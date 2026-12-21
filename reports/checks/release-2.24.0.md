# Release 2.24.0 (2026-12-21, PC, Claude)

Karl authorized publishing in chat on 2026-12-21 ("release a new version").

## Candidate

`main` at the 2.24.0 release commit (TOC 2.24.0, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP). It is 9 commits since
`v2.23.0`:

- ready-made Gear Planner sets at levels 40, 50 and 60 (pre-raid) for every class and spec on Forever, on both
  factions;
- the Include rare world drops choice;
- the ForeverChanges review and its data fixes: Forever equip amounts, epic caster spell damage, mana every
  5 seconds, raid-material crafts;
- the five level 20 and 30 Horde ring fixes;
- ready-made set updates (`Cat.PRESET_CHANGES`);
- Venomhide Ravasaur and the Frostsaber fix.

## Checks

- `python tools/check.py`: exit 0, 138 sessions.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`), on the final text: no problems found, annotations loaded (14,028
  events). The first run found one need-check-nil in the new Update handler; that is fixed.
- `tools/copycheck.py` and check.py's copy rules: all pass. Three What's new lines were cut to fit 24 words.
- Package: no new runtime files, and `.pkgmeta` is unchanged since v2.23.0. The ZIP is built only by the tag
  workflow.

## Native review

Not done in game for:
- the level 40, 50 and 60 sets;
- the Ready-made set update button and panel (their width and height);
- the Mana per 5 sec stat.

All of it was checked by the automated suite only. Karl chose to release.

## Performance and store page

- Performance: the set update check runs per set when the planner refreshes and on goal sync, over a five-entry
  list. No per-frame paths changed. No native measurement.
- Gallery: no shot shows the new button. Not retaken.
- Description: its latest releases list still needs 2.21.0 to 2.24.0. Not updated.

## Publication

- Tag `v2.24.0` is on 908d0da. Release workflow run #38: success.
- GitHub release v2.24.0 has two files:
  - `ForeverGoalTracker-v2.24.0.zip`: 64.1 MB, 680 files, intact. Its TOC says 2.24.0, and it holds
    `C.PRESET_CHANGES` and the 2.24.0 What's new entry. Nothing from tools or reports is in it.
  - `release.json`.
- CurseForge: not confirmed. Its files page showed a Cloudflare security check in Claude's browser. Karl to confirm
  the file there.
