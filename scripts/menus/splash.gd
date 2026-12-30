extends Control
## Kasdan Studios splash. Skippable with any button.

var _t: float = 0.0
var _done: bool = false


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.04, 0.1)
	bg.size = Vector2(640, 360)
	add_child(bg)
	var mascot := Art.sprite("mascot")
	mascot.position = Vector2(320, 130)
	mascot.scale = Vector2(4, 4)
	add_child(mascot)
	var l := UiTheme.label("KASDAN STUDIOS", 24, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = Vector2(0, 186)
	l.size = Vector2(640, 28)
	add_child(l)
	var s := UiTheme.label("PRESENTS", 8, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	s.position = Vector2(0, 220)
	s.size = Vector2(640, 10)
	add_child(s)
	modulate.a = 0.0
	var t := create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.4)
	Sound.play("jingle")
	if Game.auto_test:
		_finish()


func _process(delta: float) -> void:
	_t += delta
	if _t > 2.6:
		_finish()


func _input(event: InputEvent) -> void:
	if _t > 0.3 and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed():
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	Game.goto("menu")
