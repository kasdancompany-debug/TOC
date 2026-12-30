extends SceneTree
## Synthesizes every original sound effect and music track for Tournament of Crows.
## No samples or third-party audio are used.
## Run: godot --headless --path . --script res://tools/generate_audio.gd

const RATE := 22050
const SFX_DIR := "res://assets/audio/sfx/"
const MUS_DIR := "res://assets/audio/music/"

var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 1234
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SFX_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MUS_DIR))
	make_sfx()
	make_music()
	print("Tournament of Crows: audio generated.")
	quit()


# ------------------------------------------------------------------ utilities
func buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	return b


func write(b: PackedFloat32Array, path: String, gain: float = 0.9) -> void:
	var peak := 0.0001
	for v in b:
		peak = maxf(peak, absf(v))
	var scale := gain / peak
	var bytes := PackedByteArray()
	bytes.resize(b.size() * 2)
	for i in b.size():
		var s := int(clampf(b[i] * scale, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	w.save_to_wav(path)


func env(t: float, a: float, d: float) -> float:
	if t < a:
		return t / a
	return exp(-(t - a) / d)


func noise() -> float:
	return rng.randf_range(-1.0, 1.0)


func tone(b: PackedFloat32Array, start: float, dur: float, f0: float, f1: float, amp: float, wave: String = "sine", decay: float = 0.2, attack: float = 0.005) -> void:
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	var ph := 0.0
	for i in n:
		if i0 + i >= b.size():
			break
		var t := float(i) / RATE
		var f := lerpf(f0, f1, t / dur)
		ph += f / RATE
		var x := 0.0
		match wave:
			"sine":
				x = sin(ph * TAU)
			"square":
				x = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			"saw":
				x = fmod(ph, 1.0) * 2.0 - 1.0
			"tri":
				x = absf(fmod(ph, 1.0) * 4.0 - 2.0) - 1.0
		b[i0 + i] += x * amp * env(t, attack, decay)


func noise_burst(b: PackedFloat32Array, start: float, dur: float, amp: float, lp: float, decay: float, attack: float = 0.002) -> void:
	var i0 := int(start * RATE)
	var y := 0.0
	for i in int(dur * RATE):
		if i0 + i >= b.size():
			break
		var t := float(i) / RATE
		y += (noise() - y) * lp
		b[i0 + i] += y * amp * env(t, attack, decay)


func pluck(b: PackedFloat32Array, start: float, freq: float, amp: float, dur: float = 0.9, bright: float = 0.5) -> void:
	# Karplus-Strong plucked string: our "lute".
	var period := maxi(2, int(RATE / freq))
	var line := PackedFloat32Array()
	line.resize(period)
	for i in period:
		line[i] = noise()
	var i0 := int(start * RATE)
	var idx := 0
	var n := int(dur * RATE)
	for i in n:
		if i0 + i >= b.size():
			break
		var nxt := (idx + 1) % period
		var v := line[idx]
		line[idx] = (v * bright + line[nxt] * (1.0 - bright)) * 0.996
		b[i0 + i] += v * amp * minf(1.0, float(n - i) / 400.0)
		idx = nxt


func horn(b: PackedFloat32Array, start: float, dur: float, freq: float, amp: float) -> void:
	# brassy trumpet: saw stack with vibrato and soft attack, gently low-passed
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	var ph := 0.0
	var y := 0.0
	for i in n:
		if i0 + i >= b.size():
			break
		var t := float(i) / RATE
		var vib := 1.0 + 0.006 * sin(t * TAU * 5.5) * minf(1.0, t * 3.0)
		ph += freq * vib / RATE
		var x := (fmod(ph, 1.0) * 2.0 - 1.0) + 0.5 * (fmod(ph * 2.0, 1.0) * 2.0 - 1.0)
		y += (x - y) * 0.35
		var e := minf(1.0, t / 0.03) * minf(1.0, float(n - i) / (0.06 * RATE))
		b[i0 + i] += y * amp * e


func flute(b: PackedFloat32Array, start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	var ph := 0.0
	for i in n:
		if i0 + i >= b.size():
			break
		var t := float(i) / RATE
		ph += freq * (1.0 + 0.004 * sin(t * TAU * 5.0)) / RATE
		var x := sin(ph * TAU) + 0.15 * sin(ph * TAU * 2.0) + noise() * 0.03
		var e := minf(1.0, t / 0.04) * minf(1.0, float(n - i) / (0.05 * RATE))
		b[i0 + i] += x * amp * e


func drum(b: PackedFloat32Array, start: float, kind: String, amp: float) -> void:
	match kind:
		"kick":
			tone(b, start, 0.25, 110, 45, amp, "sine", 0.09)
			noise_burst(b, start, 0.03, amp * 0.3, 0.3, 0.01)
		"tom":
			tone(b, start, 0.3, 160, 90, amp * 0.8, "sine", 0.12)
			noise_burst(b, start, 0.05, amp * 0.25, 0.2, 0.02)
		"tamb":
			noise_burst(b, start, 0.12, amp * 0.5, 0.9, 0.04)
			tone(b, start, 0.08, 5200, 5100, amp * 0.08, "square", 0.03)


func note_freq(semi: int) -> float:
	return 440.0 * pow(2.0, float(semi) / 12.0)


func caw(b: PackedFloat32Array, start: float, pitch: float, amp: float) -> void:
	# harsh nasal crow call: buzzy saw with formant-ish wobble and falling pitch
	var i0 := int(start * RATE)
	var n := int(0.32 * RATE)
	var ph := 0.0
	var y := 0.0
	for i in n:
		if i0 + i >= b.size():
			break
		var t := float(i) / RATE
		var f := pitch * (1.0 + 0.25 * sin(t * 18.0)) * lerpf(1.1, 0.75, t / 0.32)
		ph += f / RATE
		var x := (fmod(ph, 1.0) * 2.0 - 1.0) * (1.0 + 0.6 * sin(ph * TAU * 3.0)) + noise() * 0.35
		y += (x - y) * 0.5
		b[i0 + i] += y * amp * env(t, 0.02, 0.12)


# ------------------------------------------------------------------ sfx
func make_sfx() -> void:
	var b: PackedFloat32Array

	b = buf(0.5)  # metal clang (sword on armour/shield)
	for f in [1180.0, 1730.0, 2610.0, 3390.0]:
		tone(b, 0, 0.5, f, f * 0.99, 0.3, "sine", 0.13)
	noise_burst(b, 0, 0.04, 0.8, 0.8, 0.01)
	write(b, SFX_DIR + "clang.wav")

	b = buf(0.35)  # block: lower, duller clank
	for f in [620.0, 910.0, 1450.0]:
		tone(b, 0, 0.35, f, f, 0.3, "sine", 0.08)
	noise_burst(b, 0, 0.05, 0.9, 0.5, 0.015)
	write(b, SFX_DIR + "block.wav")

	b = buf(0.3)  # hit thud
	tone(b, 0, 0.3, 170, 60, 1.0, "sine", 0.08)
	noise_burst(b, 0, 0.12, 0.7, 0.25, 0.04)
	write(b, SFX_DIR + "hit.wav")

	b = buf(0.22)  # sword swing whoosh
	var y := 0.0
	for i in b.size():
		var t := float(i) / RATE
		y += (noise() - y) * (0.08 + 0.3 * sin(PI * t / 0.22))
		b[i] = y * sin(PI * t / 0.22)
	write(b, SFX_DIR + "swing.wav", 0.6)

	b = buf(0.14)
	tone(b, 0, 0.14, 280, 620, 0.5, "square", 0.06)
	write(b, SFX_DIR + "jump.wav", 0.35)

	b = buf(0.1)
	noise_burst(b, 0, 0.1, 1.0, 0.15, 0.03)
	write(b, SFX_DIR + "land.wav", 0.45)

	b = buf(0.5)  # wood crack / lance shatter
	for k in 6:
		noise_burst(b, k * 0.025 + rng.randf() * 0.01, 0.12, 1.0 - k * 0.12, 0.6, 0.03)
	tone(b, 0, 0.25, 140, 70, 0.7, "sine", 0.08)
	write(b, SFX_DIR + "splinter.wav")

	b = buf(0.2)  # single hoof "da-dum"
	noise_burst(b, 0, 0.06, 1.0, 0.12, 0.02)
	tone(b, 0, 0.06, 90, 60, 0.6, "sine", 0.03)
	noise_burst(b, 0.07, 0.06, 0.8, 0.12, 0.02)
	tone(b, 0.07, 0.06, 80, 55, 0.5, "sine", 0.03)
	write(b, SFX_DIR + "gallop.wav", 0.7)

	b = buf(2.2)  # crowd cheer
	for v in 34:
		var st := rng.randf_range(0.0, 0.35)
		var f := rng.randf_range(180, 520)
		var i0 := int(st * RATE)
		var ph := 0.0
		var lp := 0.0
		for i in int(1.7 * RATE):
			if i0 + i >= b.size():
				break
			var t := float(i) / RATE
			ph += f * (1.0 + 0.05 * sin(t * rng.randf_range(4, 9))) / RATE
			lp += ((fmod(ph, 1.0) - 0.5) + noise() * 0.6 - lp) * 0.2
			b[i0 + i] += lp * env(t, 0.15, 0.55) * 0.12
	noise_burst(b, 0, 2.0, 0.8, 0.35, 0.7, 0.2)
	write(b, SFX_DIR + "cheer.wav", 0.7)

	b = buf(1.4)  # crowd "ooooh"/aww
	for v in 20:
		var f := rng.randf_range(140, 260)
		tone(b, rng.randf() * 0.1, 1.3, f, f * 0.7, 0.08, "tri", 0.5, 0.15)
	noise_burst(b, 0, 1.3, 0.3, 0.1, 0.5, 0.1)
	write(b, SFX_DIR + "aww.wav", 0.6)

	b = buf(0.8)  # comedic slide whistle fall
	tone(b, 0, 0.8, 1500, 260, 0.6, "sine", 0.6, 0.02)
	write(b, SFX_DIR + "fall.wav", 0.6)

	b = buf(0.35)  # helmet "boing"
	var ph2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph2 += (420 + 180 * sin(t * 60.0) * exp(-t * 6.0)) / RATE
		b[i] = sin(ph2 * TAU) * env(t, 0.003, 0.12)
	write(b, SFX_DIR + "boing.wav", 0.6)

	b = buf(0.25)
	tone(b, 0, 0.25, 1320, 1320, 0.5, "sine", 0.1)
	tone(b, 0.05, 0.2, 1980, 1980, 0.4, "sine", 0.08)
	write(b, SFX_DIR + "point.wav", 0.5)

	b = buf(0.45)  # penalty kazoo
	tone(b, 0, 0.2, 330, 300, 0.5, "square", 0.3)
	tone(b, 0.2, 0.25, 260, 180, 0.5, "square", 0.3)
	write(b, SFX_DIR + "penalty.wav", 0.4)

	b = buf(0.05)
	tone(b, 0, 0.05, 900, 900, 0.5, "square", 0.02)
	write(b, SFX_DIR + "menu_move.wav", 0.25)

	b = buf(0.18)
	tone(b, 0, 0.08, 660, 660, 0.5, "square", 0.05)
	tone(b, 0.07, 0.11, 990, 990, 0.5, "square", 0.06)
	write(b, SFX_DIR + "menu_select.wav", 0.3)

	b = buf(0.16)
	tone(b, 0, 0.08, 660, 660, 0.5, "square", 0.05)
	tone(b, 0.07, 0.09, 440, 440, 0.5, "square", 0.05)
	write(b, SFX_DIR + "menu_back.wav", 0.3)

	b = buf(0.25)
	tone(b, 0, 0.25, 660, 660, 0.6, "square", 0.12)
	write(b, SFX_DIR + "count.wav", 0.35)

	b = buf(0.6)
	tone(b, 0, 0.6, 990, 990, 0.6, "square", 0.3)
	tone(b, 0, 0.6, 1485, 1485, 0.3, "square", 0.3)
	write(b, SFX_DIR + "go.wav", 0.35)

	b = buf(0.35)  # bow twang
	pluck(b, 0, 196, 0.8, 0.35, 0.3)
	noise_burst(b, 0, 0.15, 0.3, 0.5, 0.05)
	write(b, SFX_DIR + "bow.wav", 0.6)

	b = buf(0.25)  # arrow thunk into target
	tone(b, 0, 0.2, 240, 140, 0.8, "sine", 0.05)
	noise_burst(b, 0, 0.05, 0.7, 0.4, 0.015)
	write(b, SFX_DIR + "thunk.wav", 0.7)

	b = buf(0.5)  # crown pickup sparkle
	var arp := [12, 16, 19, 24]
	for i in arp.size():
		tone(b, i * 0.06, 0.25, note_freq(arp[i] + 3), note_freq(arp[i] + 3), 0.4, "sine", 0.1)
	write(b, SFX_DIR + "crown.wav", 0.5)

	b = buf(0.4)
	var arp2 := [19, 15, 12, 7]
	for i in arp2.size():
		tone(b, i * 0.06, 0.2, note_freq(arp2[i]), note_freq(arp2[i]), 0.4, "tri", 0.08)
	write(b, SFX_DIR + "crown_drop.wav", 0.5)

	b = buf(1.0)  # crumble rumble
	noise_burst(b, 0, 1.0, 1.0, 0.04, 0.35, 0.05)
	for k in 8:
		noise_burst(b, rng.randf() * 0.7, 0.1, 0.5, 0.3, 0.03)
	write(b, SFX_DIR + "crumble.wav", 0.7)

	b = buf(0.9)  # cannon boom
	tone(b, 0, 0.9, 80, 30, 1.0, "sine", 0.3)
	noise_burst(b, 0, 0.8, 1.0, 0.08, 0.25)
	write(b, SFX_DIR + "boom.wav", 0.8)

	b = buf(0.3)  # shield bash
	tone(b, 0, 0.25, 130, 70, 1.0, "sine", 0.07)
	for f in [700.0, 1100.0]:
		tone(b, 0, 0.25, f, f, 0.2, "sine", 0.06)
	noise_burst(b, 0, 0.08, 0.8, 0.4, 0.02)
	write(b, SFX_DIR + "bash.wav")

	b = buf(0.2)
	noise_burst(b, 0, 0.2, 1.0, 0.9, 0.03)
	write(b, SFX_DIR + "pop.wav", 0.5)

	b = buf(0.4)  # splash (moat / pit)
	noise_burst(b, 0, 0.4, 1.0, 0.5, 0.12, 0.01)
	tone(b, 0, 0.2, 400, 120, 0.4, "sine", 0.08)
	write(b, SFX_DIR + "splash.wav", 0.6)

	b = buf(0.45)
	caw(b, 0, 520, 1.0)
	write(b, SFX_DIR + "caw.wav", 0.55)

	b = buf(0.8)
	caw(b, 0, 560, 1.0)
	caw(b, 0.34, 500, 0.9)
	write(b, SFX_DIR + "caw2.wav", 0.55)

	b = buf(1.0)  # short fanfare (round start / point)
	var seq := [[0, 0.12], [0, 0.12], [7, 0.5]]
	var t0 := 0.0
	for n in seq:
		horn(b, t0, n[1], note_freq(n[0] - 9), 0.5)
		horn(b, t0, n[1], note_freq(n[0] - 5), 0.3)
		t0 += n[1] + 0.02
	write(b, SFX_DIR + "fanfare_short.wav", 0.6)

	b = buf(2.8)  # victory fanfare
	seq = [[0, 0.15], [4, 0.15], [7, 0.15], [12, 0.45], [7, 0.15], [12, 1.1]]
	t0 = 0.0
	for n in seq:
		horn(b, t0, n[1], note_freq(n[0] - 9), 0.5)
		horn(b, t0, n[1], note_freq(n[0] - 2), 0.25)
		t0 += n[1] + 0.03
	drum(b, 0, "kick", 0.6)
	drum(b, 1.28, "kick", 0.8)
	drum(b, 1.28, "tamb", 0.5)
	write(b, SFX_DIR + "fanfare.wav", 0.7)

	b = buf(2.4)  # Kasdan Studios jingle: lute arpeggio + chime + caw
	var j := [0, 4, 7, 12, 16]
	for i in j.size():
		pluck(b, i * 0.11, note_freq(j[i] - 9), 0.6, 1.8)
	tone(b, 0.6, 1.6, note_freq(19), note_freq(19), 0.25, "sine", 0.6)
	tone(b, 0.6, 1.6, note_freq(24), note_freq(24), 0.15, "sine", 0.6)
	caw(b, 1.5, 560, 0.4)
	write(b, SFX_DIR + "jingle.wav", 0.6)


# ------------------------------------------------------------------ music
# Each song is a list of bars; melody notes are [semitone from A4, eighths]. -99 = rest.
func render_song(path: String, bpm: float, melody: Array, chords: Array, drums_pattern: Array, lead: String, bars_repeat: int) -> void:
	var eighth := 60.0 / bpm / 2.0
	var bar_len := eighth * 8.0
	var total_bars := chords.size() * bars_repeat
	var b := buf(bar_len * total_bars + 0.01)
	var mel_t := 0.0
	for rep in bars_repeat:
		for n in melody:
			var semi: int = n[0]
			var len: float = n[1] * eighth
			if semi != -99:
				if lead == "flute":
					flute(b, mel_t, len * 0.95, note_freq(semi), 0.22)
				elif lead == "horn":
					horn(b, mel_t, len * 0.9, note_freq(semi - 12), 0.22)
				else:
					pluck(b, mel_t, note_freq(semi), 0.45, len + 0.3, 0.55)
			mel_t += len
	for bar in total_bars:
		var chord: Array = chords[bar % chords.size()]
		var bt := bar * bar_len
		# lute strums on beats, bass on 1 and 3
		for beat in 4:
			var st := bt + beat * eighth * 2.0
			for k in chord.size():
				pluck(b, st + k * 0.012, note_freq(chord[k] - 12), 0.16, eighth * 2.2, 0.45)
			if beat % 2 == 0:
				pluck(b, st, note_freq(chord[0] - 24), 0.35, eighth * 4.0, 0.6)
		for step in 8:
			var d: String = drums_pattern[step]
			if d != "":
				for part in d.split("+"):
					drum(b, bt + step * eighth, part, 0.45)
	write(b, path, 0.8)


func make_music() -> void:
	# Chords (semitones relative to A4): Dm, C, Bb, A  /  F, C, Dm, A
	var Dm := [-7, -3, 0]
	var C := [-9, -5, -2]
	var Bb := [-11, -7, -4]
	var A := [0, 4, 7]
	var F := [-4, 0, 3]
	var G := [-2, 2, 5]

	# Menu theme: jaunty D dorian lute dance
	var menu_mel := [
		[5, 2], [8, 1], [7, 1], [5, 2], [3, 2],
		[3, 2], [5, 1], [3, 1], [1, 2], [0, 2],
		[1, 2], [3, 1], [1, 1], [-2, 2], [1, 2],
		[0, 3], [-2, 1], [0, 4],
		[5, 2], [8, 1], [10, 1], [12, 2], [10, 2],
		[8, 2], [7, 1], [5, 1], [7, 2], [3, 2],
		[5, 2], [3, 1], [1, 1], [0, 2], [-2, 2],
		[-4, 2], [0, 2], [-7, 4],
	]
	render_song(MUS_DIR + "menu.wav", 116, menu_mel, [Dm, C, Bb, A, Dm, C, G, Dm], ["kick", "", "tamb", "", "kick", "tom", "tamb", ""], "lute", 2)

	# Battle theme: faster, horn lead with driving drums
	var battle_mel := [
		[0, 1], [0, 1], [3, 1], [5, 1], [7, 2], [5, 2],
		[3, 1], [5, 1], [3, 1], [2, 1], [0, 4],
		[-2, 1], [-2, 1], [2, 1], [3, 1], [5, 2], [3, 2],
		[2, 1], [3, 1], [2, 1], [-2, 1], [0, 4],
		[7, 1], [7, 1], [8, 1], [10, 1], [12, 2], [10, 2],
		[8, 1], [10, 1], [8, 1], [7, 1], [5, 4],
		[3, 1], [5, 1], [7, 1], [5, 1], [3, 2], [2, 2],
		[0, 2], [-2, 2], [0, 4],
	]
	var Am := [0, 3, 7]
	var Gm := [-2, 1, 5]
	var E := [-5, -1, 2]
	render_song(MUS_DIR + "battle.wav", 152, battle_mel, [Am, Gm, Am, E, Am, F, Gm, Am], ["kick", "tamb", "tom", "tamb", "kick", "kick+tamb", "tom", "tamb"], "horn", 2)

	# Joust theme: stately march with flute lead
	var joust_mel := [
		[-4, 2], [0, 2], [3, 3], [1, 1],
		[0, 2], [-2, 2], [-4, 4],
		[-2, 2], [0, 2], [1, 3], [0, 1],
		[-2, 2], [-5, 2], [-4, 4],
		[3, 2], [5, 2], [7, 3], [5, 1],
		[3, 2], [1, 2], [0, 4],
		[1, 2], [0, 2], [-2, 2], [-5, 2],
		[-4, 8],
	]
	var Ab := [-1, 3, 6]
	render_song(MUS_DIR + "joust.wav", 104, joust_mel, [F, C, Bb, F, Bb, F, C, F], ["kick", "", "tom", "", "kick", "kick", "tom", "tamb"], "flute", 2)

	# Victory / coronation loop: bright major horn hymn
	var vic_mel := [
		[3, 2], [7, 2], [10, 4],
		[8, 2], [7, 2], [5, 4],
		[3, 2], [5, 2], [7, 2], [8, 2],
		[7, 8],
	]
	var Eb := [-6, -2, 1]
	render_song(MUS_DIR + "victory.wav", 96, vic_mel, [[3, 7, 10], [1, 5, 8], [-2, 3, 7], [-2, 2, 5]], ["kick", "", "tamb", "", "kick", "", "tamb", "tamb"], "horn", 2)
