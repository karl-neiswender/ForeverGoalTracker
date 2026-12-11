# Preview icons

Created a silver magnifying glass with a carved eye in its lens for a Preview
action. It matches the faceted grayscale icons in `Media/icons/sheet-white-source.webp`.

- Untouched generated original: `Media/artwork/ui-icons/preview-eye-white-generated-original.png`.
- Runtime texture: `Media/icons/preview-eye-white.tga` (64 x 64, 32-bit RGBA).
- Kept source copy: `Media/icons/preview-eye-white-source.png`.
- Available to UI code as `FGT.Icon("preview-eye-white")`; no button mapping changed.

Generated with built-in imagegen using the silver icon sheet and the existing
`eye-white` original as style references. Prompt requested one magnifying glass
with a centered eye, angular chiseled silver bevels, charcoal recesses, subtle
grain, upper-left highlights and transparent negative space. Converted with
`tools/icon.py`. The 64 px result was visually inspected. Native game review
was not run; WoW needs a full restart before it loads the new texture.

## Plus variant

Created a matching silver magnifying glass with a carved plus inside its lens.
The eye original was used as the edit reference so the ring, handle, lighting
and scale match. The plus remains legible in the 64 px texture.

- Untouched generated original: `Media/artwork/ui-icons/preview-plus-white-generated-original.png`.
- Runtime texture: `Media/icons/preview-plus-white.tga` (64 x 64, 32-bit RGBA).
- Kept source copy: `Media/icons/preview-plus-white-source.png`.
- Shown on Library cards on hover as `FGT.Icon("preview-plus-white")`; the drawer handle went back to the chevron (Karl, 2026-11-09).

Converted with `tools/icon.py` and visually inspected at 64 px.
Native game review was not run; the new texture needs a full WoW restart.
