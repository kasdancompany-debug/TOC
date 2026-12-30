class_name PixelFx
extends Node2D
## Lightweight pixel particles, flying debris (helmets, lance shards) and pop-up text.

var floor_y: float = 330.0
var _p: Array = []      # particles: [pos, vel, color, life, max_life, size, gravity, drag]
var _debris: Array = [] # {node, vel, spin, life, bounce}
var _stars: Array = []  # [pos, life, size, color]


func _ready() -> void:
	z_index = 50


func burst(pos: Vector2, count: int, colors: Array, speed_min: float, speed_max: float,
		gravity: float = 300.0, life: float = 0.6, size: int = 1, dir: Vector2 = Vector2.ZERO, spread: float = PI, drag: float = 0.0) -> void:
	for i in count:
		var a := randf() * TAU
		if dir != Vector2.ZERO:
			a = dir.angle() + randf_range(-spread, spread)
		var v := Vector2.from_angle(a) * randf_range(speed_min, speed_max)
		var l := life * randf_range(0.6, 1.2)
		_p.append([pos, v, colors[randi() % colors.size()], l, l, size, gravity, drag])


## Four-point impact star (pixel cross): the smack of a landed hit.
func star(pos: Vector2, size: float = 10.0, color: Color = Color.WHITE) -> void:
	_stars.append([pos.floor(), 0.14, size, color])


func dust(pos: Vector2, count: int = 8) -> void:
	burst(pos, count, [Color(0.86, 0.76, 0.6), Color(0.72, 0.6, 0.46), Color(0.95, 0.9, 0.8)], 20, 70, -20.0, 0.5, 2, Vector2.UP, 1.2, 2.5)


func sparks(pos: Vector2, count: int = 10) -> void:
	burst(pos, count, [Color(1, 0.95, 0.6), Color(1, 0.8, 0.2), Color.WHITE], 60, 180, 200.0, 0.3, 1)


func confetti(pos: Vector2, count: int = 60, speed: float = 220.0) -> void:
	var cols := [Color(0.9, 0.2, 0.25), Color(0.25, 0.5, 1), Color(0.2, 0.8, 0.4), Color(1, 0.85, 0.2), Color(0.75, 0.35, 0.95), Color.WHITE]
	burst(pos, count, cols, speed * 0.4, speed, 90.0, 2.6, 2, Vector2.UP, 0.9, 1.4)


func feathers(pos: Vector2, count: int = 6) -> void:
	burst(pos, count, [Color(0.1, 0.08, 0.14), Color(0.25, 0.2, 0.35)], 20, 60, 30.0, 1.2, 2, Vector2.ZERO, PI, 2.0)


func text(pos: Vector2, msg: String, color: Color = Color.WHITE, size: int = 8, rise: float = 18.0, dur: float = 0.9) -> void:
	var l := UiTheme.label(msg, size, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.size = Vector2(160, 10 * size / 8.0)
	l.position = pos - Vector2(80, 0)
	l.z_index = 60
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - rise, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, dur * 0.4).set_delay(dur * 0.6)
	t.tween_callback(l.queue_free)


func debris(tex_name: String, pos: Vector2, vel: Vector2, spin: float, life: float = 2.5, modulate_c: Color = Color.WHITE, frame: int = -1, hframes: int = 1) -> Sprite2D:
	var s := Art.sprite(tex_name, hframes)
	if frame >= 0:
		s.frame = frame
	s.position = pos
	s.modulate = modulate_c
	add_child(s)
	_debris.append({"node": s, "vel": vel, "spin": spin, "life": life, "bounces": 0})
	return s


func debris_helmet(pos: Vector2, vel: Vector2, info: PlayerInfo) -> void:
	var root := Node2D.new()
	root.position = pos
	add_child(root)
	var m := Art.sprite("helmet_metal", 8)
	m.frame = clampi(info.helmet_idx, 0, 7) if info else 0
	root.add_child(m)
	var a := Art.sprite("helmet_accent", 8)
	a.frame = m.frame
	a.modulate = info.tint() if info else Color.WHITE
	root.add_child(a)
	_debris.append({"node": root, "vel": vel, "spin": randf_range(10, 18) * signf(vel.x if vel.x != 0 else 1.0), "life": 3.0, "bounces": 0})
	Sound.play("boing", -2.0)


func _physics_process(delta: float) -> void:
	var i := 0
	while i < _p.size():
		var p: Array = _p[i]
		p[3] -= delta
		if p[3] <= 0.0:
			_p.remove_at(i)
			continue
		var v: Vector2 = p[1]
		v.y += p[6] * delta
		if p[7] > 0.0:
			v = v * maxf(0.0, 1.0 - p[7] * delta)
		p[1] = v
		p[0] = (p[0] as Vector2) + v * delta
		i += 1
	var si := 0
	while si < _stars.size():
		_stars[si][1] -= delta
		if _stars[si][1] <= 0.0:
			_stars.remove_at(si)
			continue
		si += 1
	var j := 0
	while j < _debris.size():
		var d: Dictionary = _debris[j]
		var n: Node2D = d["node"]
		d["life"] -= delta
		if d["life"] <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_debris.remove_at(j)
			continue
		var v: Vector2 = d["vel"]
		v.y += 500.0 * delta
		n.position += v * delta
		n.rotation += d["spin"] * delta
		if n.position.y > floor_y and v.y > 0.0:
			n.position.y = floor_y
			v = Vector2(v.x * 0.6, -v.y * 0.4)
			d["spin"] *= 0.5
			d["bounces"] += 1
			if d["bounces"] > 3:
				v = Vector2.ZERO
				d["spin"] = 0.0
		d["vel"] = v
		if d["life"] < 0.5:
			n.modulate.a = d["life"] / 0.5
		j += 1
	queue_redraw()


func _draw() -> void:
	for st in _stars:
		var t: float = st[1] / 0.14
		var sz: float = st[2] * (0.6 + 0.6 * (1.0 - t))
		var c: Color = st[3]
		var pos: Vector2 = st[0]
		draw_rect(Rect2(pos.x - sz, pos.y - 1, sz * 2, 3), c)
		draw_rect(Rect2(pos.x - 1, pos.y - sz, 3, sz * 2), c)
		draw_rect(Rect2(pos.x - sz * 0.45, pos.y - sz * 0.45, sz * 0.9, sz * 0.9), Color(c.r, c.g, c.b, 0.35 * t))
	for p in _p:
		var c: Color = p[2]
		if p[3] < p[4] * 0.3:
			c.a = p[3] / (p[4] * 0.3)
		var s: int = p[5]
		var pos: Vector2 = (p[0] as Vector2).floor()
		draw_rect(Rect2(pos, Vector2(s, s)), c)


func clear_all() -> void:
	_p.clear()
	for d in _debris:
		if is_instance_valid(d["node"]):
			(d["node"] as Node).queue_free()
	_debris.clear()
