class_name OutlineText
extends Control
## Pixel text with a solid dark outline on all sides so it reads over any background.
## (Bitmap fonts can't use Godot's built-in font outline, so we draw it ourselves.)

@export var text: String = "":
	set(v):
		text = v
		queue_redraw()
@export var font_size: int = 8:
	set(v):
		font_size = v
		queue_redraw()
@export var color: Color = Color.WHITE:
	set(v):
		color = v
		queue_redraw()
var outline_color: Color = Color(0.06, 0.03, 0.08)
var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER


static func make(t: String, size: int, col: Color, rect: Rect2, h_align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> OutlineText:
	var o := OutlineText.new()
	o.text = t
	o.font_size = size
	o.color = col
	o.align = h_align
	o.position = rect.position
	o.size = rect.size
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return o


func _draw() -> void:
	if text == "":
		return
	var f: Font = UiTheme.font
	var lines := text.split("\n")
	var px := maxi(1, font_size / 8)
	var line_h := font_size + 2 * px + 2
	for li in lines.size():
		var line: String = lines[li]
		var w := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var x := 0.0
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			x = floorf((size.x - w) * 0.5)
		elif align == HORIZONTAL_ALIGNMENT_RIGHT:
			x = size.x - w
		var base := Vector2(x, font_size - px + li * line_h + px)
		var o := px + (1 if font_size >= 16 else 0)
		for dy in range(-o, o + 1, maxi(1, o)):
			for dx in range(-o, o + 1, maxi(1, o)):
				if dx != 0 or dy != 0:
					draw_string(f, base + Vector2(dx, dy), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_color)
		draw_string(f, base + Vector2(0, px), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_color)
		draw_string(f, base, line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
