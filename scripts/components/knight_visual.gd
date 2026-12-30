class_name KnightVisual
extends Node2D
## Layered, palette-tinted knight rig shared by every mode (and menus).
## Origin = feet centre. Facing is applied to the inner rig, so labels never flip.

const FRAME_IDLE := 0
const FRAME_RUN1 := 1
const FRAME_RUN2 := 2
const FRAME_JUMP := 3
const FRAME_MOUNT := 4

var rig: Node2D
var body_armor: Sprite2D
var body_cloth: Sprite2D
var helmet: Node2D
var helmet_metal: Sprite2D
var helmet_accent: Sprite2D
var shield: Node2D
var sword_pivot: Node2D
var sword: Sprite2D
var tag_label: Label

var info: PlayerInfo
var facing: int = 1
var mounted: bool = false
var sword_angle: float = 35.0
var shield_pos := Vector2(1, -8)
var _run_t: float = 0.0
var _bob: float = 0.0
var _flash_t: float = 0.0
var helmet_off: bool = false


func setup(p: PlayerInfo, show_tag: bool = true) -> void:
	info = p
	rig = Node2D.new()
	add_child(rig)
	sword_pivot = Node2D.new()
	sword_pivot.position = Vector2(3, -8)
	sword_pivot.z_index = -1
	rig.add_child(sword_pivot)
	sword = Art.sprite("sword", 1, false)
	sword.offset = Vector2(-2, -12)
	sword_pivot.add_child(sword)
	body_armor = Art.sprite("knight_armor", 5, false)
	body_armor.offset = Vector2(-8, -14)
	rig.add_child(body_armor)
	body_cloth = Art.sprite("knight_cloth", 5, false)
	body_cloth.offset = Vector2(-8, -14)
	rig.add_child(body_cloth)
	helmet = Node2D.new()
	helmet.position = Vector2(0, -13)
	rig.add_child(helmet)
	helmet_metal = Art.sprite("helmet_metal", 8, false)
	helmet_metal.offset = Vector2(-6, -9)
	helmet.add_child(helmet_metal)
	helmet_accent = Art.sprite("helmet_accent", 8, false)
	helmet_accent.offset = Vector2(-6, -9)
	helmet.add_child(helmet_accent)
	shield = Node2D.new()
	rig.add_child(shield)
	var sm := Art.sprite("shield_metal", 1, false)
	sm.offset = Vector2(-4, -6)
	shield.add_child(sm)
	var sc := Art.sprite("shield_cloth", 1, false)
	sc.offset = Vector2(-4, -6)
	sc.name = "Cloth"
	shield.add_child(sc)
	var em := Sprite2D.new()
	em.texture = Art.tex("shield_emblems")
	em.hframes = 8
	em.centered = false
	em.offset = Vector2(-2, -4)
	em.name = "Emblem"
	shield.add_child(em)
	if show_tag:
		tag_label = UiTheme.label("", 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		tag_label.position = Vector2(-20, -36)
		tag_label.size = Vector2(40, 8)
		add_child(tag_label)
	apply_cosmetics()


func apply_cosmetics() -> void:
	if info == null:
		return
	var t := info.tint()
	body_cloth.modulate = t
	helmet_metal.frame = clampi(info.helmet_idx, 0, 7)
	helmet_accent.frame = clampi(info.helmet_idx, 0, 7)
	helmet_accent.modulate = t
	(shield.get_node("Cloth") as Sprite2D).modulate = t
	(shield.get_node("Emblem") as Sprite2D).frame = clampi(info.emblem_idx, 0, 7)
	if tag_label:
		tag_label.text = info.tag()
		tag_label.add_theme_color_override("font_color", info.ui_color())


func set_facing(f: int) -> void:
	if f != 0:
		facing = signi(f)
		rig.scale.x = facing


func set_mounted(m: bool) -> void:
	mounted = m
	body_armor.frame = FRAME_MOUNT if m else FRAME_IDLE
	body_cloth.frame = body_armor.frame


## Per-frame animation for platform knights.
func animate(delta: float, vel: Vector2, on_floor: bool) -> void:
	var frame := FRAME_IDLE
	if mounted:
		frame = FRAME_MOUNT
	elif not on_floor:
		frame = FRAME_JUMP
	elif absf(vel.x) > 12.0:
		_run_t += delta * absf(vel.x) / 9.0
		frame = FRAME_RUN1 if int(_run_t) % 2 == 0 else FRAME_RUN2
	else:
		_run_t = 0.0
	body_armor.frame = frame
	body_cloth.frame = frame
	_bob += delta
	var bob_y := 0.0
	if frame == FRAME_RUN2:
		bob_y = -1.0
	elif frame == FRAME_IDLE and not mounted:
		bob_y = -1.0 if fmod(_bob, 1.2) < 0.6 else 0.0
	if not helmet_off:
		helmet.position = Vector2(0, -13 + bob_y)
	body_armor.position.y = 0
	sword_pivot.rotation_degrees = sword_angle
	shield.position = shield_pos + Vector2(0, bob_y)
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			rig.modulate = Color.WHITE


func flash(duration: float = 0.08) -> void:
	_flash_t = duration
	rig.modulate = Color(4, 4, 4) if Settings.flashing else Color(1.0, 0.55, 0.55)


## Detaches the helmet as flying debris; returns nothing, spawns into fx.
func pop_helmet(fx: PixelFx, impulse: Vector2) -> void:
	if helmet_off or fx == null:
		return
	helmet_off = true
	helmet.visible = false
	var gpos := helmet.global_position
	fx.debris_helmet(gpos + Vector2(0, -5), impulse, info)


func restore_helmet() -> void:
	helmet_off = false
	helmet.visible = true


func reset_pose() -> void:
	sword_angle = 35.0
	shield_pos = Vector2(1, -8)
	rig.rotation = 0
	rig.position = Vector2.ZERO
	restore_helmet()


## Simple standalone animations for menus and ceremonies.
func pose_cheer(t: float) -> void:
	sword_angle = -10.0 + sin(t * 10.0) * 25.0
	helmet.position.y = -13 - absf(sin(t * 10.0)) * 2.0
	rig.position.y = -absf(sin(t * 5.0)) * 3.0


func pose_sad(t: float) -> void:
	sword_angle = 150.0
	helmet.position = Vector2(1, -12 + sin(t * 2.0) * 0.6)
	rig.position.y = 0
