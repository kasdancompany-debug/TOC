class_name ArenaBuilder
extends RefCounted
## Builds static arena geometry from rectangles: solid stone blocks and one-way wooden
## platforms, each with tiled pixel art. Arenas are plain data, easy to tweak.


static func solid(parent: Node, r: Rect2, tile: String = "tile_stone", top_tile: String = "tile_stone_top") -> StaticBody2D:
	var b := _body(parent, r, Knight.LAYER_WORLD, false)
	var vis := TiledRect.new()
	vis.rect = Rect2(Vector2.ZERO, r.size)
	vis.tex = Art.tex(tile)
	vis.top = Art.tex(top_tile) if top_tile != "" else null
	b.add_child(vis)
	return b


static func oneway(parent: Node, r: Rect2) -> StaticBody2D:
	var b := _body(parent, Rect2(r.position, Vector2(r.size.x, 6)), Knight.LAYER_ONEWAY, true)
	var vis := TiledRect.new()
	vis.rect = Rect2(Vector2.ZERO, Vector2(r.size.x, 8))
	vis.tex = Art.tex("tile_wood")
	vis.wood = true
	b.add_child(vis)
	return b


static func wall(parent: Node, r: Rect2) -> StaticBody2D:
	return _body(parent, r, Knight.LAYER_WORLD, false)


static func _body(parent: Node, r: Rect2, layer: int, one_way: bool) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = r.position
	b.collision_layer = layer
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.size * 0.5
	cs.one_way_collision = one_way
	b.add_child(cs)
	parent.add_child(b)
	return b


class TiledRect extends Node2D:
	var rect: Rect2
	var tex: Texture2D
	var top: Texture2D
	var wood: bool = false

	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _draw() -> void:
		var k := Color(0.1, 0.06, 0.12)
		if wood:
			# decorative brackets beneath the planks (no collision)
			var br := Art.tex("bracket")
			draw_texture(br, rect.position + Vector2(2, 7))
			draw_set_transform(Vector2(rect.end.x - 2, rect.position.y + 7), 0, Vector2(-1, 1))
			draw_texture(br, Vector2.ZERO)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			draw_rect(Rect2(rect.position - Vector2(1, 1), Vector2(rect.size.x + 2, 9)), k)
			draw_texture_rect(tex, Rect2(rect.position, Vector2(rect.size.x, 7)), true)
			draw_rect(Rect2(rect.position + Vector2(0, 8), Vector2(rect.size.x, 2)), Color(0, 0, 0, 0.25))
			return
		# solid gameplay stone: dark outline, tiled body, bright top lip, drop shadow
		draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(0, 0, 0, 0.3))
		draw_rect(rect.grow(1), k)
		draw_texture_rect(tex, rect, true)
		if top:
			draw_texture_rect(top, Rect2(rect.position, Vector2(rect.size.x, minf(16.0, rect.size.y))), true)
		draw_rect(Rect2(rect.position.x, rect.end.y - 2, rect.size.x, 2), Color(0, 0, 0, 0.25))
