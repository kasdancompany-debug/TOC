class_name AiProfile
extends RefCounted
## Derived AI tuning: combines a CPU knight's personality with a skill level.
## These values only change *decisions and timing*, never the knight's physical abilities.

var skill: float = 0.5
var reaction_time: float = 0.25     # seconds before reacting to a new situation
var timing_error: float = 0.06      # std-dev (s) on timed presses (joust)
var aim_error: float = 0.08         # radians std-dev (archery)
var mistake_chance: float = 0.1     # chance per decision to do something silly
var aggression: float = 0.5         # preference for attacking
var block_chance: float = 0.3       # chance to block an incoming attack
var hazard_care: float = 0.8        # how carefully hazards/pits are avoided
var accuracy: float = 0.5


static func make(personality: Dictionary, skill_level: float) -> AiProfile:
	var p := AiProfile.new()
	var s := clampf(skill_level, 0.0, 1.0)
	p.skill = s
	var reflex: float = personality.get("reflex", 0.5)
	var acc: float = personality.get("accuracy", 0.5)
	var reck: float = personality.get("recklessness", 0.3)
	var def: float = personality.get("defense", 0.5)
	p.accuracy = acc
	p.aggression = personality.get("aggression", 0.5)
	p.reaction_time = lerpf(0.5, 0.11, s) * lerpf(1.3, 0.8, reflex)
	p.timing_error = lerpf(0.16, 0.025, s) * lerpf(1.5, 0.6, acc)
	p.aim_error = lerpf(0.22, 0.02, s) * lerpf(1.6, 0.5, acc)
	p.mistake_chance = clampf(lerpf(0.3, 0.03, s) * lerpf(0.6, 1.6, reck), 0.0, 0.6)
	p.block_chance = clampf(lerpf(0.08, 0.7, s) * lerpf(0.5, 1.4, def), 0.0, 0.95)
	p.hazard_care = clampf(lerpf(0.5, 1.0, s) * lerpf(1.1, 0.6, reck), 0.2, 1.0)
	return p


func gauss(rng: RandomNumberGenerator, sd: float) -> float:
	return rng.randfn(0.0, sd)
