extends Control
## Event introduction card: title, one-line goal, only the controls this event uses
## (shown as the right gamepad buttons / keycaps for the humans playing), and ready chips.

var _ready_slots: Dictionary = {}
var _cards: Dictionary = {}
var _t: float = 0.0
var _started: bool = false
const AUTO_START := 12.0


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.62)
	var ev: Dictionary = Game.event_info()
	var header := "QUICK PLAY"
	if Game.tiebreak:
		header = "TIE-BREAK! A SUDDEN-DEATH JOUST DECIDES THE CHAMPION"
	elif Game.tournament != null:
		header = "EVENT %d OF %d" % [Game.tournament.index + 1, Game.tournament.events.size()]
		if Game.mode == Game.Mode.CHAMPIONSHIP:
			header = CpuRoster.TIERS[Game.champ_tier]["short"] + " TOURNAMENT  ·  " + header
	add_child(OutlineText.make(header, 8, Color.WHITE, Rect2(0, 10, 640, 12)))
	add_child(OutlineText.make(ev["name"], 27, UiTheme.GOLD, Rect2(0, 22, 640, 34)))
	add_child(OutlineText.make(ev["goal"], 8, Color(1, 0.88, 0.6), Rect2(0, 62, 640, 12)))
	_build_controls(ev)
	_build_players()
	MenuKit.hint(self, "EVERYONE PRESS ATTACK TO BEGIN")
	if Game.auto_test:
		_go()


func _methods() -> Array:
	var out: Array = []
	for p in Game.event_players:
		if p.is_ai:
			continue
		var m := InputIcon.method_for(p.device)
		if not out.has(m):
			out.append(m)
	if out.is_empty():
		out = ["pad", "kb1"]
	return out


func _build_controls(ev: Dictionary) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiTheme.parchment_panel())
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	box.add_child(v)
	var methods := _methods()
	for row in ev["controls"]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 3)
		for m in methods:
			if m != methods[0]:
				var slash := UiTheme.label("/", 8, UiTheme.INK)
				slash.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
				h.add_child(slash)
			h.add_child(InputIcon.make(m, row[0]))
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(6, 0)
		h.add_child(gap)
		var l := UiTheme.label(row[1], 8, UiTheme.INK)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		v.add_child(h)
	var tip := UiTheme.label(ev["tip"], 8, UiTheme.CRIMSON, HORIZONTAL_ALIGNMENT_CENTER)
	tip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	v.add_child(tip)
	# centre once the container has sized itself
	box.resized.connect(func(): box.position = Vector2(roundf((640 - box.size.x) * 0.5), 82))
	box.position = Vector2(150, 82)


func _build_players() -> void:
	var n: int = Game.event_players.size()
	var spacing := 640.0 / (n + 1)
	var i := 0
	for p in Game.event_players:
		var x := roundf(spacing * (i + 1))
		var kv := MenuKit.knight_preview(self, p, Vector2(x, 290), 2, false)
		kv.set_facing(1 if x < 320 else -1)
		add_child(OutlineText.make(p.display_name(), 8, p.ui_color(), Rect2(x - 70, 296, 140, 12)))
		var chip := PanelContainer.new()
		var cs := UiTheme.dark_panel()
		cs.set_content_margin_all(2)
		cs.border_color = Color(0.5, 0.5, 0.55) if p.is_ai else p.ui_color()
		chip.add_theme_stylebox_override("panel", cs)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		chip.add_child(row)
		var lbl := UiTheme.label("CPU" if p.is_ai else "PRESS", 8, Color(0.75, 0.75, 0.8) if p.is_ai else Color.WHITE)
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lbl)
		if not p.is_ai:
			row.add_child(InputIcon.make(InputIcon.method_for(p.device), "attack"))
		add_child(chip)
		chip.resized.connect(func(): chip.position = Vector2(roundf(x - chip.size.x * 0.5), 310))
		chip.position = Vector2(x - 30, 310)
		_cards[p.slot] = {"kv": kv, "chip": chip, "label": lbl, "row": row, "style": cs}
		if p.is_ai:
			_ready_slots[p.slot] = true
		i += 1


func _mark_ready(slot: int) -> void:
	_ready_slots[slot] = true
	var c: Dictionary = _cards[slot]
	var row: HBoxContainer = c["row"]
	for ch in row.get_children():
		if ch is InputIcon:
			ch.queue_free()
	(c["label"] as Label).text = "READY!"
	(c["label"] as Label).add_theme_color_override("font_color", UiTheme.GOLD)
	(c["style"] as StyleBoxFlat).bg_color = Color(0.3, 0.2, 0.04, 0.95)
	(c["kv"] as KnightVisual).flash(0.1)
	Sound.play("menu_select")


func _physics_process(delta: float) -> void:
	_t += delta
	for p in Game.event_players:
		if p.is_ai or _ready_slots.has(p.slot):
			continue
		if _t > 0.25 and (Inputs.just_pressed(p.device, "attack") or Inputs.just_pressed(p.device, "jump")):
			_mark_ready(p.slot)
	for s in _cards:
		var kv: KnightVisual = _cards[s]["kv"]
		if _ready_slots.has(s) and not Game.player(s).is_ai:
			kv.pose_cheer(_t + s)
		else:
			kv.animate(delta, Vector2.ZERO, true)
		if not _ready_slots.has(s):
			(_cards[s]["chip"] as Control).modulate.a = 0.7 + 0.3 * sin(_t * 6.0)
		else:
			(_cards[s]["chip"] as Control).modulate.a = 1.0
	if _ready_slots.size() >= Game.event_players.size() or _t > AUTO_START:
		_go()


func _go() -> void:
	if _started:
		return
	_started = true
	Game.start_event()
