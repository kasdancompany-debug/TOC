extends Node
## Automated QA: unit tests for scoring/tournament/progression logic, then CPU-vs-CPU
## simulations of every event (2, 3 and 4 knights) and full tournaments.
## Detects crashes, stuck rounds, broken transitions and invalid placements.
## Run: godot --headless --path . res://tests/test_runner.tscn -- --auto [--sims=N] [--event=id]

var failures: int = 0
var passes: int = 0


func _ready() -> void:
	Game.auto_test = true
	Profile.save_enabled = false
	unit_tests()
	var h := TestHarness.new()
	h.runner = h
	get_tree().root.add_child.call_deferred(h)


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
	else:
		failures += 1
		print("FAIL: ", msg)
	TestHarness.totals[0 if cond else 1] += 1


func unit_tests() -> void:
	var p := Scoring.points_for([[2], [0, 1], [3]])
	check(p[2] == 5 and p[0] == 3 and p[1] == 3 and p[3] == 1, "tie points 5/3/3/1 got %s" % str(p))
	p = Scoring.points_for([[0, 1, 2, 3]])
	check(p[0] == 5 and p[3] == 5, "four-way tie all 5")
	p = Scoring.points_for([[1], [0]])
	check(p[1] == 5 and p[0] == 3, "two players 5/3")
	var r := Scoring.rank_by_value({0: 10, 1: 30, 2: 30, 3: 5})
	check(r.size() == 3 and (r[0] as Array).size() == 2 and r[2] == [3], "rank_by_value groups ties: %s" % str(r))
	r = Scoring.from_elimination([2], [[0], [1, 3]])
	check(r == [[2], [1, 3], [0]], "elimination order: %s" % str(r))
	r = Scoring.from_elimination([], [[0], [1, 3]])
	check(r == [[1, 3], [0]], "simultaneous final elimination: %s" % str(r))
	check(Scoring.validate([[0], [1, 2], [3]], [0, 1, 2, 3]), "validate ok")
	check(not Scoring.validate([[0], [0, 2], [3]], [0, 1, 2, 3]), "validate dupes")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var t := Tournament.new([0, 1, 2, 3], 5, rng)
	check(t.events.size() == 5 and t.events[0] == "joust", "5 events, joust first")
	var uniq := {}
	for e in t.events:
		uniq[e] = true
	check(uniq.size() == 5, "all five events distinct")
	t.record([[0], [1], [2], [3]])
	t.record([[1], [0], [2], [3]])
	check(t.scores[0] == 8 and t.scores[1] == 8, "scores accumulate")
	check((t.champions() as Array).size() == 2, "tie detected for crown")
	t.tiebreak_place = {0: 1, 1: 0}
	check(t.champions() == [1], "tiebreak decides champion")
	var t3 := Tournament.new([0, 1], 3, rng)
	check(t3.events.size() == 3, "short tournament 3 events")
	for k in CpuRoster.KNIGHTS:
		for s in [0.0, 0.5, 1.0]:
			var ap := AiProfile.make(k, s)
			check(ap.reaction_time > 0.05 and ap.reaction_time < 0.8, "reaction bounds")
			check(ap.mistake_chance >= 0.0 and ap.mistake_chance <= 0.6, "mistake bounds")
	var easy := AiProfile.make(CpuRoster.KNIGHTS[0], 0.25)
	var hard := AiProfile.make(CpuRoster.KNIGHTS[0], 0.88)
	check(hard.reaction_time < easy.reaction_time and hard.timing_error < easy.timing_error, "hard beats easy")
	Profile.reset_defaults()
	check(not Profile.colors.has(8), "rose locked by default")
	Profile.award("first_win")
	check(Profile.colors.has(8), "rose unlocked by trophy")
	check(not Profile.award("first_win"), "trophy only once")
	check(not Profile.is_tier_unlocked(1), "tier 2 locked")
	Profile.championship[0]["cleared"] = true
	check(Profile.is_tier_unlocked(1), "tier 2 unlocked after tier 1")
	Profile.reset_defaults()
	print("UNIT: %d passed, %d failed" % [passes, failures])


class TestHarness extends Node:
	static var totals: Array = [0, 0]
	var runner
	var plan: Array = []
	var idx: int = -1
	var t: float = 0.0
	var timeout: float = 0.0
	var last_events: int = 0
	var start_ms: int = 0
	var waiting: bool = false

	func check(cond: bool, msg: String) -> void:
		totals[0 if cond else 1] += 1
		if not cond:
			print("FAIL: ", msg)

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var sims := 2
		var only := ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--sims="):
				sims = int(a.substr(7))
			if a.begins_with("--event="):
				only = a.substr(8)
		for ev in Tournament.ALL_EVENTS:
			if only != "" and ev != only:
				continue
			for n in [2, 3, 4]:
				plan.append({"kind": "quick", "event": ev, "n": n})
		if only == "":
			for i in sims:
				plan.append({"kind": "tournament", "n": 4 - (i % 3), "len": 5 if i % 2 == 0 else 3})
			plan.append({"kind": "championship", "tier": 2})
		start_ms = Time.get_ticks_msec()
		_next()

	func _next() -> void:
		idx += 1
		if idx >= plan.size():
			var secs := (Time.get_ticks_msec() - start_ms) / 1000.0
			print("SIM: %d scenarios complete in %.1fs" % [plan.size(), secs])
			print("RESULT: %d passed, %d failed" % [totals[0], totals[1]])
			get_tree().quit(1 if totals[1] > 0 else 0)
			return
		var s: Dictionary = plan[idx]
		Game.humans = []
		Game.total_knights = s.get("n", 4)
		Game.cpu_difficulty = idx % 3
		last_events = Game.sim_events_run
		t = 0.0
		match s["kind"]:
			"quick":
				timeout = 400.0
				Game.start_quick(s["event"])
			"tournament":
				timeout = 2400.0
				Game.tournament_length = s["len"]
				Game.start_tournament()
			"championship":
				timeout = 2400.0
				var h := PlayerInfo.new()
				h.device = Inputs.KB_A
				Game.humans = [h]
				Game.start_championship(s["tier"])
		print("SIM %d/%d: %s  (real %.1fs)" % [idx + 1, plan.size(), str(s), (Time.get_ticks_msec() - start_ms) / 1000.0])

	func _process(delta: float) -> void:
		if waiting or idx >= plan.size():
			return
		t += delta
		var s: Dictionary = plan[idx]
		var scene := get_tree().current_scene
		var scene_name: String = scene.scene_file_path.get_file() if scene else ""
		if Game.sim_events_run > last_events:
			_validate_last()
			last_events = Game.sim_events_run
			if s["kind"] == "quick":
				Game.goto("menu")
				_after_wait()
				return
		if s["kind"] != "quick" and scene_name == "main_menu.tscn" and t > 1.0 and Game.tournament != null and Game.tournament.is_finished():
			_validate_tournament()
			Game.tournament = null
			_after_wait()
			return
		if t > timeout:
			runner.check(false, "scenario %d timed out in %s" % [idx, scene_name])
			Game.goto("menu")
			_after_wait()

	func _after_wait() -> void:
		waiting = true
		await get_tree().create_timer(0.6).timeout
		waiting = false
		_next()

	func _validate_last() -> void:
		var slots: Array = []
		for p in Game.event_players:
			slots.append(p.slot)
		var ok := Scoring.validate(Game.last_rankings, slots)
		runner.check(ok, "invalid rankings for %s: %s (slots %s)" % [Game.last_event, str(Game.last_rankings), str(slots)])
		print("   %s -> %s  (game time %.1fs)" % [Game.last_event, str(Game.last_rankings), t])

	func _validate_tournament() -> void:
		var tr: Tournament = Game.tournament
		var total := 0
		for s in tr.scores:
			total += int(tr.scores[s])
		var expect := 0
		for h in tr.history:
			for s in h["points"]:
				expect += int(h["points"][s])
		runner.check(total == expect, "tournament points mismatch %d vs %d" % [total, expect])
		runner.check(tr.history.size() == tr.events.size(), "all events recorded")
		runner.check((tr.champions() as Array).size() >= 1, "has a champion")
		print("   TOURNAMENT done: scores %s champions %s" % [str(tr.scores), str(tr.champions())])
