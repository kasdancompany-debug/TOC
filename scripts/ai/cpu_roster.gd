class_name CpuRoster
extends RefCounted
## The eight named CPU knights. Personality values are 0..1 and only shape
## decision-making; every CPU uses the same knight rules as human players.

const KNIGHTS := [
	{
		"name": "SIR CLUMSY", "short": "CLUMSY", "color": 3, "helmet": 7, "emblem": 3,
		"title": "The Reckless", "aggression": 0.8, "defense": 0.15, "accuracy": 0.3, "recklessness": 1.0, "reflex": 0.45,
	},
	{
		"name": "LADY IRONHEART", "short": "IRONHEART", "color": 6, "helmet": 1, "emblem": 6,
		"title": "The Unbreakable", "aggression": 0.3, "defense": 0.95, "accuracy": 0.6, "recklessness": 0.1, "reflex": 0.7,
	},
	{
		"name": "SIR BASHALOT", "short": "BASHALOT", "color": 0, "helmet": 2, "emblem": 1,
		"title": "The Aggressive", "aggression": 0.97, "defense": 0.25, "accuracy": 0.5, "recklessness": 0.6, "reflex": 0.8,
	},
	{
		"name": "LADY QUICKSHOT", "short": "QUICKSHOT", "color": 2, "helmet": 0, "emblem": 2,
		"title": "The Eagle-Eyed", "aggression": 0.5, "defense": 0.5, "accuracy": 0.97, "recklessness": 0.1, "reflex": 0.8,
	},
	{
		"name": "THE ROYAL FOOL", "short": "FOOL", "color": 4, "helmet": 5, "emblem": 5,
		"title": "The Unpredictable", "aggression": 0.6, "defense": 0.35, "accuracy": 0.4, "recklessness": 0.95, "reflex": 0.55,
	},
	{
		"name": "SIR COWARDLY", "short": "COWARDLY", "color": 7, "helmet": 6, "emblem": 0,
		"title": "The Cautious", "aggression": 0.15, "defense": 0.85, "accuracy": 0.55, "recklessness": 0.2, "reflex": 0.6,
	},
	{
		"name": "SIR GALLOPSWORTH", "short": "GALLOP", "color": 1, "helmet": 4, "emblem": 7,
		"title": "The Gallant", "aggression": 0.55, "defense": 0.6, "accuracy": 0.75, "recklessness": 0.25, "reflex": 0.75,
	},
	{
		"name": "THE BLACK KNIGHT", "short": "BLACK KNT", "color": 5, "helmet": 3, "emblem": 4,
		"title": "The Merciless", "aggression": 0.85, "defense": 0.75, "accuracy": 0.9, "recklessness": 0.05, "reflex": 0.95,
	},
]

## Royal Championship tiers. "skill" scales every CPU's reactions, accuracy and decisions.
const TIERS := [
	{"name": "THE SQUIRE'S TOURNAMENT", "short": "SQUIRE'S", "skill": 0.25, "difficulty": 0, "rivals": [0, 4, 5],
		"desc": "A muddy field, three hopefuls and a goat for a judge."},
	{"name": "THE KNIGHT'S CHALLENGE", "short": "KNIGHT'S", "skill": 0.55, "difficulty": 1, "rivals": [2, 1, 6],
		"desc": "Proper knights. Proper bruises."},
	{"name": "THE ROYAL CHAMPIONSHIP", "short": "ROYAL", "skill": 0.88, "difficulty": 2, "rivals": [7, 3, 1],
		"desc": "The King himself is watching. Do not trip."},
]

const SKILL_FOR_DIFFICULTY := [0.25, 0.55, 0.88]
const DIFFICULTY_NAMES := ["EASY", "NORMAL", "HARD"]


static func get_knight(idx: int) -> Dictionary:
	return KNIGHTS[clampi(idx, 0, KNIGHTS.size() - 1)]
