class_name Hud
extends CanvasLayer
## Shared in-game HUD built from Control containers so nothing clips or overlaps.
## One PlayerPanel per knight (portrait, "NAME · TAG", big value, hearts/sub-stat),
## a centre timer, herald announcements and an elimination ribbon.

const PANEL_X := [4, 142, 364, 502]
const PANEL_SIZE := Vector2(134, 34)

var panels: Dictionary = {}   # slot -> {root, name, value, sub, hearts, style}
var timer_label: Label
var _timer_box: PanelContainer
var _announce: OutlineText
var _sub: OutlineText
var _announce_tween: Tween
var _ribbon: Control
var _ribbon_text: Label
var _ribbon_sub: Label
var _ribbon_tween: Tween


func _init() -> void:
	layer = 10


func setup(players: Array) -> void:
	var i := 0
	for p in players:
		_make_panel(p, i)
		i += 1
	_timer_box = PanelContainer.new()
	_timer_box.position = Vector2(290, 3)
	_timer_box.custom_minimum_size = Vector2(60, 30)
	var tsb := UiTheme.dark_panel()
	tsb.set_content_margin_all(2)
	_timer_box.add_theme_stylebox_override("panel", tsb)
	add_child(_timer_box)
	timer_label = UiTheme.label("", 16, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer_box.add_child(timer_label)
	_announce = OutlineText.make("", 27, UiTheme.GOLD, Rect2(0, 110, 640, 40))
	_announce.visible = false
	add_child(_announce)
	_sub = OutlineText.make("", 16, Color.WHITE, Rect2(0, 146, 640, 22))
	_sub.visible = false
	add_child(_sub)
	_build_ribbon()


func _make_panel(p: PlayerInfo, idx: int) -> void:
	var root := PanelContainer.new()
	root.position = Vector2(PANEL_X[idx % 4], 2)
	root.custom_minimum_size = PANEL_SIZE
	root.size = PANEL_SIZE
	root.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.04, 0.09, 0.92)
	sb.border_color = p.ui_color()
	sb.set_border_width_all(2)
	sb.anti_aliasing = false
	sb.set_content_margin_all(3)
	root.add_theme_stylebox_override("panel", sb)
	add_child(root)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	root.add_child(row)
	# portrait: tinted heraldic frame with the knight's helmet
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(24, 26)
	portrait.draw.connect(func():
		portrait.draw_rect(Rect2(0, 0, 24, 26), Color(0.04, 0.02, 0.06))
		portrait.draw_rect(Rect2(1, 1, 22, 24), p.tint().darkened(0.45))
		portrait.draw_rect(Rect2(1, 1, 22, 1), UiTheme.GOLD)
		portrait.draw_rect(Rect2(1, 24, 22, 1), UiTheme.GOLD.darkened(0.3)))
	row.add_child(portrait)
	var hm := Art.sprite("helmet_metal", 10, false)
	hm.frame = clampi(p.helmet_idx, 0, 9)
	hm.position = Vector2(4, 3)
	portrait.add_child(hm)
	var ha := Art.sprite("helmet_accent", 10, false)
	ha.frame = hm.frame
	ha.modulate = p.tint()
	ha.position = hm.position
	portrait.add_child(ha)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var tag_plate := Control.new()
	tag_plate.position = Vector2(0, 18)
	tag_plate.size = Vector2(24, 8)
	tag_plate.draw.connect(func():
		var t := p.tag()
		var w := UiTheme.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		tag_plate.draw_rect(Rect2(0, 0, 24, 8), Color(0.04, 0.02, 0.06, 0.9))
		tag_plate.draw_string(UiTheme.font, Vector2(roundf((24 - w) * 0.5), 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE if not p.is_ai else Color(0.75, 0.75, 0.8)))
	portrait.add_child(tag_plate)
	var name_l := UiTheme.label(p.display_name(), 8, p.ui_color())
	name_l.clip_text = true
	name_l.custom_minimum_size = Vector2(96, 9)
	col.add_child(name_l)
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 3)
	vrow.custom_minimum_size = Vector2(96, 17)
	col.add_child(vrow)
	var hearts := HBoxContainer.new()
	hearts.add_theme_constant_override("separation", 1)
	hearts.alignment = BoxContainer.ALIGNMENT_CENTER
	vrow.add_child(hearts)
	var value := UiTheme.label("", 16, Color.WHITE)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.clip_text = true
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vrow.add_child(value)
	var sub := UiTheme.label("", 8, Color(1, 1, 1, 0.75))
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vrow.add_child(sub)
	panels[p.slot] = {"root": root, "name": name_l, "value": value, "sub": sub, "hearts": hearts, "style": sb}


func set_value(slot: int, text: String, color: Color = Color.WHITE, sub_text: String = "") -> void:
	if not panels.has(slot):
		return
	var l: Label = panels[slot]["value"]
	if l.text != text:
		var was := l.text
		l.text = text
		l.add_theme_font_size_override("font_size", 16 if text.length() <= 6 else 8)
		if was != "":
			_pop(panels[slot]["root"])
	l.add_theme_color_override("font_color", color)
	(panels[slot]["sub"] as Label).text = sub_text


## Little bounce on the panel when its number changes.
func _pop(c: Control) -> void:
	if c.has_meta("popping"):
		return
	c.set_meta("popping", true)
	var y0 := 2.0
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(c, "position:y", y0 + 3.0, 0.05)
	t.tween_property(c, "position:y", y0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): c.remove_meta("popping"))


func set_hearts(slot: int, hp: int, max_hp: int, lives: int = -1) -> void:
	if not panels.has(slot):
		return
	var h: HBoxContainer = panels[slot]["hearts"]
	var key := "%d/%d/%d" % [hp, max_hp, lives]
	if h.get_meta("key", "") == key:
		return
	var had := h.get_meta("had", -1) as int
	h.set_meta("key", key)
	h.set_meta("had", hp)
	if had >= 0 and had != hp:
		_pop(panels[slot]["root"])
	for c in h.get_children():
		c.queue_free()
	for i in max_hp:
		var tr := TextureRect.new()
		tr.texture = Art.tex("heart" if i < hp else "heart_empty")
		tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		tr.custom_minimum_size = Vector2(7, 14)
		h.add_child(tr)
	(panels[slot]["value"] as Label).text = ""
	(panels[slot]["sub"] as Label).text = "x%d" % lives if lives >= 0 else ""


func set_out(slot: int, out: bool) -> void:
	if panels.has(slot):
		(panels[slot]["root"] as Control).modulate = Color(1, 1, 1, 0.38) if out else Color.WHITE


func highlight(slot: int, on: bool) -> void:
	if panels.has(slot):
		var sb: StyleBoxFlat = panels[slot]["style"]
		sb.bg_color = Color(0.3, 0.22, 0.05, 0.95) if on else Color(0.07, 0.04, 0.09, 0.92)


func set_timer(t: float) -> void:
	timer_label.text = str(int(ceil(maxf(t, 0.0))))
	timer_label.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if t < 10.0 else UiTheme.GOLD)


func hide_timer() -> void:
	_timer_box.visible = false


func announce(text: String, color: Color = UiTheme.GOLD, sub: String = "", dur: float = 1.3, size: int = 24) -> void:
	_announce.text = text
	_announce.font_size = 27 if size >= 24 else (18 if size >= 16 else size)
	_announce.color = color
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


func _build_ribbon() -> void:
	_ribbon = Control.new()
	_ribbon.position = Vector2(-700, 150)
	_ribbon.size = Vector2(640, 40)
	_ribbon.draw.connect(func():
		var k := Color(0.06, 0.03, 0.08)
		_ribbon.draw_rect(Rect2(0, 0, 640, 40), k)
		_ribbon.draw_rect(Rect2(0, 2, 640, 36), UiTheme.CRIMSON.darkened(0.2))
		_ribbon.draw_rect(Rect2(0, 3, 640, 2), UiTheme.GOLD)
		_ribbon.draw_rect(Rect2(0, 35, 640, 2), UiTheme.GOLD.darkened(0.25))
		var crow := Art.tex("crow_perch")
		for x in [40.0, 592.0]:
			_ribbon.draw_texture_rect(crow, Rect2(x, 8, 18, 16), false))
	add_child(_ribbon)
	_ribbon_text = UiTheme.label("", 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_ribbon_text.add_theme_font_override("font", UiTheme.display)
	_ribbon_text.add_theme_font_size_override("font_size", 18)
	_ribbon_text.position = Vector2(0, 4)
	_ribbon_text.size = Vector2(640, 20)
	_ribbon.add_child(_ribbon_text)
	_ribbon_sub = UiTheme.label("", 8, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_ribbon_sub.position = Vector2(0, 25)
	_ribbon_sub.size = Vector2(640, 10)
	_ribbon.add_child(_ribbon_sub)


## Big crimson banner sweep for eliminations and dramatic moments.
func ribbon(text: String, sub: String = "", color: Color = Color.WHITE, dur: float = 1.1) -> void:
	_ribbon_text.text = text
	_ribbon_text.add_theme_color_override("font_color", color)
	_ribbon_sub.text = sub
	if _ribbon_tween:
		_ribbon_tween.kill()
	_ribbon.position.x = -660
	_ribbon_tween = create_tween().set_ignore_time_scale(true)
	_ribbon_tween.tween_property(_ribbon, "position:x", 0.0, 0.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_ribbon_tween.tween_interval(dur)
	_ribbon_tween.tween_property(_ribbon, "position:x", 660.0, 0.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
