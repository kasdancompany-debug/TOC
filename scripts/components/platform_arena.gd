class_name PlatformArena
extends MinigameBase
## Shared base for the three platform events (Knight Fight, Capture the Crown, Castle Clash).
## Owns knights, combat, lives, knock-outs, ring-outs, respawns and elimination order.

var knights: Array = []
var by_slot: Dictionary = {}
var stats: KnightStats
var spawn_points: Array = [Vector2(120, 200), Vector2(520, 200), Vector2(240, 200), Vector2(400, 200)]
var damage_mode: int = Knight.DamageMode.HP
var start_lives: int = 2
var start_hp: int = 3
var kill_y: float = 420.0
var respawn_delay: float = 1.3
var ai_mode: String = "fight"

var eliminated_groups: Array = []
var _elim_frame: Array = []
var _pending: Array = []   # {knight, t}
var _announce_cd: float = 0.0


func build() -> void:
	stats = load("res://resources/knight_stats.tres") as KnightStats
	if stats == null:
		stats = KnightStats.new()
	build_arena()
	var i := 0
	for p in players:
		var k := Knight.new()
		k.arena = self
		k.setup(p, controllers[p.slot], stats, damage_mode)
		k.max_hp = start_hp
		k.hp = start_hp
		k.lives = start_lives
		k.position = spawn_points[i % spawn_points.size()]
		k.facing = 1 if k.position.x < 320 else -1
		k.z_index = 10
		k.knocked_out.connect(_on_knocked_out)
		world.add_child(k)
		knights.append(k)
		by_slot[p.slot] = k
		i += 1
	refresh_hud()


## Override: add background, geometry, decorations.
func build_arena() -> void:
	pass


func arena_tick(_delta: float) -> void:
	pass


func check_end() -> void:
	pass


func make_ai(p: PlayerInfo) -> KnightController:
	return PlatformAI.new(self, p.slot, p.ai, ai_mode)


func on_controller_replaced(slot: int) -> void:
	if by_slot.has(slot):
		(by_slot[slot] as Knight).ctrl = controllers[slot]


func tick(delta: float) -> void:
	_announce_cd -= delta
	for k in knights:
		(k as Knight).step(delta)
	if state == "play":
		Combat.resolve(knights, self)
	for k in knights:
		var kn: Knight = k
		if kn.is_alive() and kn.global_position.y > kill_y:
			_on_fell(kn)
	var i := 0
	while i < _pending.size():
		var pd: Dictionary = _pending[i]
		pd["t"] -= delta
		if pd["t"] <= 0.0:
			var kn: Knight = pd["knight"]
			kn.respawn(respawn_point(kn))
			_pending.remove_at(i)
			continue
		i += 1
	arena_tick(delta)
	_flush_eliminations()
	if state == "play":
		check_end()
	refresh_hud()


func respawn_point(_k: Knight) -> Vector2:
	return spawn_points[randi() % spawn_points.size()]


func alive_knights() -> Array:
	return knights.filter(func(k): return (k as Knight).state != Knight.S.OUT and not _is_pending_out(k))


func _is_pending_out(k: Knight) -> bool:
	for g in eliminated_groups:
		if (g as Array).has(k.info.slot):
			return true
	return _elim_frame.has(k.info.slot)


func standing_slots() -> Array:
	var out: Array = []
	for k in knights:
		if not _is_pending_out(k):
			out.append((k as Knight).info.slot)
	return out


func on_hit(atk: Knight, tgt: Knight, _kind: String, lethal: bool) -> void:
	if crowd:
		crowd.cheer(0.5 if not lethal else 1.0)
	if lethal:
		Game.add_stat(atk.info.slot, "knockouts")
		punch_zoom(tgt.global_position + Vector2(0, -12), 0.3)
	elif _announce_cd <= 0.0 and randf() < 0.12:
		_announce_cd = 4.0
		fx.text(tgt.global_position + Vector2(0, -40), Announcer.line("hit"), atk.info.ui_color())


func _on_knocked_out(k: Knight) -> void:
	_lose_life(k, "ko")


func _on_fell(k: Knight) -> void:
	fx.burst(Vector2(k.global_position.x, kill_y - 60), 20, [Color(0.6, 0.8, 1), Color.WHITE], 60, 160, 400.0, 0.7, 2, Vector2.UP, 0.5)
	Sound.play("splash")
	Sound.play("fall", -6.0)
	fx.ring(Vector2(k.global_position.x, kill_y - 84), 24.0, Color(0.7, 0.9, 1, 0.8), 0.35, 2.0)
	fx.burst(Vector2(k.global_position.x, kill_y - 84), 26, [Color(0.6, 0.8, 1), Color.WHITE], 80, 220, 500.0, 0.8, 2, Vector2.UP, 0.4)
	Fx.kick(Vector2(0, 1.0))
	if k.last_hit_by >= 0 and elapsed - k.last_hit_time < 5.0:
		Game.add_stat(k.last_hit_by, "ring_outs")
	k.state = Knight.S.KO
	k.visible = false
	k.velocity = Vector2.ZERO
	_lose_life(k, "fall")


func _lose_life(k: Knight, how: String) -> void:
	k.lives -= 1
	Game.add_stat(k.info.slot, "lives_lost")
	if crows:
		crows.scare(k.global_position, 260.0)
	if crowd:
		crowd.cheer(1.0)
	if k.holding_crown:
		on_crown_lost(k)
	if k.lives > 0:
		_pending.append({"knight": k, "t": respawn_delay})
		fx.text(Vector2(k.global_position.x, minf(k.global_position.y, 320.0)) + Vector2(0, -36), Announcer.line("fall" if how == "fall" else "ko"), k.info.ui_color())
	else:
		_elim_frame.append(k.info.slot)
		hud.ribbon("%s IS OUT!" % k.info.full_name(), Announcer.line("ko"), k.info.ui_color())
		Sound.play("aww", -4.0)
		var kn := k
		get_tree().create_timer(1.4, false).timeout.connect(func():
			if is_instance_valid(kn):
				kn.eliminate())


func on_crown_lost(_k: Knight) -> void:
	pass


func refresh_hud() -> void:
	for k in knights:
		var kn: Knight = k
		var out := _is_pending_out(kn)
		hud.set_out(kn.info.slot, out)
		match damage_mode:
			Knight.DamageMode.HP:
				hud.set_hearts(kn.info.slot, maxi(kn.hp, 0) if kn.is_alive() else 0, kn.max_hp, maxi(kn.lives, 0))
			Knight.DamageMode.PERCENT:
				hud.set_value(kn.info.slot, "OUT" if out else "%d%%" % int(kn.percent),
					Color(1, 1 - minf(kn.percent / 150.0, 0.8), 1 - minf(kn.percent / 110.0, 0.9)), "" if out else "LIVES %d" % maxi(kn.lives, 0))


## Ground probe used by AI and hazard logic.
func ground_below(from: Vector2, depth: float = 200.0) -> float:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, depth), Knight.LAYER_WORLD | Knight.LAYER_ONEWAY)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return INF
	return (hit["position"] as Vector2).y


func _flush_eliminations() -> void:
	if not _elim_frame.is_empty():
		eliminated_groups.append(_elim_frame.duplicate())
		_elim_frame.clear()


func elimination_rankings() -> Array:
	_flush_eliminations()
	var survivors: Array = []
	for k in knights:
		if not _is_pending_out(k):
			survivors.append((k as Knight).info.slot)
	return Scoring.from_elimination(survivors, eliminated_groups)
