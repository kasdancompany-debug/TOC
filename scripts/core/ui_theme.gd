extends Node
## Builds the game's original 5x7 pixel font and the parchment UI theme at startup.

const PARCHMENT := Color(0.95, 0.86, 0.66)
const PARCHMENT_DARK := Color(0.82, 0.69, 0.47)
const INK := Color(0.29, 0.15, 0.09)
const GOLD := Color(1.0, 0.8, 0.25)
const CRIMSON := Color(0.72, 0.12, 0.2)
const SHADOW := Color(0.08, 0.04, 0.1, 0.85)

const G := {
	"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
	"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
	"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
	"J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
	"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
	"Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
	"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
	"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
	"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
	"Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
	"0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
	"1": [".#.", "##.", ".#.", ".#.", ".#.", ".#.", "###"],
	"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
	"3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
	"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
	"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
	"6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
	"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
	"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
	"9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
	"!": ["#", "#", "#", "#", "#", ".", "#"],
	"?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
	".": [".", ".", ".", ".", ".", ".", "#"],
	",": ["..", "..", "..", "..", "..", ".#", "#."],
	":": [".", "#", ".", ".", ".", "#", "."],
	";": ["..", ".#", "..", "..", "..", ".#", "#."],
	"'": ["#", "#", ".", ".", ".", ".", "."],
	"\"": ["#.#", "#.#", "...", "...", "...", "...", "..."],
	"-": ["...", "...", "...", "###", "...", "...", "..."],
	"+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
	"/": ["....#", "...#.", "...#.", "..#..", ".#...", ".#...", "#...."],
	"(": [".#", "#.", "#.", "#.", "#.", "#.", ".#"],
	")": ["#.", ".#", ".#", ".#", ".#", ".#", "#."],
	"&": [".##..", "#..#.", "#.#..", ".#...", "#.#.#", "#..#.", ".##.#"],
	"%": ["##..#", "##.#.", "...#.", "..#..", ".#...", ".#.##", "#..##"],
	"*": [".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....."],
	"#": [".#.#.", "#####", ".#.#.", ".#.#.", ".#.#.", "#####", ".#.#."],
	"=": [".....", ".....", "#####", ".....", "#####", ".....", "....."],
	"<": ["...#", "..#.", ".#..", "#...", ".#..", "..#.", "...#"],
	">": ["#...", ".#..", "..#.", "...#", "..#.", ".#..", "#..."],
	"_": [".....", ".....", ".....", ".....", ".....", ".....", "#####"],
	"[": ["##", "#.", "#.", "#.", "#.", "#.", "##"],
	"]": ["##", ".#", ".#", ".#", ".#", ".#", "##"],
	"·": ["..", "..", "..", "##", "##", "..", ".."],
	"$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.."],
}

var font: FontFile
var theme: Theme


func _ready() -> void:
	font = build_font()
	theme = build_theme()
	ThemeDB.fallback_font = font
	ThemeDB.fallback_font_size = 8
	get_tree().root.theme = theme


func build_font() -> FontFile:
	var keys: Array = G.keys()
	var cols := 16
	var cw := 6
	var chh := 8
	var img := Image.create_empty(cols * cw, int(ceil(keys.size() / float(cols))) * chh, false, Image.FORMAT_RGBA8)
	var f := FontFile.new()
	f.fixed_size = 8
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.generate_mipmaps = false
	f.allow_system_fallback = false
	var sz := Vector2i(8, 0)
	for i in keys.size():
		var ch: String = keys[i]
		var rows: Array = G[ch]
		var w := (rows[0] as String).length()
		var gx := (i % cols) * cw
		var gy := (i / cols) * chh
		for y in 7:
			var row: String = rows[y]
			for x in w:
				if row[x] == "#":
					img.set_pixel(gx + x, gy + y, Color.WHITE)
		var codes := [ch.unicode_at(0)]
		if ch.to_lower() != ch:
			codes.append(ch.to_lower().unicode_at(0))
		for code in codes:
			f.set_glyph_advance(0, 8, code, Vector2(w + 1, 0))
			f.set_glyph_offset(0, sz, code, Vector2(0, -7))
			f.set_glyph_size(0, sz, code, Vector2(w, 7))
			f.set_glyph_uv_rect(0, sz, code, Rect2(gx, gy, w, 7))
			f.set_glyph_texture_idx(0, sz, code, 0)
	f.set_glyph_advance(0, 8, 32, Vector2(4, 0))
	f.set_glyph_size(0, sz, 32, Vector2.ZERO)
	f.set_texture_image(0, sz, 0, img)
	f.set_cache_ascent(0, 8, 7.0)
	f.set_cache_descent(0, 8, 2.0)
	return f


func _box(bg: Color, border: Color, bw: int = 2, margin_h: int = 6, margin_v: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.anti_aliasing = false
	s.content_margin_left = margin_h
	s.content_margin_right = margin_h
	s.content_margin_top = margin_v
	s.content_margin_bottom = margin_v
	return s


func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 8
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_color("font_shadow_color", "Label", SHADOW)
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_constant("line_spacing", "Label", 2)

	t.set_stylebox("normal", "Button", _box(PARCHMENT, INK))
	t.set_stylebox("hover", "Button", _box(PARCHMENT, INK))
	var focus := _box(Color(1.0, 0.93, 0.7), CRIMSON)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("pressed", "Button", _box(PARCHMENT_DARK, INK))
	t.set_stylebox("disabled", "Button", _box(Color(0.6, 0.55, 0.48), Color(0.35, 0.3, 0.28)))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_focus_color", "Button", CRIMSON)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.3, 0.26, 0.24))
	t.set_font_size("font_size", "Button", 16)

	var panel := _box(PARCHMENT, INK, 2, 8, 6)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	return t


## Panel style used for dark in-game overlays.
func dark_panel() -> StyleBoxFlat:
	return _box(Color(0.1, 0.06, 0.14, 0.88), GOLD, 2, 8, 6)


func parchment_panel() -> StyleBoxFlat:
	return _box(PARCHMENT, INK, 2, 8, 6)


## Convenience label factory.
func label(text: String, size: int = 8, color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	if size >= 16:
		l.add_theme_constant_override("shadow_offset_x", size / 8)
		l.add_theme_constant_override("shadow_offset_y", size / 8)
	return l
