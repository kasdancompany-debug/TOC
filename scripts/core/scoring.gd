class_name Scoring
extends RefCounted
## Placement scoring. Rankings are Arrays of groups (Arrays of slot ids), best first.
## Tied knights share the better placement; the next group skips accordingly
## (standard competition ranking: 1, 2, 2, 4).

const POINTS := [5, 3, 2, 1]


static func points_for(rankings: Array) -> Dictionary:
	var result := {}
	var pos := 0
	for group in rankings:
		var pts: int = POINTS[pos] if pos < POINTS.size() else 0
		for slot in group:
			result[slot] = pts
		pos += (group as Array).size()
	return result


static func placement_of(rankings: Array, slot: int) -> int:
	var pos := 0
	for group in rankings:
		if (group as Array).has(slot):
			return pos
		pos += (group as Array).size()
	return -1


## Groups slots by numeric value. higher_better=true puts the largest value first.
static func rank_by_value(values: Dictionary, higher_better: bool = true) -> Array:
	var slots: Array = values.keys()
	slots.sort_custom(func(a, b):
		if higher_better:
			return values[a] > values[b]
		return values[a] < values[b])
	var out: Array = []
	var last = null
	for s in slots:
		if last != null and is_equal_approx(float(values[s]), float(last)):
			(out[out.size() - 1] as Array).append(s)
		else:
			out.append([s])
		last = values[s]
	return out


## Elimination order (list of groups eliminated, earliest first) + survivors -> rankings.
static func from_elimination(survivors: Array, eliminated_groups: Array) -> Array:
	var out: Array = []
	if not survivors.is_empty():
		out.append(survivors.duplicate())
	for i in range(eliminated_groups.size() - 1, -1, -1):
		out.append((eliminated_groups[i] as Array).duplicate())
	return out


static func ordinal(pos: int) -> String:
	match pos:
		0:
			return "1ST"
		1:
			return "2ND"
		2:
			return "3RD"
	return "%dTH" % (pos + 1)


static func validate(rankings: Array, slots: Array) -> bool:
	var seen := {}
	for group in rankings:
		if (group as Array).is_empty():
			return false
		for s in group:
			if seen.has(s) or not slots.has(s):
				return false
			seen[s] = true
	return seen.size() == slots.size()
