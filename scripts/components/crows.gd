class_name Crows
extends Node2D
## Ambient crows of Crownhaven: some perch, some fly across. Big impacts scare perched
## crows into the air (with the occasional comedic caw). Purely cosmetic.

var _perched: Array = []  # {sprite, home}
var _flying: Array = []   # {sprite, vel, t}
var _t: float = 0.0
var _next_flyby: float = 4.0


func add_perch(pos: Vector2, flip: bool = false) -> void:
	var s := Art.sprite("crow_perch")
	s.position = pos.floor()
	s.flip_h = flip
	add_child(s)
	_perched.append({"sprite": s, "home": pos, "t": randf() * 5.0})


func scare(origin: Vector2, radius: float = 9999.0) -> void:
	var scattered := false
	for i in range(_perched.size() - 1, -1, -1):
		var c: Dictionary = _perched[i]
		var s: Sprite2D = c["sprite"]
		if s.position.distance_to(origin) <= radius:
			_spawn_flyer(s.position, Vector2(randf_range(-90, 90), randf_range(-110, -60)))
			s.queue_free()
			_perched.remove_at(i)
			scattered = true
	if scattered and randf() < 0.6:
		Sound.play("caw2" if randf() < 0.5 else "caw", -6.0)


func _spawn_flyer(pos: Vector2, vel: Vector2) -> void:
	var s := Art.sprite("crow_fly", 2)
	s.position = pos
	s.flip_h = vel.x < 0
	add_child(s)
	_flying.append({"sprite": s, "vel": vel, "t": randf()})


func _process(delta: float) -> void:
	_t += delta
	_next_flyby -= delta
	if _next_flyby <= 0.0:
		_next_flyby = randf_range(6.0, 14.0)
		var left := randf() < 0.5
		_spawn_flyer(Vector2(-10 if left else 650, randf_range(20, 110)), Vector2(randf_range(40, 70) * (1 if left else -1), randf_range(-6, 6)))
	for c in _perched:
		var s: Sprite2D = c["sprite"]
		c["t"] += delta
		# little head bob / hop now and then
		s.position.y = c["home"].y - (1.0 if fmod(c["t"], 3.7) < 0.15 else 0.0)
	var i := 0
	while i < _flying.size():
		var f: Dictionary = _flying[i]
		var s: Sprite2D = f["sprite"]
		f["t"] += delta
		var v: Vector2 = f["vel"]
		v.y = lerpf(v.y, 0.0, delta * 0.8)
		f["vel"] = v
		s.position += v * delta
		s.frame = int(f["t"] * 8.0) % 2
		if s.position.x < -30 or s.position.x > 670 or s.position.y < -30:
			s.queue_free()
			_flying.remove_at(i)
			continue
		i += 1
