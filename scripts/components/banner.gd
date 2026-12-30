class_name Banner
extends Node2D
## A waving heraldic banner with the crow of Crownhaven. Drawn column by column.

var w: int = 18
var h: int = 40
var color: Color = Color(0.72, 0.12, 0.2)
var trim: Color = UiTheme.GOLD
var emblem: bool = true
var _t: float = 0.0
var _crow: Texture2D


func _ready() -> void:
	_crow = Art.tex("crow_perch")
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-2, -2, w + 4, 2), Color(0.35, 0.2, 0.1))
	for x in w:
		var off := roundf(sin(_t * 3.0 + x * 0.35) * 1.5 * (float(x) / w))
		var col_h := h - (absi(x - w / 2) if x != w / 2 else 0) / 2
		draw_rect(Rect2(x, off, 1, col_h), color.darkened(0.15) if x % 6 == 0 else color)
		draw_rect(Rect2(x, off, 1, 2), trim)
		draw_rect(Rect2(x, off + col_h - 2, 1, 2), trim)
	if emblem and _crow:
		var off2 := roundf(sin(_t * 3.0 + w * 0.5 * 0.35) * 0.75)
		draw_texture(_crow, Vector2(w / 2 - 4, h / 2 - 6 + off2))
