class_name PauseMenu
extends CanvasLayer
## Pause overlay. Also used when a controller disconnects mid-round.

signal resumed
signal restart_requested
signal quit_requested
signal cpu_takeover_requested(slot: int)

var _box: VBoxContainer
var _title: Label
var _msg: Label
var _cpu_button: Button
var _waiting_slot: int = -1
var _first: Button


func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.02, 0.08, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(160, 70)
	panel.custom_minimum_size = Vector2(320, 0)
	add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	panel.add_child(_box)
	_title = UiTheme.label("PAUSED", 24, UiTheme.CRIMSON, HORIZONTAL_ALIGNMENT_CENTER)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.25))
	_box.add_child(_title)
	_msg = UiTheme.label("", 8, UiTheme.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	_msg.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_box.add_child(_msg)
	_first = _button("RESUME", _resume)
	_cpu_button = _button("LET A CPU TAKE OVER", _cpu_takeover)
	_button("RESTART EVENT", func(): restart_requested.emit())
	_button("QUIT TO MAIN MENU", func(): quit_requested.emit())


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func():
		Sound.play("menu_select")
		cb.call())
	b.focus_entered.connect(func(): Sound.play("menu_move", -6.0))
	_box.add_child(b)
	return b


func open(message: String = "", disconnected_slot: int = -1) -> void:
	_waiting_slot = disconnected_slot
	_title.text = "PAUSED" if disconnected_slot < 0 else "CONTROLLER LOST"
	_msg.text = message
	_msg.visible = message != ""
	_cpu_button.visible = disconnected_slot >= 0
	visible = true
	get_tree().paused = true
	Sound.play("menu_back")
	(_cpu_button if disconnected_slot >= 0 else _first).grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func waiting_slot() -> int:
	return _waiting_slot


func _resume() -> void:
	if _waiting_slot >= 0:
		return  # must reconnect or hand over to a CPU first
	close()
	resumed.emit()


func _cpu_takeover() -> void:
	var s := _waiting_slot
	_waiting_slot = -1
	close()
	cpu_takeover_requested.emit(s)


func device_reconnected() -> void:
	if _waiting_slot >= 0:
		_waiting_slot = -1
		close()
		resumed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") and _waiting_slot < 0:
		get_viewport().set_input_as_handled()
		_resume()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START and _waiting_slot < 0:
		get_viewport().set_input_as_handled()
		_resume()
