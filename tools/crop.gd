extends SceneTree
## Dev helper: crop + nearest-upscale a screenshot for close inspection.
## godot --headless --script res://tools/crop.gd -- in.png out.png x y w h scale
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var im := Image.load_from_file(a[0])
	var r := Rect2i(int(a[2]), int(a[3]), int(a[4]), int(a[5]))
	var c := im.get_region(r)
	c.resize(r.size.x * int(a[6]), r.size.y * int(a[6]), Image.INTERPOLATE_NEAREST)
	c.save_png(a[1])
	quit()
