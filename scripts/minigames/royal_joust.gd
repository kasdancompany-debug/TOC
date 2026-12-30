class_name RoyalJoust
extends MinigameBase
## ROYAL JOUST - the signature event.
## Horses accelerate automatically (a different, unpredictable profile every pass).
## Each rider commits to ONE action per pass:
##   ATTACK: lance lowers (wind-up), is level for a short window, then rises (exposed).
##   BLOCK : shield rises, holds briefly, then droops (exposed).
## Perfect strike beats a sloppy block; a perfect block (PARRY) beats any strike;
## committing too early leaves you wide open to being unhorsed.
## Formats: 2 knights = one bout, 3 = round robin, 4 = semis + 3rd place + final.
## A bout is best of three passes; an unhorsing wins it outright.

const START_X := 52.0
const D_IMPACT := 60.0
const LANE_Y := [300.0, 334.0]
const ATTACK_WINDUP := 0.15
const ATTACK_ACTIVE := 0.22
const ATTACK_SWEET := 0.26
const ATTACK_PERFECT := 0.045
const BLOCK_RAISE := 0.08
const BLOCK_HOLD := 0.34
const BLOCK_SWEET := 0.17
const BLOCK_PERFECT := 0.06
const LANCE_LOW := [24.0, -22.0]

var bouts: Array = []
var bout_idx: int = -1
var bout_results: Array = []
var riders: Array = []          # JoustRider per lane
var cur: Array = []             # slots riding, by lane
var pass_wins: Dictionary = {}
var pass_num: int = 0
var pass_id: int = 0
var phase: String = "idle"
var phase_t: float = 0.0
var current_speed: float = 0.0
var accel: float = 0.0
var vmax: float = 0.0
var dist: float = 0.0
var impacted: bool = false
var act: Dictionary = {}
var pass_t: float = 0.0
var accuracy: Dictionary = {}
var rr_wins: Dictionary = {}
var rr_diff: Dictionary = {}
var falling: Array = []
var spectators: Dictionary = {}
var eliminated: Dictionary = {}
var bout_over: bool = false
var bout_winner: int = -1
var press_marks: Array = []     # [gap, color]
var start_gap: float = 1.0
var meter: Node2D
var bout_label: OutlineText
var pips: OutlineText
var plate: Panel
var _gallop_t: float = 0.0
var _rankings: Array = []


func build() -> void:
	title_text = "ROYAL JOUST"
	start_line = "LET THE JOUST COMMENCE!"
	use_timer = false
	round_time = 600.0
	add_background("bg_joust", "clouds_day")
	crowd = Crowd.new()
	crowd.z_index = -50
	crowd.setup([Rect2(2, 172, 246, 64), Rect2(392, 172, 246, 64)], 1.0, 11)
	world.add_child(crowd)
	var king := Art.sprite("king", 1, false)
	king.position = Vector2(312, 211)
	king.z_index = -49
	world.add_child(king)
	var fence := Art.sprite("joust_fence", 1, false)
	fence.position = Vector2(0, 300)
	fence.z_index = 2
	world.add_child(fence)
	var fg := Art.sprite("joust_fg", 1, false)
	fg.position = Vector2(0, 342)
	fg.z_index = 6
	world.add_child(fg)
	# staging pavilions beside the royal box for knights waiting their turn
	for px0 in [250.0, 360.0]:
		var pav := Node2D.new()
		pav.position = Vector2(px0, 0)
		pav.z_index = -45
		pav.draw.connect(func():
			var k := Color(0.1, 0.06, 0.12)
			pav.draw_rect(Rect2(-1, 266, 32, 8), k)
			pav.draw_rect(Rect2(0, 267, 30, 6), Color(0.55, 0.34, 0.18))
			pav.draw_rect(Rect2(0, 267, 30, 1), Color(0.85, 0.6, 0.3))
			pav.draw_rect(Rect2(1, 224, 2, 43), Color(0.4, 0.24, 0.12))
			pav.draw_rect(Rect2(27, 224, 2, 43), Color(0.4, 0.24, 0.12))
			for i in 6:
				pav.draw_rect(Rect2(i * 5, 220, 5, 6), UiTheme.CRIMSON if i % 2 == 0 else UiTheme.GOLD)
				pav.draw_rect(Rect2(i * 5 + 1, 226, 3, 2), UiTheme.CRIMSON if i % 2 == 0 else UiTheme.GOLD)
			pav.draw_rect(Rect2(-1, 219, 32, 1), k))
		world.add_child(pav)
	var ui := CanvasLayer.new()
	ui.layer = 11
	add_child(ui)
	meter = Node2D.new()
	meter.draw.connect(_draw_meter)
	ui.add_child(meter)
	# dark plate under the meter holding the bout name and pass tally
	plate = Panel.new()
	plate.position = Vector2(220, 62)
	plate.size = Vector2(200, 32)
	plate.add_theme_stylebox_override("panel", UiTheme.dark_panel())
	ui.add_child(plate)
	bout_label = OutlineText.make("", 8, UiTheme.GOLD, Rect2(220, 66, 200, 10))
	ui.add_child(bout_label)
	pips = OutlineText.make("", 8, Color.WHITE, Rect2(220, 80, 200, 10))
	ui.add_child(pips)
	_plan_bouts()


func setup_decor() -> void:
	world.add_child(Ambience.new().setup("pollen"))
	fx.floor_y = 330.0
	for x in [30.0, 128.0, 210.0, 430.0, 515.0, 610.0]:
		crows.add_perch(Vector2(x, 164), randf() < 0.5)
	crows.add_perch(Vector2(352, 168), true)
	_place_spectators()


func make_ai(p: PlayerInfo) -> KnightController:
	return JoustAI.new(self, p.slot, p.ai)


func _plan_bouts() -> void:
	var order: Array = []
	for p in players:
		order.append(p.slot)
	if Game.tournament != null and not Game.tiebreak:
		# seed by current standings (leader meets last place)
		order.sort_custom(func(a, b): return int(Game.tournament.scores.get(a, 0)) > int(Game.tournament.scores.get(b, 0)))
	else:
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = order[i]
			order[i] = order[j]
			order[j] = t
	for s in order:
		rr_wins[s] = 0
		rr_diff[s] = 0
	match order.size():
		2:
			bouts = [{"a": order[0], "b": order[1], "label": "THE JOUST"}]
		3:
			bouts = [
				{"a": order[0], "b": order[1], "label": "BOUT 1 OF 3"},
				{"a": order[1], "b": order[2], "label": "BOUT 2 OF 3"},
				{"a": order[0], "b": order[2], "label": "BOUT 3 OF 3"},
			]
		_:
			bouts = [
				{"a": order[0], "b": order[3], "label": "SEMI-FINAL 1"},
				{"a": order[1], "b": order[2], "label": "SEMI-FINAL 2"},
				{"a": "L0", "b": "L1", "label": "THIRD PLACE"},
				{"a": "W0", "b": "W1", "label": "THE FINAL"},
			]


func on_play_started() -> void:
	_start_bout()


func is_riding(slot: int) -> bool:
	return cur.has(slot) and phase == "charge"


func gap_to_impact() -> float:
	return dist - D_IMPACT


func opponent_pass_wins(slot: int) -> int:
	for s in cur:
		if s != slot:
			return int(pass_wins.get(s, 0))
	return 0


func _resolve_slot(v) -> int:
	if v is int:
		return v
	var key: String = v
	var idx := int(key.substr(1))
	var r: Dictionary = bout_results[idx]
	return r["winner"] if key[0] == "W" else r["loser"]


func _start_bout() -> void:
	bout_idx += 1
	if bout_idx >= bouts.size():
		_finish()
		return
	var b: Dictionary = bouts[bout_idx]
	cur = [_resolve_slot(b["a"]), _resolve_slot(b["b"])]
	pass_wins = {cur[0]: 0, cur[1]: 0}
	accuracy = {cur[0]: 0.0, cur[1]: 0.0}
	pass_num = 0
	bout_over = false
	bout_winner = -1
	var pa: PlayerInfo = Game.player(cur[0])
	var pb: PlayerInfo = Game.player(cur[1])
	bout_label.text = b["label"]
	hud.announce(b["label"], UiTheme.GOLD, "%s  VS  %s" % [pa.display_name(), pb.display_name()], 1.0, 24)
	_update_hud()
	_place_spectators()
	phase = "card"
	phase_t = 1.4 if not Game.auto_test else 0.05


func _spawn_riders() -> void:
	for r in riders:
		r.queue_free()
	riders.clear()
	for f in falling:
		if is_instance_valid(f["node"]):
			(f["node"] as Node).queue_free()
	falling.clear()
	for lane in 2:
		var r := JoustRider.new()
		r.setup(Game.player(cur[lane]))
		r.z_index = 1 if lane == 0 else 3
		world.add_child(r)
		riders.append(r)


func _start_pass() -> void:
	pass_num += 1
	pass_id += 1
	_spawn_riders()
	var flip := pass_num % 2 == 0
	for lane in 2:
		var r: JoustRider = riders[lane]
		var left := (lane == 0) != flip
		r.position = Vector2(START_X if left else 640.0 - START_X, LANE_Y[lane])
		r.set_facing(1 if left else -1)
		r.reset_for_pass()
		r.speed = 0.0
	act = {cur[0]: {"kind": "", "t": 0.0}, cur[1]: {"kind": "", "t": 0.0}}
	# Every pass the horses build speed differently, so timing must be read, not memorised.
	accel = rng.randf_range(60.0, 170.0)
	vmax = rng.randf_range(150.0, 250.0)
	current_speed = rng.randf_range(15.0, 45.0)
	impacted = false
	pass_t = 0.0
	press_marks.clear()
	dist = absf(riders[0].position.x - riders[1].position.x)
	start_gap = dist - D_IMPACT
	pips.text = _pips_text()
	phase = "ready"
	phase_t = 0.8 if not Game.auto_test else 0.05
	if not Game.auto_test:
		hud.announce("PASS %d" % pass_num if pass_num <= 3 else "SUDDEN DEATH!", Color.WHITE, "", 0.5, 16)


func _pips_text() -> String:
	var pa: PlayerInfo = Game.player(cur[0])
	var pb: PlayerInfo = Game.player(cur[1])
	return "%s   %d - %d   %s" % [pa.display_name(), int(pass_wins[cur[0]]), int(pass_wins[cur[1]]), pb.display_name()]


func tick(delta: float) -> void:
	_update_falling(delta)
	for r in riders:
		r.animate(delta)
	for s in spectators:
		var kv: KnightVisual = spectators[s]
		if crowd and crowd.excitement > 0.6:
			kv.pose_cheer(elapsed)
		else:
			kv.animate(delta, Vector2.ZERO, true)
	meter.queue_redraw()
	if state != "play":
		return
	match phase:
		"card":
			phase_t -= delta
			if phase_t <= 0.0:
				_start_pass()
		"ready":
			phase_t -= delta
			if phase_t <= 0.0:
				phase = "charge"
		"charge":
			_charge(delta)
		"after":
			phase_t -= delta
			if phase_t <= 0.0:
				if bout_over:
					_end_bout()
				else:
					_start_pass()
		"bout_end":
			phase_t -= delta
			if phase_t <= 0.0:
				_start_bout()


func _charge(delta: float) -> void:
	pass_t += delta
	current_speed = minf(vmax, current_speed + accel * delta)
	for lane in 2:
		var r: JoustRider = riders[lane]
		r.speed = current_speed
		r.position.x += r.facing * current_speed * delta
	dist = absf(riders[0].position.x - riders[1].position.x)
	if impacted:
		dist = -absf(dist)
	_gallop_t -= delta
	if _gallop_t <= 0.0:
		_gallop_t = clampf(30.0 / maxf(current_speed, 1.0), 0.12, 0.4)
		Sound.play("gallop", -8.0)
		for r in riders:
			fx.dust(r.position + Vector2(-r.facing * 14, 0), 2)
	for lane in 2:
		var slot: int = cur[lane]
		var c: KnightController = controllers[slot]
		var a: Dictionary = act[slot]
		if a["kind"] == "" and not impacted:
			if c.attack_pressed:
				a["kind"] = "attack"
				a["t"] = pass_t
				press_marks.append([gap_to_impact(), Game.player(slot).ui_color(), "A"])
				Sound.play("swing", -4.0)
			elif c.block_pressed:
				a["kind"] = "block"
				a["t"] = pass_t
				press_marks.append([gap_to_impact(), Game.player(slot).ui_color(), "B"])
				Sound.play("block", -10.0, 0.05, 1.4)
		_animate_action(lane)
	if not impacted and dist <= D_IMPACT:
		impacted = true
		_resolve()
	if impacted:
		var gone := true
		for r in riders:
			if r.position.x > -40 and r.position.x < 680:
				gone = false
		if gone or pass_t > 12.0:
			phase = "after"
			phase_t = 0.4 if not Game.auto_test else 0.02


func _animate_action(lane: int) -> void:
	var r: JoustRider = riders[lane]
	var a: Dictionary = act[cur[lane]]
	if impacted:
		return
	var dt := pass_t - float(a["t"])
	match a["kind"]:
		"attack":
			r.target_lance_angle = LANCE_LOW[lane] if dt < ATTACK_WINDUP + ATTACK_ACTIVE else JoustRider.LANCE_RAISED - 10.0
		"block":
			r.shield_up = dt >= 0.0 and dt < BLOCK_RAISE + BLOCK_HOLD


func _eval_attack(slot: int) -> String:
	var a: Dictionary = act[slot]
	if a["kind"] != "attack":
		return "none"
	var dt := pass_t - float(a["t"])
	if dt < ATTACK_WINDUP:
		return "late"
	if dt > ATTACK_WINDUP + ATTACK_ACTIVE:
		return "early"
	return "perfect" if absf(dt - ATTACK_SWEET) <= ATTACK_PERFECT else "good"


func _eval_defense(slot: int) -> String:
	var a: Dictionary = act[slot]
	var dt := pass_t - float(a["t"])
	match a["kind"]:
		"attack":
			return "exposed" if dt > ATTACK_WINDUP + ATTACK_ACTIVE else "none"
		"block":
			if dt < BLOCK_RAISE:
				return "none"
			if dt <= BLOCK_RAISE + BLOCK_HOLD:
				return "parry" if absf(dt - BLOCK_SWEET) <= BLOCK_PERFECT else "block"
			return "exposed"
	return "none"


func _timing_error(slot: int) -> float:
	var a: Dictionary = act[slot]
	var dt := pass_t - float(a["t"])
	match a["kind"]:
		"attack":
			return absf(dt - ATTACK_SWEET)
		"block":
			return absf(dt - BLOCK_SWEET)
	return 0.6


func _resolve() -> void:
	var pts := {cur[0]: 0, cur[1]: 0}
	var unhorsed := {cur[0]: false, cur[1]: false}
	var results := {}
	for lane in 2:
		var x: int = cur[lane]
		var y: int = cur[1 - lane]
		var q := _eval_attack(x)
		var d := _eval_defense(y)
		accuracy[x] = float(accuracy[x]) + _timing_error(x)
		results[x] = {"q": q, "d": _eval_defense(x)}
		if q == "good" or q == "perfect":
			if q == "perfect":
				Game.add_stat(x, "perfect")
			match d:
				"parry":
					pts[y] += 1
				"block":
					pts[x] += 1 if q == "perfect" else 0
				"exposed":
					pts[x] += 3
					unhorsed[y] = true
				_:
					if q == "perfect":
						pts[x] += 3
						unhorsed[y] = true
					else:
						pts[x] += 1
	if OS.get_cmdline_user_args().has("--debug-joust"):
		print("PASS impact t=%.3f v=%.1f acc=%.1f | %s" % [pass_t, current_speed, accel, str(act)], " ", str(results))
	_present(results, pts, unhorsed)
	var a: int = cur[0]
	var b: int = cur[1]
	if unhorsed[a] != unhorsed[b]:
		var w: int = a if unhorsed[b] else b
		Game.add_stat(w, "unhorsings")
		pass_wins[w] += 1
		bout_over = true
		bout_winner = w
	else:
		if pts[a] != pts[b]:
			pass_wins[a if pts[a] > pts[b] else b] += 1
		if int(pass_wins[a]) >= 2 or int(pass_wins[b]) >= 2:
			bout_over = true
		elif pass_num >= 3 and pass_wins[a] != pass_wins[b]:
			bout_over = true
		elif pass_num >= 6:
			bout_over = true
		if bout_over:
			if pass_wins[a] != pass_wins[b]:
				bout_winner = a if pass_wins[a] > pass_wins[b] else b
			else:
				# deterministic: the more accurate rider over the whole bout
				bout_winner = a if float(accuracy[a]) <= float(accuracy[b]) else b
	pips.text = _pips_text()


func _present(results: Dictionary, pts: Dictionary, unhorsed: Dictionary) -> void:
	var mid: Vector2 = (riders[0].position + riders[1].position) * 0.5 + Vector2(0, -44)
	var any_hit := false
	var big := false
	for lane in 2:
		var slot: int = cur[lane]
		var r: JoustRider = riders[lane]
		var q: String = results[slot]["q"]
		var d: String = results[slot]["d"]
		var word := ""
		var col := Color.WHITE
		match q:
			"perfect":
				word = "PERFECT!"
				col = UiTheme.GOLD
			"good":
				word = "HIT!"
			"early":
				word = "TOO EARLY!"
				col = Color(1, 0.5, 0.4)
			"late":
				word = "TOO LATE!"
				col = Color(1, 0.5, 0.4)
			_:
				if d == "parry":
					word = "PARRY!"
					col = Color(0.5, 0.8, 1)
				elif d == "block":
					word = "BLOCK"
					col = Color(0.7, 0.85, 1)
				elif d == "exposed":
					word = "SHIELD DROOPED!"
					col = Color(1, 0.5, 0.4)
		if word != "":
			fx.text(r.position + Vector2(0, -80 - lane * 10), word, Game.player(slot).ui_color(), 8, 14, 1.0)
		if q == "good" or q == "perfect":
			any_hit = true
			var other: JoustRider = riders[1 - lane]
			var od: String = results[cur[1 - lane]]["d"]
			if od == "parry" or (od == "block" and q == "good"):
				fx.sparks(other.position + Vector2(-other.facing * 6, -46), 16)
				Sound.play("clang")
				if od == "parry":
					r.knight.flash(0.06)
			else:
				r.break_lance()
				_splinters(r.lance_tip_global(), r.facing)
				fx.explosion(r.lance_tip_global(), 1.1, Color(1, 0.8, 0.4))
				Fx.kick(Vector2(-r.facing, -0.2) * 1.2)
				Sound.play("splinter")
				Sound.play("hit", -2.0)
		if unhorsed[cur[1 - lane]]:
			big = true
	for lane in 2:
		if unhorsed[cur[lane]]:
			_unhorse(lane)
	if big:
		fx.explosion(mid, 1.8, UiTheme.GOLD)
		fx.ring(mid, 40.0, Color.WHITE, 0.35, 2.0)
		Fx.hitstop(0.14)
		Fx.flash(Color(1, 1, 1, 0.5), 0.1)
		shake(6.0)
		crowd.cheer(1.4)
		crows.scare(mid)
		Sound.play("cheer", -2.0)
		hud.ribbon("UNHORSED!", Announcer.line("ko"), UiTheme.GOLD)
		punch_zoom(mid + Vector2(0, 20))
	elif any_hit:
		Fx.hitstop(0.07)
		shake(3.0)
		crowd.cheer(0.7)
		if randf() < 0.3:
			crows.scare(mid, 200.0)
	else:
		crowd.cheer(-0.1)
		Sound.play("aww", -6.0)
		if randf() < 0.5:
			hud.announce("WHIFF!", Color.WHITE, Announcer.line("whiff"), 0.8, 16)
	phase_t = 1.0


func _splinters(pos: Vector2, facing: int) -> void:
	for i in 7:
		fx.debris("splinter", pos, Vector2(randf_range(-40, 120) * facing, randf_range(-200, -60)), randf_range(-20, 20), 1.6)
	fx.burst(pos, 10, [Color(0.77, 0.53, 0.28), Color(0.56, 0.35, 0.16)], 40, 140, 300.0, 0.6, 1)


func _unhorse(lane: int) -> void:
	var r: JoustRider = riders[lane]
	var kv: KnightVisual = r.knight
	r.has_knight = false
	var gp := kv.global_position
	kv.reparent(world)
	kv.global_position = gp
	kv.z_index = 4
	var dir := -r.facing
	kv.pop_helmet(fx, Vector2(dir * randf_range(40, 110), randf_range(-260, -180)))
	falling.append({"node": kv, "vel": Vector2(dir * 110.0, -190.0), "spin": dir * 9.0, "ground": LANE_Y[lane] - 2.0, "landed": false})
	Sound.play("fall", -2.0)


func _update_falling(delta: float) -> void:
	for f in falling:
		var n: KnightVisual = f["node"]
		if not is_instance_valid(n) or f["landed"]:
			continue
		var v: Vector2 = f["vel"]
		v.y += 520.0 * delta
		f["vel"] = v
		n.position += v * delta
		n.rotation += float(f["spin"]) * delta
		if n.position.y >= f["ground"] and v.y > 0.0:
			n.position.y = f["ground"]
			n.rotation = signf(float(f["spin"])) * PI * 0.5
			f["landed"] = true
			fx.dust(n.position, 14)
			fx.smoke(n.position, 5, Color(0.86, 0.76, 0.6, 0.8), 7.0)
			fx.ring(n.position, 22.0, Color(1, 1, 1, 0.5), 0.25, 1.0)
			Sound.play("land")
			Sound.play("aww", -8.0)
			shake(2.0)


func _end_bout() -> void:
	var a: int = cur[0]
	var b: int = cur[1]
	var w := bout_winner
	var l := b if w == a else a
	bout_results.append({"winner": w, "loser": l})
	rr_wins[w] = int(rr_wins[w]) + 1
	rr_diff[w] = int(rr_diff[w]) + int(pass_wins[w]) - int(pass_wins[l])
	rr_diff[l] = int(rr_diff[l]) + int(pass_wins[l]) - int(pass_wins[w])
	var wp: PlayerInfo = Game.player(w)
	hud.announce("%s WINS!" % wp.display_name(), wp.ui_color(), bouts[bout_idx]["label"], 1.2, 16)
	Sound.play("fanfare_short")
	if players.size() == 4 and bout_idx >= 2:
		eliminated[l] = true
	phase = "bout_end"
	phase_t = 1.6 if not Game.auto_test else 0.05
	cur = []
	_update_hud()


func _finish() -> void:
	phase = "done"
	var rankings: Array = []
	match players.size():
		2:
			rankings = [[bout_results[0]["winner"]], [bout_results[0]["loser"]]]
		3:
			var vals := {}
			for s in rr_wins:
				vals[s] = int(rr_wins[s]) * 100 + int(rr_diff[s])
			rankings = Scoring.rank_by_value(vals, true)
		_:
			rankings = [[bout_results[3]["winner"]], [bout_results[3]["loser"]], [bout_results[2]["winner"]], [bout_results[2]["loser"]]]
	_rankings = rankings
	var champ: PlayerInfo = Game.player(rankings[0][0])
	end_round(rankings, "", Vector2(320, 200) if champ else Vector2(-1, -1))


func force_end() -> void:
	var vals := {}
	for p in players:
		vals[p.slot] = int(rr_wins.get(p.slot, 0))
	end_round(Scoring.rank_by_value(vals, true), "TIME!")


func _place_spectators() -> void:
	for s in spectators:
		(spectators[s] as Node).queue_free()
	spectators.clear()
	var spots := [Vector2(258, 267), Vector2(272, 267), Vector2(368, 267), Vector2(382, 267)]
	var i := 0
	for p in players:
		if cur.has(p.slot):
			continue
		var kv := KnightVisual.new()
		world.add_child(kv)
		kv.setup(p, true)
		kv.position = spots[i % 4]
		kv.set_facing(1 if kv.position.x < 320 else -1)
		kv.z_index = -44
		if eliminated.has(p.slot):
			kv.modulate = Color(0.7, 0.7, 0.7)
		spectators[p.slot] = kv
		i += 1


func _update_hud() -> void:
	for p in players:
		if cur.has(p.slot):
			hud.set_value(p.slot, "RIDING!", UiTheme.GOLD)
		elif players.size() == 3:
			hud.set_value(p.slot, str(int(rr_wins.get(p.slot, 0))), Color.WHITE, "BOUTS WON")
		elif eliminated.has(p.slot):
			hud.set_value(p.slot, "WATCHING", Color(0.7, 0.7, 0.7))
		else:
			hud.set_value(p.slot, "WAITING")


func _draw_meter() -> void:
	if phase != "charge" and phase != "ready":
		return
	var x0 := 190.0
	var w := 260.0
	var y := 44.0
	var k := Color(0.06, 0.03, 0.08)
	# ornate frame: dark plate, gold border, iron track
	meter.draw_rect(Rect2(x0 - 46, y - 6, w + 82, 22), k)
	meter.draw_rect(Rect2(x0 - 45, y - 5, w + 80, 20), Color(0.16, 0.1, 0.18))
	meter.draw_rect(Rect2(x0 - 45, y - 5, w + 80, 1), UiTheme.GOLD)
	meter.draw_rect(Rect2(x0 - 45, y + 14, w + 80, 1), UiTheme.GOLD.darkened(0.3))
	meter.draw_rect(Rect2(x0 - 1, y - 1, w + 2, 12), k)
	meter.draw_rect(Rect2(x0, y, w, 10), Color(0.32, 0.3, 0.38))
	meter.draw_rect(Rect2(x0, y, w, 1), Color(0.46, 0.44, 0.54))
	var closing := 2.0 * current_speed
	var acc := 2.0 * accel if current_speed < vmax else 0.0
	var zone := func(t0: float, t1: float, col: Color) -> void:
		var g0 := closing * t0 + 0.5 * acc * t0 * t0
		var g1 := closing * t1 + 0.5 * acc * t1 * t1
		var px0 := x0 + w * clampf(g0 / start_gap, 0.0, 1.0)
		var px1 := x0 + w * clampf(g1 / start_gap, 0.0, 1.0)
		meter.draw_rect(Rect2(px0, y, maxf(2.0, px1 - px0), 10), col)
		meter.draw_rect(Rect2(px0, y, maxf(2.0, px1 - px0), 1), col.lightened(0.4))
	zone.call(BLOCK_SWEET - BLOCK_PERFECT, BLOCK_SWEET + BLOCK_PERFECT, Color(0.25, 0.5, 1.0))
	zone.call(ATTACK_SWEET - ATTACK_PERFECT, ATTACK_SWEET + ATTACK_PERFECT, Color(0.95, 0.22, 0.22))
	var gap := maxf(0.0, gap_to_impact())
	var mx := roundf(x0 + w * clampf(gap / start_gap, 0.0, 1.0))
	# moving indicator: a little gold lance-tip marker
	meter.draw_rect(Rect2(mx - 2, y - 4, 5, 18), k)
	meter.draw_rect(Rect2(mx - 1, y - 3, 3, 16), Color.WHITE)
	meter.draw_rect(Rect2(mx - 3, y - 5, 7, 2), UiTheme.GOLD)
	for m in press_marks:
		var px := x0 + w * clampf(float(m[0]) / start_gap, 0.0, 1.0)
		meter.draw_rect(Rect2(px - 1, y + 10, 3, 4), m[1])
	var f := UiTheme.font
	meter.draw_string(f, Vector2(x0 - 41, y + 8), "CLASH", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiTheme.GOLD)
	meter.draw_rect(Rect2(x0 + w + 6, y + 0, 5, 5), Color(0.95, 0.22, 0.22))
	meter.draw_string(f, Vector2(x0 + w + 13, y + 6), "ATK", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.6, 0.55))
	meter.draw_rect(Rect2(x0 + w + 6, y + 7, 5, 5), Color(0.25, 0.5, 1.0))
	meter.draw_string(f, Vector2(x0 + w + 13, y + 13), "BLK", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.6, 0.78, 1))
