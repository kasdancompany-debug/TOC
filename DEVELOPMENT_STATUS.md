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

- Royal Joust benchmark polish: articulated gallop, tail/hem/mane motion, throne + guards, staging pavilions, framed meter; title screen with four knights.
- **Windows x86-64 release build** exported to `builds/windows/TournamentOfCrows.exe` (106 MB, PCK embedded) and launched successfully to the main menu.
- Docs: README, GAME_DESIGN, ART_BIBLE, RELEASE_CHECKLIST, ASSET_LICENSES, KNOWN_ISSUES, FUTURE_IDEAS, docs/ (Steam, porting, AI disclosure, external asset requests), marketing/.

- Feel pass: trauma shake + directional camera kicks, mini explosions/smoke/rings, launch trails, squash/stretch, hit jitter, shadows, ambient particles, vignette, HUD pops; mouse attack/block.
- Presentation pass: medieval 9px display font for titles/buttons/announcements, generated gold logo with crown + crow, framed title menu with crow cursor, event intro cards with per-event controls as gamepad icons / keycaps for the actual input devices, ready chips, outlined text everywhere over scenery, UI audit test (0 issues), screenshots of every screen in docs/screenshots/.

## Next (polish backlog, highest impact first)
1. Human playtest pass; tune joust windows, Castle Clash knockback, CPU difficulty.
2. Treasure chamber dressing (curtains, chandeliers, stained glass), archery tents/fencing, clash mist + torches.
3. Victory/defeat character poses in platform events; hand-drawn horse/logo if an artist is available (docs/EXTERNAL_ASSET_REQUESTS.md).
4. Custom exe icon (configure rcedit) and rename the project folder to TOURNAMENT OF CROWS.

## Requires human testing
- Fun/balance, feel of joust timing windows, real gamepads (Xbox/PS), 2 keyboards + pads, disconnect/reconnect, Steam Remote Play, Steam Deck, multiple monitors/resolutions.
