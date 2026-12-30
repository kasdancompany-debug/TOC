extends Control
## Join & customise. Press JUMP (A / SPACE / .) on any controller to join.
## UP/DOWN pick a row, LEFT/RIGHT change it, JUMP = ready, BLOCK = unready/leave.
## Empty slots are filled by CPU knights on the next screen.

const ROWS := ["COLOUR", "HELMET", "SHIELD"]

var slots: Array = []   # per slot: null or {info, row, ready}
var cards: Array = []
var _hint: Label
var _countdown: float = -1.0
var _solo: bool = false


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.45)
	_solo = Game.mode == Game.Mode.CHAMPIONSHIP
	var mode_name: String = ["TOURNAMENT", "QUICK PLAY", "ROYAL CHAMPIONSHIP"][Game.mode]
	MenuKit.title(self, "CHOOSE YOUR KNIGHT", 8, 24)
	var sub := UiTheme.label(mode_name + ("  -  ONE PLAYER" if _solo else "  -  1 TO 4 PLAYERS"), 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 36)
	sub.size = Vector2(640, 10)
	add_child(sub)
	for i in 4:
		slots.append(null)
		cards.append(_make_card(i))
	# returning players keep their devices and looks
	for h in Game.humans:
		var p: PlayerInfo = h
		if p.slot < 4 and Inputs.is_connected_device(p.device) and (not _solo or p.slot == 0):
			slots[p.slot] = {"info": p.copy(), "row": 0, "ready": false}
	_hint = MenuKit.hint(self, "")
	_refresh_all()
	Sound.music("menu")


func _make_card(i: int) -> Dictionary:
	var x := 14 + i * 156
	var p := MenuKit.panel(self, Rect2(x, 52, 146, 282), true)
	var head := UiTheme.label("P%d" % (i + 1), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	head.position = Vector2(0, 4)
	head.size = Vector2(146, 18)
	p.add_child(head)
	var stand := Node2D.new()
	stand.position = Vector2(73, 128)
	p.add_child(stand)
	var status := UiTheme.label("", 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	status.position = Vector2(4, 140)
	status.size = Vector2(138, 20)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD
	p.add_child(status)
	var rows: Array = []
	for r in ROWS.size():
		var l := UiTheme.label("", 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		l.position = Vector2(4, 172 + r * 22)
		l.size = Vector2(138, 20)
		p.add_child(l)
		rows.append(l)
	var dev := UiTheme.label("", 8, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	dev.position = Vector2(4, 262)
	dev.size = Vector2(138, 10)
	p.add_child(dev)
	return {"panel": p, "head": head, "stand": stand, "status": status, "rows": rows, "dev": dev, "kv": null}


func _used_devices() -> Array:
	var out: Array = []
	for s in slots:
		if s != null:
			out.append((s["info"] as PlayerInfo).device)
	return out


func _taken_colors(except_slot: int) -> Array:
	var out: Array = []
	for i in 4:
		if i != except_slot and slots[i] != null:
			out.append((slots[i]["info"] as PlayerInfo).color_idx)
	return out


func _physics_process(delta: float) -> void:
	# joining
	var d := Inputs.any_just_pressed("jump", _used_devices())
	if d == Inputs.NO_DEVICE:
		d = Inputs.any_just_pressed("attack", _used_devices())
	if d != Inputs.NO_DEVICE:
		_join(d)
	# back out to the menu
	if Inputs.any_just_pressed("block", _used_devices()) != Inputs.NO_DEVICE or (_count_joined() == 0 and Inputs.just_pressed(Inputs.KB_A, "pause")):
		Sound.play("menu_back")
		Game.goto("menu")
		return
	for i in 4:
		var s = slots[i]
		if s == null:
			continue
		var p: PlayerInfo = s["info"]
		var dev := p.device
		if not Inputs.is_connected_device(dev):
			slots[i] = null
			_refresh(i)
			continue
		if s["ready"]:
			if Inputs.just_pressed(dev, "block"):
				s["ready"] = false
				Sound.play("menu_back")
				_refresh(i)
			continue
		if Inputs.just_pressed(dev, "up"):
			s["row"] = wrapi(s["row"] - 1, 0, ROWS.size())
			Sound.play("menu_move")
			_refresh(i)
		if Inputs.just_pressed(dev, "down"):
			s["row"] = wrapi(s["row"] + 1, 0, ROWS.size())
			Sound.play("menu_move")
			_refresh(i)
		var dx := int(Inputs.just_pressed(dev, "right")) - int(Inputs.just_pressed(dev, "left"))
		if dx != 0:
			_change(i, dx)
		if Inputs.just_pressed(dev, "jump") or Inputs.just_pressed(dev, "attack"):
			s["ready"] = true
			Sound.play("menu_select")
			(cards[i]["kv"] as KnightVisual).flash(0.1)
			_refresh(i)
		elif Inputs.just_pressed(dev, "block"):
			slots[i] = null
			Sound.play("menu_back")
			_refresh(i)
	# all joined knights ready -> go
	if _count_joined() > 0 and _all_ready():
		if _countdown < 0.0:
			_countdown = 0.8
		_countdown -= delta
		if _countdown <= 0.0:
			_proceed()
	else:
		_countdown = -1.0
	for c in cards:
		if c["kv"]:
			(c["kv"] as KnightVisual).animate(delta, Vector2.ZERO, true)
	_update_hint()


func _process(_delta: float) -> void:
	for i in 4:
		var c: Dictionary = cards[i]
		if c["kv"] and slots[i] != null and slots[i]["ready"]:
			(c["kv"] as KnightVisual).pose_cheer(Time.get_ticks_msec() / 1000.0)


func _join(device: int) -> void:
	var limit := 1 if _solo else 4
	for i in limit:
		if slots[i] == null:
			var p := PlayerInfo.new()
			p.slot = i
			p.device = device
			p.is_ai = false
			var sig: Array = Cosmetics.SIGNATURE[i]
			p.color_idx = Profile.last_look.get("color", sig[0]) if i == 0 else sig[0]
			p.helmet_idx = Profile.last_look.get("helmet", sig[1]) if i == 0 else sig[1]
			p.emblem_idx = Profile.last_look.get("emblem", sig[2]) if i == 0 else sig[2]
			if not Profile.colors.has(p.color_idx):
				p.color_idx = 0
			if not Profile.helmets.has(p.helmet_idx):
				p.helmet_idx = 0
			if not Profile.emblems.has(p.emblem_idx):
				p.emblem_idx = 0
			var taken := _taken_colors(i)
			while taken.has(p.color_idx):
				p.color_idx = Profile.colors[(Profile.colors.find(p.color_idx) + 1) % Profile.colors.size()]
			slots[i] = {"info": p, "row": 0, "ready": false}
			Sound.play("crown")
			_refresh(i)
			return


func _change(i: int, dx: int) -> void:
	var s: Dictionary = slots[i]
	var p: PlayerInfo = s["info"]
	match s["row"]:
		0:
			var list: Array = Profile.colors
			var taken := _taken_colors(i)
			var idx := list.find(p.color_idx)
			for n in list.size():
				idx = wrapi(idx + dx, 0, list.size())
				if not taken.has(list[idx]):
					break
			p.color_idx = list[idx]
		1:
			var list2: Array = Profile.helmets
			p.helmet_idx = list2[wrapi(list2.find(p.helmet_idx) + dx, 0, list2.size())]
		2:
			var list3: Array = Profile.emblems
			p.emblem_idx = list3[wrapi(list3.find(p.emblem_idx) + dx, 0, list3.size())]
	Sound.play("menu_move")
	_refresh(i)


func _count_joined() -> int:
	var n := 0
	for s in slots:
		if s != null:
			n += 1
	return n


func _all_ready() -> bool:
	for s in slots:
		if s != null and not s["ready"]:
			return false
	return true


func _refresh_all() -> void:
	for i in 4:
		_refresh(i)


func _refresh(i: int) -> void:
	var c: Dictionary = cards[i]
	var s = slots[i]
	var stand: Node2D = c["stand"]
	if c["kv"]:
		(c["kv"] as Node).queue_free()
		c["kv"] = null
	var panel: Panel = c["panel"]
	var sb := UiTheme.dark_panel()
	if s == null:
		var locked := _solo and i > 0
		c["head"].text = "P%d" % (i + 1)
		c["head"].add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		c["status"].text = "CPU KNIGHT" if locked else "PRESS JUMP TO JOIN\n(A / SPACE / .)"
		for l in c["rows"]:
			(l as Label).text = ""
		c["dev"].text = "RIVAL" if locked else "CPU IF EMPTY"
		sb.border_color = Color(0.5, 0.45, 0.4)
		panel.add_theme_stylebox_override("panel", sb)
		return
	var p: PlayerInfo = s["info"]
	sb.border_color = p.ui_color()
	sb.set_border_width_all(3 if s["ready"] else 2)
	panel.add_theme_stylebox_override("panel", sb)
	c["head"].text = "P%d" % (i + 1)
	c["head"].add_theme_color_override("font_color", p.ui_color())
	var kv := KnightVisual.new()
	stand.add_child(kv)
	kv.setup(p, false)
	kv.scale = Vector2(3, 3)
	c["kv"] = kv
	c["status"].text = "READY!" if s["ready"] else "UP/DOWN + LEFT/RIGHT\nJUMP WHEN READY"
	c["status"].add_theme_color_override("font_color", UiTheme.GOLD if s["ready"] else Color.WHITE)
	var vals := [Cosmetics.color_name(p.color_idx), Cosmetics.HELMETS[p.helmet_idx], Cosmetics.EMBLEMS[p.emblem_idx]]
	for r in ROWS.size():
		var l: Label = c["rows"][r]
		var sel: bool = r == s["row"] and not s["ready"]
		l.text = ("< %s >" if sel else "%s") % vals[r]
		l.text = ROWS[r] + "\n" + l.text
		l.add_theme_color_override("font_color", UiTheme.GOLD if sel else Color(0.85, 0.85, 0.9))
	c["dev"].text = Inputs.device_label(p.device)


func _update_hint() -> void:
	var n := _count_joined()
	if n == 0:
		_hint.text = "PRESS JUMP ON YOUR CONTROLLER OR KEYBOARD TO JOIN   -   BLOCK / ESC: BACK"
	elif _all_ready():
		_hint.text = "TO THE LISTS!"
	else:
		_hint.text = "JUMP: READY   -   BLOCK: LEAVE   -   EMPTY SLOTS BECOME CPU KNIGHTS"


func _proceed() -> void:
	Game.humans = []
	var idx := 0
	for s in slots:
		if s != null:
			var p: PlayerInfo = (s["info"] as PlayerInfo).copy()
			p.slot = idx
			Game.humans.append(p)
			idx += 1
	if not Game.humans.is_empty():
		var p0: PlayerInfo = Game.humans[0]
		Profile.last_look = {"color": p0.color_idx, "helmet": p0.helmet_idx, "emblem": p0.emblem_idx}
		Profile.save_profile()
	set_physics_process(false)
	if Game.mode == Game.Mode.CHAMPIONSHIP:
		Game.goto("championship")
	else:
		Game.goto("setup")
