class_name Crowd
extends Node2D
## Animated spectators drawn as tiny pixel people. Excitement makes them jump and wave.

var rows: Array = []        # each row: {y, x0, x1}
var people: Array = []      # [x, y, body_color, head_color, phase, hat]
var excitement: float = 0.2
var _t: float = 0.0


func setup(regions: Array, density: float = 1.0, seed_v: int = 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var bodies := [Color(0.8, 0.2, 0.25), Color(0.25, 0.45, 0.9), Color(0.2, 0.7, 0.35), Color(0.95, 0.75, 0.2),
		Color(0.6, 0.3, 0.8), Color(0.95, 0.55, 0.15), Color(0.85, 0.85, 0.8), Color(0.35, 0.25, 0.2)]
	var skins := [Color(0.95, 0.76, 0.58), Color(0.8, 0.56, 0.4), Color(0.6, 0.4, 0.28), Color(0.98, 0.85, 0.7)]
	for r in regions:
		var rr: Rect2 = r
		var y := rr.position.y
		while y < rr.end.y - 6:
			var x := rr.position.x + rng.randf_range(0, 4)
			while x < rr.end.x - 4:
				if rng.randf() < 0.85 * density:
					people.append([x, y, bodies[rng.randi() % bodies.size()], skins[rng.randi() % skins.size()], rng.randf() * TAU, rng.randi() % 6])
				x += rng.randf_range(5, 7)
			y += 16


func cheer(amount: float = 1.0) -> void:
	excitement = clampf(excitement + amount, 0.0, 1.5)


func _process(delta: float) -> void:
	_t += delta
	excitement = move_toward(excitement, 0.2, delta * 0.35)
	queue_redraw()


func _draw() -> void:
	var hat_cols := [Color(0.1, 0.08, 0.14), Color(0.8, 0.15, 0.2), Color(0.95, 0.75, 0.2)]
	for p in people:
		var jump := 0.0
		var speed := 3.0 + excitement * 9.0
		var s := sin(_t * speed + p[4])
		if excitement > 0.35:
			jump = maxf(0.0, s) * excitement * 3.0
		var x := floorf(p[0])
		var y := floorf(p[1] - jump)
		draw_rect(Rect2(x, y + 4, 4, 5), p[2])
		draw_rect(Rect2(x + 1, y + 1, 3, 3), p[3])
		if p[5] < 3:
			draw_rect(Rect2(x, y, 4, 1), hat_cols[p[5]])
		if excitement > 0.6 and s > 0.2:
			draw_rect(Rect2(x - 1, y + 1, 1, 3), p[3])
			draw_rect(Rect2(x + 4, y + 1, 1, 3), p[3])
