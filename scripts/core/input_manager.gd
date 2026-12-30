extends Node
## Polls every input device once per physics frame and exposes per-device state.
## Device ids: KB_A (-1) = left keyboard, KB_B (-2) = right keyboard, 0+ = joypads.
## Gameplay never reads Godot's global actions, so every knight is bound to exactly one device.

signal device_connected(device: int)
signal device_disconnected(device: int)

const NO_DEVICE := -99
const KB_A := -1
const KB_B := -2
const DEADZONE := 0.3
const ACTIONS := ["left", "right", "up", "down", "jump", "attack", "block", "pause"]

const KEYS := {
	KB_A: {
		"left": [KEY_A], "right": [KEY_D], "up": [KEY_W], "down": [KEY_S],
		"jump": [KEY_SPACE], "attack": [KEY_F], "block": [KEY_G], "pause": [KEY_ESCAPE],
	},
	KB_B: {
		"left": [KEY_LEFT], "right": [KEY_RIGHT], "up": [KEY_UP], "down": [KEY_DOWN],
		"jump": [KEY_PERIOD, KEY_KP_0], "attack": [KEY_COMMA, KEY_KP_1], "block": [KEY_M, KEY_KP_2],
		"pause": [KEY_BACKSPACE, KEY_KP_ENTER],
	},
}

const PAD_BUTTONS := {
	"jump": [JOY_BUTTON_A],
	"attack": [JOY_BUTTON_X, JOY_BUTTON_Y],
	"block": [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER],
	"pause": [JOY_BUTTON_START],
}

var _held: Dictionary = {}   # device -> {action: bool}
var _prev: Dictionary = {}
var _move: Dictionary = {}   # device -> Vector2
var _connected: Array[int] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_connected = Input.get_connected_joypads()
	for d in devices():
		_reset(d)


func devices() -> Array[int]:
	var out: Array[int] = [KB_A, KB_B]
	out.append_array(_connected)
	return out


func is_connected_device(device: int) -> bool:
	return device == KB_A or device == KB_B or _connected.has(device)


func device_label(device: int) -> String:
	match device:
		KB_A:
			return "KEYBOARD L"
		KB_B:
			return "KEYBOARD R"
		NO_DEVICE:
			return "CPU"
	return "PAD %d" % (device + 1)


func _reset(d: int) -> void:
	var blank := {}
	for a in ACTIONS:
		blank[a] = false
	_held[d] = blank.duplicate()
	_prev[d] = blank.duplicate()
	_move[d] = Vector2.ZERO


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		if not _connected.has(device):
			_connected.append(device)
		_reset(device)
		device_connected.emit(device)
	else:
		_connected.erase(device)
		_reset(device)
		device_disconnected.emit(device)


func _physics_process(_delta: float) -> void:
	poll()


func poll() -> void:
	for d in devices():
		if not _held.has(d):
			_reset(d)
		_prev[d] = (_held[d] as Dictionary).duplicate()
		var h: Dictionary = _held[d]
		var mv := Vector2.ZERO
		if d < 0:
			var map: Dictionary = KEYS[d]
			for a in ACTIONS:
				h[a] = _any_key(map[a])
			mv = Vector2(float(h["right"]) - float(h["left"]), float(h["down"]) - float(h["up"]))
			if d == KB_A:
				# mouse buttons double as attack / block for the left-keyboard player
				if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
					h["attack"] = true
				if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
					h["block"] = true
		else:
			var stick := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
			if stick.length() < DEADZONE:
				stick = Vector2.ZERO
			var dpad := Vector2(
				float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)),
				float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)))
			mv = dpad if dpad != Vector2.ZERO else stick
			h["left"] = mv.x < -0.5
			h["right"] = mv.x > 0.5
			h["up"] = mv.y < -0.5
			h["down"] = mv.y > 0.5
			for a in PAD_BUTTONS:
				var on := false
				for b in PAD_BUTTONS[a]:
					if Input.is_joy_button_pressed(d, b):
						on = true
				h[a] = on
			if Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.5 or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.5:
				h["block"] = true
		_move[d] = mv.limit_length(1.0)


func _any_key(keys: Array) -> bool:
	for k in keys:
		if Input.is_physical_key_pressed(k):
			return true
	return false


func get_move(device: int) -> Vector2:
	return _move.get(device, Vector2.ZERO)


func is_held(device: int, action: String) -> bool:
	if not _held.has(device):
		return false
	return bool(_held[device][action])


func just_pressed(device: int, action: String) -> bool:
	if not _held.has(device):
		return false
	return bool(_held[device][action]) and not bool(_prev[device][action])


## Returns the first device that pressed the action this frame, or NO_DEVICE.
func any_just_pressed(action: String, exclude: Array = []) -> int:
	for d in devices():
		if exclude.has(d):
			continue
		if just_pressed(d, action):
			return d
	return NO_DEVICE
