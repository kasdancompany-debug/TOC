class_name KnightStats
extends Resource
## Tunable movement and combat values shared by every platform knight (human or CPU).

@export_group("Movement")
@export var run_speed: float = 150.0
@export var ground_accel: float = 1700.0
@export var ground_friction: float = 2000.0
@export var air_accel: float = 1100.0
@export var gravity: float = 1060.0
@export var fall_multiplier: float = 1.35
@export var low_jump_multiplier: float = 2.4
@export var max_fall: float = 520.0
@export var jump_velocity: float = -415.0
@export var air_jump_velocity: float = -350.0
@export var air_jumps: int = 1
@export var coyote_time: float = 0.1
@export var jump_buffer: float = 0.12

@export_group("Sword")
@export var side_timing: Vector3 = Vector3(0.07, 0.1, 0.2)   # wind-up, active, recovery
@export var up_timing: Vector3 = Vector3(0.09, 0.1, 0.24)
@export var down_timing: Vector3 = Vector3(0.05, 0.3, 0.14)
@export var bash_timing: Vector3 = Vector3(0.1, 0.12, 0.34)
@export var attack_cooldown: float = 0.08

@export_group("Defence")
@export var block_drain: float = 0.42
@export var block_regen: float = 0.55
@export var block_hit_cost: float = 0.3
@export var guard_break_stun: float = 0.75

@export_group("Hits")
@export var hitstun: float = 0.3
@export var invuln_hp: float = 0.7
@export var side_knockback: Vector2 = Vector2(280, -210)
@export var up_knockback: Vector2 = Vector2(80, -410)
@export var down_knockback: Vector2 = Vector2(110, -280)
@export var bash_knockback: Vector2 = Vector2(400, -230)
@export var percent_per_hit: float = 13.0
@export var percent_per_bash: float = 9.0
