# Release Checklist

## Automated (done each build)
- [x] `tests/check_all.tscn` — all scripts/scenes load
- [x] `tests/test_runner.tscn` — unit tests + CPU sims of every event (2/3/4 knights), tournaments, championship
- [x] Windows x86-64 export preset configured
- [ ] Release export produced and launched (see DEVELOPMENT_STATUS)

## Manual (human required)
- [ ] Play every event: 1 human vs 3 CPU, 2 humans, 3 humans, 4 humans, mixed
- [ ] All three CPU difficulties feel distinct; Hard is beatable
- [ ] Full 5-event tournament, play again, return to menu, repeat
- [ ] Royal Championship tiers 1–3; unlocks and trophies appear; persist after restart
- [ ] Xbox pad, PlayStation pad, 2 keyboard halves + pads simultaneously; correct device ↔ knight mapping
- [ ] Unplug a pad mid-round: pause appears; reconnect resumes; CPU takeover works
- [ ] Pause/resume, restart event, quit to menu from every event
- [ ] Settings persist (volumes, fullscreen, shake, flashing, CPU skill)
- [ ] 1280x720, 1920x1080, 2560x1440, windowed resize, fullscreen toggle (F11 / Alt+Enter)
- [ ] Steam Deck (if claiming support), Steam Remote Play Together
- [ ] No debug text, no missing textures (magenta), no console errors in release build

## Store
- [ ] Real screenshots captured from the release build
- [ ] Trailer from real gameplay
- [ ] AI disclosure + content survey completed
- [ ] `THIRD_PARTY_LICENSES.txt` shipped beside the exe
