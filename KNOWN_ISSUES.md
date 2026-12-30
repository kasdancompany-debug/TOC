# Known Issues

- **Not yet human-playtested.** Timing windows, CPU difficulty curve and round lengths are tuned from simulations only.
- Three-knight Royal Joust round robin can end in a three-way tie for first (each wins one bout with equal pass difference); the tie is shared per the rules. Consider an extra tie-break pass if it feels unsatisfying.
- Castle Clash rounds between CPUs often end in ~20–35s (fast ring-outs); may need lower knockback for humans.
- Capture the Crown: CPUs sometimes leave the crown on the pedestal briefly at round start.
- Windows executable uses the default Godot icon (rcedit not configured, `application/modify_resources=false`).
- Two keyboard players share one keyboard; some keyboards ghost with many simultaneous keys (hardware limitation).
- Not tested on: real Xbox/PlayStation pads, Steam Deck, Steam Remote Play Together, non-16:9 monitors (letterboxed by design), multiple monitors.
- The project folder is still named `TOURNAMENT OF KINGS`; rename to `TOURNAMENT OF CROWS` when no session is using it.
