class_name Tournament
extends RefCounted
## A sequence of events with cumulative placement points.

const ALL_EVENTS := ["joust", "fight", "archery", "crown", "clash"]

var events: Array[String] = []
var index: int = 0
var slots: Array = []
var scores: Dictionary = {}
var wins: Dictionary = {}
var last_place: Dictionary = {}
var history: Array = []
var tiebreak_place: Dictionary = {}  # slot -> placement in the tie-break joust


func _init(player_slots: Array = [], length: int = 5, rng: RandomNumberGenerator = null) -> void:
	slots = player_slots.duplicate()
	for s in slots:
		scores[s] = 0
		wins[s] = 0
		last_place[s] = 99
	var pool: Array = ["fight", "archery", "crown", "clash"]
	if rng:
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = pool[i]
			pool[i] = pool[j]
			pool[j] = t
	# The signature Royal Joust always opens the tournament.
	events.append("joust")
	for i in clampi(length - 1, 0, pool.size()):
		events.append(pool[i])


func current_event() -> String:
	return events[index] if index < events.size() else ""


func is_finished() -> bool:
	return index >= events.size()


func record(rankings: Array) -> Dictionary:
	var pts := Scoring.points_for(rankings)
	for s in pts:
		scores[s] = int(scores.get(s, 0)) + int(pts[s])
		last_place[s] = Scoring.placement_of(rankings, s)
	if not rankings.is_empty():
		for s in rankings[0]:
			wins[s] = int(wins.get(s, 0)) + 1
	history.append({"event": current_event(), "rankings": rankings.duplicate(true), "points": pts})
	index += 1
	return pts


## Standings: groups by score, tie-broken by event wins then most recent placement.
func standings() -> Array:
	var order: Array = slots.duplicate()
	order.sort_custom(func(a, b): return _key_better(a, b))
	var out: Array = []
	var prev = null
	for s in order:
		if prev != null and not _key_better(prev, s) and not _key_better(s, prev):
			(out[out.size() - 1] as Array).append(s)
		else:
			out.append([s])
		prev = s
	return out


## Ties on points are only broken by the tie-break joust (if one was held).
func _key_better(a, b) -> bool:
	if scores[a] != scores[b]:
		return scores[a] > scores[b]
	if tiebreak_place.has(a) and tiebreak_place.has(b):
		return tiebreak_place[a] < tiebreak_place[b]
	return false


func champions() -> Array:
	var st := standings()
	return st[0] if not st.is_empty() else []
