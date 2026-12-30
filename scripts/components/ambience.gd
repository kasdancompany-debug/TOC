class_name Ambience
extends Node2D
## Lightweight ambient particles that make arenas feel alive (pure decoration).
## kinds: "pollen" (daylight), "embers" (dusk/torches), "motes" (vault dust), "fireflies" (night)

var kind: String = "pollen"
var _p: Array = []  # [pos, vel, phase, size]
var _t: float = 0.0


func setup(k: String, count: int = 28) -> Ambience:
	kind = k
	z_index = -20
	for i in count:
		_p.append([Vector2(randf_range(0, 640), randf_range(30, 340)), Vector2.ZERO, randf() * TAU, 1 if randf() < 0.7 else 2])
	return self


func _process(delta: float) -> void:
	_t += delta
	for p in _p:
		var pos: Vector2 = p[0]
		var ph: float = p[2]
		match kind:
			"embers":
				pos += Vector2(sin(_t * 1.3 + ph) * 8.0, -22.0) * delta
			"fireflies":
				pos += Vector2(sin(_t * 0.9 + ph) * 14.0, cos(_t * 0.7 + ph) * 10.0) * delta
			"motes":
				pos += Vector2(sin(_t * 0.4 + ph) * 4.0, 3.0) * delta
			_:
				pos += Vector2(10.0 + sin(_t + ph) * 6.0, sin(_t * 0.8 + ph) * 5.0) * delta
		if pos.y < 24:
			pos.y = 340
		if pos.y > 345:
			pos.y = 30
		if pos.x > 645:
			pos.x = -5
		if pos.x < -5:
			pos.x = 645
		p[0] = pos
	queue_redraw()


func _draw() -> void:
	for p in _p:
		var pos: Vector2 = (p[0] as Vector2).floor()
		var ph: float = p[2]
		var s: int = p[3]
		var c: Color
		match kind:
			"embers":
				c = Color(1.0, 0.6 + 0.3 * sin(_t * 6.0 + ph), 0.25, 0.8)
			"fireflies":
				var glow := 0.5 + 0.5 * sin(_t * 3.0 + ph * 3.0)
				c = Color(0.85, 1.0, 0.5, glow)
				draw_rect(Rect2(pos - Vector2(1, 1), Vector2(3, 3)), Color(0.8, 1.0, 0.4, glow * 0.25))
			"motes":
				c = Color(1.0, 0.95, 0.7, 0.35 + 0.3 * sin(_t * 2.0 + ph))
			_:
				c = Color(1.0, 1.0, 0.85, 0.55)
		draw_rect(Rect2(pos, Vector2(s, s)), c)
