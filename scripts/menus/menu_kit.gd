class_name MenuKit
extends RefCounted
## Shared helpers for menu screens: festive backdrop, titles and controller-friendly buttons.


static func backdrop(parent: Node, tex: String = "bg_menu", with_crowd: bool = true, dim: float = 0.0) -> Dictionary:
	var root := Node2D.new()
	root.z_index = -100
	parent.add_child(root)
	var bg := Art.sprite(tex, 1, false)
	root.add_child(bg)
	if tex == "bg_menu" or tex == "bg_joust":
		MinigameBase.add_clouds(root, "clouds_dusk" if tex == "bg_menu" else "clouds_day", 3.0)
	var crowd: Crowd = null
	if with_crowd and (tex == "bg_menu" or tex == "bg_joust"):
		crowd = Crowd.new()
		crowd.setup([Rect2(2, 172, 246, 64), Rect2(392, 172, 246, 64)], 1.0, 3)
		root.add_child(crowd)
		var king := Art.sprite("king", 1, false)
		king.position = Vector2(312, 226)
		root.add_child(king)
	var crows := Crows.new()
	root.add_child(crows)
	for x in [40.0, 150.0, 470.0, 590.0]:
		crows.add_perch(Vector2(x, 164), randf() < 0.5)
	if dim > 0.0:
		var c := ColorRect.new()
		c.color = Color(0.06, 0.03, 0.09, dim)
		c.size = Vector2(640, 360)
		root.add_child(c)
	return {"root": root, "crowd": crowd, "crows": crows}


static func title(parent: Node, text: String, y: float = 14.0, size: int = 24, color: Color = UiTheme.GOLD) -> Label:
	var l := UiTheme.label(text, size, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = Vector2(0, y)
	l.size = Vector2(640, size + 4)
	parent.add_child(l)
	return l


static func button(parent: Node, text: String, cb: Callable, size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func():
		Sound.play("menu_select")
		cb.call())
	b.focus_entered.connect(func(): Sound.play("menu_move", -4.0))
	b.mouse_entered.connect(func(): b.grab_focus())
	parent.add_child(b)
	return b


static func vbox(parent: Node, pos: Vector2, width: float, sep: int = 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = pos
	v.custom_minimum_size = Vector2(width, 0)
	v.size = Vector2(width, 0)
	v.add_theme_constant_override("separation", sep)
	parent.add_child(v)
	return v


static func panel(parent: Node, rect: Rect2, dark: bool = false) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", UiTheme.dark_panel() if dark else UiTheme.parchment_panel())
	parent.add_child(p)
	return p


static func hint(parent: Node, text: String) -> Label:
	var l := UiTheme.label(text, 8, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	l.position = Vector2(0, 346)
	l.size = Vector2(640, 10)
	parent.add_child(l)
	return l


static func knight_preview(parent: Node, p: PlayerInfo, pos: Vector2, scale_i: int = 2, show_tag: bool = false) -> KnightVisual:
	var kv := KnightVisual.new()
	parent.add_child(kv)
	kv.setup(p, show_tag)
	kv.position = pos
	kv.scale = Vector2(scale_i, scale_i)
	return kv
