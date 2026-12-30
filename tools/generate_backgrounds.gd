extends SceneTree
## Background & tile art (v2) for Tournament of Crows. Original procedural pixel art.
## Backgrounds are deliberately darker / less saturated than gameplay tiles so the
## playfield always reads first. Run after generate_assets.gd:
##   godot --headless --path . --script res://tools/generate_backgrounds.gd

const OUT := "res://assets/sprites/"
const K := Color8(26, 16, 32)

var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 2026
	tiles()
	joust_bg(false)
	joust_bg(true)
	clouds_layer("clouds_day", [Color8(255, 255, 255), Color8(222, 232, 248), Color8(178, 196, 228)], 11)
	clouds_layer("clouds_dusk", [Color8(255, 214, 190), Color8(238, 160, 150), Color8(176, 98, 128)], 12)
	rampart_bg()
	vault_bg()
	chasm_bg()
	courtyard_bg()
	print("Tournament of Crows: backgrounds generated.")
	quit()


# ------------------------------------------------------------------ helpers
func img(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


func save(im: Image, name: String) -> void:
	im.save_png(OUT + name + ".png")


func px(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, c)


func rect(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	var r := Rect2i(x, y, w, h).intersection(Rect2i(0, 0, im.get_width(), im.get_height()))
	if r.size.x > 0 and r.size.y > 0:
		im.fill_rect(r, c)


func circle(im: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for y in range(int(cy - r) - 1, int(cy + r) + 2):
		for x in range(int(cx - r) - 1, int(cx + r) + 2):
			if (x + 0.5 - cx) * (x + 0.5 - cx) + (y + 0.5 - cy) * (y + 0.5 - cy) <= r * r:
				px(im, x, y, c)


func poly(im: Image, pts: PackedVector2Array, c: Color) -> void:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	for y in range(int(r.position.y), int(r.end.y) + 1):
		for x in range(int(r.position.x), int(r.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				px(im, x, y, c)


func mix(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, clampf(t, 0, 1))


## Banded sky: flat colour bands with a single 2px checker seam between bands (minimal dither).
func sky(im: Image, keys: Array, y0: int, y1: int) -> void:
	var cols: Array = []
	for i in keys.size() - 1:
		cols.append(keys[i])
		cols.append((keys[i] as Color).lerp(keys[i + 1], 0.5))
	cols.append(keys[keys.size() - 1])
	var n := cols.size()
	var band := float(y1 - y0) / n
	for y in range(y0, y1):
		var i := mini(int((y - y0) / band), n - 1)
		var into := (y - y0) - i * band
		for x in im.get_width():
			var c: Color = cols[i]
			if i < n - 1 and into > band - 2 and (x + y) % 2 == 0:
				c = cols[i + 1]
			im.set_pixel(x, y, c)


## Organic cloud: clustered puffs in 3 tones (light top, mid body, shadowed flat base).
func cloud(im: Image, cx: float, cy: float, w: float, tones: Array) -> void:
	var puffs: Array = []
	var n := int(w / 9.0) + 3
	for i in n:
		var t := float(i) / (n - 1)
		var r := (sin(t * PI) * 0.6 + 0.4) * w * 0.28 + rng.randf_range(-2, 3)
		puffs.append([cx - w * 0.5 + t * w, cy - r * 0.55 + rng.randf_range(-2, 2), r])
	for p in puffs:
		circle(im, p[0], p[1] + 2, p[2], tones[2])
	for p in puffs:
		circle(im, p[0], p[1], p[2], tones[1])
	for p in puffs:
		circle(im, p[0] - p[2] * 0.25, p[1] - p[2] * 0.3, p[2] * 0.62, tones[0])
	# flat base
	rect(im, int(cx - w * 0.5), int(cy), int(w), int(w * 0.12) + 2, tones[2])


func ridge(im: Image, base: int, amp: float, seed_v: int, col: Color, lit: Color, snow: Color = Color(0, 0, 0, 0)) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var h := PackedFloat32Array()
	h.resize(im.get_width())
	var ph := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	for x in im.get_width():
		var v := 0.5 * sin(x * 0.012 + ph[0]) + 0.32 * sin(x * 0.031 + ph[1]) + 0.18 * absf(sin(x * 0.07 + ph[2]))
		h[x] = base - amp * v
	for x in im.get_width():
		var top := int(h[x])
		var slope := h[mini(x + 1, im.get_width() - 1)] - h[x]
		for y in range(top, im.get_height()):
			var c := col
			# light from the left: slopes facing left are lit near the crest
			if slope > 0.15 and y < top + 10:
				c = lit
			if snow.a > 0 and top < base - amp * 0.55 and y < top + 4:
				c = snow
			im.set_pixel(x, y, c)
	return h


func treeline(im: Image, base: int, dark: Color, mid: Color, light: Color) -> void:
	var x := -6.0
	while x < im.get_width() + 8:
		var r := rng.randf_range(6, 10)
		var cy := base - rng.randf_range(0, 7)
		circle(im, x, cy, r, dark)
		circle(im, x - 1, cy - 1, r - 1.5, mid)
		circle(im, x - r * 0.35, cy - r * 0.4, r * 0.45, light)
		x += rng.randf_range(6, 10)
	rect(im, 0, base, im.get_width(), im.get_height() - base, dark)


## Brickwork with per-brick tone variation, mortar lines, the odd crack, and
## a soft top-to-bottom light falloff. No dithering.
func bricks(im: Image, r: Rect2i, base: Color, mortar: Color, bw: int = 14, bh: int = 7, light_top: float = 0.08) -> void:
	for y in range(r.position.y, r.end.y):
		var row := (y - r.position.y) / bh
		var off := (bw / 2) if row % 2 == 1 else 0
		var fall := light_top * (1.0 - float(y - r.position.y) / maxf(1.0, r.size.y))
		for x in range(r.position.x, r.end.x):
			var col_i := (x - r.position.x + off) / bw
			var in_y := (y - r.position.y) % bh
			var in_x := (x - r.position.x + off) % bw
			var c: Color
			if in_y == bh - 1 or in_x == bw - 1:
				c = mortar
			else:
				var hsh := absi((col_i * 73856093) ^ (row * 19349663)) % 100
				c = base.lightened(fall + (hsh % 7) * 0.012) if hsh > 12 else base.darkened(0.08)
				if in_y == 0:
					c = c.lightened(0.07)
			px(im, x, y, c)


func column(im: Image, x: int, y0: int, y1: int, w: int, stone: Color) -> void:
	var hi := stone.lightened(0.18)
	var lo := stone.darkened(0.25)
	rect(im, x, y0, w, y1 - y0, stone)
	rect(im, x + 1, y0, 2, y1 - y0, hi)
	rect(im, x + w - 3, y0, 3, y1 - y0, lo)
	for gy in range(y0 + 6, y1, 6):
		rect(im, x + w / 2, gy, 1, 3, lo)
	rect(im, x - 3, y0, w + 6, 5, hi)
	rect(im, x - 3, y0 + 5, w + 6, 2, lo)
	rect(im, x - 3, y1 - 6, w + 6, 6, stone.lightened(0.05))
	rect(im, x - 3, y1 - 6, w + 6, 1, hi)


## Arched opening. If `see` is supplied the arch shows that image (sky beyond).
func arch(im: Image, cx: int, top: int, w: int, h: int, frame: Color, inside: Color, see: Image = null) -> void:
	var r := w / 2
	for y in range(top, top + h):
		for x in range(cx - r, cx + r):
			var inside_arch := y >= top + r or Vector2(x + 0.5 - cx, y + 0.5 - (top + r)).length() <= r
			if inside_arch:
				px(im, x, y, see.get_pixel(clampi(x, 0, see.get_width() - 1), clampi(y, 0, see.get_height() - 1)) if see else inside)
	# frame stones
	for a in range(0, 181, 12):
		var ang := deg_to_rad(180 + a)
		var p := Vector2(cx, top + r) + Vector2(cos(ang), sin(ang)) * (r + 2)
		rect(im, int(p.x) - 2, int(p.y) - 2, 4, 4, frame)
	rect(im, cx - r - 4, top + r, 4, h - r, frame)
	rect(im, cx + r, top + r, 4, h - r, frame.darkened(0.2))
	rect(im, cx - r - 4, top + h - 2, w + 8, 3, frame.lightened(0.1))


func roof(im: Image, x: int, y: int, w: int, h: int, c1: Color, c2: Color) -> void:
	for yy in h:
		var t := float(yy) / h
		var half := int(w * 0.5 * t) + 1
		var cx := x + w / 2
		for xx in range(cx - half, cx + half):
			var shingle := ((yy / 3) % 2 == 0) != (((xx - cx + 100) / 3) % 2 == 0)
			var c := c1 if shingle else c2
			if xx > cx:
				c = c.darkened(0.18)
			px(im, xx, y + yy, c)
	rect(im, x + w / 2, y - 8, 1, 8, K)


func tower(im: Image, x: int, ground: int, w: int, h: int, stone: Color, roof_c: Color, flag: Color) -> void:
	bricks(im, Rect2i(x, ground - h, w, h), stone, stone.darkened(0.3), 6, 4, 0.05)
	rect(im, x + w - 3, ground - h, 3, h, stone.darkened(0.25))
	for i in range(0, w, 5):
		rect(im, x + i, ground - h - 3, 3, 3, stone)
	roof(im, x - 2, ground - h - w - 4, w + 4, w + 2, roof_c, roof_c.lightened(0.15))
	rect(im, x + w / 2 + 1, ground - h - w - 12, 6, 4, flag)
	for wy in range(ground - h + 8, ground - 8, 14):
		rect(im, x + w / 2 - 2, wy, 4, 6, K)
		rect(im, x + w / 2 - 1, wy + 1, 2, 4, Color8(255, 206, 110))


func castle_on_hill(im: Image, cx: int, ground: int, s: float, stone: Color, roof_c: Color, hill: Color, hill_lit: Color) -> void:
	# grounded: a green hill the castle sits on
	for x in range(cx - int(140 * s), cx + int(140 * s)):
		var t := float(x - cx) / (140.0 * s)
		var top := ground - int((1.0 - t * t) * 22 * s)
		for y in range(top, ground + 20):
			px(im, x, y, hill_lit if y < top + 3 else hill)
	var wall_y := ground - int(14 * s)
	var ww := int(120 * s)
	bricks(im, Rect2i(cx - ww / 2, wall_y - int(26 * s), ww, int(26 * s)), stone, stone.darkened(0.3), 6, 4, 0.06)
	for i in range(-ww / 2, ww / 2, 5):
		rect(im, cx + i, wall_y - int(26 * s) - 3, 3, 3, stone)
	# gatehouse
	rect(im, cx - 7, wall_y - 14, 14, 14, K)
	circle(im, cx, wall_y - 14, 7, K)
	for gx in range(cx - 6, cx + 7, 3):
		rect(im, gx, wall_y - 18, 1, 18, Color8(70, 60, 70))
	tower(im, cx - ww / 2 - int(10 * s), wall_y, int(16 * s), int(48 * s), stone, roof_c, Color8(200, 40, 60))
	tower(im, cx + ww / 2 - int(6 * s), wall_y, int(16 * s), int(48 * s), stone, roof_c, Color8(30, 20, 40))
	tower(im, cx - int(12 * s), wall_y - int(26 * s), int(24 * s), int(30 * s), stone, roof_c, Color8(230, 180, 60))


func stands(im: Image, x0: int, x1: int, top: int, bottom: int) -> void:
	var wood := Color8(110, 64, 36)
	var dark := Color8(64, 36, 26)
	# striped canopy roof
	for x in range(x0, x1):
		var c := Color8(178, 32, 52) if ((x - x0) / 10) % 2 == 0 else Color8(240, 206, 120)
		rect(im, x, top - 14, 1, 10, c)
		if (x - x0) % 10 < 5:
			px(im, x, top - 4, c)
			px(im, x, top - 3, c.darkened(0.2))
	rect(im, x0, top - 16, x1 - x0, 2, Color8(90, 40, 30))
	var rows := 4
	var rh := (bottom - top) / rows
	for r in rows:
		var y := top + r * rh
		rect(im, x0, y, x1 - x0, rh - 3, dark.lightened(0.04 * r))
		rect(im, x0, y + rh - 3, x1 - x0, 2, wood.lightened(0.1))
		rect(im, x0, y + rh - 1, x1 - x0, 1, dark.darkened(0.3))
	for x in range(x0 + 2, x1, 30):
		rect(im, x, top - 4, 3, bottom - top + 12, wood)
		rect(im, x, top - 4, 1, bottom - top + 12, wood.lightened(0.2))
	rect(im, x0, bottom, x1 - x0, 6, wood)
	rect(im, x0, bottom, x1 - x0, 1, wood.lightened(0.25))
	# heraldic skirting: crimson / black with gold trim, crow banner every 64px
	for x in range(x0, x1, 12):
		var c := Color8(160, 28, 48) if (x / 12) % 2 == 0 else Color8(36, 26, 44)
		rect(im, x, bottom + 6, 12, 8, c)
		poly(im, PackedVector2Array([Vector2(x, bottom + 14), Vector2(x + 12, bottom + 14), Vector2(x + 6, bottom + 19)]), c)
	rect(im, x0, bottom + 6, x1 - x0, 1, Color8(230, 180, 60))


func crow_icon(im: Image, x: int, y: int, c: Color) -> void:
	var rows := ["....kkk..", "...kkWkDD", "...kkkk..", "..kkkkk..", ".kkkkkk..", "kkkkkk...", "...D.D..."]
	for yy in rows.size():
		for xx in (rows[yy] as String).length():
			var ch: String = rows[yy][xx]
			if ch == "k":
				px(im, x + xx, y + yy, c)
			elif ch == "W":
				px(im, x + xx, y + yy, Color8(240, 240, 240))
			elif ch == "D":
				px(im, x + xx, y + yy, Color8(80, 70, 60))


func royal_box(im: Image, cx: int, top: int, bottom: int) -> void:
	rect(im, cx - 38, top, 76, bottom - top, Color8(120, 24, 44))
	for x in range(cx - 38, cx + 38):
		var c := Color8(200, 40, 60) if ((x - cx + 40) / 7) % 2 == 0 else Color8(240, 200, 100)
		rect(im, x, top - 16, 1, 16, c)
	poly(im, PackedVector2Array([Vector2(cx - 44, top - 16), Vector2(cx, top - 34), Vector2(cx + 44, top - 16)]), Color8(230, 170, 50))
	poly(im, PackedVector2Array([Vector2(cx - 40, top - 17), Vector2(cx, top - 31), Vector2(cx + 40, top - 17)]), Color8(250, 200, 90))
	rect(im, cx - 41, top - 16, 4, bottom - top + 16, Color8(150, 100, 30))
	rect(im, cx + 37, top - 16, 4, bottom - top + 16, Color8(120, 80, 24))
	# throne behind the king (the king sprite is placed at runtime)
	rect(im, cx - 12, top + 2, 24, 30, K)
	rect(im, cx - 11, top + 3, 22, 28, Color8(200, 150, 40))
	rect(im, cx - 9, top + 5, 18, 24, Color8(120, 20, 40))
	for gx in [cx - 30, cx + 22]:
		# royal guards with halberds
		rect(im, gx + 3, top - 6, 1, 40, Color8(90, 60, 40))
		rect(im, gx + 1, top - 8, 5, 3, Color8(200, 206, 220))
		rect(im, gx - 1, top + 12, 10, 4, K)
		rect(im, gx, top + 13, 8, 2, Color8(160, 166, 186))
		rect(im, gx - 1, top + 16, 10, 14, K)
		rect(im, gx, top + 17, 8, 12, Color8(160, 26, 46))
		rect(im, gx + 3, top + 17, 2, 12, Color8(230, 180, 60))
		rect(im, gx, top + 29, 3, 6, Color8(50, 50, 70))
		rect(im, gx + 5, top + 29, 3, 6, Color8(50, 50, 70))
	# crow crest above the throne
	rect(im, cx - 7, top - 27, 14, 12, K)
	rect(im, cx - 6, top - 26, 12, 10, Color8(150, 26, 46))
	crow_icon(im, cx - 4, top - 25, K)


# ------------------------------------------------------------------ tiles
func tiles() -> void:
	# GAMEPLAY stone: warm, light, chunky blocks with a bright lip — reads above any background.
	var s := img(16, 16)
	s.fill(Color8(150, 132, 120))
	for row in 2:
		var off := 0 if row == 0 else 8
		for bx in range(-1, 2):
			var x0 := bx * 16 + off
			rect(s, x0 + 1, row * 8 + 1, 14, 6, Color8(196, 176, 156))
			rect(s, x0 + 1, row * 8 + 1, 14, 1, Color8(226, 210, 188))
			rect(s, x0 + 1, row * 8 + 6, 14, 1, Color8(166, 146, 130))
	save(s, "tile_stone")
	var top := s.duplicate() as Image
	rect(top, 0, 0, 16, 4, Color8(98, 168, 78))
	rect(top, 0, 0, 16, 1, Color8(168, 222, 120))
	for x in 16:
		if x % 4 == 1:
			px(top, x, 4, Color8(98, 168, 78))
	save(top, "tile_stone_grass")
	var t2 := s.duplicate() as Image
	rect(t2, 0, 0, 16, 3, Color8(240, 200, 110))
	rect(t2, 0, 0, 16, 1, Color8(255, 236, 170))
	save(t2, "tile_stone_top")
	var w := img(16, 8)
	rect(w, 0, 0, 16, 7, Color8(176, 112, 56))
	rect(w, 0, 0, 16, 1, Color8(236, 180, 100))
	rect(w, 0, 6, 16, 1, Color8(110, 62, 28))
	rect(w, 7, 1, 1, 5, Color8(130, 78, 36))
	px(w, 3, 3, Color8(130, 78, 36))
	px(w, 12, 2, Color8(130, 78, 36))
	save(w, "tile_wood")
	# hazard spikes: bright steel with crimson tips on a striped warning base
	var sp := img(16, 10)
	for i in 4:
		poly(sp, PackedVector2Array([Vector2(i * 4, 7), Vector2(i * 4 + 2, 0), Vector2(i * 4 + 4, 7)]), Color8(220, 226, 240))
		rect(sp, i * 4 + 2, 2, 1, 5, Color8(140, 146, 170))
		rect(sp, i * 4 + 1, 0, 2, 2, Color8(230, 50, 60))
	for x in 16:
		rect(sp, x, 7, 1, 3, Color8(240, 190, 40) if (x / 3) % 2 == 0 else K)
	save(sp, "spikes")
	# decorative bracket under wooden platforms (no collision)
	var br := img(8, 10)
	poly(br, PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(8, 2), Vector2(2, 10), Vector2(0, 10)]), Color8(96, 56, 30))
	rect(br, 0, 0, 2, 10, Color8(130, 80, 40))
	save(br, "bracket")
	# stone arch support under bridge segments (falls with the segment)
	var ar := img(80, 40)
	for y in 40:
		for x in 80:
			var dx := (x - 40) / 30.0
			var inside := y > 8 and dx * dx + pow((y - 40) / 30.0, 2) < 1.0
			if not inside:
				var c := Color8(104, 96, 128)
				if x < 6 or x > 73:
					c = Color8(120, 112, 146)
				if (y + (x / 10)) % 6 == 0:
					c = Color8(84, 76, 108)
				px(ar, x, y, c)
	save(ar, "bridge_arch")


# ------------------------------------------------------------------ backgrounds
func clouds_layer(name: String, tones: Array, seed_v: int) -> void:
	rng.seed = seed_v
	var im := img(640, 140)
	for i in 6:
		cloud(im, rng.randf_range(30, 610), rng.randf_range(30, 110), rng.randf_range(50, 110), tones)
	save(im, name)


func joust_bg(golden: bool) -> void:
	rng.seed = 7 if not golden else 9
	var im := img(640, 360)
	if golden:
		sky(im, [Color8(62, 52, 120), Color8(110, 70, 132), Color8(184, 92, 120), Color8(236, 140, 104), Color8(252, 196, 128)], 0, 168)
		circle(im, 320, 150, 26, Color8(255, 228, 160))
		circle(im, 320, 150, 22, Color8(255, 244, 196))
	else:
		sky(im, [Color8(78, 120, 206), Color8(98, 146, 222), Color8(124, 172, 232), Color8(160, 200, 240), Color8(196, 224, 246)], 0, 168)
		circle(im, 548, 40, 14, Color8(255, 246, 200))
	ridge(im, 146, 46, 3, Color8(112, 112, 168) if not golden else Color8(104, 74, 130), Color8(140, 140, 196) if not golden else Color8(140, 96, 150), Color8(232, 236, 250) if not golden else Color8(250, 210, 200))
	ridge(im, 158, 22, 5, Color8(84, 110, 120) if not golden else Color8(80, 60, 100), Color8(100, 132, 136) if not golden else Color8(100, 74, 116))
	castle_on_hill(im, 320, 160, 1.0, Color8(156, 152, 176) if not golden else Color8(136, 112, 146), Color8(86, 58, 122), Color8(70, 120, 70) if not golden else Color8(66, 84, 64), Color8(96, 150, 84) if not golden else Color8(90, 108, 76))
	treeline(im, 166, Color8(36, 74, 52) if not golden else Color8(32, 52, 46), Color8(50, 104, 64) if not golden else Color8(44, 74, 56), Color8(76, 140, 80) if not golden else Color8(66, 100, 68))
	# field and dirt lists (flat colours with sparse tufts, no dither noise)
	rect(im, 0, 168, 640, 192, Color8(92, 156, 74) if not golden else Color8(90, 140, 66))
	for i in 220:
		var x := rng.randi_range(0, 639)
		var y := rng.randi_range(250, 359)
		rect(im, x, y, 2, 1, Color8(116, 180, 90) if not golden else Color8(112, 162, 80))
	rect(im, 0, 286, 640, 44, Color8(170, 126, 86))
	rect(im, 0, 286, 640, 2, Color8(140, 100, 66))
	rect(im, 0, 328, 640, 2, Color8(140, 100, 66))
	for i in 90:
		rect(im, rng.randi_range(0, 639), rng.randi_range(290, 326), rng.randi_range(2, 5), 1, Color8(150, 108, 72))
	stands(im, 0, 248, 176, 236)
	stands(im, 392, 640, 176, 236)
	# crow banners hanging from the canopies
	for x in [30, 110, 190, 420, 500, 580]:
		rect(im, x, 162, 14, 22, K)
		rect(im, x + 1, 162, 12, 20, Color8(150, 26, 46))
		rect(im, x + 1, 162, 12, 1, Color8(240, 190, 60))
		poly(im, PackedVector2Array([Vector2(x + 1, 182), Vector2(x + 13, 182), Vector2(x + 7, 187)]), Color8(150, 26, 46))
		crow_icon(im, x + 3, 169, K)
	royal_box(im, 320, 204, 254)
	save(im, "bg_menu" if golden else "bg_joust")
	if not golden:
		# fence (tilt barrier) foreground strip
		var f := img(640, 22)
		rect(f, 0, 4, 640, 5, Color8(200, 140, 70))
		rect(f, 0, 4, 640, 1, Color8(250, 210, 130))
		rect(f, 0, 12, 640, 3, Color8(150, 96, 48))
		for x in range(0, 640, 40):
			rect(f, x + 2, 1, 4, 21, Color8(110, 64, 32))
			rect(f, x + 2, 1, 1, 21, Color8(180, 120, 60))
			rect(f, x + 1, 0, 6, 2, Color8(240, 190, 60))
		for x in range(0, 640, 20):
			rect(f, x + 6, 5, 10, 3, Color8(190, 36, 56) if (x / 20) % 2 == 0 else Color8(240, 236, 220))
		save(f, "joust_fence")
		# foreground grass strip with tufts and flowers (depth layer)
		var fg := img(640, 20)
		rect(fg, 0, 8, 640, 12, Color8(70, 132, 60))
		for x in 640:
			var h := 2 + int(abs(sin(x * 0.7)) * 3) + (2 if x % 11 == 0 else 0)
			rect(fg, x, 8 - h + 2, 1, h, Color8(84, 150, 68) if x % 3 else Color8(110, 178, 84))
		for i in 30:
			var fx := rng.randi_range(4, 636)
			var c: Color = [Color8(240, 220, 90), Color8(240, 120, 140), Color8(250, 250, 250)][i % 3]
			rect(fg, fx, 6, 2, 2, c)
			rect(fg, fx, 8, 1, 3, Color8(60, 110, 50))
		save(fg, "joust_fg")


func rampart_bg() -> void:
	# Knight Fight: inner courtyard at dusk. Arches look out over the sunset.
	rng.seed = 21
	var view := img(640, 360)
	sky(view, [Color8(58, 44, 104), Color8(112, 60, 120), Color8(190, 88, 104), Color8(236, 134, 98), Color8(250, 184, 120)], 0, 300)
	circle(view, 470, 210, 22, Color8(255, 220, 150))
	ridge(view, 250, 50, 31, Color8(84, 56, 104), Color8(108, 70, 120))
	castle_on_hill(view, 470, 268, 0.8, Color8(100, 78, 116), Color8(58, 36, 82), Color8(50, 40, 70), Color8(64, 50, 84))
	var im := img(640, 360)
	bricks(im, Rect2i(0, 0, 640, 360), Color8(92, 74, 104), Color8(62, 48, 74), 16, 8, 0.1)
	for cx in [128, 320, 512]:
		arch(im, cx, 72, 96, 196, Color8(120, 100, 128), K, view)
	for x in [40, 216, 410, 590]:
		column(im, x - 6, 48, 320, 14, Color8(118, 98, 126))
	# recessed shadow band along the floor and the top beam
	rect(im, 0, 0, 640, 30, Color8(54, 40, 64))
	rect(im, 0, 30, 640, 3, Color8(130, 108, 136))
	rect(im, 0, 292, 640, 28, Color8(70, 54, 80))
	save(im, "bg_rampart")


func vault_bg() -> void:
	# Capture the Crown: the royal treasure vault. Cool, dark, with shafts of light.
	rng.seed = 41
	var im := img(640, 360)
	bricks(im, Rect2i(0, 0, 640, 360), Color8(64, 54, 84), Color8(42, 34, 58), 16, 8, 0.12)
	var view := img(640, 360)
	sky(view, [Color8(110, 150, 220), Color8(150, 190, 236), Color8(196, 220, 246)], 0, 360)
	for cx in [96, 544]:
		arch(im, cx, 56, 44, 104, Color8(94, 82, 114), K, view)
	# alcoves with treasure chests and crow statues
	for cx in [208, 432]:
		arch(im, cx, 210, 56, 90, Color8(90, 78, 108), Color8(36, 28, 48))
		rect(im, cx - 12, 284, 24, 14, Color8(120, 70, 30))
		rect(im, cx - 12, 284, 24, 3, Color8(240, 190, 60))
		rect(im, cx - 2, 288, 4, 4, Color8(240, 190, 60))
		crow_icon(im, cx - 4, 248, Color8(20, 14, 26))
	for x in [32, 160, 260, 380, 480, 608]:
		column(im, x - 6, 40, 320, 12, Color8(88, 76, 110))
	# light shafts from the windows (subtle)
	for cx in [96, 544]:
		for y in range(160, 320):
			var spread := int((y - 160) * 0.45)
			for x in range(cx - 18 - spread, cx + 18 + spread):
				if (x + y) % 3 == 0:
					var c := im.get_pixel(clampi(x, 0, 639), y)
					px(im, x, y, c.lightened(0.08))
	# banners with the crow (not crowns: crowns are gameplay objects here)
	for bx in [320]:
		rect(im, bx - 14, 40, 28, 70, K)
		rect(im, bx - 13, 40, 26, 68, Color8(150, 26, 46))
		rect(im, bx - 13, 40, 26, 2, Color8(240, 190, 60))
		poly(im, PackedVector2Array([Vector2(bx - 13, 108), Vector2(bx + 13, 108), Vector2(bx, 120)]), Color8(150, 26, 46))
		crow_icon(im, bx - 4, 66, K)
	rect(im, 0, 0, 640, 26, Color8(36, 28, 48))
	rect(im, 0, 26, 640, 2, Color8(110, 96, 130))
	save(im, "bg_throne")


func chasm_bg() -> void:
	# Castle Clash: a bridge between towers above the moat, at night.
	rng.seed = 61
	var im := img(640, 360)
	sky(im, [Color8(18, 16, 44), Color8(28, 26, 64), Color8(44, 36, 86), Color8(70, 52, 108), Color8(96, 70, 124)], 0, 300)
	for i in 110:
		var c := Color8(255, 248, 220) if rng.randf() < 0.6 else Color8(170, 170, 230)
		px(im, rng.randi_range(0, 639), rng.randi_range(30, 200), c)
	circle(im, 120, 76, 20, Color8(250, 244, 220))
	circle(im, 128, 70, 18, Color8(28, 26, 64))
	ridge(im, 236, 60, 51, Color8(46, 40, 88), Color8(62, 54, 108), Color8(170, 170, 210))
	castle_on_hill(im, 500, 262, 0.7, Color8(70, 64, 104), Color8(40, 30, 70), Color8(36, 32, 70), Color8(46, 42, 84))
	ridge(im, 280, 30, 53, Color8(30, 26, 62), Color8(40, 36, 76))
	# moat with moonlight ripples
	rect(im, 0, 316, 640, 44, Color8(28, 52, 98))
	rect(im, 0, 316, 640, 2, Color8(70, 110, 170))
	for i in 60:
		rect(im, rng.randi_range(0, 630), rng.randi_range(322, 356), rng.randi_range(4, 14), 1, Color8(90, 140, 200))
	for i in 12:
		rect(im, 112 + rng.randi_range(-12, 12), 322 + i * 3, rng.randi_range(6, 20), 1, Color8(220, 220, 200))
	# flanking towers (decorative, darker than the playfield)
	for x in [0, 586]:
		bricks(im, Rect2i(x, 110, 54, 210), Color8(74, 68, 104), Color8(50, 46, 76), 9, 6, 0.05)
		for i in range(0, 54, 9):
			rect(im, x + i, 102, 6, 8, Color8(74, 68, 104))
		roof(im, x - 4, 56, 62, 46, Color8(60, 34, 80), Color8(80, 46, 100))
		for wy in [140, 190, 240]:
			rect(im, x + 23, wy, 8, 12, K)
			rect(im, x + 25, wy + 2, 4, 9, Color8(255, 200, 110))
		rect(im, x + 14, 160, 26, 40, K)
		rect(im, x + 15, 160, 24, 38, Color8(150, 26, 46))
		crow_icon(im, x + 23, 174, K)
	save(im, "bg_chasm")


func courtyard_bg() -> void:
	# King's Archery: courtyard archery range.
	rng.seed = 81
	var im := img(640, 360)
	sky(im, [Color8(86, 132, 212), Color8(110, 160, 228), Color8(144, 190, 238), Color8(186, 218, 246)], 0, 200)
	ridge(im, 166, 40, 83, Color8(110, 120, 170), Color8(136, 146, 196), Color8(232, 236, 250))
	castle_on_hill(im, 150, 196, 0.9, Color8(156, 150, 176), Color8(150, 34, 56), Color8(70, 120, 70), Color8(96, 150, 84))
	castle_on_hill(im, 500, 196, 0.8, Color8(150, 146, 172), Color8(86, 58, 122), Color8(70, 120, 70), Color8(96, 150, 84))
	# back wall of the range, kept low-contrast
	bricks(im, Rect2i(0, 214, 640, 112), Color8(142, 128, 140), Color8(104, 92, 106), 16, 8, 0.06)
	for i in range(0, 640, 20):
		rect(im, i, 206, 12, 8, Color8(142, 128, 140))
		rect(im, i, 206, 12, 1, Color8(176, 160, 172))
	for x in [0, 160, 320, 480, 632]:
		column(im, x - 4, 214, 326, 10, Color8(160, 146, 156))
	rect(im, 0, 326, 640, 34, Color8(120, 86, 56))
	rect(im, 0, 326, 640, 2, Color8(178, 140, 90))
	save(im, "bg_courtyard")
