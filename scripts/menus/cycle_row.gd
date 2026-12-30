class_name CycleRow
extends Button
## A focusable option row: "LABEL   < VALUE >". Left/right (or accept) cycles values.

signal value_changed(index: int)

var caption: String = ""
var values: Array = []
var index: int = 0


func setup(cap: String, vals: Array, start: int, width: float = 300.0) -> CycleRow:
	caption = cap
	values = vals
	index = clampi(start, 0, maxi(0, vals.size() - 1))
	custom_minimum_size = Vector2(width, 0)
	focus_mode = Control.FOCUS_ALL
	add_theme_font_size_override("font_size", 16)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	focus_entered.connect(func(): Sound.play("menu_move", -4.0))
	mouse_entered.connect(func(): grab_focus())
	pressed.connect(func(): step(1))
	_refresh()
	return self


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		step(-1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		step(1)
		accept_event()


func step(d: int) -> void:
	if values.is_empty():
		return
	index = wrapi(index + d, 0, values.size())
	Sound.play("menu_move")
	_refresh()
	value_changed.emit(index)


func set_index(i: int) -> void:
	index = clampi(i, 0, values.size() - 1)
	_refresh()


func _refresh() -> void:
	text = "%s  < %s >" % [caption, str(values[index]) if not values.is_empty() else ""]
