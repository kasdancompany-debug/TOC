class_name Art
extends RefCounted
## Texture lookup by name (assets/sprites/<name>.png). Swapping a PNG swaps the art.

static var _cache: Dictionary = {}


static func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var path := "res://assets/sprites/%s.png" % name
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null:
		push_warning("Missing sprite: " + name)
		var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color.MAGENTA)
		t = ImageTexture.create_from_image(img)
	_cache[name] = t
	return t


static func sprite(name: String, hframes: int = 1, centered: bool = true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(name)
	s.hframes = hframes
	s.centered = centered
	return s
