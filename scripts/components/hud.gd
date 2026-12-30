class_name Hud
extends CanvasLayer
## Shared in-game HUD: one panel per knight, a round timer and herald announcements.

const PANEL_X := [4, 118, 408, 522]
const PANEL_W := 114

var panels: Dictionary = {}   # slot -> {root, name, value, hearts}
var timer_label: Label
var _announce: Label
var _sub: Label
var _announce_tween: Tween


func _init() -> void:
	layer = 10


func setup(players: Array) -> void:
	var i := 0
	for p in players:
		_make_panel(p, i)
		i += 1
	timer_label = UiTheme.label("", 16, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	timer_label.position = Vector2(270, 4)
	timer_label.size = Vector2(100, 18)
	add_child(timer_label)
	_announce = UiTheme.label("", 24, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_announce.position = Vector2(0, 110)
	_announce.size = Vector2(640, 30)
	_announce.visible = false
	add_child(_announce)
	_sub = UiTheme.label("", 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.position = Vector2(0, 142)
	_sub.size = Vector2(640, 10)
	_sub.visible = false
	add_child(_sub)


func _make_panel(p: PlayerInfo, idx: int) -> void:
	var root := Panel.new()
	root.position = Vector2(PANEL_X[idx % 4], 3)
	root.size = Vector2(PANEL_W, 22)
	var sb := UiTheme.dark_panel()
	sb.border_color = p.ui_color()
	sb.set_border_width_all(1)
	root.add_theme_stylebox_override("panel", sb)
	add_child(root)
	var icon_m := Art.sprite("helmet_metal", 8, false)
	icon_m.frame = clampi(p.helmet_idx, 0, 7)
	icon_m.position = Vector2(3, 6)
	root.add_child(icon_m)
	var icon_a := Art.sprite("helmet_accent", 8, false)
	icon_a.frame = icon_m.frame
	icon_a.modulate = p.tint()
	icon_a.position = icon_m.position
	root.add_child(icon_a)
	var name_l := UiTheme.label(p.display_name(), 8, p.ui_color())
	name_l.position = Vector2(18, 2)
	name_l.size = Vector2(PANEL_W - 20, 8)
	name_l.clip_text = true
	root.add_child(name_l)
	var tag := UiTheme.label(p.tag(), 8, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
	tag.position = Vector2(PANEL_W - 40, 2)
	tag.size = Vector2(36, 8)
	root.add_child(tag)
	var value := UiTheme.label("", 8, Color.WHITE)
	value.position = Vector2(18, 12)
	value.size = Vector2(PANEL_W - 20, 8)
	root.add_child(value)
	var hearts := Node2D.new()
	hearts.position = Vector2(18, 12)
	root.add_child(hearts)
	panels[p.slot] = {"root": root, "name": name_l, "value": value, "hearts": hearts, "style": sb}


func set_value(slot: int, text: String, color: Color = Color.WHITE) -> void:
	if panels.has(slot):
		var l: Label = panels[slot]["value"]
		l.text = text
		l.add_theme_color_override("font_color", color)


func set_hearts(slot: int, hp: int, max_hp: int, lives: int = -1) -> void:
	if not panels.has(slot):
		return
	var h: Node2D = panels[slot]["hearts"]
	for c in h.get_children():
		c.queue_free()
	for i in max_hp:
		var s := Art.sprite("heart" if i < hp else "heart_empty", 1, false)
		s.position = Vector2(i * 8, 0)
		h.add_child(s)
	if lives >= 0:
		var l: Label = panels[slot]["value"]
		l.text = "x%d" % lives
		l.position = Vector2(18 + max_hp * 8 + 4, 12)


func set_out(slot: int, out: bool) -> void:
	if panels.has(slot):
		(panels[slot]["root"] as Control).modulate = Color(1, 1, 1, 0.4) if out else Color.WHITE


func set_timer(t: float) -> void:
	timer_label.text = str(int(ceil(maxf(t, 0.0))))
	timer_label.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if t < 10.0 else UiTheme.GOLD)


func hide_timer() -> void:
	timer_label.visible = false


func announce(text: String, color: Color = UiTheme.GOLD, sub: String = "", dur: float = 1.3, size: int = 24) -> void:
	_announce.text = text
	_announce.add_theme_font_size_override("font_size", size)
	_announce.add_theme_constant_override("shadow_offset_x", size / 8)
	_announce.add_theme_constant_override("shadow_offset_y", size / 8)
	_announce.add_theme_color_override("font_color", color)
	_announce.visible = true
	_announce.modulate.a = 1.0
	_announce.position.y = 96
	_sub.text = sub
	_sub.visible = sub != ""
	_sub.modulate.a = 1.0
	if _announce_tween:
		_announce_tween.kill()
	_announce_tween = create_tween().set_ignore_time_scale(true)
	_announce_tween.tween_property(_announce, "position:y", 110.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_announce_tween.tween_interval(dur)
	_announce_tween.tween_property(_announce, "modulate:a", 0.0, 0.25)
	_announce_tween.parallel().tween_property(_sub, "modulate:a", 0.0, 0.25)
