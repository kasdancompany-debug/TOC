extends CanvasLayer
## Fast fade-to-black scene changes.

var _rect: ColorRect
var _busy: bool = false
var _queued: String = ""


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0.05, 0.03, 0.08, 0.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func is_busy() -> bool:
	return _busy


func go(path: String, fade: float = 0.15) -> void:
	if _busy:
		_queued = path  # honour the latest request once the current fade completes
		return
	_busy = true
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_rect, "color:a", 1.0, fade)
	await t.finished
	get_tree().paused = false
	Fx.reset()
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Scene change failed: " + path)
	await get_tree().process_frame
	await get_tree().process_frame
	var t2 := create_tween().set_ignore_time_scale(true)
	t2.tween_property(_rect, "color:a", 0.0, fade)
	await t2.finished
	_busy = false
	if _queued != "":
		var next := _queued
		_queued = ""
		go(next, fade)
