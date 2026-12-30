extends SceneTree
## Generates every original pixel-art sprite used by Tournament of Crows.
## All art is produced procedurally by this script (no third-party assets).
## Run:  godot --headless --path . --script res://tools/generate_assets.gd
## Then: godot --headless --path . --import

const OUT := "res://assets/sprites/"
const TINT_CHARS := "1234"

var PAL := {
	"k": Color8(26, 16, 32),
	"e": Color8(12, 8, 16),
	"D": Color8(59, 63, 92), "S": Color8(107, 115, 148), "L": Color8(167, 176, 201), "W": Color8(236, 240, 248),
	"1": Color8(255, 255, 255), "2": Color8(200, 200, 212), "3": Color8(145, 145, 160), "4": Color8(95, 95, 112),
	"g": Color8(138, 90, 20), "G": Color8(224, 165, 38), "Y": Color8(255, 226, 122),
	"w": Color8(90, 52, 24), "o": Color8(143, 90, 42), "O": Color8(196, 136, 72),
	"p": Color8(242, 192, 149), "P": Color8(201, 138, 94),
	"r": Color8(140, 28, 52), "R": Color8(222, 64, 78),
	"h": Color8(74, 42, 26), "H": Color8(122, 74, 42), "j": Color8(168, 112, 63),
	"b": Color8(61, 36, 22),
	"n": Color8(40, 96, 56), "N": Color8(84, 170, 90),
	"u": Color8(40, 56, 130), "U": Color8(82, 120, 210),
	"v": Color8(90, 40, 120), "V": Color8(150, 80, 190),
}

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

# ---------------------------------------------------------------- knight body
# 16x14 frames: idle, run1, run2, jump, mounted. Feet at bottom centre.
const TORSO := [
	"......kkkk......",
	".....kSLLSk.....",
	"....kS1112Sk....",
	"....kL1112Dk....",
	"....kS1122Dk....",
	"....kkGGGGkk....",
	".....k1122k.....",
	".....k1223k.....",
]
const LEGS := {
	"idle": [
		".....kSSkSSk....",
		".....kLSkLSk....",
		".....kSDkSDk....",
		".....kSDkSDk....",
		".....kDDDkDDDk..",
		".....kkkk.kkkk..",
	],
	"run1": [
		".....kSSkSSk....",
		"....kLSk.kLSk...",
		"...kSDk...kSDk..",
		"..kSDk.....kSDk.",
		".kDDDk.....kDDDk",
		".kkkk.......kkkk",
	],
	"run2": [
		".....kSSkSSk....",
		".....kLSkLSk....",
		"......kSSDk.....",
		"......kSDDk.....",
		"......kDDDDk....",
		"......kkkkkk....",
	],
	"jump": [
		".....kSSkSSk....",
		"....kLSk.kLSk...",
		"....kSDk.kSDk...",
		"...kDDDk.kDDDk..",
		"...kkkk..kkkk...",
		"................",
	],
	"mount": [
		"....kSSSSSk.....",
		"....kDDk........",
		"................",
		"................",
		"................",
		"................",
	],
}

# 12x10 helmets: classic, great, winged, horned, royal, jester, + unlockables: crested, kettle
const HELMETS := [
	[
		"....11......",
		"...1211.....",
		"...kkkkk....",
		"..kLLWSSk...",
		".kLWSSSSSk..",
		".kSSSSeeek..",
		".kSSSSSSDk..",
		".kDSSSSSDk..",
		"..kDDDDDk...",
		"...kkkkk....",
	],
	[
		"............",
		"..kkkkkkk...",
		".kLWWSSSSk..",
		".kSSSSSSSk..",
		".kSSeeeeeek.",
		".kSSSSSSSk..",
		".kSSSSSeSk..",
		".kD1111SDk..",
		".kDDDDDDDk..",
		"..kkkkkkk...",
	],
	[
		"2...........",
		"12.kkkkk....",
		"112kLWSSk...",
		".11kSSSSSk..",
		"..kSSSSSeek.",
		"..kSSSSSSSk.",
		"..kDSSSSSDk.",
		"...kDDDDDk..",
		"....kkkkk...",
		"............",
	],
	[
		".W.......W..",
		".LW.....WL..",
		"..LWkkkWL...",
		"...kLWSSk...",
		"..kLSSSSSk..",
		"..kSSSSeeek.",
		"..kSSSSSSDk.",
		"..kDSSSSSDk.",
		"...kDDDDDk..",
		"....kkkkk...",
	],
	[
		"...Y.Y.Y....",
		"...GGGGG....",
		"..kgGgGgk...",
		"..kLLWSSk...",
		".kLWSSSSSk..",
		".kSSSSeeek..",
		".kSSSSSSDk..",
		".kDSSSSSDk..",
		"..kDDDDDk...",
		"...kkkkk....",
	],
	[
		".Y........Y.",
		".k1......2k.",
		"..k11..22k..",
		"...k1122k...",
		"..kSSSSSSk..",
		".kSSSSeeeek.",
		".kSSSSSSSk..",
		".kDSSSSSDk..",
		"..kDDDDDk...",
		"...kkkkk....",
	],
	[
		"..111111....",
		".12222221...",
		"...kkkkk....",
		"..kLLWSSk...",
		".kLWSSSSSk..",
		".kSSSSeeek..",
		".kSSSSSSDk..",
		".kDSSSSSDk..",
		"..kDDDDDk...",
		"...kkkkk....",
	],
	[
		"............",
		"....kkkk....",
		"...kLWSSk...",
		"kkkLWSSSSkkk",
		"kLLSSSSSSSDk",
		".kkpppPePkk.",
		"...kppppk...",
		"...kpPPPk...",
		"....kkkk....",
		"............",
	],
]

const SHIELD := [
	"kkkkkkkkk",
	"kWL111LSk",
	"kL11111Sk",
	"kL11111Sk",
	"kL11111Sk",
	"kL11111Sk",
	"kS11111Dk",
	".kS111Dk.",
	".kS111Dk.",
	"..kS1Dk..",
	"...kDk...",
	"....k....",
]
# 5x5 gold emblems drawn on the shield field: cross, chevron, star, crown, lion(paw), bend, tower, fleur
const EMBLEMS := [
	["G...G", "GG.GG", ".GGGY", "..GG.", ".G.G."],
	["..Y..", "..G..", "YGGGY", "..G..", "..g.."],
	["G...G", "GG.GG", ".GGG.", "..G..", "....."],
	["Y.Y.Y", "GYGYG", "GGGGG", "ggggg", "....."],
	["..Y..", ".YGY.", "YGGGY", ".G.G.", "G...G"],
	["GG...", ".GG..", "..GG.", "...GG", "....G"],
	["G.G.G", "GGGGG", ".GkG.", ".GGG.", ".GGG."],
	["..G..", "G.G.G", "GGGGG", "..G..", ".GGG."],
]

const SWORD := [
	"..k..",
	".kWk.",
	".kWk.",
	".kWk.",
	".kLk.",
	".kWk.",
	".kWk.",
	".kLk.",
	".kWk.",
	".kLk.",
	"kGYGk",
	".kbk.",
	".kbk.",
	".kGk.",
	"..k..",
]

const BOW := [
	"..kk...",
	".kOok..",
	".ko.kW.",
	"kok..W.",
	"kok..W.",
	"ko...W.",
	"ko...W.",
	"kbb..W.",
	"kbb..W.",
	"ko...W.",
	"ko...W.",
	"kok..W.",
	"kok..W.",
	".ko.kW.",
	".kOok..",
	"..kk...",
]

const ARROW := [
	"11.........k..",
	".1ooooooooSWk.",
	"11.........k..",
]

const CROWN := [
	"Y.....Y.....Y",
	"Gk...kGk...kG",
	"GGk.kGRGk.kGG",
	"GYGkGYYYGkGYG",
	"GYGGGYRYGGGYG",
	"GGYGGGGGGGYGG",
	"gGGGRGGGUGGGg",
	"gGGGGGGGGGGGg",
	".ggggggggggg.",
	"..kkkkkkkkk..",
]

const HEART := [
	".kk.kk.",
	"kRRkRYk",
	"kRRRRRk",
	".kRRRk.",
	"..krk..",
	"...k...",
]
const HEART_EMPTY := [
	".kk.kk.",
	"k44k43k",
	"k44444k",
	".k444k.",
	"..k4k..",
	"...k...",
]

const KING := [
	"....Y.Y.Y.......",
	"....GYGYG.......",
	"...kgGGGgk......",
	"...kppppPk......",
	"...kpekpPk......",
	"...kppppPk......",
	"..kWWWWWWWk.....",
	"...kWWWWWk......",
	"..krrWWWrrk.....",
	".krRRRWRRRrk....",
	"krRRRRGRRRRrk...",
	"kWRRRRGRRRRWk...",
	"kWWRRRGRRRWWk...",
	"kpkRRRGRRRkpk...",
	".k.rRRGRRr.k....",
	"...rRRRRRr......",
	"...krRRRrk......",
	"...kbbkbbk......",
	"...kkk.kkk......",
]

const TORCH := [
	"kkkkkk",
	"kGGGGk",
	".kggk.",
	".kwwk.",
	".kwok.",
	".kwok.",
	".kwok.",
	".kwwk.",
	"..kk..",
]

# crows: 2 flight frames (12x7) and a perched pose (9x8)
const CROW_FLY := [
	[
		"kk........kk",
		".kvk....kvk.",
		"..kvk..kvk..",
		"...kkkkkkkD.",
		"....kkkkk...",
		".....k.k....",
		"............",
	],
	[
		"............",
		"............",
		"...kkkkkkkD.",
		"..kvkkkkkk..",
		".kvk.k.k.vk.",
		"kk........kk",
		"............",
	],
]
const CROW_PERCH := [
	"....kkk..",
	"...kkWkDD",
	"...kvkk..",
	"..kvvkk..",
	".kvvkkk..",
	"kkkkkk...",
	"...D.D...",
	"..DD.DD..",
]
# crow mascot "Sir Caws": a crow wearing a tiny crown, 16x16
const MASCOT := [
	"....Y.Y.Y.......",
	"....GGGGG.......",
	"...kkkkkkk......",
	"..kkvvkkkkk.....",
	"..kvkkkWekkDDD..",
	"..kvkkkkkkDDDD..",
	"..kkvkkkkkk.....",
	".kkvvvkkkkk.....",
	"kkvvvkkkkkkk....",
	"kvvvkkkkRRkk....",
	"kkvkkkkkRRkk....",
	".kkkkkkkkkk.....",
	"..kkkkkkkk......",
	"....D..D........",
	"...DD.DD........",
	"................",
]
# crow-crowned championship trophy, 16x20
const TROPHY := [
	".....kkk........",
	"....kkWkDD......",
	"....kvkk........",
	"...kkkkkk.......",
	"..YGGGGGGGY.....",
	"kkGYYYYYYYGkk...",
	"kGkGYYYYYGkGk...",
	"kGk.GYYYG.kGk...",
	".kk.GYYYG.kk....",
	"....kGYGk.......",
	".....kGk........",
	".....kGk........",
	"....kgGgk.......",
	"...kgGGGgk......",
	"..kkkkkkkkk.....",
	"..krRRRRRrk.....",
	"..kGGGGGGGk.....",
	"..kkkkkkkkk.....",
]

const JESTER_FACE := [
	".1....2.",
	"k1k..k2k",
	".k12122k",
	"kppppppk",
	"kpekpekk",
	"kppppppk",
	"kpRRRRpk",
	".kppppk.",
	"..kkkk..",
]

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gen_knight()
	gen_items()
	gen_horse()
	gen_targets()
	gen_tiles()
	gen_backgrounds()
	gen_icon()
	print("Tournament of Crows: assets generated.")
	quit()

# ---------------------------------------------------------------- helpers
func new_img(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

func save(im: Image, name: String) -> void:
	var err := im.save_png(OUT + name + ".png")
	if err != OK:
		push_error("Failed to save " + name)

func paint(im: Image, rows: Array, ox: int, oy: int, layer: int = 2) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch == "." or ch == " ":
				continue
			var is_tint := TINT_CHARS.contains(ch)
			if layer == 0 and is_tint:
				continue
			if layer == 1 and not is_tint:
				continue
			var px := ox + x
			var py := oy + y
			if px >= 0 and py >= 0 and px < im.get_width() and py < im.get_height():
				im.set_pixel(px, py, PAL[ch])

func map_img(rows: Array, layer: int = 2) -> Image:
	var im := new_img((rows[0] as String).length(), rows.size())
	paint(im, rows, 0, 0, layer)
	return im

func rect(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	var r := Rect2i(x, y, w, h).intersection(Rect2i(0, 0, im.get_width(), im.get_height()))
	if r.size.x > 0 and r.size.y > 0:
		im.fill_rect(r, c)

func px(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, c)

func circle(im: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for y in range(int(cy - r) - 1, int(cy + r) + 2):
		for x in range(int(cx - r) - 1, int(cx + r) + 2):
			if (x + 0.5 - cx) * (x + 0.5 - cx) + (y + 0.5 - cy) * (y + 0.5 - cy) <= r * r:
				px(im, x, y, c)

func ellipse(im: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				px(im, x, y, c)

func poly(im: Image, pts: PackedVector2Array, c: Color) -> void:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	for y in range(int(r.position.y), int(r.end.y) + 1):
		for x in range(int(r.position.x), int(r.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				px(im, x, y, c)

func outline(im: Image, c: Color) -> void:
	var src := im.duplicate() as Image
	for y in im.get_height():
		for x in im.get_width():
			if src.get_pixel(x, y).a > 0.1:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < im.get_width() and ny < im.get_height() and src.get_pixel(nx, ny).a > 0.1:
					im.set_pixel(x, y, c)
					break

func dither(x: int, y: int, f: float) -> bool:
	return f > (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0

func gradient(im: Image, cols: Array, y0: int, y1: int) -> void:
	var n := cols.size() - 1
	for y in range(y0, y1):
		var t := float(y - y0) / float(max(1, y1 - y0)) * n
		var i := mini(int(t), n - 1)
		var f := t - i
		for x in im.get_width():
			im.set_pixel(x, y, cols[i + 1] if dither(x, y, f) else cols[i])

func blit(dst: Image, src: Image, x: int, y: int) -> void:
	dst.blend_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), Vector2i(x, y))

func shade(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0, 1), clampf(c.g * f, 0, 1), clampf(c.b * f, 0, 1), c.a)

# ---------------------------------------------------------------- knight
func gen_knight() -> void:
	var order := ["idle", "run1", "run2", "jump", "mount"]
	var armor := new_img(16 * order.size(), 14)
	var cloth := new_img(16 * order.size(), 14)
	for i in order.size():
		var rows: Array = TORSO.duplicate()
		rows.append_array(LEGS[order[i]])
		paint(armor, rows, i * 16, 0, 0)
		paint(cloth, rows, i * 16, 0, 1)
	save(armor, "knight_armor")
	save(cloth, "knight_cloth")
	var hm := new_img(12 * HELMETS.size(), 10)
	var ha := new_img(12 * HELMETS.size(), 10)
	for i in HELMETS.size():
		paint(hm, HELMETS[i], i * 12, 0, 0)
		paint(ha, HELMETS[i], i * 12, 0, 1)
	save(hm, "helmet_metal")
	save(ha, "helmet_accent")
	save(map_img(SHIELD, 0), "shield_metal")
	save(map_img(SHIELD, 1), "shield_cloth")
	var em := new_img(5 * EMBLEMS.size(), 5)
	for i in EMBLEMS.size():
		paint(em, EMBLEMS[i], i * 5, 0)
	save(em, "shield_emblems")
	save(map_img(SWORD), "sword")
	save(map_img(KING), "king")
	save(map_img(JESTER_FACE, 0), "jester_face")
	var cf := new_img(24, 7)
	paint(cf, CROW_FLY[0], 0, 0)
	paint(cf, CROW_FLY[1], 12, 0)
	save(cf, "crow_fly")
	save(map_img(CROW_PERCH), "crow_perch")
	save(map_img(MASCOT), "mascot")
	save(map_img(TROPHY), "trophy")

# ---------------------------------------------------------------- items
func gen_items() -> void:
	save(map_img(BOW), "bow")
	save(map_img(ARROW, 0), "arrow")
	save(map_img(ARROW, 1), "arrow_fletch")
	save(map_img(CROWN), "crown")
	save(map_img(HEART), "heart")
	save(map_img(HEART_EMPTY), "heart_empty")
	save(map_img(TORCH), "torch")
	# lance: 46x5, grip at x=6, tip pointing right
	var wood := new_img(46, 7)
	var band := new_img(46, 7)
	for x in range(2, 44):
		var t := float(x - 2) / 42.0
		var half := 2 if t < 0.55 else (1 if t < 0.92 else 0)
		for y in range(3 - half, 4 + half):
			var c: Color = PAL["O"] if y < 3 else PAL["o"]
			if ((x / 4) % 2) == 0 and x > 12 and x < 40:
				band.set_pixel(x, y, PAL["1"] if y <= 3 else PAL["2"])
			else:
				wood.set_pixel(x, y, c)
	# vamplate (hand guard)
	for y in range(0, 7):
		var w := 3 - absi(y - 3) / 2
		rect(wood, 8, y, w, 1, PAL["L"] if y < 3 else PAL["S"])
	outline(wood, PAL["k"])
	save(wood, "lance")
	save(band, "lance_band")
	# lance splinter chunk
	var spl := new_img(4, 2)
	rect(spl, 0, 0, 4, 1, PAL["O"])
	rect(spl, 0, 1, 4, 1, PAL["o"])
	save(spl, "splinter")
	# confetti pixel
	var dot := new_img(2, 2)
	dot.fill(Color.WHITE)
	save(dot, "pixel")
	# cannonball
	var cb := new_img(10, 10)
	circle(cb, 5, 5, 4.5, PAL["D"])
	circle(cb, 4, 4, 2, PAL["S"])
	px(cb, 3, 3, PAL["L"])
	outline(cb, PAL["k"])
	save(cb, "cannonball")

# ---------------------------------------------------------------- horse
func gen_horse() -> void:
	var body := new_img(56, 34)
	var cloth := new_img(56, 34)
	var hc: Color = PAL["H"]
	# body
	ellipse(body, 24, 19, 16, 8, hc)
	# neck & head (facing right)
	poly(body, PackedVector2Array([Vector2(33, 16), Vector2(40, 4), Vector2(46, 4), Vector2(42, 20)]), hc)
	poly(body, PackedVector2Array([Vector2(40, 3), Vector2(52, 8), Vector2(53, 12), Vector2(49, 13), Vector2(41, 10)]), hc)
	# ear
	poly(body, PackedVector2Array([Vector2(41, 0), Vector2(43, 4), Vector2(40, 4)]), hc)
	# mane
	for i in 8:
		rect(body, 38 - i / 3, 3 + i * 2, 3, 2, PAL["b"])
	# tail
	poly(body, PackedVector2Array([Vector2(8, 15), Vector2(2, 22), Vector2(3, 29), Vector2(7, 24), Vector2(10, 17)]), PAL["b"])
	# shading
	for y in body.get_height():
		for x in body.get_width():
			var c := body.get_pixel(x, y)
			if c.a > 0 and c.is_equal_approx(hc):
				if y > 22:
					body.set_pixel(x, y, PAL["h"])
				elif y < 14 and x < 40:
					body.set_pixel(x, y, PAL["j"])
	px(body, 48, 7, PAL["e"])
	px(body, 52, 11, PAL["h"])
	# bridle
	rect(body, 44, 9, 1, 4, PAL["G"])
	outline(body, PAL["k"])
	# caparison: drapes over body, scalloped hem
	poly(cloth, PackedVector2Array([Vector2(9, 12), Vector2(36, 11), Vector2(40, 17), Vector2(40, 30), Vector2(8, 30), Vector2(7, 18)]), PAL["1"])
	for x in range(8, 41):
		if (x / 4) % 2 == 0:
			px(cloth, x, 30, PAL["1"])
			px(cloth, x, 31, PAL["2"])
	for y in range(12, 31):
		for x in range(7, 42):
			if cloth.get_pixel(x, y).a > 0:
				if y > 26 or x > 37:
					cloth.set_pixel(x, y, PAL["2"])
				if (x + y) % 9 == 0 and y > 14 and y < 27:
					cloth.set_pixel(x, y, PAL["3"])
	# head chanfron (armor) part of cloth layer for colour
	poly(cloth, PackedVector2Array([Vector2(41, 4), Vector2(50, 8), Vector2(46, 10), Vector2(41, 8)]), PAL["2"])
	var ol := new_img(56, 34)
	ol.blit_rect(cloth, Rect2i(0, 0, 56, 34), Vector2i.ZERO)
	outline(ol, PAL["k"])
	# outline pixels of the cloth go into body layer so they stay dark
	for y in 34:
		for x in 56:
			if ol.get_pixel(x, y).a > 0 and cloth.get_pixel(x, y).a == 0:
				body.set_pixel(x, y, PAL["k"])
	save(body, "horse")
	save(cloth, "horse_cloth")

# ---------------------------------------------------------------- targets
func gen_targets() -> void:
	var t := new_img(18, 18)
	circle(t, 9, 9, 8.5, PAL["W"])
	circle(t, 9, 9, 6.5, PAL["R"])
	circle(t, 9, 9, 4.5, PAL["W"])
	circle(t, 9, 9, 2.5, PAL["R"])
	circle(t, 9, 9, 1.0, PAL["Y"])
	outline(t, PAL["k"])
	save(t, "target")
	var g := new_img(14, 14)
	circle(g, 7, 7, 6.5, PAL["G"])
	circle(g, 7, 7, 4.5, PAL["Y"])
	circle(g, 7, 7, 2.5, PAL["G"])
	circle(g, 7, 7, 1.0, PAL["W"])
	px(g, 4, 4, PAL["W"])
	outline(g, PAL["k"])
	save(g, "target_gold")
	# penalty target: the King's own portrait in a frame
	var k := new_img(20, 22)
	rect(k, 0, 0, 20, 22, PAL["g"])
	rect(k, 1, 1, 18, 20, PAL["G"])
	rect(k, 3, 3, 14, 16, PAL["u"])
	paint(k, KING.slice(0, 12), 2, 4)
	rect(k, 3, 19, 14, 2, PAL["G"])
	outline(k, PAL["k"])
	save(k, "target_king")
	# wooden post for standing targets
	var p := new_img(4, 40)
	rect(p, 1, 0, 2, 40, PAL["o"])
	rect(p, 1, 0, 1, 40, PAL["O"])
	outline(p, PAL["k"])
	save(p, "post")

# ---------------------------------------------------------------- tiles
func gen_tiles() -> void:
	var s := new_img(16, 16)
	s.fill(Color8(88, 84, 110))
	for row in 4:
		var off := 0 if row % 2 == 0 else 4
		for bx in range(-1, 3):
			var x0 := bx * 8 + off
			rect(s, x0, row * 4, 7, 3, Color8(118, 114, 140))
			rect(s, x0, row * 4, 7, 1, Color8(146, 142, 168))
			px(s, x0 + 6, row * 4 + 2, Color8(88, 84, 110))
	save(s, "tile_stone")
	var top := s.duplicate() as Image
	rect(top, 0, 0, 16, 3, Color8(84, 150, 80))
	rect(top, 0, 0, 16, 1, Color8(140, 200, 110))
	for x in 16:
		if x % 3 == 0:
			px(top, x, 3, Color8(84, 150, 80))
	save(top, "tile_stone_grass")
	var castle := s.duplicate() as Image
	rect(castle, 0, 0, 16, 2, Color8(170, 166, 190))
	save(castle, "tile_stone_top")
	var w := new_img(16, 8)
	rect(w, 0, 0, 16, 6, PAL["o"])
	rect(w, 0, 0, 16, 1, PAL["O"])
	rect(w, 0, 5, 16, 1, PAL["w"])
	px(w, 3, 2, PAL["w"])
	px(w, 12, 3, PAL["w"])
	rect(w, 1, 6, 2, 2, PAL["w"])
	rect(w, 13, 6, 2, 2, PAL["w"])
	save(w, "tile_wood")
	var spikes := new_img(16, 8)
	for i in 4:
		poly(spikes, PackedVector2Array([Vector2(i * 4, 8), Vector2(i * 4 + 2, 0), Vector2(i * 4 + 4, 8)]), PAL["L"])
		rect(spikes, i * 4 + 2, 2, 1, 6, PAL["S"])
	save(spikes, "spikes")

# ---------------------------------------------------------------- backgrounds
func mountains(im: Image, base: int, amp: float, seed_v: int, col: Color, rim: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	for x in im.get_width():
		var h := base - amp * (0.55 * sin(x * 0.011 + ph[0]) + 0.3 * sin(x * 0.027 + ph[1]) + 0.15 * sin(x * 0.07 + ph[2]))
		for y in range(int(h), im.get_height()):
			im.set_pixel(x, y, rim if y == int(h) else col)

func trees(im: Image, base: int, seed_v: int, dark: Color, mid: Color, light: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var x := -4
	while x < im.get_width() + 8:
		var r := rng.randf_range(5, 9)
		var cy := base - rng.randf_range(0, 6)
		circle(im, x, cy, r, mid)
		circle(im, x - 1, cy - 1, r - 2, light if rng.randf() < 0.5 else mid)
		x += int(rng.randf_range(5, 9))
	rect(im, 0, base, im.get_width(), im.get_height() - base, dark)
	x = -2
	while x < im.get_width():
		circle(im, x, base + 3, rng.randf_range(4, 6), dark)
		x += 7

func clouds(im: Image, seed_v: int, y0: int, y1: int, col: Color, shadow: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in 7:
		var cx := rng.randf_range(0, im.get_width())
		var cy := rng.randf_range(y0, y1)
		var w := rng.randf_range(24, 50)
		for j in 5:
			var ox := rng.randf_range(-w, w)
			var r := rng.randf_range(6, 12)
			circle(im, cx + ox, cy - rng.randf_range(0, 5), r, col)
		rect(im, int(cx - w - 6), int(cy + 2), int(w * 2 + 12), 4, shadow)

func tower(im: Image, x: int, ground: int, w: int, h: int, stone: Color, dark: Color, roof: Color, flag: Color) -> void:
	rect(im, x, ground - h, w, h, stone)
	rect(im, x + w - 2, ground - h, 2, h, dark)
	for i in range(0, w, 4):
		rect(im, x + i, ground - h - 3, 2, 3, stone)
	# conical roof
	poly(im, PackedVector2Array([Vector2(x - 2, ground - h - 2), Vector2(x + w / 2.0, ground - h - w - 6), Vector2(x + w + 2, ground - h - 2)]), roof)
	rect(im, x + w / 2, ground - h - w - 14, 1, 9, dark)
	rect(im, x + w / 2 + 1, ground - h - w - 14, 5, 3, flag)
	# windows
	for wy in range(ground - h + 8, ground - 6, 12):
		rect(im, x + w / 2 - 1, wy, 2, 4, Color8(255, 210, 110))

func castle(im: Image, cx: int, ground: int, stone: Color, dark: Color, roof: Color) -> void:
	rect(im, cx - 70, ground - 34, 140, 34, stone)
	for i in range(-70, 70, 6):
		rect(im, cx + i, ground - 38, 3, 4, stone)
	rect(im, cx - 10, ground - 18, 20, 18, dark)
	circle(im, cx, ground - 18, 10, dark)
	tower(im, cx - 82, ground, 18, 56, stone, dark, roof, Color8(222, 64, 78))
	tower(im, cx + 64, ground, 18, 56, stone, dark, roof, Color8(82, 120, 210))
	tower(im, cx - 14, ground - 34, 28, 30, stone, dark, roof, Color8(255, 210, 90))

func stands(im: Image, x0: int, x1: int, top: int, bottom: int) -> void:
	# wooden tiered grandstand; the crowd is drawn at runtime on top
	var rows := 4
	var rh := (bottom - top) / rows
	for r in rows:
		var y := top + r * rh
		rect(im, x0, y + rh - 3, x1 - x0, 3, PAL["O"])
		rect(im, x0, y + rh - 1, x1 - x0, 1, PAL["w"])
		rect(im, x0, y, x1 - x0, rh - 3, Color8(70, 40, 30))
	for x in range(x0, x1, 24):
		rect(im, x, top, 2, bottom - top + 8, PAL["w"])
	rect(im, x0, bottom, x1 - x0, 8, PAL["w"])
	# striped skirting with heraldic pennants
	for x in range(x0, x1, 8):
		var c: Color = PAL["R"] if (x / 8) % 2 == 0 else PAL["Y"]
		rect(im, x, bottom + 8, 8, 6, c)
		poly(im, PackedVector2Array([Vector2(x, bottom + 14), Vector2(x + 8, bottom + 14), Vector2(x + 4, bottom + 19)]), c)
	for x in range(x0 + 20, x1 - 20, 64):
		# hanging crow banner: black field, gold trim, crow silhouette
		rect(im, x, top + 2, 14, 22, PAL["k"])
		rect(im, x + 1, top + 2, 12, 20, PAL["r"])
		rect(im, x + 1, top + 2, 12, 1, PAL["G"])
		poly(im, PackedVector2Array([Vector2(x, top + 24), Vector2(x + 14, top + 24), Vector2(x + 7, top + 29)]), PAL["r"])
		paint(im, CROW_PERCH, x + 2, top + 9)

func royal_box(im: Image, cx: int, top: int, bottom: int) -> void:
	rect(im, cx - 36, top, 72, bottom - top, PAL["r"])
	rect(im, cx - 36, top, 72, 2, PAL["G"])
	for x in range(cx - 36, cx + 36, 6):
		rect(im, x, top - 14, 6, 14, PAL["R"] if (x / 6) % 2 == 0 else PAL["Y"])
		poly(im, PackedVector2Array([Vector2(x, top), Vector2(x + 6, top), Vector2(x + 3, top + 4)]), PAL["R"] if (x / 6) % 2 == 0 else PAL["Y"])
	poly(im, PackedVector2Array([Vector2(cx - 40, top - 14), Vector2(cx, top - 30), Vector2(cx + 40, top - 14)]), PAL["G"])
	rect(im, cx - 38, top - 14, 3, bottom - top + 14, PAL["g"])
	rect(im, cx + 35, top - 14, 3, bottom - top + 14, PAL["g"])
	rect(im, cx - 30, bottom - 2, 60, 2, PAL["G"])
	# crow crest of Crownhaven on the royal box
	rect(im, cx - 9, top + 6, 18, 20, PAL["k"])
	rect(im, cx - 8, top + 7, 16, 18, PAL["G"])
	rect(im, cx - 7, top + 8, 14, 16, PAL["r"])
	paint(im, CROW_PERCH, cx - 4, top + 12)
	paint(im, CROWN.slice(0, 5), cx - 6, top + 1)

func ground_field(im: Image, top: int, grass: Color, grass2: Color, dirt: Color, dirt2: Color, track_y: int) -> void:
	for y in range(top, im.get_height()):
		for x in im.get_width():
			var f := float(y - top) / float(im.get_height() - top)
			var c := grass if dither(x, y, 1.0 - f * 1.3) else grass2
			im.set_pixel(x, y, c)
	for y in range(track_y, mini(track_y + 44, im.get_height())):
		for x in im.get_width():
			var edge := y < track_y + 2 or y > track_y + 41
			var noise := (x * 7 + y * 13) % 17 == 0
			im.set_pixel(x, y, dirt2 if edge or noise else dirt)

func gen_backgrounds() -> void:
	var sky_day := [Color8(84, 130, 212), Color8(112, 162, 226), Color8(150, 196, 236), Color8(200, 226, 240)]
	var sky_dusk := [Color8(48, 40, 98), Color8(120, 62, 120), Color8(214, 104, 96), Color8(250, 176, 104)]
	var sky_night := [Color8(18, 16, 46), Color8(34, 30, 76), Color8(62, 48, 104), Color8(98, 70, 120)]

	# --- Royal Joust lists
	var im := new_img(640, 360)
	gradient(im, sky_day, 0, 170)
	circle(im, 540, 40, 14, Color8(255, 240, 180))
	clouds(im, 3, 30, 100, Color8(244, 246, 255), Color8(206, 220, 240))
	mountains(im, 150, 40, 11, Color8(110, 120, 170), Color8(160, 170, 210))
	castle(im, 320, 152, Color8(150, 150, 176), Color8(100, 100, 130), Color8(70, 60, 120))
	trees(im, 160, 5, Color8(30, 70, 50), Color8(46, 104, 62), Color8(70, 140, 76))
	ground_field(im, 168, Color8(96, 166, 76), Color8(76, 140, 64), Color8(168, 124, 84), Color8(134, 96, 64), 286)
	stands(im, 0, 250, 172, 236)
	stands(im, 390, 640, 172, 236)
	royal_box(im, 320, 200, 252)
	save(im, "bg_joust")

	# fence (tilt barrier) foreground strip
	var f := new_img(640, 20)
	rect(f, 0, 4, 640, 4, PAL["O"])
	rect(f, 0, 4, 640, 1, PAL["Y"])
	rect(f, 0, 11, 640, 3, PAL["o"])
	for x in range(0, 640, 32):
		rect(f, x + 2, 2, 3, 18, PAL["w"])
		rect(f, x + 2, 2, 1, 18, PAL["O"])
	for x in range(0, 640, 16):
		rect(f, x, 5, 8, 2, PAL["R"] if (x / 16) % 2 == 0 else PAL["1"])
	outline(f, PAL["k"])
	save(f, "joust_fence")

	# --- Knight Fight: castle ramparts at dusk
	im = new_img(640, 360)
	gradient(im, sky_dusk, 0, 260)
	circle(im, 470, 150, 26, Color8(255, 220, 150))
	clouds(im, 8, 40, 130, Color8(240, 150, 140), Color8(180, 90, 110))
	mountains(im, 230, 60, 21, Color8(70, 50, 100), Color8(110, 70, 120))
	castle(im, 170, 250, Color8(90, 70, 110), Color8(60, 46, 80), Color8(50, 30, 70))
	trees(im, 262, 9, Color8(26, 22, 46), Color8(40, 34, 66), Color8(54, 44, 80))
	_backwall(im, 270, Color8(96, 84, 120), Color8(70, 60, 92))
	save(im, "bg_rampart")

	# --- Capture the Crown: throne room
	im = new_img(640, 360)
	im.fill(Color8(58, 44, 66))
	for y in range(0, 360, 8):
		for x in range(0, 640, 16):
			var off := 8 if (y / 8) % 2 == 1 else 0
			rect(im, x + off, y, 15, 7, Color8(74, 58, 84))
			rect(im, x + off, y, 15, 1, Color8(90, 72, 100))
	# tall windows
	for wx in [80, 240, 400, 560]:
		rect(im, wx - 14, 60, 28, 120, Color8(40, 30, 50))
		gradient_rect(im, wx - 12, 62, 24, 116, [Color8(120, 160, 230), Color8(180, 210, 250)])
		circle(im, wx, 62, 12, Color8(150, 190, 240))
		rect(im, wx - 1, 50, 2, 130, Color8(40, 30, 50))
		rect(im, wx - 12, 118, 24, 2, Color8(40, 30, 50))
		rect(im, wx - 16, 180, 32, 4, Color8(110, 96, 120))
	# red carpet & banners
	for bx in [160, 480]:
		rect(im, bx - 10, 40, 20, 90, PAL["r"])
		rect(im, bx - 8, 40, 16, 88, PAL["R"])
		poly(im, PackedVector2Array([Vector2(bx - 10, 130), Vector2(bx + 10, 130), Vector2(bx, 142)]), PAL["R"])
		paint(im, CROWN, bx - 6, 70)
	# throne
	rect(im, 302, 150, 36, 60, PAL["g"])
	rect(im, 306, 154, 28, 56, PAL["G"])
	rect(im, 310, 170, 20, 30, PAL["r"])
	paint(im, CROWN, 314, 136)
	save(im, "bg_throne")

	# --- Castle Clash: high bridge over a chasm at night
	im = new_img(640, 360)
	gradient(im, sky_night, 0, 360)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 120:
		px(im, rng.randi_range(0, 639), rng.randi_range(0, 220), Color8(255, 250, 220) if rng.randf() < 0.5 else Color8(170, 170, 220))
	circle(im, 110, 70, 20, Color8(250, 246, 220))
	circle(im, 118, 64, 18, sky_night[0])
	mountains(im, 260, 70, 41, Color8(40, 36, 80), Color8(70, 60, 110))
	mountains(im, 300, 40, 43, Color8(28, 24, 58), Color8(50, 44, 90))
	tower(im, 20, 360, 40, 220, Color8(70, 66, 100), Color8(46, 42, 70), Color8(60, 40, 90), PAL["R"])
	tower(im, 580, 360, 40, 220, Color8(70, 66, 100), Color8(46, 42, 70), Color8(60, 40, 90), PAL["U"])
	# moat far below the bridge
	gradient_rect(im, 0, 318, 640, 42, [Color8(28, 24, 58), Color8(30, 60, 110), Color8(50, 110, 160)])
	for i in 40:
		rect(im, rng.randi_range(0, 630), rng.randi_range(326, 356), rng.randi_range(4, 12), 1, Color8(120, 180, 220))
	save(im, "bg_chasm")

	# --- King's Archery: castle courtyard
	im = new_img(640, 360)
	gradient(im, sky_day, 0, 200)
	clouds(im, 31, 20, 80, Color8(244, 246, 255), Color8(206, 220, 240))
	castle(im, 500, 180, Color8(160, 156, 180), Color8(110, 106, 136), Color8(70, 60, 120))
	castle(im, 140, 190, Color8(150, 146, 170), Color8(104, 100, 130), Color8(120, 40, 60))
	_backwall(im, 220, Color8(150, 140, 160), Color8(118, 108, 132))
	ground_field(im, 300, Color8(150, 140, 120), Color8(130, 120, 104), Color8(150, 140, 120), Color8(130, 120, 104), 400)
	save(im, "bg_courtyard")

	# --- Menu backdrop (same lists at golden hour)
	im = new_img(640, 360)
	gradient(im, [Color8(60, 70, 150), Color8(150, 100, 150), Color8(240, 150, 110), Color8(255, 210, 140)], 0, 170)
	circle(im, 320, 150, 30, Color8(255, 230, 160))
	clouds(im, 13, 30, 110, Color8(255, 200, 170), Color8(210, 140, 140))
	mountains(im, 150, 40, 12, Color8(90, 70, 130), Color8(140, 100, 150))
	castle(im, 320, 152, Color8(130, 110, 150), Color8(90, 76, 110), Color8(70, 40, 100))
	trees(im, 160, 6, Color8(30, 50, 46), Color8(44, 80, 56), Color8(64, 110, 64))
	ground_field(im, 168, Color8(96, 150, 70), Color8(76, 126, 60), Color8(168, 124, 84), Color8(134, 96, 64), 286)
	stands(im, 0, 250, 172, 236)
	stands(im, 390, 640, 172, 236)
	royal_box(im, 320, 200, 252)
	save(im, "bg_menu")

func gradient_rect(im: Image, x0: int, y0: int, w: int, h: int, cols: Array) -> void:
	var n := cols.size() - 1
	for y in range(y0, y0 + h):
		var t := float(y - y0) / float(max(1, h)) * n
		var i := mini(int(t), n - 1)
		var fr := t - i
		for x in range(x0, x0 + w):
			px(im, x, y, cols[i + 1] if dither(x, y, fr) else cols[i])

func _backwall(im: Image, top: int, stone: Color, dark: Color) -> void:
	for y in range(top, 360):
		for x in 640:
			im.set_pixel(x, y, stone)
	for y in range(top, 360, 6):
		var off := 6 if ((y - top) / 6) % 2 == 1 else 0
		rect(im, 0, y, 640, 1, dark)
		for x in range(off, 640, 12):
			rect(im, x, y, 1, 6, dark)
	for i in range(0, 640, 20):
		rect(im, i, top - 8, 12, 8, stone)
		rect(im, i, top - 8, 12, 1, shade(stone, 1.2))

# ---------------------------------------------------------------- icon
func gen_icon() -> void:
	var small := new_img(16, 16)
	paint(small, HELMETS[4], 2, 4)
	var team := Color8(222, 64, 78)
	for y in 16:
		for x in 16:
			var c := small.get_pixel(x, y)
			if c.is_equal_approx(PAL["1"]) or c.is_equal_approx(PAL["2"]):
				small.set_pixel(x, y, team)
	var bg := new_img(16, 16)
	circle(bg, 8, 8, 8, Color8(70, 40, 110))
	blit(bg, small, 0, 0)
	bg.resize(64, 64, Image.INTERPOLATE_NEAREST)
	bg.save_png("res://icon.png")
	var big := bg.duplicate() as Image
	big.resize(256, 256, Image.INTERPOLATE_NEAREST)
	big.save_png(OUT + "icon_256.png")
