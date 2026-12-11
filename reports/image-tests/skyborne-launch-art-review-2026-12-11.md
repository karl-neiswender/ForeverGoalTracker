# Skyborne launch art banner review, 2026-12-11

- Source: `Media/artwork/skyborne-launch-art-original.png`, untouched copy of Karl's supplied `WoW_Forever_Skyborne_LaunchArt.png` (1920 x 1080). Artist credit not verified.
- Review: `Media/final-images/skyborne-launch-art-review-2026-12-11-v1.png` (1448 x 1086, 4:3).
- Method: built-in imagegen edit of the supplied source.
- Status: Karl approved use for the Taldramir goal on 2026-12-11. Installed as `Media/final-images/taldramir-master.png` and `Media/taldramir-banner.blp`, with a dedicated 4:3 preprocessed mapping.

## Exact prompt

> Use case: style-transfer. Asset type: Forever Goal Tracker goal banner review master, 4:3 landscape, ideally 1200 x 900 pixels. Input image: the supplied WoW Forever Skyborne launch art is the edit target. Transform it into strictly neutral black-and-white detailed painterly artwork with moderately increased contrast, rich midtones and controlled highlights. Preserve the exact two central characters' identities, faces, blue elf features translated to grayscale, armor designs, hands, bows, arrows, poses, magical orb, architecture and fantasy landscape. Recompose carefully to a 4:3 frame while keeping the main characters high and toward the right, with breathing room around heads and weapons. Make the left third relatively quiet for overlaid addon text. Bake a wide smooth charcoal dark gradient from the LEFT edge into the scene, strongest at the edge, without a visible strip or boundary. Bake a soft dark gradient across approximately the bottom 100 pixels, fading gradually to near-black neutral charcoal at the bottom edge, with no hard horizontal boundary. Keep both gradients in the image itself. No color tint, added text, UI, border, extra characters, unrelated objects or new logos. Maintain complete and anatomically coherent hands, bows and arrow geometry.

## Review notes

The review is a 4:3 grayscale composition. The two figures, bow, arrow, staff, orb and surrounding architecture remain visible. The left third fades smoothly to dark charcoal and the lower edge fades toward black. The male archer's bow and hands are clear. Some fine ornamental details vary from the source as expected in an imagegen edit. Native in-game appearance has not been checked.

## Installation

The approved review was resized to the 1200 x 900 master with Pillow Lanczos and normalized to exact neutral grayscale. `tools/artwork.py` encoded it as a 512 x 512 BLP2 DXT1 texture with ten mip levels, and the runtime manifest records aspect 4:3. The original and review remain unchanged. A full WoW restart is needed to see the new texture; native appearance has not yet been reviewed.

The master, decoded BLP, ten-mip manifest entry, resolver mapping and checklist thumbnail were verified. `tools/check.py` could not start because the checkout's Lupa binary targets Python 3.14 while the available runtime is Python 3.12.
