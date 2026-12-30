extends Control
## Captures a screenshot of every screen into user://screens/ for manual visual review.
## Run (windowed): godot --path . res://tests/screens.tscn
const SCENES := ["main_menu", "lobby", "setup", "championship", "instructions", "results", "leaderboard", "coronation", "settings", "how_to_play", "records"]
const GAMES := ["royal_joust", "knight_fight", "kings_archery", "capture_crown", "castle_clash"]


func _ready() -> void:
	Profile.save_enabled = false
	DirAccess.make_dir_recursive_absolute("user://screens")
	var h := PlayerInfo.new()
	h.device = Inputs.KB_A
	var h2 := PlayerInfo.new()
	h2.device = 0
	h2.slot = 1
	h2.color_idx = 1
	Game.humans = [h, h2]
	Game.mode = Game.Mode.TOURNAMENT
	Game.build_roster(4, 0.5, [6, 3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	Game.tournament = Tournament.new([0, 1, 2, 3], 5, rng)
	Game.event_players = Game.roster.duplicate()
	Game.last_rankings = [[2], [0, 1], [3]]
	Game.last_points = Game.tournament.record(Game.last_rankings)
	Game.last_event = "joust"
	Game.last_trophies = ["first_win"]
	for n in SCENES:
		await _shot("res://scenes/menus/%s.tscn" % n, n, 1.2)
	Game.auto_test = true
	for n in GAMES:
		await _shot("res://scenes/minigames/%s.tscn" % n, n, 6.0)
	get_tree().quit()


func _shot(path: String, name: String, wait: float) -> void:
	var inst: Node = (load(path) as PackedScene).instantiate()
	add_child(inst)
	await get_tree().create_timer(wait).timeout
	get_viewport().get_texture().get_image().save_png("user://screens/%s.png" % name)
	inst.queue_free()
	await get_tree().process_frame
	get_tree().paused = false
	Engine.time_scale = 1.0
