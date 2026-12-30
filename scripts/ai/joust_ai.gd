class_name JoustAI
extends KnightController
## CPU jouster. Reads only what a human can see (distance, closing speed, how it is
## changing) and commits to one action per pass, with human-like timing error.

var joust  # RoyalJoust
var slot: int = 0
var prof: AiProfile
var rng := RandomNumberGenerator.new()

var _pass_id: int = -1
var _choice: String = ""
var _offset: float = 0.0
var _done: bool = false
var _prev_speed: float = 0.0
var _accel_est: float = 0.0


func _init(j, s: int, p: AiProfile) -> void:
	joust = j
	slot = s
	prof = p
	rng.randomize()


func update(delta: float) -> void:
	clear()
	if not joust.is_riding(slot):
		return
	if joust.pass_id != _pass_id:
		_new_pass()
	if _done or joust.phase != "charge":
		return
	var v: float = joust.current_speed
	if delta > 0.0:
		_accel_est = lerpf(_accel_est, (v - _prev_speed) / delta, 0.3)
	_prev_speed = v
	var gap: float = joust.gap_to_impact()
	if gap <= 0.0:
		return
	# Estimated time until the clash from what is visible right now.
	var closing := 2.0 * v
	var acc := 2.0 * maxf(_accel_est, 0.0)
	var tti := gap / maxf(closing, 1.0)
	if acc > 1.0:
		tti = (-closing + sqrt(closing * closing + 2.0 * acc * gap)) / acc
	var lead := RoyalJoust.ATTACK_SWEET if _choice == "attack" else RoyalJoust.BLOCK_SWEET
	if tti <= lead + _offset:
		_done = true
		if _choice == "attack":
			attack_pressed = true
			attack = true
		else:
			block_pressed = true
			block = true


func _new_pass() -> void:
	_pass_id = joust.pass_id
	_done = false
	_accel_est = 0.0
	_prev_speed = joust.current_speed
	# Aggressive knights lance more; defensive ones like their shield.
	var attack_bias := 0.45 + 0.45 * prof.aggression - 0.25 * (prof.block_chance - 0.3)
	var opp_points: int = joust.opponent_pass_wins(slot)
	if opp_points >= 1:
		attack_bias += 0.1  # behind: take the risk
	_choice = "attack" if rng.randf() < clampf(attack_bias, 0.25, 0.9) else "block"
	_offset = rng.randfn(0.0, prof.timing_error)
	if rng.randf() < prof.mistake_chance:
		_offset += rng.randf_range(0.18, 0.4)  # nervous early press
	elif rng.randf() < prof.mistake_chance * 0.5:
		_offset -= rng.randf_range(0.12, 0.3)  # dozed off
