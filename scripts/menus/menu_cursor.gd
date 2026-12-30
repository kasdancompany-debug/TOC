class_name MenuCursor
extends Node2D
## A little gold pointer that bobs beside whichever button has focus.

var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f == null or not f.is_visible_in_tree() or not (f is Button):
		return
	var r := f.get_global_rect()
	var x := r.position.x - 9 - roundf(absf(sin(_t * 6.0)) * 2.0)
	var y := roundf(r.get_center().y) - 3
	var k := Color(0.06, 0.03, 0.08)
	draw_rect(Rect2(x - 1, y - 1, 5, 9), k)
	draw_rect(Rect2(x + 3, y, 2, 7), k)
	draw_rect(Rect2(x, y, 3, 7), UiTheme.GOLD)
	draw_rect(Rect2(x + 3, y + 1, 1, 5), UiTheme.GOLD)
	draw_rect(Rect2(x + 4, y + 2, 1, 3), UiTheme.GOLD)
	draw_rect(Rect2(x, y, 1, 7), Color(1, 0.95, 0.7))
	var xr := r.end.x + 4 + roundf(absf(sin(_t * 6.0)) * 2.0)
	draw_rect(Rect2(xr - 1, y - 1, 5, 9), k)
	draw_rect(Rect2(xr - 2, y, 2, 7), k)
	draw_rect(Rect2(xr, y, 3, 7), UiTheme.GOLD)
	draw_rect(Rect2(xr - 1, y + 1, 1, 5), UiTheme.GOLD)
	draw_rect(Rect2(xr - 2, y + 2, 1, 3), UiTheme.GOLD)
