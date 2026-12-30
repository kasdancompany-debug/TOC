# Development Status — Tournament of Crows

_Last updated: 2026-12-30_

## Done
- **M1–M4 complete:** all five events (Royal Joust, Knight Fight, King's Archery, Capture the Crown, Castle Clash) playable with any mix of 1–4 humans and CPUs.
- Tournament (3/5 events, 5/3/2/1 points, sudden-death joust tie-break), Quick Play with rematch, Royal Championship (3 tiers, unlock chain).
- 8 named CPU knights with personalities; 3 difficulties; CPUs obey identical rules.
- Profile: 10 trophies, cosmetic unlocks (4 colours, 2 helmets, 4 shields), career stats, high scores, championship records; corrupted saves handled.
- Lobby with per-device join, cosmetics, ready-up; controller-only navigation everywhere; pause + controller-disconnect handling; auto-pause on focus loss.
- Settings (volumes, fullscreen, shake, flashing, CPU skill) persisted.
- Visual pass 1: knights ~32px with capes, framed arenas, v2 backgrounds, container HUD, ribbons, slash arcs, impact stars.
- Automated: unit tests + CPU sims of every event (2/3/4 knights), tournaments and a championship — 113/113 passing.

## In progress
- Commercial art direction pass (Royal Joust as benchmark): horse anatomy/gallop, throne + guards, waiting pavilion, framed clash meter, sprite spectators.

## Remaining
- Apply benchmark polish to the other four arenas; title screen with four knights.
- Windows export: **blocked on export templates** (not installed; needs Godot 4.8 templates download, ~1 GB, user approval).
- Release docs: ASSET_LICENSES, RELEASE_CHECKLIST, STEAM deployment guide, marketing folder, AI-content disclosure.

## Requires human testing
- Fun/balance, feel of joust timing windows, real gamepads (Xbox/PS), 2 keyboards + pads, disconnect/reconnect, Steam Remote Play, Steam Deck, multiple monitors/resolutions.
