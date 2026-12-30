class_name InputIcon
extends Control
## Draws a gamepad button glyph or keyboard keycap for an action, sized to its label.
## method: "pad", "kb1", "kb2". action: "move", "jump", "attack", "block".

const PAD := {
	"move": ["L", Color(0.45, 0.45, 0.52)], "jump": ["A", Color(0.25, 0.7, 0.3)],
	"attack": ["X", Color(0.25, 0.45, 0.9)], "block": ["B", Color(0.85, 0.22, 0.25)],
}
const KB1 := {"move": "WASD", "jump": "SPACE", "attack": "F", "block": "G"}
const KB2 := {"move": "ARROWS", "jump": ".", "attack": ",", "block": "M"}

var method: String = "pad"
var action: String = "jump"
var _label: String = ""


static func make(m: String, a: String) -> InputIcon:
	var i := InputIcon.new()
	i.method = m
	i.action = a
	i._label = PAD[a][0] if m == "pad" else (KB1[a] if m == "kb1" else KB2[a])
	var shown := "STICK" if (m == "pad" and a == "move") else i._label
	var w := 12 if (m == "pad" and a != "move") else maxi(12, int(UiTheme.font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 7)
	i.custom_minimum_size = Vector2(w, 13)
	return i


static func method_for(device: int) -> String:
	if device == Inputs.KB_A:
		return "kb1"
	if device == Inputs.KB_B:
		return "kb2"
	return "pad"


func _draw() -> void:
	var k := Color(0.06, 0.03, 0.08)
	var f := UiTheme.font
	if method == "pad":
		var col: Color = PAD[action][1]
		var w := size.x
		if action == "move":
			draw_rect(Rect2(0, 0, w, 13), k)
			draw_rect(Rect2(1, 1, w - 2, 11), col)
			draw_rect(Rect2(1, 1, w - 2, 1), col.lightened(0.3))
			draw_string(f, Vector2(4, 10), "STICK", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
			return
		draw_circle(Vector2(6, 6.5), 6.5, k)
		draw_circle(Vector2(6, 6.5), 5.5, col)
		draw_rect(Rect2(3, 2, 4, 1), col.lightened(0.35))
		draw_string(f, Vector2(4, 10), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	else:
		var w := size.x
		draw_rect(Rect2(0, 0, w, 13), k)
		draw_rect(Rect2(1, 1, w - 2, 10), Color(0.9, 0.86, 0.78))
		draw_rect(Rect2(1, 11, w - 2, 1), Color(0.55, 0.5, 0.45))
		draw_rect(Rect2(1, 1, w - 2, 1), Color.WHITE)
		draw_string(f, Vector2(4, 9), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiTheme.INK)
