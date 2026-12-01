# Mixed-material button backings — 2026-11-27

User approved option ①: individual parchment under town illustrations and thin smoky brown leather discs under tactical actions; low saturation, open gaps, slight artwork overhang, tiny matte metal details. Existing illustrations, geometry and hit targets remain unchanged.

Generated with built-in imagegen; original retained at:
`D:/Codex/generated_images/01a20b88-19f0-72c2-a0e2-ec5d82cad97d/exec-feb6271b-044d-4127-b70f-877c428a137a.png`

Project asset: `button_bases.png`. RGBA 1536×1024, alpha range 0–254. No raster editing was performed. Engine AtlasTexture regions (alpha > 8 bounds) select parchment `[34,154,707,700]` and leather `[795,163,686,689]`.

## Generation prompt

Create a production game UI asset atlas, transparent background, two isolated blank backing plates arranged side by side, no overlap, no text, no icons, no characters, no backdrop. Canvas landscape 1536x1024. Left half: one irregular roughly square piece of thin grey ivory parchment, softly frayed uneven edges, very slight curled corner, subtle watercolor paper fibers, muted grey-beige low saturation, almost flat front view, no thick border, no decoration, intended underneath an illustrated town menu button. Right half: one circular thin smoky brown leather disc, front view, matte subtle leather grain, one very fine subtle stitched seam near circumference, two tiny aged pewter rivets at 10 and 4 o'clock, low contrast and low saturation. No raised chunky bevel, no metallic rim, no gold, no glow. Both approximately 600 by 600 pixels centered respectively at x384 y512 and x1152 y512, plenty of completely transparent space around each object. Hand painted Japanese medieval fantasy tactical RPG UI matching grey parchment and smoky leather illustrations. Keep the center surfaces plain and calm so existing illustrations remain readable on top. These are just backing plates, NOT complete buttons. Real alpha transparency outside both plates.

## Implementation and review

- Town illustrations each have a 144×104 parchment backing, with 18 px top inset so artwork extends above it. The backing ignores mouse input. Secondary icon buttons have paper backings and centered symbols.
- Tactical actions retain 54×54 circular hit targets. A 48×48 leather disc supports a 44 px fitted illustration; focus uses a thin ring. Hover, pressed and disabled states tint the backing without adding a new surrounding panel.
- Cache holds both texture regions. No per-frame image loading or texture generation.
- Comparison baseline: Git tag `before-button-bases-20261127` / commit `9c589dd`. Original screenshots: `D:/Codex/visualizations/2026-11-27/hex-openwork-ui/exported-evidence/`.
- New screenshots and local package: `D:/Codex/visualizations/2026-11-27/hex-button-bases/`. User visual acceptance remains pending.

Verification: native Godot 4.6.3 Compatibility, RTX 3060. `test_game_hub_ui` 46 checks, `test_radial_ui` 76 checks and `test_openwork_ui` 22 checks passed. Reviewed town, centered/edge action rings, disabled/focus state and 1100×720 screenshots. Exported PCK was separately loaded in the full engine and passed 22 UI checks. The release template was packaged; external-script verification uses the full engine, not the release executable. No full gameplay regression rerun was required for this visual-only patch.

Maximum 1,801-cell battlefield idle p95: 16.709 ms; 20 overview open/close cycles: node delta 0, Godot static memory 98.84 MiB (not process RSS). These are this machine's idle measurements, not an all-hardware FPS guarantee.
