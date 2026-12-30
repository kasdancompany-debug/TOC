# Steam Deployment Guide

1. **Steamworks partner account:** pay the app credit, create the app (name "Tournament of Crows"), note the App ID and depot ID (Windows depot).
2. **Store page:** paste copy from `marketing/STEAM_STORE.md`; upload capsules (`marketing/CAPSULE_BRIEFS.md`), 5+ real screenshots, trailer. Complete the content survey (family-friendly cartoon violence) and the AI content disclosure (`docs/AI_CONTENT_DISCLOSURE.md`).
3. **Build:** export with the "Windows Desktop" preset → `builds/windows/TournamentOfCrows.exe` (PCK embedded). Copy `THIRD_PARTY_LICENSES.txt` next to the exe.
4. **Upload with SteamPipe** (Steamworks SDK `tools/ContentBuilder`):
   - `app_build_<appid>.vdf`: `ContentRoot` = `builds/windows`, one depot, `LocalPath *`, `DepotPath .`, `recursive 1`.
   - `steamcmd +login <builder> +run_app_build ..\scripts\app_build_<appid>.vdf +quit`
   - Set the build live on a beta branch first, test, then default.
5. **Launch options:** executable `TournamentOfCrows.exe`, OS Windows, 64-bit.
6. **Controller support:** declare "Full controller support"; enable Steam Input default config "Gamepad" (the game reads standard XInput/SDL mappings, so leave Steam Input on for PS/Switch pads).
7. **Remote Play Together:** enable "Remote Play Together" and "Shared/Split Screen PvP" + "Shared/Split Screen Co-op" features in Steamworks > Application > Remote Play. Guests appear as extra gamepads; they join in the lobby by pressing A. **Must be tested before advertising.**
8. **Steam Deck:** request review only after testing; do not claim "Verified" until Valve grants it.
9. No Steamworks SDK integration is required for launch (no achievements/cloud). If added later, keep it in an isolated autoload so the game still runs without Steam.
