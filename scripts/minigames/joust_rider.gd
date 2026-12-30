class_name JoustRider
extends Node2D
## A horse with a mounted knight and lance. Origin = hooves on the ground.
## Facing is applied to the whole rider via `body.scale.x`.

const LANCE_RAISED := -62.0

var info: PlayerInfo
var body: Node2D
var horse: Sprite2D
var horse_cloth: Sprite2D
var knight: KnightVisual
var lance_pivot: Node2D
var lance: Sprite2D
var lance_band: Sprite2D
var legs: Node2D
var facing: int = 1
var speed: float = 0.0
var gallop_t: float = 0.0
var lance_angle: float = LANCE_RAISED
var target_lance_angle: float = LANCE_RAISED
var shield_up: bool = false
var has_knight: bool = true
var lance_broken: bool = false


func setup(p: PlayerInfo) -> void:
	info = p
	body = Node2D.new()
	add_child(body)
	legs = Node2D.new()
	legs.draw.connect(_draw_legs)
	body.add_child(legs)
	horse = Art.sprite("horse", 1, false)
	horse.offset = Vector2(-36, -52)
	body.add_child(horse)
	horse_cloth = Art.sprite("horse_cloth", 1, false)
	horse_cloth.offset = horse.offset
	horse_cloth.modulate = p.tint()
	body.add_child(horse_cloth)
	knight = KnightVisual.new()
	body.add_child(knight)
	knight.setup(p, false)
	knight.set_mounted(true)
	knight.position = Vector2(-4, -28)
	lance_pivot = Node2D.new()
	lance_pivot.position = Vector2(2, -40)
	body.add_child(lance_pivot)
	lance = Art.sprite("lance", 1, false)
	lance.offset = Vector2(-12, -3)
	lance_pivot.add_child(lance)
	lance_band = Art.sprite("lance_band", 1, false)
	lance_band.offset = lance.offset
	lance_band.modulate = p.tint()
	lance_pivot.add_child(lance_band)
	set_facing(1)


func set_facing(f: int) -> void:
	facing = f
	body.scale.x = f


func reset_for_pass() -> void:
	lance_broken = false
	lance.visible = true
	lance_band.visible = true
	lance.region_enabled = false
	lance_band.region_enabled = false
	target_lance_angle = LANCE_RAISED
	lance_angle = LANCE_RAISED
	shield_up = false
	knight.shield_pos = KnightVisual.SHIELD_REST


func break_lance() -> void:
	lance_broken = true
	lance.region_enabled = true
	lance.region_rect = Rect2(0, 0, 22, 7)
	lance_band.visible = false


func lance_tip_global() -> Vector2:
	return lance_pivot.to_global(Vector2(52, 0))


func animate(delta: float) -> void:
	gallop_t += delta * (2.0 + speed / 18.0)
	var bounce := 0.0
	if speed > 5.0:
		bounce = -absf(sin(gallop_t * 1.6)) * 2.0
	horse.position.y = roundf(bounce)
	horse_cloth.position.y = horse.position.y
	if has_knight:
		knight.position.y = -28 + roundf(bounce * 1.3)
	lance_pivot.position.y = -40 + roundf(bounce * 1.3)
	lance_angle = move_toward(lance_angle, target_lance_angle, delta * 520.0)
	lance_pivot.rotation_degrees = lance_angle
	knight.shield_pos = knight.shield_pos.lerp(Vector2(9, -15) if shield_up else KnightVisual.SHIELD_REST, minf(1.0, delta * 30.0))
	knight.animate(delta, Vector2.ZERO, true)
	legs.queue_redraw()


func _draw_legs() -> void:
	var dark := Color(0.29, 0.16, 0.1)
	var hoof := Color(0.1, 0.06, 0.12)
	var offs := [Vector2(-16, 0), Vector2(-9, 0), Vector2(14, 0), Vector2(21, 0)]
	for i in 4:
		var phase := gallop_t * 1.6 + (0.0 if i % 2 == 0 else PI) + (0.6 if i >= 2 else 0.0)
		var swing := sin(phase) * (6.0 if speed > 5.0 else 0.0)
		var lift := maxf(0.0, -cos(phase)) * (4.0 if speed > 5.0 else 0.0)
		var top := Vector2(offs[i].x, -16)
		var foot := Vector2(offs[i].x + swing, -lift)
		var steps := 14
		for s in steps:
			var p := top.lerp(foot, float(s) / steps).floor()
			legs.draw_rect(Rect2(p, Vector2(3, 1.5)), dark)
		legs.draw_rect(Rect2(foot.floor() + Vector2(0, -2), Vector2(4, 3)), hoof)
