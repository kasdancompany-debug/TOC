class_name ArcheryAI
extends KnightController
## CPU archer: picks a valuable target, predicts where it will be (from its visible
## velocity), searches for a launch angle, then turns the bow at the same speed a human
## can and looses when lined up. Accuracy and choices depend on its profile.

var game  # KingsArchery
var slot: int
var prof: AiProfile
var rng := RandomNumberGenerator.new()
var _think: float = 0.0
var _want: float = -90.0
var _has_aim: bool = false


func _init(g, s: int, p: AiProfile) -> void:
	game = g
	slot = s
	prof = p
	rng.randomize()


func update(delta: float) -> void:
	clear()
	if not game.can_shoot(slot):
		return
	_think -= delta
	if _think <= 0.0:
		_think = prof.reaction_time * rng.randf_range(0.8, 1.4)
		_plan()
	if not _has_aim:
		return
	var a: Dictionary = game.archers[slot]
	var cur: float = a["angle"]
	var diff := _want - cur
	if absf(diff) > 1.5:
		move.x = clampf(diff / 6.0, -1.0, 1.0)
	elif float(a["cd"]) <= 0.0:
		attack_pressed = true
		attack = true
		_has_aim = false
		_think = minf(_think, 0.15)


func _plan() -> void:
	var a: Dictionary = game.archers[slot]
	var origin: Vector2 = a["pos"]
	var best = null
	var best_score := -INF
	for t in game.targets:
		var kind: String = t["kind"]
		var value: float = {"standard": 1.0, "moving": 2.0, "gold": 5.0, "penalty": -3.0}[kind]
		# careless knights occasionally go for the King's portrait
		if kind == "penalty" and rng.randf() > prof.mistake_chance * 0.4:
			continue
		var d := (t["pos"] as Vector2).distance_to(origin)
		var sc: float = value * 100.0 - d * 0.4 + rng.randf_range(0, 30)
		if sc > best_score:
			best_score = sc
			best = t
	if best == null:
		_has_aim = false
		return
	var ang := _solve(origin, best["pos"], best["vel"])
	if is_nan(ang):
		_has_aim = false
		return
	_want = clampf(ang + rad_to_deg(rng.randfn(0.0, prof.aim_error)), -172.0, -8.0)
	_has_aim = true


## Brute-force search over launch angles using the visible target velocity.
func _solve(origin: Vector2, tpos: Vector2, tvel: Vector2) -> float:
	var best_ang := NAN
	var best_err := 14.0
	var deg := -170.0
	while deg <= -10.0:
		var v := Vector2.from_angle(deg_to_rad(deg)) * KingsArchery.ARROW_SPEED
		var p := origin + Vector2.from_angle(deg_to_rad(deg)) * 10.0
		var t := 0.0
		var dt := 0.02
		while t < 1.6:
			v.y += KingsArchery.ARROW_GRAVITY * dt
			p += v * dt
			t += dt
			var tp := tpos + tvel * (t + prof.reaction_time * 0.5)
			var e := p.distance_to(tp)
			if e < best_err:
				best_err = e
				best_ang = deg
			if p.y > 330.0:
				break
		deg += 2.0
	return best_ang
