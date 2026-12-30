class_name Knight
extends CharacterBody2D
## The platform knight used by Knight Fight, Capture the Crown and Castle Clash.
## Driven entirely by a KnightController, so humans and CPUs follow identical rules.

signal knocked_out(knight: Knight)

enum S { NORMAL, ATTACK, BLOCK, HITSTUN, KO, OUT }
enum DamageMode { HP, PERCENT, STUN }

const LAYER_WORLD := 1
const LAYER_KNIGHT := 2
const LAYER_ONEWAY := 4
const HURT := Rect2(-7, -30, 14, 30)
const BOXES := {
	"side": Rect2(4, -31, 30, 23),
	"up": Rect2(-15, -60, 30, 32),
	"down": Rect2(-10, -8, 20, 20),
	"bash": Rect2(4, -29, 19, 27),
}

var info: PlayerInfo
var ctrl: KnightController
var stats: KnightStats
var visual: KnightVisual
var arena  # PlatformArena
var damage_mode: int = DamageMode.HP

var state: int = S.NORMAL
var facing: int = 1
var hp: int = 3
var max_hp: int = 3
var lives: int = 2
var percent: float = 0.0
var stamina: float = 1.0
var invuln: float = 0.0
var stun: float = 0.0
var speed_mult: float = 1.0
var holding_crown: bool = false
var float_time: float = 0.0

var attack_kind: String = ""
var attack_t: float = 0.0
var attack_id: int = 0
var hit_list: Array = []
var _timing: Vector3
var _cooldown: float = 0.0
var _coyote: float = 0.0
var _buffer: float = 0.0
var _air_jumps: int = 0
var _was_floor: bool = true
var _drop_t: float = 0.0
var _ko_t: float = 0.0
var _blink: float = 0.0
var last_hit_by: int = -1
var last_hit_time: float = -99.0
var _bar: Node2D
var _slash: Node2D
var _shadow: Node2D
var _dust_t: float = 0.0
var _fall_speed: float = 0.0


func setup(p: PlayerInfo, c: KnightController, st: KnightStats, mode: int) -> void:
	info = p
	ctrl = c
	stats = st
	damage_mode = mode
	collision_layer = LAYER_KNIGHT
	collision_mask = LAYER_WORLD | LAYER_ONEWAY
	floor_snap_length = 4.0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(12, 26)
	shape.shape = r
	shape.position = Vector2(0, -13)
	add_child(shape)
	_shadow = Node2D.new()
	_shadow.z_index = -1
	_shadow.draw.connect(_draw_shadow)
	add_child(_shadow)
	visual = KnightVisual.new()
	add_child(visual)
	visual.setup(p, true)
	_bar = Node2D.new()
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_slash = Node2D.new()
	_slash.z_index = 2
	_slash.draw.connect(_draw_slash)
	add_child(_slash)


func is_alive() -> bool:
	return state != S.KO and state != S.OUT


func hurt_box() -> Rect2:
	return Rect2(global_position + HURT.position, HURT.size)


func attack_box() -> Rect2:
	if state != S.ATTACK or attack_kind == "":
		return Rect2()
	if attack_t < _timing.x or attack_t > _timing.x + _timing.y:
		return Rect2()
	var b: Rect2 = BOXES[attack_kind]
	if facing < 0:
		b = Rect2(-b.position.x - b.size.x, b.position.y, b.size.x, b.size.y)
	return Rect2(global_position + b.position, b.size)


func is_blocking() -> bool:
	return state == S.BLOCK


func step(delta: float) -> void:
	if state == S.OUT:
		return
	if state == S.KO:
		_step_ko(delta)
		return
	var c := ctrl
	var on_floor := is_on_floor()
	invuln = maxf(0.0, invuln - delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	_drop_t = maxf(0.0, _drop_t - delta)
	if _drop_t <= 0.0:
		collision_mask = LAYER_WORLD | LAYER_ONEWAY
	if on_floor:
		_coyote = stats.coyote_time
		_air_jumps = stats.air_jumps
	else:
		_coyote -= delta
	_buffer = stats.jump_buffer if c.jump_pressed else _buffer - delta
	if state != S.BLOCK:
		stamina = minf(1.0, stamina + stats.block_regen * delta)

	var control := 1.0
	match state:
		S.NORMAL:
			if c.attack_pressed and _cooldown <= 0.0:
				_start_attack(_attack_dir(c, on_floor))
			elif c.block and stamina > 0.2 and on_floor:
				state = S.BLOCK
				Sound.play("block", -12.0, 0.05, 1.3)
		S.ATTACK:
			attack_t += delta
			control = 0.35 if on_floor else 0.8
			if attack_kind == "bash" and attack_t >= _timing.x and attack_t < _timing.x + _timing.y:
				velocity.x = facing * 210.0
				control = 0.0
			if attack_kind == "down" and attack_t < _timing.x + _timing.y:
				velocity.y = maxf(velocity.y, 260.0)
				if on_floor and attack_t > _timing.x:
					attack_t = _timing.x + _timing.y  # landed: go to recovery
					arena.fx.dust(global_position, 6)
			if attack_t >= _timing.x + _timing.y + _timing.z:
				state = S.NORMAL
				_cooldown = stats.attack_cooldown
		S.BLOCK:
			control = 0.0
			stamina -= stats.block_drain * delta
			if stamina <= 0.0:
				_guard_break()
			elif c.attack_pressed:
				_start_attack("bash")
			elif not c.block:
				state = S.NORMAL
		S.HITSTUN:
			control = 0.0
			stun -= delta
			visual.rig.rotation += facing * -14.0 * delta if not on_floor else 0.0
			if stun <= 0.0 and (on_floor or stun < -0.25):
				state = S.NORMAL
				visual.rig.rotation = 0.0

	# horizontal movement
	if float_time > 0.0:
		float_time -= delta
		velocity = Vector2.ZERO
		if absf(c.move.x) > 0.3 or c.jump_pressed:
			float_time = 0.0
	var target := c.move.x * stats.run_speed * speed_mult * control
	if control > 0.0:
		var acc := stats.ground_accel if on_floor else stats.air_accel
		if absf(target) < 1.0 and on_floor:
			acc = stats.ground_friction
		velocity.x = move_toward(velocity.x, target, acc * delta)
		if state == S.NORMAL and absf(c.move.x) > 0.25:
			facing = 1 if c.move.x > 0 else -1
	elif on_floor and state != S.ATTACK:
		velocity.x = move_toward(velocity.x, 0.0, stats.ground_friction * 0.5 * delta)

	# jumping (normal state only, so attacks and blocks are a commitment)
	if _buffer > 0.0 and state == S.NORMAL:
		if c.move.y > 0.6 and on_floor and _on_oneway():
			_drop_t = 0.22
			collision_mask = LAYER_WORLD
			_buffer = 0.0
			position.y += 2
		elif _coyote > 0.0:
			velocity.y = stats.jump_velocity
			_coyote = 0.0
			_buffer = 0.0
			Sound.play("jump", -6.0)
			arena.fx.dust(global_position, 4)
		elif _air_jumps > 0:
			_air_jumps -= 1
			velocity.y = stats.air_jump_velocity
			_buffer = 0.0
			Sound.play("jump", -6.0, 0.05, 1.25)
			arena.fx.burst(global_position, 6, [Color(1, 1, 1, 0.8)], 30, 60, 0.0, 0.25, 1, Vector2.DOWN, 0.8)

	# gravity with snappy fall and variable jump height
	if float_time <= 0.0:
		var g := stats.gravity
		if velocity.y > 0.0:
			g *= stats.fall_multiplier
		elif not c.jump and state != S.HITSTUN:
			g *= stats.low_jump_multiplier
		velocity.y = minf(velocity.y + g * delta, stats.max_fall if state != S.HITSTUN else 700.0)

	if not on_floor:
		_fall_speed = maxf(_fall_speed, velocity.y)
	move_and_slide()
	var now_floor := is_on_floor()
	if now_floor and not _was_floor:
		var heavy := _fall_speed > 380.0
		arena.fx.dust(global_position, 9 if heavy else 5)
		if heavy:
			arena.fx.ring(global_position + Vector2(0, -1), 14.0, Color(1, 1, 1, 0.5), 0.18, 1.0)
		Sound.play("land", -6.0 if heavy else -10.0)
		visual.land_squash(_fall_speed / 380.0)
		_fall_speed = 0.0
	_was_floor = now_floor
	# running dust puffs and launch trails
	if now_floor and absf(velocity.x) > stats.run_speed * 0.8 and state == S.NORMAL:
		_dust_t -= delta
		if _dust_t <= 0.0:
			_dust_t = 0.16
			arena.fx.burst(global_position + Vector2(-facing * 5, 0), 2, [Color(0.9, 0.85, 0.75, 0.8)], 10, 30, -10.0, 0.3, 2, Vector2(-facing, -0.5), 0.5, 2.0)
	if state == S.HITSTUN and velocity.length() > 260.0:
		arena.fx.trail(global_position, info.ui_color())
	_shadow.queue_redraw()
	_update_visual(delta)


func _on_oneway() -> bool:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var body := col.get_collider()
		if body is CollisionObject2D and ((body as CollisionObject2D).collision_layer & LAYER_ONEWAY) != 0:
			return true
	return false


func _attack_dir(c: KnightController, on_floor: bool) -> String:
	if c.move.y < -0.5:
		return "up"
	if c.move.y > 0.5 and not on_floor:
		return "down"
	return "side"


func _start_attack(kind: String) -> void:
	state = S.ATTACK
	attack_kind = kind
	attack_t = 0.0
	attack_id += 1
	hit_list.clear()
	match kind:
		"side":
			_timing = stats.side_timing
		"up":
			_timing = stats.up_timing
		"down":
			_timing = stats.down_timing
		"bash":
			_timing = stats.bash_timing
	Sound.play("swing" if kind != "bash" else "block", -4.0, 0.08)
	visual.lunge()
	if kind == "side" and is_on_floor():
		velocity.x += facing * 70.0


func _guard_break() -> void:
	state = S.HITSTUN
	stun = stats.guard_break_stun
	stamina = 0.0
	arena.fx.sparks(global_position + Vector2(facing * 6, -12), 12)
	arena.fx.text(global_position + Vector2(0, -40), "GUARD BROKEN!", Color(1, 0.6, 0.3))
	Sound.play("clang", 0.0, 0.05, 0.7)


## Called by Combat when an attack connects. Returns "hit", "blocked" or "ignored".
func receive_hit(attacker: Knight, kind: String) -> String:
	if not is_alive() or invuln > 0.0:
		return "ignored"
	var dir := 1 if global_position.x >= attacker.global_position.x else -1
	var frontal := signi(attacker.global_position.x - global_position.x) == facing or absf(attacker.global_position.x - global_position.x) < 2.0
	if state == S.BLOCK and frontal and kind != "down":
		if kind == "bash":
			_guard_break()
			velocity = Vector2(dir * 200.0, -120.0)
			return "hit"
		stamina -= stats.block_hit_cost
		velocity.x = dir * 90.0
		attacker.velocity.x = -dir * 140.0
		if stamina <= 0.0:
			_guard_break()
		return "blocked"
	last_hit_by = attacker.info.slot
	last_hit_time = arena.elapsed
	var kb: Vector2
	match kind:
		"up":
			kb = stats.up_knockback
		"down":
			kb = stats.down_knockback
		"bash":
			kb = stats.bash_knockback
		_:
			kb = stats.side_knockback
	var mult := 1.0
	var lethal := false
	match damage_mode:
		DamageMode.HP:
			if kind != "bash":
				hp -= 1
			lethal = hp <= 0
			if lethal:
				mult = 1.8
		DamageMode.PERCENT:
			mult = 0.7 + percent / 55.0
			percent += stats.percent_per_bash if kind == "bash" else stats.percent_per_hit
		DamageMode.STUN:
			mult = 1.0
	velocity = Vector2(dir * kb.x * mult, kb.y * minf(mult, 1.6))
	facing = -dir
	state = S.HITSTUN
	stun = stats.hitstun + (percent / 500.0 if damage_mode == DamageMode.PERCENT else 0.0)
	if kind == "bash":
		stun += 0.2
	match damage_mode:
		DamageMode.HP:
			invuln = stats.invuln_hp
		DamageMode.PERCENT:
			invuln = 0.12
		DamageMode.STUN:
			invuln = 0.45
	visual.flash(0.08)
	visual.jitter(0.14)
	if lethal:
		knock_out(velocity)
	return "hit"


## Environmental damage (spikes, cannonballs). Same rules for everyone.
func hazard_hit(kb: Vector2, damage: int = 1) -> void:
	if not is_alive() or invuln > 0.0:
		return
	velocity = kb
	state = S.HITSTUN
	stun = 0.25
	visual.flash(0.08)
	match damage_mode:
		DamageMode.HP:
			hp -= damage
			invuln = stats.invuln_hp
			if hp <= 0:
				knock_out(Vector2(kb.x, -320))
		DamageMode.PERCENT:
			percent += 10.0 * damage
			invuln = 0.3
		DamageMode.STUN:
			invuln = 0.5


## Knocked out (HP mode) or fell (handled by arena). Tumbles away, helmet flies.
func knock_out(launch: Vector2) -> void:
	state = S.KO
	_ko_t = 0.0
	velocity = launch
	collision_mask = 0
	visual.pop_helmet(arena.fx, Vector2(launch.x * 0.5, -300))
	arena.fx.explosion(global_position + Vector2(0, -14), 1.3, info.ui_color())
	knocked_out.emit(self)


func _step_ko(delta: float) -> void:
	_ko_t += delta
	velocity.y += 900.0 * delta
	position += velocity * delta
	visual.rig.rotation += signf(velocity.x if velocity.x != 0 else 1.0) * 12.0 * delta
	visual.modulate.a = clampf(1.6 - _ko_t, 0.0, 1.0)
	if _ko_t > 1.4:
		visible = false


func respawn(pos: Vector2, invuln_time: float = 1.6) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	state = S.NORMAL
	visible = true
	collision_mask = LAYER_WORLD | LAYER_ONEWAY
	hp = max_hp
	percent = 0.0
	stamina = 1.0
	invuln = invuln_time
	float_time = 1.0
	visual.modulate.a = 1.0
	visual.reset_pose()
	visual.restore_helmet()
	arena.fx.burst(pos + Vector2(0, -10), 16, [UiTheme.GOLD, Color.WHITE], 30, 90, 0.0, 0.5, 1)


func eliminate() -> void:
	state = S.OUT
	visible = false
	collision_layer = 0
	collision_mask = 0


func _update_visual(delta: float) -> void:
	visual.set_facing(facing)
	if state != S.HITSTUN:
		visual.rig.rotation = 0.0
	# sword & shield poses per state
	var sword := 35.0
	var shield := KnightVisual.SHIELD_REST
	if state == S.ATTACK:
		var w := _timing.x
		var a := _timing.y
		match attack_kind:
			"side":
				sword = -75.0 if attack_t < w else (105.0 if attack_t < w + a else lerpf(105.0, 35.0, (attack_t - w - a) / _timing.z))
			"up":
				sword = 140.0 if attack_t < w else (-35.0 if attack_t < w + a else lerpf(-35.0, 35.0, (attack_t - w - a) / _timing.z))
			"down":
				sword = 180.0
			"bash":
				sword = 70.0
				shield = Vector2(4, -13) if attack_t < w else Vector2(12, -13)
	elif state == S.BLOCK:
		sword = 80.0
		shield = Vector2(8, -14)
	elif state == S.HITSTUN:
		sword = 150.0
	visual.sword_angle = sword
	visual.shield_pos = shield
	visual.sword_pivot.z_index = 1 if state == S.ATTACK else -1
	visual.animate(delta, velocity, is_on_floor())
	# invulnerability blink
	if invuln > 0.0 and is_alive():
		_blink += delta
		visual.visible = fmod(_blink, 0.12) < 0.07
	else:
		visual.visible = true
	_bar.queue_redraw()
	_slash.queue_redraw()


## Bright swoosh during the active frames so every attack reads clearly.
func _draw_slash() -> void:
	if state != S.ATTACK or attack_kind == "" or attack_t < _timing.x or attack_t > _timing.x + _timing.y + 0.04:
		return
	var col := Color(1, 1, 1, 0.9)
	var tint := info.ui_color()
	var f := float(facing)
	match attack_kind:
		"side":
			for i in 14:
				var a := deg_to_rad(-70.0 + i * 10.0)
				var p := Vector2(6 * f, -18) + Vector2(cos(a) * f, sin(a)) * 22.0
				_slash.draw_rect(Rect2(p.floor(), Vector2(2, 2)), col if i % 3 != 0 else tint)
				_slash.draw_rect(Rect2((p * 0.86 + Vector2(6 * f, -18) * 0.14).floor(), Vector2(1, 1)), tint)
		"up":
			for i in 14:
				var a := deg_to_rad(-160.0 + i * 10.0)
				var p := Vector2(0, -26) + Vector2(cos(a), sin(a)) * 22.0
				_slash.draw_rect(Rect2(p.floor(), Vector2(2, 2)), col if i % 3 != 0 else tint)
		"down":
			for i in 6:
				_slash.draw_rect(Rect2(Vector2(-1, -30 + i * 6), Vector2(2, 4)), col)
				_slash.draw_rect(Rect2(Vector2(-5 + (i % 2) * 9, -26 + i * 5), Vector2(1, 3)), tint)
		"bash":
			for i in 4:
				_slash.draw_rect(Rect2(Vector2((-14 - i * 5) * f, -24 + i * 6), Vector2(8 * f, 1)).abs(), col)


## Ground shadow that shrinks with height so jumps read clearly.
func _draw_shadow() -> void:
	if not is_alive() or not visible:
		return
	var g: float = arena.ground_below(global_position + Vector2(0, -2), 160.0)
	if g == INF:
		return
	var h := g - global_position.y
	var w := clampf(12.0 - h * 0.06, 4.0, 12.0)
	_shadow.draw_rect(Rect2(-w, h - 1, w * 2, 2), Color(0, 0, 0, clampf(0.35 - h * 0.002, 0.1, 0.35)))
	_shadow.draw_rect(Rect2(-w + 2, h - 2, w * 2 - 4, 1), Color(0, 0, 0, clampf(0.25 - h * 0.002, 0.05, 0.25)))


func _draw_bar() -> void:
	if stamina < 0.99 and is_alive():
		_bar.draw_rect(Rect2(-9, 3, 18, 3), Color(0.1, 0.06, 0.14))
		_bar.draw_rect(Rect2(-8, 4, roundf(16.0 * maxf(stamina, 0.0)), 1), Color(0.4, 0.7, 1.0) if stamina > 0.2 else Color(1, 0.4, 0.3))
