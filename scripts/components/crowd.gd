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
	var k := Color(0.1, 0.06, 0.12)
	var hat_cols := [Color(0.1, 0.08, 0.14), Color(0.75, 0.14, 0.2), Color(0.95, 0.75, 0.2), Color(0.35, 0.22, 0.14)]
	for p in people:
		var speed := 3.0 + excitement * 9.0
		var s := sin(_t * speed + p[4])
		var jump := 0.0
		if excitement > 0.35:
			jump = roundf(maxf(0.0, s) * excitement * 3.0)
		var x := floorf(p[0])
		var y := floorf(p[1] - jump)
		var body: Color = p[2]
		var skin: Color = p[3]
		# outline, tunic with a shaded side, head
		draw_rect(Rect2(x - 1, y + 4, 7, 8), k)
		draw_rect(Rect2(x, y + 5, 5, 6), body)
		draw_rect(Rect2(x + 3, y + 5, 2, 6), body.darkened(0.25))
		draw_rect(Rect2(x, y, 5, 5), k)
		draw_rect(Rect2(x + 1, y + 1, 3, 4), skin)
		var hat: int = p[5]
		if hat < 4:
			draw_rect(Rect2(x, y, 5, 2), hat_cols[hat])
		var cheering := excitement > 0.55 and s > -0.2
		if cheering:
			draw_rect(Rect2(x - 1, y + 1, 1, 4), skin)
			draw_rect(Rect2(x + 5, y + 1, 1, 4), skin)
			if hat == 5:
				# waving a pennant
				draw_rect(Rect2(x + 5, y - 5, 1, 6), Color(0.4, 0.26, 0.14))
				draw_rect(Rect2(x + 6, y - 5, 4, 3), body.lightened(0.2))
		else:
			draw_rect(Rect2(x - 1, y + 6, 1, 3), skin.darkened(0.1))
