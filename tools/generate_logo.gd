extends SceneTree
## Builds the TOURNAMENT OF CROWS logo from the game's display font glyphs:
## shaded antique-gold letters, 2px dark outline, crimson drop shadow, crown and crows.
## Run: godot --headless --path . --script res://tools/generate_logo.gd

const K := Color8(20, 10, 22)
const SHADOW := Color8(96, 14, 34)
const GOLD_HI := Color8(255, 244, 190)
const GOLD_LT := Color8(255, 222, 110)
const GOLD := Color8(232, 168, 44)
const GOLD_DK := Color8(160, 96, 20)


func _init() -> void:
	var consts: Dictionary = (load("res://scripts/core/ui_theme.gd") as GDScript).get_script_constant_map()
	var D: Dictionary = consts["D"]
	var W := 460
	var H := 148
	# (title sits on a banner: line 1 at y=40, line 2 at y=72)
	var mask := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	_word(mask, D, "TOURNAMENT", 3, 52, W)
	_word(mask, D, "OF CROWS", 4, 84, W)
	var out := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	_banner(out, W)
	# crimson drop shadow
	for y in H:
		for x in W:
			if mask.get_pixel(x, y).a > 0:
				for d in [Vector2i(3, 3), Vector2i(4, 4)]:
					var p: Vector2i = Vector2i(x, y) + d
					if p.x < W and p.y < H:
						out.set_pixel(p.x, p.y, SHADOW)
	# 2px dark outline
	for y in H:
		for x in W:
			if mask.get_pixel(x, y).a > 0:
				for oy in range(-2, 3):
					for ox in range(-2, 3):
						var px := x + ox
						var py := y + oy
						if px >= 0 and py >= 0 and px < W and py < H and mask.get_pixel(px, py).a == 0:
							out.set_pixel(px, py, K)
	# letters
	for y in H:
		for x in W:
			var c := mask.get_pixel(x, y)
			if c.a > 0:
				out.set_pixel(x, y, c)
	# crown above the title and crows
	var crown := (load("res://assets/sprites/crown.png") as Texture2D).get_image()
	_blit_scaled(out, crown, W / 2 - crown.get_width(), 24, 2)
	var perch := (load("res://assets/sprites/crow_perch.png") as Texture2D).get_image()
	_blit_scaled(out, perch, W / 2 - 13, 2, 3)
	var fly := (load("res://assets/sprites/crow_fly.png") as Texture2D).get_image()
	var f1 := fly.get_region(Rect2i(0, 0, 12, 7))
	_blit_scaled(out, f1, 14, 8, 2)
	_blit_scaled(out, f1, 70, 20, 1)
	out.save_png("res://assets/sprites/logo.png")
	print("logo generated")
	quit()


## Crimson heraldic banner with gold trim and swallow-tail ends behind the title.
func _banner(im: Image, W: int) -> void:
	var red := Color8(150, 24, 44)
	var red_dk := Color8(104, 14, 32)
	var trim := Color8(232, 168, 44)
	var x0 := 28
	var x1 := W - 28
	for y in range(42, 134):
		for x in range(x0, x1):
			var edge := 0
			if x < x0 + 18:
				edge = absi(y - 88) / 3
				if x - x0 < 18 - edge:
					continue
			if x > x1 - 18:
				edge = absi(y - 88) / 3
				if x1 - x < 18 - edge:
					continue
			var c := red if (y / 6) % 2 == 0 else red.darkened(0.06)
			if y < 46 or y > 129:
				c = trim
			elif y < 48 or y > 127:
				c = K
			if y > 112:
				c = c.darkened(0.12) if c != trim and c != K else c
			im.set_pixel(x, y, c)
	# folds
	for x in [x0 + 18, x1 - 19]:
		for y in range(48, 128):
			im.set_pixel(x, y, red_dk)


func _word(im: Image, D: Dictionary, text: String, s: int, top: int, W: int) -> void:
	var total := 0
	for ch in text:
		total += ((D[ch][0] as String).length() + 1) * s if ch != " " else 5 * s
	total -= s
	var x := (W - total) / 2
	for ch in text:
		if ch == " ":
			x += 5 * s
			continue
		var rows: Array = D[ch]
		var w := (rows[0] as String).length()
		for r in rows.size():
			var row: String = rows[r]
			for c in w:
				if row[c] != "#":
					continue
				for yy in s:
					for xx in s:
						var col := GOLD
						var vy := float(r * s + yy) / float(rows.size() * s)
						if vy < 0.18:
							col = GOLD_HI
						elif vy < 0.45:
							col = GOLD_LT
						elif vy > 0.8:
							col = GOLD_DK
						# bevel: lit top-left edge of each pixel block, shaded bottom-right
						if xx == s - 1 and yy > 0 and s >= 3:
							col = col.darkened(0.15)
						im.set_pixel(x + c * s + xx, top + r * s + yy, col)
		x += (w + 1) * s


func _blit_scaled(dst: Image, src: Image, x0: int, y0: int, s: int) -> void:
	for y in src.get_height():
		for x in src.get_width():
			var c := src.get_pixel(x, y)
			if c.a < 0.1:
				continue
			for yy in s:
				for xx in s:
					var px := x0 + x * s + xx
					var py := y0 + y * s + yy
					if px >= 0 and py >= 0 and px < dst.get_width() and py < dst.get_height():
						dst.set_pixel(px, py, c)
