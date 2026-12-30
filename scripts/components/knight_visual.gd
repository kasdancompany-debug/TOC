class_name KnightVisual
extends Node2D
## Layered, palette-tinted knight rig shared by every mode (and menus).
## Origin = feet centre; the knight is ~32px tall. Facing flips only the inner rig, so
## the player indicator never mirrors.

const FRAME_IDLE := 0
const FRAME_RUN1 := 1
const FRAME_RUN2 := 2
const FRAME_JUMP := 3
const FRAME_MOUNT := 4
const HELMET_Y := -19.0
const SHIELD_REST := Vector2(2, -12)

var rig: Node2D
var body_armor: Sprite2D
var body_cloth: Sprite2D
var cape_line: Sprite2D
var cape_cloth: Sprite2D
var helmet: Node2D
var helmet_metal: Sprite2D
var helmet_accent: Sprite2D
var shield: Node2D
var sword_pivot: Node2D
var sword: Sprite2D
var marker: Node2D

var info: PlayerInfo
var facing: int = 1
var mounted: bool = false
var sword_angle: float = 35.0
var shield_pos := SHIELD_REST
var show_marker: bool = true
var _run_t: float = 0.0
var _bob: float = 0.0
var _flash_t: float = 0.0
var _squash: float = 0.0
var _jitter: float = 0.0
var _lunge: float = 0.0
var helmet_off: bool = false


func setup(p: PlayerInfo, show_tag: bool = true) -> void:
	info = p
	show_marker = show_tag
	rig = Node2D.new()
	add_child(rig)
	sword_pivot = Node2D.new()
	sword_pivot.position = Vector2(5, -11)
	sword_pivot.z_index = -1
	rig.add_child(sword_pivot)
	sword = Art.sprite("sword", 1, false)
	sword.offset = Vector2(-4, -17)
	sword_pivot.add_child(sword)
	cape_cloth = Art.sprite("cape_cloth", 3, false)
	cape_cloth.offset = Vector2(-10, -20)
	rig.add_child(cape_cloth)
	cape_line = Art.sprite("cape_line", 3, false)
	cape_line.offset = Vector2(-10, -20)
	rig.add_child(cape_line)
	body_armor = Art.sprite("knight_armor", 5, false)
	body_armor.offset = Vector2(-10, -20)
	rig.add_child(body_armor)
	body_cloth = Art.sprite("knight_cloth", 5, false)
	body_cloth.offset = Vector2(-10, -20)
	rig.add_child(body_cloth)
	helmet = Node2D.new()
	helmet.position = Vector2(0, HELMET_Y)
	rig.add_child(helmet)
	helmet_metal = Art.sprite("helmet_metal", 10, false)
	helmet_metal.offset = Vector2(-8, -12)
	helmet.add_child(helmet_metal)
	helmet_accent = Art.sprite("helmet_accent", 10, false)
	helmet_accent.offset = Vector2(-8, -12)
	helmet.add_child(helmet_accent)
	shield = Node2D.new()
	rig.add_child(shield)
	var sm := Art.sprite("shield_metal", 1, false)
	sm.offset = Vector2(-6, -8)
	shield.add_child(sm)
	var sc := Art.sprite("shield_cloth", 1, false)
	sc.offset = Vector2(-6, -8)
	sc.name = "Cloth"
	shield.add_child(sc)
	var em := Sprite2D.new()
	em.texture = Art.tex("shield_emblems")
	em.hframes = 8
	em.centered = false
	em.offset = Vector2(-3, -4)
	em.name = "Emblem"
	shield.add_child(em)
	marker = Node2D.new()
	marker.position = Vector2(0, -38)
	marker.draw.connect(_draw_marker)
	add_child(marker)
	marker.visible = show_tag
	apply_cosmetics()


func apply_cosmetics() -> void:
	if info == null:
		return
	var t := info.tint()
	body_cloth.modulate = t
	cape_cloth.modulate = t.darkened(0.15)
	helmet_metal.frame = clampi(info.helmet_idx, 0, 9)
	helmet_accent.frame = clampi(info.helmet_idx, 0, 9)
	helmet_accent.modulate = t
	# the Warlord helm comes with a spiked mace (cosmetic only: same reach and timing)
	sword.texture = Art.tex("mace" if info.helmet_idx == 9 else "sword")
	(shield.get_node("Cloth") as Sprite2D).modulate = t
	(shield.get_node("Emblem") as Sprite2D).frame = clampi(info.emblem_idx, 0, 7)
	marker.queue_redraw()


## Compact player indicator: a coloured pennant; humans also get their number.
func _draw_marker() -> void:
	if info == null:
		return
	var c := info.ui_color()
	var k := Color(0.08, 0.04, 0.1)
	if info.is_ai:
		marker.draw_rect(Rect2(-3, -1, 7, 1), k)
		marker.draw_rect(Rect2(-3, 0, 7, 2), c)
		marker.draw_rect(Rect2(-2, 2, 5, 1), c)
		marker.draw_rect(Rect2(-1, 3, 3, 1), c)
		marker.draw_rect(Rect2(0, 4, 1, 1), c)
		return
	var txt := "P%d" % (info.slot + 1)
	marker.draw_rect(Rect2(-8, -9, 17, 10), k)
	marker.draw_rect(Rect2(-7, -8, 15, 8), c.darkened(0.55))
	marker.draw_rect(Rect2(-7, -8, 15, 1), c)
	marker.draw_string(UiTheme.font, Vector2(-6, -1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	marker.draw_rect(Rect2(-2, 1, 5, 1), k)
	marker.draw_rect(Rect2(-1, 1, 3, 2), c)
	marker.draw_rect(Rect2(0, 3, 1, 1), c)


func set_facing(f: int) -> void:
	if f != 0:
		facing = signi(f)
		rig.scale.x = facing * absf(rig.scale.x if rig.scale.x != 0 else 1.0)


func set_mounted(m: bool) -> void:
	mounted = m
	body_armor.frame = FRAME_MOUNT if m else FRAME_IDLE
	body_cloth.frame = body_armor.frame
	cape_line.frame = 1 if m else 0
	cape_cloth.frame = cape_line.frame


func land_squash(strength: float = 1.0) -> void:
	_squash = clampf(strength, 0.3, 1.6)


## Shake the sprite in place (used during hit-stop so the victim "vibrates").
func jitter(t: float = 0.12) -> void:
	_jitter = t


## Quick forward lean on attacks.
func lunge() -> void:
	_lunge = 1.0


## Per-frame animation for platform knights.
func animate(delta: float, vel: Vector2, on_floor: bool) -> void:
	var frame := FRAME_IDLE
	var cape := 0
	if mounted:
		frame = FRAME_MOUNT
		cape = 1
	elif not on_floor:
		frame = FRAME_JUMP
		cape = 2 if vel.y > 0 else 1
	elif absf(vel.x) > 12.0:
		_run_t += delta * absf(vel.x) / 11.0
		frame = FRAME_RUN1 if int(_run_t) % 2 == 0 else FRAME_RUN2
		cape = 1
	else:
		_run_t = 0.0
	body_armor.frame = frame
	body_cloth.frame = frame
	cape_line.frame = cape
	cape_cloth.frame = cape
	_bob += delta
	var bob_y := 0.0
	if frame == FRAME_RUN2:
		bob_y = -1.0
	elif frame == FRAME_IDLE and not mounted:
		bob_y = -1.0 if fmod(_bob, 1.2) < 0.6 else 0.0
	if not helmet_off:
		helmet.position = Vector2(0, HELMET_Y + bob_y)
	sword_pivot.rotation_degrees = sword_angle
	shield.position = shield_pos + Vector2(0, bob_y)
	# squash & stretch (integer-ish so pixels stay readable)
	if _squash > 0.0:
		_squash = maxf(0.0, _squash - delta * 8.0)
	var sy := 1.0 - 0.22 * _squash
	if not on_floor and not mounted:
		sy = 1.0 + clampf(-vel.y / 2200.0, -0.08, 0.16)
	rig.scale = Vector2(facing * (2.0 - sy), sy)
	var jx := 0.0
	if _jitter > 0.0:
		_jitter -= delta
		jx = (2.0 if fmod(_jitter, 0.04) < 0.02 else -2.0)
	if _lunge > 0.0:
		_lunge = maxf(0.0, _lunge - delta * 7.0)
	rig.position.x = jx + roundf(_lunge * 3.0) * facing
	rig.skew = -0.12 * _lunge * facing
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			rig.modulate = Color.WHITE


func flash(duration: float = 0.08) -> void:
	_flash_t = duration
	rig.modulate = Color(4, 4, 4) if Settings.flashing else Color(1.0, 0.55, 0.55)


## Detaches the helmet as flying debris.
func pop_helmet(fx: PixelFx, impulse: Vector2) -> void:
	if helmet_off or fx == null:
		return
	helmet_off = true
	helmet.visible = false
	fx.debris_helmet(helmet.global_position + Vector2(0, -6), impulse, info)


func restore_helmet() -> void:
	helmet_off = false
	helmet.visible = true


func reset_pose() -> void:
	sword_angle = 35.0
	shield_pos = SHIELD_REST
	rig.rotation = 0
	rig.position = Vector2.ZERO
	restore_helmet()


## Simple standalone animations for menus and ceremonies.
func pose_cheer(t: float) -> void:
	sword_angle = -10.0 + sin(t * 10.0) * 25.0
	helmet.position.y = HELMET_Y - absf(sin(t * 10.0)) * 2.0
	rig.position.y = -absf(sin(t * 5.0)) * 3.0


func pose_sad(t: float) -> void:
	sword_angle = 150.0
	helmet.position = Vector2(1, HELMET_Y + 1 + sin(t * 2.0) * 0.6)
	rig.position.y = 0
