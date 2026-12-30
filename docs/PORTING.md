# Porting Notes (for console partners)

- **Engine:** Godot 4.8 stable (official build 6b1d9928d), GDScript only. No GDExtensions, C#, plugins or native libraries.
- **Renderer:** Compatibility (OpenGL 3.3 / GLES3). 2D only, no custom shaders. 640x360 internal, integer scaling.
- **Dependencies:** none. No Steamworks, no network code. Everything runs offline.
- **Saves:** `user://settings.cfg` and `user://profile.cfg` (ConfigFile). Fully validated on load; missing/corrupt files fall back to defaults. Small (<10 KB).
- **Input:** `scripts/core/input_manager.gd` polls each device independently (keyboard halves + joypads by device id). Gameplay needs stick/D-pad + 3 face buttons + Start, so a single sideways Joy-Con works. Menus use Godot `ui_*` actions. Device connect/disconnect signals drive reassignment and the "controller lost" pause.
- **Suspend/resume:** gameplay auto-pauses on `NOTIFICATION_APPLICATION_FOCUS_OUT` / `NOTIFICATION_APPLICATION_PAUSED`.
- **Platform-specific code:** only `Settings.apply()` (window mode) and `Exit` on the main menu, both trivially stubbed.
- **Text:** smallest UI text is the 8px bitmap font (7px glyphs) at 640x360 → 14px tall at 720p handheld.
- **Performance:** a few hundred draw calls at most; CPU sims run a 60s round in about 1.5s headless.
