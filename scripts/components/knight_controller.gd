class_name KnightController
extends RefCounted
## Input abstraction. Knights only ever read these fields, so a human device and a CPU
## brain drive exactly the same character code. Subclasses fill the fields in update().

var move: Vector2 = Vector2.ZERO
var jump: bool = false
var jump_pressed: bool = false
var attack: bool = false
var attack_pressed: bool = false
var block: bool = false
var block_pressed: bool = false


func update(_delta: float) -> void:
	pass


func clear() -> void:
	move = Vector2.ZERO
	jump = false
	jump_pressed = false
	attack = false
	attack_pressed = false
	block = false
	block_pressed = false


func is_human() -> bool:
	return false
