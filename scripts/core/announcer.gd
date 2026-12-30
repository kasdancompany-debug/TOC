class_name Announcer
extends RefCounted
## The royal herald's overenthusiastic proclamations (text + fanfare, no voice acting).

const LINES := {
	"start": ["LET THE JOUST COMMENCE!", "TO ARMS, NOBLE FOOLS!", "FOR CROWNHAVEN!", "BEGIN!"],
	"hit": ["THAT SHALL LEAVE A MARK!", "OOF!", "MAGNIFICENT!", "SPLENDID WALLOP!", "RIGHT IN THE HELMET!"],
	"ko": ["A MOST DISGRACEFUL DEFEAT!", "FETCH THE ROYAL PHYSICIAN!", "WHAT A TERRIBLE DAY TO BE A KNIGHT!", "DOWN THEY GO!", "THE CROWS ARE LAUGHING!"],
	"whiff": ["THE KING IS NOT IMPRESSED!", "A TRULY QUESTIONABLE PERFORMANCE!", "WHAT WAS THAT?", "EVEN THE CROWS WINCED."],
	"win": ["ALL HAIL THE CHAMPION!", "GLORY TO THE VICTOR!", "THE CROWD GOES WILD!", "A LEGEND IS BORN!"],
	"tie": ["A DEAD HEAT! HOW DRAMATIC!", "NEITHER SHALL YIELD!"],
	"penalty": ["THE KING IS NOT IMPRESSED!", "TREASON! MINUS THREE!", "NOT THE PORTRAIT!"],
	"fall": ["SPLASH!", "INTO THE MOAT!", "BATH TIME!", "SEE YOU AT THE BOTTOM!"],
}


static func line(kind: String) -> String:
	var arr: Array = LINES.get(kind, ["HUZZAH!"])
	return arr[randi() % arr.size()]
