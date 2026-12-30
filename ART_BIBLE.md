# Art Bible — Tournament of Crows

## Canvas
- Internal resolution **640x360**, integer scaling only (2x 720p, 3x 1080p, 4x 1440p, 6x 4K), nearest filtering, 2D transforms snapped to pixels.
- One pixel density everywhere. The only scaling allowed is whole-number (2x/3x previews in menus, 2x punch-in camera).

## Characters
- Knight: 20x20 body sheet (idle, run1, run2, jump, mounted) + 16x14 helmet sheet (8 helmets) + 20x20 cape sheet (idle, run, jump) + 12x16 kite shield + 7x22 sword. Standing height ≈ 32px (~9% of viewport).
- Player colour is applied by `modulate` to greyscale "cloth" layers (palette chars `1-4`); steel and gold stay fixed. Cape is the cloth colour darkened 15%.
- Outline: 1px `#1A1020` (warm purple-black) on all actors. Light comes from the **upper-left**: highlights on left/top edges, shade on right/bottom.
- Identification: colour + heraldic shield emblem + HUD portrait; humans get a "P#" pennant above the head, CPUs a coloured pennant only.

## Palette (core ramps)
- Outline `#1A1020`. Steel `#3B3F5C / #6B7394 / #A7B0C9 / #ECF0F8`. Gold `#8A5A14 / #E0A526 / #FFE27A`.
- Brand: crimson `#B81F33`, charcoal `#1A1020`, antique gold `#FFCC40`, royal purple `#6A3A8C`, parchment `#F2DBA8`.
- Backgrounds use the same hues **darker and less saturated** than gameplay tiles; gameplay stone is warm and light with a bright top lip and dark outline.

## Environments
- Skies: flat colour bands with a 2px checker seam (no full-screen dithering).
- Clouds: three-tone puff clusters with a flat shaded base; drift on a separate layer.
- Architecture: varied brickwork (per-brick tone variation, mortar lines), columns with capitals, arches revealing the sky, castles always sit on a hill.
- Hazards: bright steel with crimson tips on a gold/black warning stripe. Collectible crown has a pulsing halo + pointer; decorative art never uses crowns in gameplay arenas.

## Motion
- Run cycle 2 frames at speed-scaled rate; idle bob 1px every 0.6s; squash on landing; capes switch frames with movement.
- Hit feedback: hit-stop 0.06s (0.11s lethal), 2–5px shake (optional), white flash (optional), sparks, impact star, slash arc during active frames.

## UI
- Original 5x7 bitmap font (8px base, integer sizes 8/16/24/32/40). Dark panels, 2px player-colour or gold borders, 1px text shadow.
- HUD: four 134x34 panels (portrait, `NAME · TAG`, value 16px, sub-stat 8px), centre timer box, crimson elimination ribbon.

## Audio
- Synthesized only (Karplus-Strong lute, brass-ish saw horns, flutes, noise percussion, caws). No samples.
