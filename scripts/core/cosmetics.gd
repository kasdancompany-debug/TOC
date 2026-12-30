class_name Cosmetics
extends RefCounted
## Cosmetic catalogue. Every option is purely visual; gameplay stats are identical.

const COLORS := [
	{"name": "RED", "tint": Color(0.88, 0.18, 0.24), "ui": Color(1.0, 0.36, 0.4)},
	{"name": "BLUE", "tint": Color(0.22, 0.46, 0.96), "ui": Color(0.42, 0.64, 1.0)},
	{"name": "GREEN", "tint": Color(0.16, 0.72, 0.36), "ui": Color(0.36, 0.9, 0.5)},
	{"name": "GOLD", "tint": Color(1.0, 0.78, 0.16), "ui": Color(1.0, 0.86, 0.32)},
	{"name": "PURPLE", "tint": Color(0.62, 0.28, 0.88), "ui": Color(0.78, 0.5, 1.0)},
	{"name": "BLACK", "tint": Color(0.24, 0.22, 0.28), "ui": Color(0.62, 0.6, 0.7)},
	{"name": "WHITE", "tint": Color(0.96, 0.96, 0.92), "ui": Color(1.0, 1.0, 1.0)},
	{"name": "ORANGE", "tint": Color(1.0, 0.52, 0.12), "ui": Color(1.0, 0.64, 0.3)},
	# unlockable
	{"name": "ROSE", "tint": Color(1.0, 0.55, 0.72), "ui": Color(1.0, 0.7, 0.82)},
	{"name": "TEAL", "tint": Color(0.14, 0.72, 0.72), "ui": Color(0.36, 0.9, 0.9)},
	{"name": "BRONZE", "tint": Color(0.72, 0.46, 0.24), "ui": Color(0.88, 0.62, 0.4)},
	{"name": "MIDNIGHT", "tint": Color(0.16, 0.18, 0.46), "ui": Color(0.46, 0.5, 0.9)},
]

const HELMETS := ["CLASSIC", "GREAT HELM", "WINGED", "HORNED", "ROYAL", "JESTER", "CRESTED", "KETTLE HAT", "HOOD", "WARLORD"]
const EMBLEMS := ["CROW", "CROSS", "CHEVRON", "CROWN", "STAR", "BEND", "TOWER", "FLEUR"]

const BASE_COLORS := [0, 1, 2, 3, 4, 5, 6, 7]
const BASE_HELMETS := [0, 1, 2, 3, 4, 5, 8, 9]
const BASE_EMBLEMS := [0, 1, 2, 3, 7]

## The four signature knights of Crownhaven (colour, helmet, shield), used as the
## default look for each slot: Red, Blue, Green (hood) and Purple (horned Warlord).
const SIGNATURE := [[0, 0, 0], [1, 2, 7], [2, 8, 1], [4, 9, 3]]


static func tint(idx: int) -> Color:
	return COLORS[clampi(idx, 0, COLORS.size() - 1)]["tint"]


static func ui_color(idx: int) -> Color:
	return COLORS[clampi(idx, 0, COLORS.size() - 1)]["ui"]


static func color_name(idx: int) -> String:
	return COLORS[clampi(idx, 0, COLORS.size() - 1)]["name"]
