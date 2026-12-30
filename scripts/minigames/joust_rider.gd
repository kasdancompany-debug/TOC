class_name JoustRider
extends Node2D
## A barded warhorse with a mounted knight and lance. Origin = hooves on the ground.
## The body art is a sprite; legs, tail, mane flutter, caparison hem and reins are drawn
## as pixel clusters each frame so the gallop is fully articulated.

const LANCE_RAISED := -62.0
# hip/shoulder joints relative to origin (facing right): back pair, front pair
const JOINTS := [Vector2(-17, -17), Vector2(-11, -17), Vector2(15, -17), Vector2(21, -17)]
const THIGH := 9.0
const SHIN := 9.0

var info: PlayerInfo
var body: Node2D
var horse: Sprite2D
var horse_cloth: Sprite2D
var knight: KnightVisual
var lance_pivot: Node2D
var lance: Sprite2D
var lance_band: Sprite2D
var legs: Node2D
var overlay: Node2D
var facing: int = 1
var speed: float = 0.0
var gallop_t: float = 0.0
var lance_angle: float = LANCE_RAISED
var target_lance_angle: float = LANCE_RAISED
var shield_up: bool = false
var has_knight: bool = true
var lance_broken: bool = false
var _bounce: float = 0.0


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
	overlay = Node2D.new()
	overlay.draw.connect(_draw_overlay)
	body.add_child(overlay)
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
	var running := speed > 5.0
	gallop_t += delta * (1.2 + speed / 26.0) if running else delta * 0.4
	_bounce = 0.0
	if running:
		# the body rises during the suspension phase of the gallop
		_bounce = -roundf(maxf(0.0, sin(gallop_t * TAU)) * 2.0)
	horse.position.y = _bounce
	horse_cloth.position.y = _bounce
	if has_knight:
		knight.position.y = -28 + _bounce + (1 if running and fmod(gallop_t, 1.0) < 0.5 else 0)
	lance_pivot.position.y = -40 + _bounce
	lance_angle = move_toward(lance_angle, target_lance_angle, delta * 520.0)
	lance_pivot.rotation_degrees = lance_angle + (sin(gallop_t * TAU) * 1.5 if running and target_lance_angle == LANCE_RAISED else 0.0)
	knight.shield_pos = knight.shield_pos.lerp(Vector2(9, -15) if shield_up else KnightVisual.SHIELD_REST, minf(1.0, delta * 30.0))
	knight.animate(delta, Vector2.ZERO, true)
	legs.queue_redraw()
	overlay.queue_redraw()


## Rotary gallop: each leg gets a phase; thigh and shin angles come from a small curve.
func _leg_angles(phase: float) -> Vector2:
	var p := fposmod(phase, 1.0)
	if speed <= 5.0:
		return Vector2(0.05, -0.05)
	# stance (reaching back under the body) then swing (folding and reaching forward)
	if p < 0.45:
		var t := p / 0.45
		return Vector2(lerpf(0.55, -0.5, t), lerpf(0.1, -0.15, t))
	var s := (p - 0.45) / 0.55
	var thigh := lerpf(-0.5, 0.55, s)
	var shin := -1.4 * sin(s * PI)
	return Vector2(thigh, shin)


func _draw_leg(j: Vector2, ang: Vector2, near: bool) -> void:
	var base := Color(0.42, 0.25, 0.15) if near else Color(0.3, 0.17, 0.1)
	var lite := base.lightened(0.18)
	var k := Color(0.1, 0.06, 0.12)
	var knee := j + Vector2(sin(ang.x), cos(ang.x)) * THIGH
	var a2 := ang.x + ang.y
	var hoof := knee + Vector2(sin(a2), cos(a2)) * SHIN
	for seg in [[j, knee, 4.0], [knee, hoof, 3.0]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var w: float = seg[2]
		var n := int(a.distance_to(b)) + 1
		for i in n + 1:
			var p := a.lerp(b, float(i) / n).floor()
			legs.draw_rect(Rect2(p.x - w * 0.5 - 1, p.y, w + 2, 1), k)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n).floor()
			legs.draw_rect(Rect2(p.x - w * 0.5, p.y, w, 1), base)
			legs.draw_rect(Rect2(p.x + w * 0.5 - 1, p.y, 1, 1), lite)
	# white sock + hoof
	var hf := hoof.floor()
	legs.draw_rect(Rect2(hf.x - 2, hf.y - 3, 4, 2), Color(0.92, 0.9, 0.86) if near else Color(0.7, 0.68, 0.64))
	legs.draw_rect(Rect2(hf.x - 3, hf.y - 1, 6, 3), k)
	legs.draw_rect(Rect2(hf.x - 2, hf.y - 1, 4, 2), Color(0.2, 0.14, 0.12))


func _draw_legs() -> void:
	var y := _bounce
	var phases := [0.0, 0.12, 0.5, 0.62]
	# far legs first (darker), then near legs
	for i in [1, 3, 0, 2]:
		var near: bool = i == 0 or i == 2
		_draw_leg(JOINTS[i] + Vector2(0, y), _leg_angles(gallop_t + phases[i]), near)


func _draw_overlay() -> void:
	var t := gallop_t
	var y := _bounce
	var k := Color(0.1, 0.06, 0.12)
	var tint := info.tint()
	# flowing tail
	for i in 9:
		var sway := sin(t * TAU - i * 0.5) * (i * 0.35) * (1.0 if speed > 5.0 else 0.3)
		var p := Vector2(-31 - i * 1.6, -36 + y + i * 1.7 + sway).floor()
		overlay.draw_rect(Rect2(p.x - 1, p.y - 1, 4, 4), k)
		overlay.draw_rect(Rect2(p.x, p.y, 2, 3), Color(0.22, 0.13, 0.08))
	# caparison hem flutter (tinted scallops below the cloth)
	for i in 8:
		var hx := -25.0 + i * 6.5
		var wob := roundf(sin(t * TAU * 1.0 + i * 0.9) * 1.5)
		var p := Vector2(hx, -11 + y + wob)
		overlay.draw_rect(Rect2(p.x - 1, p.y - 1, 6, 5), k)
		overlay.draw_rect(Rect2(p.x, p.y, 4, 3), tint.darkened(0.2))
		overlay.draw_rect(Rect2(p.x + 1, p.y + 3, 2, 1), tint.darkened(0.35))
	# mane flutter along the neck
	for i in 5:
		var p := Vector2(16 + i * 2, -46 + y + i * 2 + roundf(sin(t * TAU + i) * 1.0))
		overlay.draw_rect(Rect2(p.x - 3, p.y, 3, 2), Color(0.16, 0.1, 0.07))
	# steel chanfron and plume on the head
	overlay.draw_rect(Rect2(25, -50 + y, 8, 4), k)
	overlay.draw_rect(Rect2(26, -49 + y, 6, 2), Color(0.66, 0.69, 0.79))
	overlay.draw_rect(Rect2(25, -56 + y, 2, 6), tint)
	overlay.draw_rect(Rect2(24, -57 + y, 3, 2), tint.lightened(0.2))
	# saddle cantle and reins
	if has_knight:
		overlay.draw_rect(Rect2(-14, -36 + y, 4, 6), k)
		overlay.draw_rect(Rect2(-13, -35 + y, 2, 5), UiTheme.GOLD)
		var hand := Vector2(6, -33 + y)
		var mouth := Vector2(35, -37 + y)
		var n := 14
		for i in n:
			var p := hand.lerp(mouth, float(i) / n) + Vector2(0, sin(float(i) / n * PI) * 2.0)
			overlay.draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(0.3, 0.18, 0.1))
