# Release 2.22.1 (2026-12-13, PC, Claude)

Karl authorized publishing in chat on 2026-12-13 ("Ship 2.22.1").

- Candidate: `main` at the 2.22.1 release commit (TOC 2.22.1, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP).
  Contents since `v2.22.0`: Eluvi'tor's last step confirmed as a 40-player Altairus fight (bfaf1f0) and Gear Planner
  data with 18 hotfix-revealed items and 57 new Forever sources (bc4287e).
- `python tools/check.py`: exit 0, 136 sessions.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`), on the final text: no problems found, annotations loaded
  (14,028 events).
- `tools/copycheck.py`: every rule 0 found.
- Package: no new runtime files since `v2.22.0`; `.pkgmeta` unchanged. The ZIP is built only by the tag workflow.
- Native: not reviewed in game for this candidate. The changes are step wording and data only.
- Performance: no runtime code paths changed. No native measurement.
- Published: release workflow succeeded; GitHub release has `ForeverGoalTracker-v2.22.1.zip` (63.9 MB). CurseForge
  listing not checked yet (it usually appears within the hour).
- Gallery: no UI changed; nothing to retake. Description: its latest releases list still needs 2.21.0 to 2.22.1.
  Not updated.
