# Release 2.22.0 (2026-12-11, PC, Claude)

Karl authorized publishing in chat on 2026-12-11 ("commit, push and release").

- Candidate: `main` at the 2.22.0 release commit (TOC 2.22.0, CHANGELOG, `FGT.WHATS_NEW`, ROADMAP).
  Contents since `v2.21.1`: Forever raid entrances (4efccf4), Eluvi'tor the Dawn Waker (aed9f30), every boss as a step
  in Hyjal Summit and the Barrow Deeps, the Taldramir quest line with links and its Skyborne banner, the Gear sets
  header in My Goals, Codex's player arrow on goal maps, and Gear Planner data from Forever hotfixes (c0f7939), plus
  Onyxia's Lair and both Onyxia attunements confirmed and the raids' Unconfirmed notes removed (this commit).
- `python tools/check.py`: exit 0, 136 sessions.
- Ketho WoW API + LuaLS (`sh tools/run-luals.sh`), on the final text: no problems found, annotations loaded
  (14,028 events).
- `tools/copycheck.py`: every rule 0 found.
- Package: one new runtime file, `Media/taldramir-banner.blp`. The other new files are under `Media/artwork` and
  `Media/final-images`, which `.pkgmeta` excludes. `.pkgmeta` unchanged. The ZIP is built only by the tag workflow.
- Native: not reviewed in game for this candidate (boss steps, Taldramir links, the Gear sets header, the map arrow and
  the banner). The banner needs a full restart.
- Performance: the Gear sets header is built once and placed in the existing list layout pass; the map arrow reads the
  player position five times a second (Codex's comment in Maplet.lua). No native measurement.
- Gallery: My Goals shots that show gear sets would now show the Gear sets header; not retaken. Description: its
  latest releases list still needs 2.21.0 to 2.22.0. Not updated.
