class_name CaptureCrown
extends PlatformArena
## CAPTURE THE CROWN - hold the Crow's Crown to score. Hits knock it loose.
## Pickup protection stops instant re-steals; campers earn nothing; a crown that falls
## into a pit returns to its pedestal.

const PEDESTAL := Vector2(320, 278)
const PITS := [Rect2(144, 320, 48, 60), Rect2(448, 320, 48, 60)]
const HOLD_PROTECT := 0.9
const REGRAB_DELAY := 1.0

var crown_sprite: Sprite2D
var crown_pos: Vector2 = PEDESTAL
var crown_vel: Vector2 = Vector2.ZERO
var holder: int = -1
var _protect: float = 0.0
var _cant_grab: Dictionary = {}
var scores: Dictionary = {}       # slot -> seconds held (scoring)
var _trail: Array = []            # holder positions over the last few seconds
var _camping: bool = false
var _glow_t: float = 0.0


func build_arena() -> void:
	title_text = "CAPTURE THE CROWN"
	start_line = "SEIZE THE CROW'S CROWN!"
	round_time = 60.0
	damage_mode = Knight.DamageMode.STUN
	start_lives = 9999
	respawn_delay = 1.0
	ai_mode = "crown"
	add_background("bg_throne")
	# floor with two spike pits, a framed vault
	ArenaBuilder.solid(world, Rect2(0, 320, 144, 60))
	ArenaBuilder.solid(world, Rect2(192, 320, 256, 60))
	ArenaBuilder.solid(world, Rect2(496, 320, 144, 60))
	ArenaBuilder.solid(world, Rect2(0, 48, 24, 272))
	ArenaBuilder.solid(world, Rect2(616, 48, 24, 272))
	ArenaBuilder.solid(world, Rect2(296, 292, 48, 28), "tile_stone", "tile_stone_top")  # pedestal
	ArenaBuilder.wall(world, Rect2(-20, -80, 20, 460))
	ArenaBuilder.wall(world, Rect2(640, -80, 20, 460))
	ArenaBuilder.solid(world, Rect2(24, 248, 96, 16))
	ArenaBuilder.solid(world, Rect2(520, 248, 96, 16))
	ArenaBuilder.oneway(world, Rect2(200, 212, 88, 8))
	ArenaBuilder.oneway(world, Rect2(352, 212, 88, 8))
	ArenaBuilder.solid(world, Rect2(256, 150, 128, 16), "tile_stone", "tile_stone_top")
	ArenaBuilder.oneway(world, Rect2(40, 168, 80, 8))
	ArenaBuilder.oneway(world, Rect2(520, 168, 80, 8))
	for r in PITS:
		var sp := Sprite2D.new()
		sp.texture = Art.tex("spikes")
		sp.centered = false
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, r.size.x, 10)
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.position = Vector2(r.position.x, 350)
		world.add_child(sp)
	# heaps of royal treasure
	var gold := Node2D.new()
	gold.z_index = 9
	gold.draw.connect(func():
		for x in [30.0, 200.0, 404.0, 574.0]:
			for i in 7:
				var c := UiTheme.GOLD if i % 2 == 0 else Color(1, 0.95, 0.6)
				gold.draw_rect(Rect2(x + i * 5, 316 - (3 - absi(i - 3)) * 2, 5, 4 + (3 - absi(i - 3)) * 2), c))
	world.add_child(gold)
	for x in [160.0, 480.0]:
		var t := Torch.new()
		t.position = Vector2(x, 140)
		t.z_index = -50
		world.add_child(t)
	spawn_points = [Vector2(70, 240), Vector2(570, 240), Vector2(240, 312), Vector2(400, 312)]
	kill_y = 380.0
	var halo := Node2D.new()
	halo.z_index = 19
	halo.draw.connect(func():
		var p := crown_pos.round()
		var pulse := 10.0 + sin(_glow_t * 5.0) * 2.0
		halo.draw_arc(p, pulse, 0, TAU, 20, Color(1, 0.9, 0.4, 0.55), 1.0)
		halo.draw_arc(p, pulse + 3, 0, TAU, 24, Color(1, 0.8, 0.3, 0.25), 1.0)
		if holder < 0:
			var by := p.y - 20 + sin(_glow_t * 6.0) * 2.0
			halo.draw_rect(Rect2(p.x - 3, by, 7, 1), UiTheme.GOLD)
			halo.draw_rect(Rect2(p.x - 2, by + 1, 5, 1), UiTheme.GOLD)
			halo.draw_rect(Rect2(p.x - 1, by + 2, 3, 1), UiTheme.GOLD)
			halo.draw_rect(Rect2(p.x, by + 3, 1, 1), UiTheme.GOLD))
	world.add_child(halo)
	crown_sprite = Art.sprite("crown")
	crown_sprite.z_index = 20
	crown_sprite.set_meta("halo", halo)
	world.add_child(crown_sprite)
	for p in players:
		scores[p.slot] = 0.0


func setup_decor() -> void:
	world.add_child(Ambience.new().setup("motes"))
	fx.floor_y = 320.0
	crows.add_perch(Vector2(270, 142), false)
	crows.add_perch(Vector2(600, 40), true)


func crown_state() -> Dictionary:
	return {"holder": holder, "pos": crown_pos}


func respawn_point(_k: Knight) -> Vector2:
	return [Vector2(72, 240), Vector2(568, 240)][randi() % 2]


func is_hazard_near(p: Vector2) -> bool:
	for r in PITS:
		if absf(p.x - r.get_center().x) < r.size.x * 0.5 + 6.0 and p.y > 300.0:
			return true
	return false


func safe_point(p: Vector2) -> Vector2:
	return Vector2(320 if absf(p.x - 320) < 200 else (60 if p.x < 320 else 580), p.y)


func arena_tick(delta: float) -> void:
	_glow_t += delta
	_protect = maxf(0.0, _protect - delta)
	for s in _cant_grab.keys():
		_cant_grab[s] = float(_cant_grab[s]) - delta
		if _cant_grab[s] <= 0.0:
			_cant_grab.erase(s)
	if holder >= 0:
		var k: Knight = by_slot[holder]
		crown_pos = k.global_position + Vector2(0, -30 + sin(_glow_t * 6.0))
		crown_vel = Vector2.ZERO
		if state == "play":
			_track_camping(k, delta)
			if not _camping:
				scores[holder] = float(scores[holder]) + delta
				Game.add_stat(holder, "crown_seconds_f", delta)
		if randf() < 0.3:
			fx.burst(crown_pos + Vector2(randf_range(-6, 6), -2), 1, [UiTheme.GOLD, Color.WHITE], 5, 15, -20.0, 0.5, 1)
	else:
		_crown_physics(delta)
		for k in knights:
			var kn: Knight = k
			if kn.is_alive() and kn.state != Knight.S.HITSTUN and not _cant_grab.has(kn.info.slot) and kn.hurt_box().grow(4).has_point(crown_pos):
				_grab(kn)
				break
	crown_sprite.position = crown_pos.round()
	(crown_sprite.get_meta("halo") as Node2D).queue_redraw()
	crown_sprite.modulate = Color(1, 1, 1) if not _camping else Color(1, 0.6, 0.6)


func _crown_physics(delta: float) -> void:
	if crown_vel == Vector2.ZERO and crown_pos == PEDESTAL:
		crown_pos.y = PEDESTAL.y + sin(_glow_t * 3.0) * 2.0 - 2.0
		return
	crown_vel.y += 600.0 * delta
	var next := crown_pos + crown_vel * delta
	if crown_vel.y > 0.0:
		var g := ground_below(crown_pos + Vector2(0, -2), crown_vel.y * delta + 8.0)
		if g != INF and next.y + 5.0 >= g:
			next.y = g - 5.0
			crown_vel = Vector2(crown_vel.x * 0.5, -crown_vel.y * 0.35)
			if absf(crown_vel.y) < 30.0:
				crown_vel = Vector2.ZERO
	if next.x < 6.0 or next.x > 634.0:
		crown_vel.x = -crown_vel.x * 0.6
		next.x = clampf(next.x, 6.0, 634.0)
	crown_pos = next
	if crown_pos.y > 360.0:
		crown_pos = PEDESTAL
		crown_vel = Vector2.ZERO
		fx.burst(PEDESTAL, 20, [UiTheme.GOLD, Color.WHITE], 30, 90, 0.0, 0.6, 1)
		hud.announce("THE CROWN RETURNS!", UiTheme.GOLD, "", 0.6, 16)
		Sound.play("crown")


func _grab(k: Knight) -> void:
	holder = k.info.slot
	k.holding_crown = true
	k.speed_mult = 0.88
	_protect = HOLD_PROTECT
	_trail.clear()
	_camping = false
	Sound.play("crown")
	fx.sparks(crown_pos, 10)
	fx.ring(crown_pos, 20.0, UiTheme.GOLD, 0.3, 2.0)
	fx.burst(crown_pos, 16, [UiTheme.GOLD, Color.WHITE], 40, 120, 100.0, 0.5, 1)
	fx.text(k.global_position + Vector2(0, -44), "%s HAS THE CROWN!" % k.info.display_name(), k.info.ui_color())
	if crowd:
		crowd.cheer(0.5)


func _drop(k: Knight, dir: int) -> void:
	if holder != k.info.slot:
		return
	holder = -1
	k.holding_crown = false
	k.speed_mult = 1.0
	_cant_grab[k.info.slot] = REGRAB_DELAY
	crown_vel = Vector2(dir * randf_range(80, 140), -240.0)
	_camping = false
	Sound.play("crown_drop")


func on_hit(atk: Knight, tgt: Knight, kind: String, lethal: bool) -> void:
	super.on_hit(atk, tgt, kind, lethal)
	if tgt.holding_crown and _protect <= 0.0:
		_drop(tgt, 1 if tgt.global_position.x >= atk.global_position.x else -1)
		fx.text(tgt.global_position + Vector2(0, -44), "STOLEN!" if randf() < 0.5 else "KNOCKED LOOSE!", atk.info.ui_color())
		crows.scare(tgt.global_position, 200.0)


func on_crown_lost(k: Knight) -> void:
	# fell into a pit while holding it: the crown goes home
	if holder == k.info.slot:
		holder = -1
		k.holding_crown = false
		k.speed_mult = 1.0
		crown_pos = PEDESTAL
		crown_vel = Vector2.ZERO
		hud.announce("THE CROWN RETURNS!", UiTheme.GOLD, "", 0.6, 16)


func _track_camping(k: Knight, delta: float) -> void:
	_trail.append([k.global_position, delta])
	var total := 0.0
	for i in range(_trail.size() - 1, -1, -1):
		total += float(_trail[i][1])
		if total > 3.0:
			_trail = _trail.slice(i)
			break
	if total < 3.0:
		_camping = false
		return
	var r := Rect2(_trail[0][0], Vector2.ZERO)
	for e in _trail:
		r = r.expand(e[0])
	var was := _camping
	_camping = r.size.x < 40.0 and r.size.y < 40.0
	if _camping and not was:
		fx.text(k.global_position + Vector2(0, -50), "THE KING DEMANDS ACTION! MOVE!", k.info.ui_color())
		Sound.play("penalty", -6.0)


func refresh_hud() -> void:
	for k in knights:
		var kn: Knight = k
		var s := float(scores.get(kn.info.slot, 0.0))
		var held := holder == kn.info.slot
		hud.set_value(kn.info.slot, "%.1f" % s, UiTheme.GOLD if held else Color.WHITE, "HELD" if held else "SEC")
		hud.highlight(kn.info.slot, held)


func on_time_up() -> void:
	_finish()


func force_end() -> void:
	_finish()


func _finish() -> void:
	var vals := {}
	for s in scores:
		vals[s] = int(float(scores[s]) * 10.0)  # tenths: ties are genuine ties
		Game.add_stat(s, "crown_seconds", int(float(scores[s])))
	var r := Scoring.rank_by_value(vals, true)
	var wpos := Vector2(-1, -1)
	if (r[0] as Array).size() == 1:
		wpos = (by_slot[r[0][0]] as Knight).global_position + Vector2(0, -20)
	end_round(r, "", wpos)
