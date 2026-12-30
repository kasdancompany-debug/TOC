extends Node
## Scrolls the two sibling cloud sprites created by MinigameBase.add_clouds and wraps them.

var _sprites: Array = []


func _ready() -> void:
	var tex: String = get_meta("tex")
	for c in get_parent().get_children():
		if c is Sprite2D and (c as Sprite2D).texture == Art.tex(tex) and c.has_meta("speed"):
			_sprites.append(c)


func _process(delta: float) -> void:
	var sp: float = get_meta("speed")
	for s in _sprites:
		var n: Sprite2D = s
		n.position.x -= sp * delta
		if n.position.x <= -640.0:
			n.position.x += 1280.0
