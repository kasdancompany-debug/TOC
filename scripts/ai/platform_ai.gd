class_name PlatformAI
extends KnightController
## CPU brain for platform events. A small state machine that sees a slightly stale
## snapshot of the arena (its reaction time) and presses the same buttons a player would.
## Modes: "fight" (beat everyone), "crown" (grab / keep / steal the crown), "clash" (ring-outs).

var arena  # PlatformArena
var slot: int
var prof: AiProfile
var mode: String
var rng := RandomNumberGenerator.new()

var _think: float = 0.0
var _target_pos: Vector2 = Vector2.ZERO
var _target: Knight = null
var _intent: String = "chase"
var _hold_block: float = 0.0
var _hold_jump: float = 0.0
var _confused: float = 0.0
var _wander_dir: float = 1.0
var _attack_delay: float = -1.0
var _stuck_t: float = 0.0
var _last_x: float = 0.0


func _init(a, s: int, p: AiProfile, m: String) -> void:
	arena = a
	slot = s
	prof = p
	mode = m
	rng.randomize()
	_think = rng.randf_range(0.0, 0.3)


func me() -> Knight:
	return arena.by_slot.get(slot)


func update(delta: float) -> void:
	clear()
	var k := me()
	if k == null or not k.is_alive():
		return
	_think -= delta
	if _think <= 0.0:
		_think = prof.reaction_time * rng.randf_range(0.7, 1.3)
		_decide(k)
	_steer(k, delta)


func _decide(k: Knight) -> void:
	if rng.randf() < prof.mistake_chance * 0.3:
		_confused = rng.randf_range(0.2, 0.45)
		_wander_dir = -1.0 if rng.randf() < 0.5 else 1.0
	_target = _pick_target(k)
	_intent = "chase"
	if mode == "crown":
		var c = arena.crown_state()
		if c["holder"] == slot:
			_intent = "flee"
		elif c["holder"] < 0:
			_intent = "crown"
			_target_pos = c["pos"]
	if _target and _intent == "chase":
		_target_pos = _target.global_position
		# cautious knights back off when hurt
		var hurt := (k.damage_mode == Knight.DamageMode.HP and k.hp <= 1) or (k.damage_mode == Knight.DamageMode.PERCENT and k.percent > 90.0)
		if hurt and prof.aggression < 0.4 and rng.randf() < 0.6:
			_intent = "flee"
	if _intent == "flee" and _target == null:
		_target = _nearest_enemy(k)
	# defensive reaction: an enemy close by and facing us -> maybe raise the shield
	var threat := _nearest_enemy(k)
	if threat and threat.global_position.distance_to(k.global_position) < 50.0 and signi(k.global_position.x - threat.global_position.x) == threat.facing:
		var chance := prof.block_chance * (1.6 if threat.state == Knight.S.ATTACK else 0.6)
		if rng.randf() < chance and k.stamina > 0.4:
			_hold_block = rng.randf_range(0.2, 0.45)


func _pick_target(k: Knight) -> Knight:
	if mode == "crown":
		var c = arena.crown_state()
		if c["holder"] >= 0 and c["holder"] != slot:
			return arena.by_slot[c["holder"]]
	var best: Knight = null
	var best_score := INF
	for o in arena.knights:
		var kn: Knight = o
		if kn == k or not kn.is_alive():
			continue
		var d := kn.global_position.distance_to(k.global_position)
		# aggressive knights hunt the weakest; others the closest
		if prof.aggression > 0.7:
			d -= (60.0 if kn.hp <= 1 else 0.0) + kn.percent * 0.4
		if d < best_score:
			best_score = d
			best = kn
	return best


func _nearest_enemy(k: Knight) -> Knight:
	var best: Knight = null
	var bd := INF
	for o in arena.knights:
		var kn: Knight = o
		if kn == k or not kn.is_alive():
			continue
		var d := kn.global_position.distance_to(k.global_position)
		if d < bd:
			bd = d
			best = kn
	return best


func _steer(k: Knight, delta: float) -> void:
	var pos := k.global_position
	var goal := _target_pos
	if _intent == "flee" and _target:
		goal = pos + (pos - _target.global_position).normalized() * 120.0
		goal.x = clampf(goal.x, 40.0, 600.0)
		if absf(goal.x - pos.x) < 20.0:
			goal.x = 600.0 if pos.x < 320 else 40.0  # cornered: run the other way
	var dx := goal.x - pos.x
	var dy := goal.y - pos.y
	var dir := signf(dx)
	if _confused > 0.0:
		_confused -= delta
		dir = _wander_dir
	var close_x := absf(dx) < 24.0
	if _intent == "chase" and _target and close_x and absf(dy) < 26.0:
		dir = 0.0
		# face the target before swinging
		if signi(_target.global_position.x - pos.x) != k.facing:
			move.x = signf(_target.global_position.x - pos.x) * 0.4
	else:
		move.x = dir

	# don't walk off ledges into pits (careful knights more so)
	if move.x != 0.0 and k.is_on_floor():
		var ahead := pos + Vector2(move.x * 20.0, -4.0)
		var g: float = arena.ground_below(ahead, 260.0)
		if g == INF and rng.randf() < prof.hazard_care:
			var across: float = arena.ground_below(pos + Vector2(move.x * 90.0, -70.0), 300.0)
			if across != INF and across < pos.y + 30.0:
				_hold_jump = 0.22  # leap across the gap
				jump_pressed = true
			else:
				move.x = 0.0
	if arena.has_method("is_hazard_near") and arena.is_hazard_near(pos + Vector2(move.x * 18.0, 0)) and rng.randf() < prof.hazard_care:
		_hold_jump = 0.2
		jump_pressed = true

	# climbing / dropping
	if k.is_on_floor():
		if dy < -36.0 and absf(dx) < 130.0 and rng.randf() < 0.25:
			jump_pressed = true
			_hold_jump = 0.3
		elif dy > 40.0 and absf(dx) < 70.0 and rng.randf() < 0.2:
			move.y = 1.0
			jump_pressed = true
		if k.is_on_wall() and move.x != 0.0:
			jump_pressed = true
			_hold_jump = 0.3
	else:
		# recovery: falling with no ground below -> steer to land and use the air jump
		var below: float = arena.ground_below(pos, 400.0)
		if below == INF and k.velocity.y > 0.0:
			var home := Vector2(320, pos.y)
			if arena.has_method("safe_point"):
				home = arena.safe_point(pos)
			move.x = signf(home.x - pos.x)
			if rng.randf() < 0.3 + prof.hazard_care * 0.5:
				jump_pressed = true
				_hold_jump = 0.3
		elif dy < -28.0 and k.velocity.y > -40.0 and rng.randf() < 0.08:
			jump_pressed = true
			_hold_jump = 0.25
	# stuck detection: hop
	if absf(pos.x - _last_x) < 0.5 and move.x != 0.0:
		_stuck_t += delta
		if _stuck_t > 0.5:
			jump_pressed = true
			_hold_jump = 0.3
			_stuck_t = 0.0
	else:
		_stuck_t = 0.0
	_last_x = pos.x
	if _hold_jump > 0.0:
		_hold_jump -= delta
		jump = true

	# combat
	if _hold_block > 0.0:
		_hold_block -= delta
		block = true
		move.x = 0.0
		if _target and _target.is_blocking() and rng.randf() < 0.05 + prof.aggression * 0.1:
			attack_pressed = true  # shield bash a turtle
		return
	var foe := _target if _intent == "chase" else _nearest_enemy(k)
	if foe == null or k.state != Knight.S.NORMAL:
		return
	var fd := foe.global_position - pos
	var in_reach := absf(fd.x) < 32.0 and absf(fd.y) < 22.0
	var above := absf(fd.x) < 18.0 and fd.y < -20.0 and fd.y > -58.0
	var below_me := absf(fd.x) < 16.0 and fd.y > 10.0 and not k.is_on_floor()
	if in_reach or above or below_me:
		if _attack_delay < 0.0:
			_attack_delay = prof.reaction_time * rng.randf_range(0.3, 1.0) * lerpf(1.4, 0.6, prof.aggression)
		_attack_delay -= delta
		if _attack_delay <= 0.0:
			_attack_delay = -1.0
			if foe.is_blocking() and in_reach and rng.randf() < 0.4 + prof.skill * 0.4:
				block = true
				attack_pressed = true  # block + attack = bash
				return
			if above:
				move.y = -1.0
			elif below_me:
				move.y = 1.0
			else:
				move.x = signf(fd.x) * 0.3
			if rng.randf() > prof.mistake_chance * 0.5:
				attack_pressed = true
	else:
		_attack_delay = -1.0
		# reckless knights swing at the air now and then
		if rng.randf() < prof.mistake_chance * 0.02:
			attack_pressed = true
