# Release 2.21.1 (2026-12-09, PC, Claude)

Karl authorized publishing in chat on 2026-12-09 ("release the version to curse forge").

- Candidate: `main` at the 2.21.1 release commit (TOC 2.21.1, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP).
  Contents since `v2.21.0`: placed bosses (250a055, 44d0410, 8e4f939), Forever builds 71309 and 71346 item data and
  source refreshes (1daaa55, 716407f, 44d0410, 2ab3ae8), Forever's own random bonuses (de562b9), and the Forever
  status re-check against fresh loot data with the Krol'dok, Defias Enforcer's, Rotmender's and Violet Sorcerer's
  step and hint fixes (1dcd3f2).
- Not in the candidate: Codex's uncommitted `Maplet.lua` edits, the untracked CurseForge drafts and the eye icon and
  warning icon reports in `reports/`.
- `python tools/check.py`: exit 0, 134 sessions. The first run caught a What's new line over 24 words; shortened.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`), on the final text: no problems found, annotations loaded
  (14,028 events).
- `tools/copycheck.py`: every rule 0 found.
- Package: no new files since `v2.21.0`; `.pkgmeta` unchanged. The ZIP is built only by the tag workflow.
- Native: not reviewed in game for this candidate. The changes are data (item database, sources, goal statuses,
  step wording) and the Forever random bonus pools; Karl has not checked Forever's rolls in the planner yet.
- Performance: no runtime code paths changed beyond the random bonus lookup (same draw-time path as 2.21.0). No native
  measurement.
- Published: release workflow succeeded; GitHub release has `ForeverGoalTracker-v2.21.1.zip`. CurseForge public
  files page lists v2.21.1 (Release, Forever and Classic, 60.8 MB, 88 downloads) about an hour after the tag; its
  Main File box still showed v2.21.0 at that check.
- Gallery: no UI changed; nothing to retake. Description: its latest releases list still needs 2.21.0 and 2.21.1.
  Not updated.
