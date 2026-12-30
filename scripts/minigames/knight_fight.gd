class_name KnightFight
extends PlatformArena
## KNIGHT FIGHT - last knight standing. 2 lives x 3 hearts.
## Time-up: remaining lives, then hearts decide; a tie at the top goes to sudden death.

const SPIKES := [Rect2(176, 312, 32, 8), Rect2(432, 312, 32, 8)]

var sudden_death: bool = false


func build_arena() -> void:
	title_text = "KNIGHT FIGHT"
	start_line = "FIGHT, YOU MAGNIFICENT FOOLS!"
	round_time = 75.0
	damage_mode = Knight.DamageMode.HP
	start_lives = 2
	start_hp = 3
	add_background("bg_rampart")
	crowd = Crowd.new()
	crowd.z_index = -60
	crowd.setup([Rect2(0, 246, 640, 18)], 0.9, 21)
	world.add_child(crowd)
	ArenaBuilder.solid(world, Rect2(0, 320, 640, 60), "tile_stone", "tile_stone_grass")
	ArenaBuilder.wall(world, Rect2(-20, -80, 20, 460))
	ArenaBuilder.wall(world, Rect2(640, -80, 20, 460))
	ArenaBuilder.oneway(world, Rect2(70, 272, 110, 8))
	ArenaBuilder.oneway(world, Rect2(460, 272, 110, 8))
	ArenaBuilder.oneway(world, Rect2(250, 222, 140, 8))
	ArenaBuilder.oneway(world, Rect2(36, 172, 100, 8))
	ArenaBuilder.oneway(world, Rect2(504, 172, 100, 8))
	ArenaBuilder.solid(world, Rect2(296, 140, 48, 16), "tile_stone", "tile_stone_top")
	for r in SPIKES:
		var sp := Sprite2D.new()
		sp.texture = Art.tex("spikes")
		sp.centered = false
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, r.size.x, 8)
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.position = r.position
		sp.z_index = 11
		world.add_child(sp)
	for x in [96.0, 300.0, 520.0]:
		var b := Banner.new()
		b.position = Vector2(x, 276)
		b.w = 16
		b.h = 30
		b.z_index = -55
		b.color = [Color(0.72, 0.12, 0.2), Color(0.1, 0.08, 0.14), Color(0.72, 0.12, 0.2)][[96.0, 300.0, 520.0].find(x)]
		world.add_child(b)
	for x in [40.0, 210.0, 430.0, 600.0]:
		var t := Torch.new()
		t.position = Vector2(x, 290)
		t.z_index = -55
		world.add_child(t)
	spawn_points = [Vector2(125, 262), Vector2(515, 262), Vector2(290, 212), Vector2(350, 212)]
	kill_y = 460.0


func setup_decor() -> void:
	fx.floor_y = 320.0
	for x in [52.0, 318.0, 560.0]:
		crows.add_perch(Vector2(x, 164 if x != 318.0 else 132), randf() < 0.5)


func respawn_point(_k: Knight) -> Vector2:
	# respawn as far from other knights as possible
	var best: Vector2 = spawn_points[0]
	var best_d := -1.0
	for sp in spawn_points:
		var d := INF
		for o in knights:
			var kn: Knight = o
			if kn.is_alive():
				d = minf(d, kn.global_position.distance_to(sp))
		if d > best_d:
			best_d = d
			best = sp
	return best


func is_hazard_near(p: Vector2) -> bool:
	for r in SPIKES:
		if r.grow(6).has_point(p + Vector2(0, -2)):
			return true
	return false


func arena_tick(_delta: float) -> void:
	for k in knights:
		var kn: Knight = k
		if not kn.is_alive():
			continue
		for r in SPIKES:
			if r.grow_individual(2, 4, 2, 0).has_point(kn.global_position + Vector2(0, -1)):
				if kn.invuln <= 0.0:
					fx.sparks(kn.global_position, 8)
					Sound.play("hit")
					Sound.play("boing", -4.0)
					fx.text(kn.global_position + Vector2(0, -36), "OUCH!", Color(1, 0.5, 0.4))
				kn.hazard_hit(Vector2(-kn.facing * 60.0, -380.0))


func check_end() -> void:
	var standing := standing_slots()
	if standing.size() <= 1:
		var wpos := Vector2(-1, -1)
		if standing.size() == 1:
			wpos = (by_slot[standing[0]] as Knight).global_position + Vector2(0, -20)
		end_round(elimination_rankings(), "", wpos)


func on_time_up() -> void:
	var standing := standing_slots()
	var vals := {}
	for s in standing:
		var k: Knight = by_slot[s]
		vals[s] = k.lives * 10 + maxi(k.hp, 0)
	var groups := Scoring.rank_by_value(vals, true)
	if groups.size() > 0 and (groups[0] as Array).size() > 1 and not sudden_death:
		sudden_death = true
		time_left = 20.0
		# lower-ranked survivors are placed now (worst first), the leaders fight on
		for i in range(groups.size() - 1, 0, -1):
			for s in groups[i]:
				(by_slot[s] as Knight).eliminate()
			eliminated_groups.append((groups[i] as Array).duplicate())
		for s in groups[0]:
			var k: Knight = by_slot[s]
			k.lives = 1
			k.hp = 1
		hud.announce("SUDDEN DEATH!", Color(1, 0.4, 0.3), "ONE HEART. ONE LIFE. NO MERCY.", 1.2)
		Sound.play("fanfare_short")
		return
	var rankings := groups.duplicate()
	for i in range(eliminated_groups.size() - 1, -1, -1):
		rankings.append(eliminated_groups[i])
	end_round(rankings, "TIME!")


func force_end() -> void:
	on_time_up()
	if state != "ending":
		end_round(elimination_rankings(), "TIME!")
