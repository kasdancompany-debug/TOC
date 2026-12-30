# External Asset Requests (prioritized)

All current art is code-generated. These are the assets where a human pixel artist would most raise perceived quality. Drop-in replacements: same filename, same dimensions/frame layout, PNG RGBA, palette from ART_BIBLE.md, 1px `#1A1020` outlines, light from upper-left. Tintable layers must be greyscale (white = full player colour).

| # | Asset | File(s) | Size / frames | Notes |
|---|---|---|---|---|
| 1 | Warhorse body + caparison | `horse.png`, `horse_cloth.png` | 78x48, 1 frame (legs/tail drawn at runtime) — or provide an 8-frame gallop sheet 78x52 and we switch to sprite legs | Signature asset. Strong head/neck silhouette, chanfron, tinted caparison layer |
| 2 | Title logo | `logo.png` (new) | ~400x110 | Bold medieval lettering, antique gold, dark outline, crown, crow perched on a letter. Currently built from the pixel font |
| 3 | Knight body sheets | `knight_armor.png`, `knight_cloth.png` | 5 frames of 20x20 (idle, run1, run2, jump, mounted) | Could expand to 8 frames (2 more run, 1 fall) if the art is provided |
| 4 | Helmets | `helmet_metal.png`, `helmet_accent.png` | 8 frames of 16x14 | Classic, great, winged, horned, royal, jester, crested, kettle |
| 5 | Spectator sheet | `spectators.png` (new) | 8 people × 3 frames, 8x12 each | Replaces code-drawn crowd (Crowd.gd would switch to sprite frames) |
| 6 | Steam capsule art | marketing | 920x430, 462x174, 1232x706, 600x900, 3840x1240 | See marketing/CAPSULE_BRIEFS.md |
