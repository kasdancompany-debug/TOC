class_name Combat
extends RefCounted
## Hitbox vs hurtbox resolution between platform knights, plus the feedback for each hit.
## Order is shuffled per frame so no slot gets a systematic advantage on trades.


static func resolve(knights: Array, arena) -> void:
	var order: Array = knights.duplicate()
	order.shuffle()
	for a in order:
		var atk: Knight = a
		if not atk.is_alive():
			continue
		var box := atk.attack_box()
		if box.size == Vector2.ZERO:
			continue
		for t in knights:
			var tgt: Knight = t
			if tgt == atk or not tgt.is_alive() or atk.hit_list.has(tgt.info.slot):
				continue
			if not box.intersects(tgt.hurt_box()):
				continue
			atk.hit_list.append(tgt.info.slot)
			var kind := atk.attack_kind
			var result := tgt.receive_hit(atk, kind)
			var at: Vector2 = box.get_center().lerp(tgt.hurt_box().get_center(), 0.5)
			match result:
				"blocked":
					arena.fx.sparks(at, 10)
					arena.fx.star(at, 7.0, Color(0.6, 0.8, 1.0))
					arena.fx.ring(at, 9.0, Color(0.6, 0.8, 1.0), 0.15, 1.0)
					tgt.visual.jitter(0.08)
					Sound.play("clang", -2.0)
					Fx.hitstop(0.04)
				"hit":
					if kind == "down":
						atk.velocity.y = -340.0  # pogo bounce
					var lethal := not tgt.is_alive()
					Fx.hitstop(0.11 if lethal else 0.06)
					arena.shake(5.0 if lethal else 2.5)
					arena.fx.sparks(at, 14 if lethal else 8)
					arena.fx.star(at, 14.0 if lethal else 9.0, Color.WHITE if lethal else UiTheme.GOLD)
					arena.fx.ring(at, 14.0 if lethal else 10.0, UiTheme.GOLD, 0.2, 2.0)
					if kind == "bash" or lethal:
						arena.fx.explosion(at, 1.2 if lethal else 0.8)
					var dir := Vector2(signf(tgt.global_position.x - atk.global_position.x), -0.3)
					Fx.kick(dir * (1.6 if lethal else 0.8))
					arena.fx.burst(at, 6, [Color.WHITE], 40, 120, 0.0, 0.15, 2)
					Sound.play("bash" if kind == "bash" else "hit", 0.0)
					Sound.play("clang", -8.0, 0.1, 1.3)
					if lethal:
						Fx.flash(Color(1, 1, 1, 0.4), 0.08)
					arena.on_hit(atk, tgt, kind, lethal)
