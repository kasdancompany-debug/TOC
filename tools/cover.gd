extends Node
## Renders box/key art from the real game sprites: the four signature knights, logo,
## castle at sunset and crows. Output: marketing/art/cover_keyart.png (1440x2304, Switch
## case ratio) + a 920x430 Steam header. Platform header and rating are left for the
## publisher (top strip kept clean). Run windowed: godot --path . res://tools/cover.tscn

const W := 480
const H := 768


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://marketing/art"))
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	var root := Node2D.new()
	vp.add_child(root)
	_compose(root)
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var big := img.duplicate() as Image
	big.resize(W * 3, H * 3, Image.INTERPOLATE_NEAREST)
	big.save_png("res://marketing/art/cover_keyart.png")
	img.save_png("res://marketing/art/cover_keyart_1x.png")
	# Steam header capsule (920x430): crop the logo + knights band and scale.
	var cap := img.get_region(Rect2i(0, 70, W, 225))
	cap.resize(920, 431, Image.INTERPOLATE_NEAREST)
	cap.crop(920, 430)
	cap.save_png("res://marketing/art/steam_header_920x430.png")
	print("cover rendered")
	get_tree().quit()


func _compose(root: Node2D) -> void:
	# sky + sunset lists (background art at 2x)
	var sky := ColorRect.new()
	sky.size = Vector2(W, H)
	sky.color = Color8(62, 52, 120)
	root.add_child(sky)
	var bg := Sprite2D.new()
	bg.texture = Art.tex("bg_menu")
	bg.centered = false
	bg.region_enabled = true
	bg.region_rect = Rect2(200, 0, 240, 300)
	bg.scale = Vector2(2, 2)
	bg.position = Vector2(0, 70)
	root.add_child(bg)
	var clouds := Sprite2D.new()
	clouds.texture = Art.tex("clouds_dusk")
	clouds.centered = false
	clouds.region_enabled = true
	clouds.region_rect = Rect2(100, 0, 240, 140)
	clouds.scale = Vector2(2, 2)
	clouds.position = Vector2(0, 40)
	clouds.modulate = Color(1, 1, 1, 0.9)
	root.add_child(clouds)
	# the crowd cheering in the stands
	var crowd := Crowd.new()
	crowd.setup([Rect2(202, 176, 46, 60), Rect2(392, 176, 46, 60)], 1.0, 5)
	crowd.excitement = 1.2
	crowd.scale = Vector2(2, 2)
	crowd.position = Vector2(-400, 70)
	root.add_child(crowd)
	var king := Art.sprite("king", 1, false)
	king.scale = Vector2(2, 2)
	king.position = Vector2(-400 + 312 * 2, 70 + 211 * 2)
	root.add_child(king)
	# soft vignette darkening toward the edges for focus
	var vign := Node2D.new()
	vign.draw.connect(func():
		for i in 10:
			var a := 0.05 * (10 - i) / 10.0
			vign.draw_rect(Rect2(0, 0, 8 + i * 6, H), Color(0.05, 0.02, 0.08, a))
			vign.draw_rect(Rect2(W - 8 - i * 6, 0, 8 + i * 6, H), Color(0.05, 0.02, 0.08, a)))
	root.add_child(vign)
	# crows wheeling in the sky
	for c in [[60, 210, 3, false], [400, 240, 3, true], [110, 300, 2, false], [350, 190, 2, true], [430, 330, 2, true]]:
		var cs := Art.sprite("crow_fly", 2)
		cs.frame = randi() % 2
		cs.position = Vector2(c[0], c[1])
		cs.scale = Vector2(c[2], c[2])
		cs.flip_h = c[3]
		root.add_child(cs)
	# rocky ledge the heroes stand on
	var ledge := Node2D.new()
	ledge.draw.connect(func():
		var k := Color8(20, 12, 26)
		var pts := PackedVector2Array([Vector2(0, 640), Vector2(60, 612), Vector2(150, 604), Vector2(240, 596), Vector2(330, 604), Vector2(420, 612), Vector2(W, 636), Vector2(W, H), Vector2(0, H)])
		ledge.draw_colored_polygon(pts, Color8(70, 58, 80))
		for i in pts.size() - 3:
			ledge.draw_line(pts[i], pts[i + 1], Color8(130, 110, 130), 3.0)
		for i in 26:
			var x := 12 + i * 18
			ledge.draw_rect(Rect2(x, 640 + (i % 3) * 22, 10, 3), Color8(50, 40, 60))
		ledge.draw_rect(Rect2(0, H - 4, W, 4), k))
	root.add_child(ledge)
	# the four signature knights (game rigs at 5x)
	var spots := [Vector2(96, 640), Vector2(186, 618), Vector2(292, 632), Vector2(392, 642)]
	var order := [1, 2, 0, 3]   # blue, green, red (centre), purple
	for i in 4:
		var sig: Array = Cosmetics.SIGNATURE[order[i]]
		var p := PlayerInfo.new()
		p.color_idx = sig[0]
		p.helmet_idx = sig[1]
		p.emblem_idx = sig[2]
		var kv := KnightVisual.new()
		root.add_child(kv)
		kv.setup(p, false)
		kv.position = spots[i]
		kv.scale = Vector2(6, 6)
		kv.set_facing(-1 if order[i] == 3 else 1)
		match order[i]:
			0:
				kv.sword_angle = -35.0      # red raises his sword high
				kv.sword_pivot.z_index = 3
				kv.shield_pos = Vector2(4, -12)
			1:
				kv.sword_angle = 60.0
				kv.shield_pos = Vector2(8, -13)   # blue braces behind the fleur shield
			2:
				kv.sword.visible = false       # the archer carries only her bow
				var bow := Art.sprite("bow")
				bow.position = Vector2(9, -14)
				bow.rotation = -0.5
				kv.rig.add_child(bow)          # green draws a bow
			3:
				kv.sword_angle = -40.0         # purple brandishes the mace
				kv.sword_pivot.z_index = 3
		kv.animate(0.0, Vector2.ZERO, true)
		kv.sword_pivot.rotation_degrees = kv.sword_angle
		kv.z_index = 2 if order[i] == 0 else 1
	# logo on top
	var logo := Sprite2D.new()
	logo.texture = Art.tex("logo")
	logo.centered = false
	logo.position = Vector2(10, 70)
	root.add_child(logo)
	# tagline ribbon
	var rib := Node2D.new()
	rib.draw.connect(func():
		var k := Color8(20, 12, 26)
		var parch := UiTheme.PARCHMENT
		rib.draw_colored_polygon(PackedVector2Array([Vector2(36, 664), Vector2(70, 664), Vector2(70, 712), Vector2(36, 712), Vector2(50, 688)]), parch.darkened(0.25))
		rib.draw_colored_polygon(PackedVector2Array([Vector2(W - 36, 664), Vector2(W - 70, 664), Vector2(W - 70, 712), Vector2(W - 36, 712), Vector2(W - 50, 688)]), parch.darkened(0.25))
		rib.draw_rect(Rect2(60, 656, W - 120, 48), k)
		rib.draw_rect(Rect2(62, 658, W - 124, 44), parch)
		rib.draw_rect(Rect2(62, 658, W - 124, 2), Color.WHITE)
		rib.draw_rect(Rect2(62, 698, W - 124, 4), parch.darkened(0.15)))
	root.add_child(rib)
	var t1 := Label.new()
	t1.text = "FOUR KNIGHTS. ONE CROWN."
	t1.add_theme_font_override("font", UiTheme.display)
	t1.add_theme_font_size_override("font_size", 18)
	t1.add_theme_color_override("font_color", UiTheme.INK)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.position = Vector2(0, 660)
	t1.size = Vector2(W, 20)
	root.add_child(t1)
	var t2 := t1.duplicate() as Label
	t2.text = "ABSOLUTELY NO DIGNITY."
	t2.add_theme_color_override("font_color", UiTheme.CRIMSON)
	t2.position = Vector2(0, 680)
	root.add_child(t2)
	var studio := OutlineText.make("KASDAN STUDIOS", 8, Color(1, 0.92, 0.75), Rect2(0, 744, W - 14, 12), HORIZONTAL_ALIGNMENT_RIGHT)
	root.add_child(studio)
