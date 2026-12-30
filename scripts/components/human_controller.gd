class_name HumanController
extends KnightController
## Reads one specific input device (keyboard half or a single gamepad).

var device: int = Inputs.KB_A


func _init(dev: int = Inputs.KB_A) -> void:
	device = dev


func update(_delta: float) -> void:
	move = Inputs.get_move(device)
	jump = Inputs.is_held(device, "jump")
	jump_pressed = Inputs.just_pressed(device, "jump")
	attack = Inputs.is_held(device, "attack")
	attack_pressed = Inputs.just_pressed(device, "attack")
	block = Inputs.is_held(device, "block")
	block_pressed = Inputs.just_pressed(device, "block")


func is_human() -> bool:
	return true
