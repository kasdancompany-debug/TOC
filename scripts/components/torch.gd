class_name Torch
extends Node2D
## Wall torch with a flickering pixel flame and warm glow.

var _t: float = 0.0


func _ready() -> void:
	var s := Art.sprite("torch", 1, false)
	s.position = Vector2(-3, 0)
	add_child(s)
	_t = randf() * 5.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var f := sin(_t * 17.0) * 0.5 + sin(_t * 7.3) * 0.5
	draw_circle(Vector2(0, -4), 14.0 + f * 1.5, Color(1.0, 0.6, 0.2, 0.08))
	draw_circle(Vector2(0, -4), 8.0 + f, Color(1.0, 0.7, 0.3, 0.12))
	var hgt := 7 + int(f * 2.0)
	draw_rect(Rect2(-2, -hgt, 4, hgt), Color(1.0, 0.45, 0.1))
	draw_rect(Rect2(-1, -hgt - 2, 2, hgt), Color(1.0, 0.8, 0.25))
	draw_rect(Rect2(-1 + (1 if f > 0 else 0), -hgt - 3, 1, 2), Color(1.0, 0.95, 0.7))
