extends Node
## Session state and game flow: who is playing, which mode, and what comes next.

enum Mode { TOURNAMENT, QUICK, CHAMPIONSHIP }

const SCENES := {
	"splash": "res://scenes/menus/splash.tscn",
	"menu": "res://scenes/menus/main_menu.tscn",
	"lobby": "res://scenes/menus/lobby.tscn",
	"setup": "res://scenes/menus/setup.tscn",
	"championship": "res://scenes/menus/championship.tscn",
	"instructions": "res://scenes/menus/instructions.tscn",
	"results": "res://scenes/menus/results.tscn",
	"leaderboard": "res://scenes/menus/leaderboard.tscn",
	"coronation": "res://scenes/menus/coronation.tscn",
	"settings": "res://scenes/menus/settings.tscn",
	"credits": "res://scenes/menus/credits.tscn",
	"howto": "res://scenes/menus/how_to_play.tscn",
	"records": "res://scenes/menus/records.tscn",
}

const EVENTS := {
	"joust": {
		"name": "ROYAL JOUST", "scene": "res://scenes/minigames/royal_joust.tscn", "music": "joust",
		"goal": "UNHORSE YOUR RIVAL! BEST OF THREE PASSES.",
		"controls": [["attack", "LOWER LANCE - PRESS AT THE RED ZONE"], ["block", "RAISE SHIELD - PRESS AT THE BLUE ZONE"]],
		"tip": "ONE MOVE PER PASS. TOO EARLY AND YOU ARE WIDE OPEN!",
		"how": [
			"ATTACK: LOWER YOUR LANCE. TIME IT TO THE CLASH!",
			"BLOCK: RAISE YOUR SHIELD JUST BEFORE IMPACT.",
			"TOO EARLY AND YOU ARE WIDE OPEN. COMMIT!",
		],
	},
	"fight": {
		"name": "KNIGHT FIGHT", "scene": "res://scenes/minigames/knight_fight.tscn", "music": "battle",
		"goal": "LAST KNIGHT STANDING WINS. 2 LIVES EACH.",
		"controls": [["move", "MOVE"], ["jump", "JUMP (TAP AGAIN TO DOUBLE JUMP)"], ["attack", "SWORD (HOLD UP OR DOWN TO AIM)"], ["block", "SHIELD (+ ATTACK = SHIELD BASH)"]],
		"tip": "MIND THE SPIKES!",
		"how": [
			"JUMP: JUMP (TWICE FOR A DOUBLE JUMP)",
			"ATTACK: SWORD. HOLD UP OR DOWN TO AIM IT.",
			"BLOCK: SHIELD UP. ATTACK WHILE BLOCKING = SHIELD BASH.",
		],
	},
	"archery": {
		"name": "KING'S ARCHERY", "scene": "res://scenes/minigames/kings_archery.tscn", "music": "battle",
		"goal": "HIT THE MOST TARGETS BEFORE TIME RUNS OUT!",
		"controls": [["move", "AIM YOUR BOW"], ["attack", "LOOSE AN ARROW"]],
		"tip": "GOLD +5  ·  MOVING +2  ·  KING'S PORTRAIT -3!",
		"how": [
			"MOVE: AIM YOUR BOW.   ATTACK: LOOSE AN ARROW.",
			"GOLD TARGETS +5.  MOVING +2.  STANDARD +1.",
			"DO NOT SHOOT THE KING'S PORTRAIT! (-3)",
		],
	},
	"crown": {
		"name": "CAPTURE THE CROWN", "scene": "res://scenes/minigames/capture_crown.tscn", "music": "battle",
		"goal": "HOLD THE CROW'S CROWN TO SCORE POINTS!",
		"controls": [["move", "MOVE - TOUCH THE CROWN TO GRAB IT"], ["jump", "JUMP"], ["attack", "SWORD - KNOCK THE CROWN LOOSE"], ["block", "SHIELD"]],
		"tip": "KEEP MOVING - CAMPERS SCORE NOTHING!",
		"how": [
			"GRAB THE CROWN BY TOUCHING IT.",
			"HIT THE HOLDER TO KNOCK IT LOOSE.",
			"KEEP MOVING - THE KING HATES A CAMPER!",
		],
	},
	"clash": {
		"name": "CASTLE CLASH", "scene": "res://scenes/minigames/castle_clash.tscn", "music": "battle",
		"goal": "KNOCK EVERYONE INTO THE MOAT! 2 LIVES EACH.",
		"controls": [["move", "MOVE"], ["jump", "JUMP (TAP AGAIN TO DOUBLE JUMP)"], ["attack", "SWORD - EVERY HIT SENDS THEM FURTHER"], ["block", "SHIELD (+ ATTACK = SHIELD BASH)"]],
		"tip": "THE BRIDGE IS CRUMBLING. WATCH FOR CANNONBALLS!",
		"how": [
			"EVERY HIT MAKES A KNIGHT FLY FURTHER.",
			"SHIELD BASH (BLOCK + ATTACK) HITS HARD.",
			"THE BRIDGE IS CRUMBLING. WATCH YOUR STEP!",
		],
	},
}

var mode: int = Mode.TOURNAMENT
var humans: Array = []          # PlayerInfo from the lobby (device bound)
var roster: Array = []          # everyone competing this session
var event_players: Array = []   # participants of the current event
var tournament: Tournament
var quick_event: String = "joust"
var champ_tier: int = 0
var total_knights: int = 4
var cpu_difficulty: int = 1
var tournament_length: int = 5
var tiebreak: bool = false

var last_event: String = ""
var last_rankings: Array = []
var last_points: Dictionary = {}
var last_trophies: Array = []
var event_stats: Dictionary = {}  # slot -> {stat: value}

var auto_test: bool = false       # CPU-only simulation, skips waits
var sim_events_run: int = 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	cpu_difficulty = Settings.ai_difficulty
	tournament_length = Settings.tournament_length
	_handle_dev_args()


## Developer/QA command-line switches (after "--"):
##   --auto           all knights CPU-controlled, waits skipped (simulation)
##   --shot=t1,t2,..  save screenshots at those seconds to user://shots/, then quit
##   --quit=SEC       quit after SEC seconds
func _handle_dev_args() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--auto":
			auto_test = true
			Profile.save_enabled = false
		elif a.begins_with("--shot="):
			var times: Array = []
			for t in a.substr(7).split(","):
				times.append(float(t))
			_schedule_shots(times)
		elif a.begins_with("--quit="):
			var sec := float(a.substr(7))
			get_tree().create_timer(sec, true, false, true).timeout.connect(func(): get_tree().quit())


func _schedule_shots(times: Array) -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	var last := 0.0
	for i in times.size():
		var t: float = times[i]
		last = maxf(last, t)
		get_tree().create_timer(t, true, false, true).timeout.connect(func():
			var img := get_viewport().get_texture().get_image()
			img.save_png("user://shots/shot_%02d.png" % i))
	get_tree().create_timer(last + 0.5, true, false, true).timeout.connect(func(): get_tree().quit())


func goto(scene_key: String) -> void:
	Transition.go(SCENES[scene_key])


# ---------------------------------------------------------------- roster
func build_roster(knights: int, skill: float, forced_rivals: Array = []) -> void:
	roster.clear()
	for h in humans:
		var p: PlayerInfo = (h as PlayerInfo).copy()
		p.slot = roster.size()
		roster.append(p)
	var need := clampi(knights, maxi(2, roster.size()), 4) - roster.size()
	var pool: Array = forced_rivals.duplicate() if not forced_rivals.is_empty() else range(CpuRoster.KNIGHTS.size())
	if forced_rivals.is_empty():
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
	var used_colors: Array = []
	for p in roster:
		used_colors.append((p as PlayerInfo).color_idx)
	for i in need:
		var cid: int = pool[i % pool.size()]
		var k := CpuRoster.get_knight(cid)
		var p := PlayerInfo.new()
		p.slot = roster.size()
		p.is_ai = true
		p.cpu_id = cid
		p.device = Inputs.NO_DEVICE
		p.helmet_idx = k["helmet"]
		p.emblem_idx = k["emblem"]
		p.color_idx = k["color"]
		for sig in Cosmetics.SIGNATURE:
			if not used_colors.has(sig[0]) and mode != Mode.CHAMPIONSHIP:
				p.color_idx = sig[0]
				p.helmet_idx = sig[1]
				p.emblem_idx = sig[2]
				p.custom_name = Cosmetics.color_name(sig[0]) + " KNIGHT"
				break
		if used_colors.has(p.color_idx):
			for c in Cosmetics.BASE_COLORS:
				if not used_colors.has(c):
					p.color_idx = c
					break
		used_colors.append(p.color_idx)
		p.ai = AiProfile.make(k, skill)
		roster.append(p)


func human_count() -> int:
	return humans.size()


# ---------------------------------------------------------------- modes
func start_tournament() -> void:
	mode = Mode.TOURNAMENT
	build_roster(total_knights, CpuRoster.SKILL_FOR_DIFFICULTY[cpu_difficulty])
	_begin_tournament(tournament_length)


func start_championship(tier: int) -> void:
	mode = Mode.CHAMPIONSHIP
	champ_tier = tier
	var t: Dictionary = CpuRoster.TIERS[tier]
	while humans.size() > 1:
		humans.pop_back()
	build_roster(4, t["skill"], t["rivals"])
	_begin_tournament(5)


func start_quick(event_id: String) -> void:
	mode = Mode.QUICK
	quick_event = event_id
	build_roster(total_knights, CpuRoster.SKILL_FOR_DIFFICULTY[cpu_difficulty])
	tournament = null
	event_players = roster.duplicate()
	tiebreak = false
	goto("instructions")


func _begin_tournament(length: int) -> void:
	var slots: Array = []
	for p in roster:
		slots.append(p.slot)
	tournament = Tournament.new(slots, length, rng)
	tiebreak = false
	event_players = roster.duplicate()
	goto("instructions")


func current_event() -> String:
	if tiebreak:
		return "joust"
	if mode == Mode.QUICK or tournament == null:
		return quick_event
	return tournament.current_event()


func event_info() -> Dictionary:
	return EVENTS[current_event()]


func start_event() -> void:
	event_stats = {}
	Transition.go(event_info()["scene"])


func player(slot: int) -> PlayerInfo:
	for p in roster:
		if p.slot == slot:
			return p
	return null


func add_stat(slot: int, key: String, amount: float = 1.0) -> void:
	if not event_stats.has(slot):
		event_stats[slot] = {}
	event_stats[slot][key] = float(event_stats[slot].get(key, 0.0)) + amount


# ---------------------------------------------------------------- results
func finish_event(rankings: Array) -> void:
	last_event = current_event()
	last_rankings = rankings
	last_trophies = []
	sim_events_run += 1
	if tiebreak:
		var place := {}
		for p in event_players:
			place[p.slot] = Scoring.placement_of(rankings, p.slot)
		tournament.tiebreak_place = place
		last_points = {}
	elif tournament != null:
		last_points = tournament.record(rankings)
	else:
		last_points = Scoring.points_for(rankings)
	_record_profile_event(rankings)
	goto("results")


func _record_profile_event(rankings: Array) -> void:
	if auto_test:
		return
	var ev := last_event
	for p in event_players:
		if p.is_ai:
			continue
		Profile.add_stat("events_played")
		var place := Scoring.placement_of(rankings, p.slot)
		if place == 0:
			Profile.add_stat("events_won")
			Profile.add_stat("won_" + ev)
			if ev == "joust":
				Profile.add_stat("jousts_won")
		var st: Dictionary = event_stats.get(p.slot, {})
		Profile.add_stat("unhorsings", int(st.get("unhorsings", 0)))
		Profile.add_stat("perfect_strikes", int(st.get("perfect", 0)))
		Profile.add_stat("knockouts", int(st.get("knockouts", 0)))
		Profile.add_stat("ring_outs", int(st.get("ring_outs", 0)))
		Profile.add_stat("arrows_fired", int(st.get("arrows", 0)))
		Profile.add_stat("targets_hit", int(st.get("targets", 0)))
		Profile.add_stat("crown_seconds", int(st.get("crown_seconds", 0)))
		if ev == "archery":
			var sc := int(st.get("score", 0))
			Profile.high_score("archery", sc)
			if sc >= 20 and Profile.award("archer20"):
				last_trophies.append("archer20")
		if ev == "crown":
			var cs := int(st.get("crown_seconds", 0))
			Profile.high_score("crown", cs)
			if cs >= 20 and Profile.award("crown20"):
				last_trophies.append("crown20")
		if ev == "clash" and place == 0 and int(st.get("lives_lost", 0)) == 0 and Profile.award("flawless"):
			last_trophies.append("flawless")
	last_trophies.append_array(Profile.check_milestones())
	Profile.save_profile()


func after_results() -> void:
	if mode == Mode.QUICK:
		goto("menu")
		return
	goto("leaderboard")


func after_leaderboard() -> void:
	if tournament.is_finished():
		var champs := tournament.champions()
		if champs.size() > 1 and not tournament.tiebreak_place.size() > 0:
			# Overall tie: a sudden-death joust between the tied knights.
			tiebreak = true
			event_players = []
			for s in champs:
				event_players.append(player(s))
			goto("instructions")
			return
		tiebreak = false
		_record_tournament_end()
		goto("coronation")
	else:
		event_players = roster.duplicate()
		goto("instructions")


func _record_tournament_end() -> void:
	if auto_test:
		return
	var champs := tournament.champions()
	var human_won := false
	for s in champs:
		if not player(s).is_ai:
			human_won = true
	Profile.add_stat("tournaments_played")
	if human_won:
		Profile.add_stat("tournaments_won")
		if Profile.award("first_win"):
			last_trophies.append("first_win")
	if mode == Mode.CHAMPIONSHIP and not humans.is_empty():
		var me: int = 0
		var rec: Dictionary = Profile.championship[champ_tier]
		var place := Scoring.placement_of(tournament.standings(), me) + 1
		if rec["best_place"] == 0 or place < int(rec["best_place"]):
			rec["best_place"] = place
		rec["best_points"] = maxi(int(rec["best_points"]), int(tournament.scores[me]))
		if human_won:
			if not rec["cleared"]:
				rec["date"] = Time.get_date_string_from_system()
				Profile.add_stat("championships_won")
			rec["cleared"] = true
			if Profile.award("tier%d" % champ_tier):
				last_trophies.append("tier%d" % champ_tier)
	last_trophies.append_array(Profile.check_milestones())
	Profile.save_profile()


func rematch() -> void:
	event_players = roster.duplicate()
	goto("instructions")


func new_tournament_same_players() -> void:
	if mode == Mode.CHAMPIONSHIP:
		goto("championship")
	else:
		goto("setup")
