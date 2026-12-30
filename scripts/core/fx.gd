extends Node
## Game-feel helpers: hit-stop, slow motion, screen shake and flashes.
## Shake and flash respect the accessibility settings.

signal shake_requested(amount: float)
signal flash_requested(color: Color, duration: float)
signal kick_requested(direction: Vector2)

var base_scale: float = 1.0
var _token: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func hitstop(duration: float) -> void:
	if duration <= 0.0:
		return
	_token += 1
	var my := _token
	Engine.time_scale = base_scale * 0.05
	var t := get_tree().create_timer(duration, true, false, true)
	t.timeout.connect(func():
		if my == _token:
			Engine.time_scale = base_scale)


func slowmo(scale: float, real_duration: float) -> void:
	_token += 1
	base_scale = scale
	Engine.time_scale = scale
	var my := _token
	var t := get_tree().create_timer(real_duration, true, false, true)
	t.timeout.connect(func():
		if my == _token:
			base_scale = 1.0
			Engine.time_scale = 1.0)


func reset() -> void:
	_token += 1
	base_scale = 1.0
	Engine.time_scale = 1.0


func shake(amount: float) -> void:
	if Settings.screen_shake:
		shake_requested.emit(amount)


## Punches the camera a few pixels in a direction; it springs back.
func kick(direction: Vector2) -> void:
	if Settings.screen_shake:
		kick_requested.emit(direction)


func flash(color: Color = Color(1, 1, 1, 0.6), duration: float = 0.08) -> void:
	if Settings.flashing:
		flash_requested.emit(color, duration)
