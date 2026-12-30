extends Node
## Local progression: trophies, cosmetic unlocks, career stats, high scores and
## Royal Championship records. Stored in user://profile.cfg. Everything here is cosmetic.

signal trophy_earned(trophy: Dictionary)

const PATH := "user://profile.cfg"

const TROPHIES := [
	{"id": "first_win", "name": "CROWNED AT LAST", "desc": "Win a tournament.", "reward": {"color": 8}},
	{"id": "tier0", "name": "SQUIRE'S LAUREL", "desc": "Win The Squire's Tournament.", "reward": {"emblem": 4, "helmet": 6}},
	{"id": "tier1", "name": "KNIGHT'S CREST", "desc": "Win The Knight's Challenge.", "reward": {"color": 9, "emblem": 5}},
	{"id": "tier2", "name": "THE CROW'S CROWN", "desc": "Win The Royal Championship.", "reward": {"color": 11, "emblem": 6}},
	{"id": "unhorse10", "name": "TERROR OF THE LISTS", "desc": "Unhorse 10 knights in the Royal Joust.", "reward": {"color": 10}},
	{"id": "archer20", "name": "EAGLE EYE", "desc": "Score 20 or more in King's Archery.", "reward": {"emblem": 7}},
	{"id": "crown20", "name": "HEAVY IS THE HEAD", "desc": "Hold the crown for 20 seconds in one round.", "reward": {"helmet": 7}},
	{"id": "flawless", "name": "UNTOUCHABLE", "desc": "Win Castle Clash without losing a life.", "reward": {}},
	{"id": "all_events", "name": "JACK OF ALL JOUSTS", "desc": "Win every event at least once.", "reward": {}},
	{"id": "veteran", "name": "SEASONED KNIGHT", "desc": "Compete in 25 events.", "reward": {}},
]

const STAT_KEYS := [
	"tournaments_played", "tournaments_won", "events_played", "events_won", "jousts_won",
	"unhorsings", "perfect_strikes", "knockouts", "ring_outs", "arrows_fired", "targets_hit",
	"crown_seconds", "championships_won",
	"won_joust", "won_fight", "won_archery", "won_crown", "won_clash",
]

var stats: Dictionary = {}
var high_scores: Dictionary = {"archery": 0, "crown": 0}
var trophies: Dictionary = {}        # id -> date string
var colors: Array = []
var helmets: Array = []
var emblems: Array = []
var championship: Dictionary = {}    # tier(int) -> {"cleared": bool, "best_place": int, "best_points": int, "date": String}
var last_look: Dictionary = {"color": 0, "helmet": 0, "emblem": 0}
var save_enabled: bool = true


func _ready() -> void:
	reset_defaults()
	load_profile()


func reset_defaults() -> void:
	stats = {}
	for k in STAT_KEYS:
		stats[k] = 0
	high_scores = {"archery": 0, "crown": 0}
	trophies = {}
	colors = Cosmetics.BASE_COLORS.duplicate()
	helmets = Cosmetics.BASE_HELMETS.duplicate()
	emblems = Cosmetics.BASE_EMBLEMS.duplicate()
	championship = {}
	for t in CpuRoster.TIERS.size():
		championship[t] = {"cleared": false, "best_place": 0, "best_points": 0, "date": ""}


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	# Every value is validated so a damaged file can never crash the game.
	var s = cfg.get_value("career", "stats", {})
	if s is Dictionary:
		for k in STAT_KEYS:
			if s.has(k) and (s[k] is int or s[k] is float):
				stats[k] = int(s[k])
	var h = cfg.get_value("career", "high_scores", {})
	if h is Dictionary:
		for k in high_scores:
			if h.has(k) and (h[k] is int or h[k] is float):
				high_scores[k] = int(h[k])
	var tr = cfg.get_value("career", "trophies", {})
	if tr is Dictionary:
		for t in TROPHIES:
			if tr.has(t["id"]):
				trophies[t["id"]] = str(tr[t["id"]])
	colors = _merge(colors, cfg.get_value("unlocks", "colors", []), Cosmetics.COLORS.size())
	helmets = _merge(helmets, cfg.get_value("unlocks", "helmets", []), Cosmetics.HELMETS.size())
	emblems = _merge(emblems, cfg.get_value("unlocks", "emblems", []), Cosmetics.EMBLEMS.size())
	var ch = cfg.get_value("championship", "tiers", {})
	if ch is Dictionary:
		for t in championship:
			if ch.has(t) and ch[t] is Dictionary:
				var rec: Dictionary = ch[t]
				championship[t]["cleared"] = bool(rec.get("cleared", false))
				championship[t]["best_place"] = int(rec.get("best_place", 0))
				championship[t]["best_points"] = int(rec.get("best_points", 0))
				championship[t]["date"] = str(rec.get("date", ""))
	var lk = cfg.get_value("lobby", "last_look", {})
	if lk is Dictionary:
		for k in last_look:
			if lk.has(k):
				last_look[k] = int(lk[k])


func _merge(base: Array, saved, limit: int) -> Array:
	var out := base.duplicate()
	if saved is Array:
		for v in saved:
			if (v is int or v is float) and int(v) >= 0 and int(v) < limit and not out.has(int(v)):
				out.append(int(v))
	out.sort()
	return out


func save_profile() -> void:
	if not save_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("career", "stats", stats)
	cfg.set_value("career", "high_scores", high_scores)
	cfg.set_value("career", "trophies", trophies)
	cfg.set_value("unlocks", "colors", colors)
	cfg.set_value("unlocks", "helmets", helmets)
	cfg.set_value("unlocks", "emblems", emblems)
	cfg.set_value("championship", "tiers", championship)
	cfg.set_value("lobby", "last_look", last_look)
	cfg.save(PATH)


func add_stat(key: String, amount: int = 1) -> void:
	stats[key] = int(stats.get(key, 0)) + amount


func high_score(key: String, value: int) -> bool:
	if value > int(high_scores.get(key, 0)):
		high_scores[key] = value
		return true
	return false


func is_tier_unlocked(tier: int) -> bool:
	return tier == 0 or bool(championship.get(tier - 1, {}).get("cleared", false))


func has_trophy(id: String) -> bool:
	return trophies.has(id)


## Awards a trophy (and its cosmetic reward) once. Returns true if newly earned.
func award(id: String) -> bool:
	if trophies.has(id):
		return false
	for t in TROPHIES:
		if t["id"] == id:
			trophies[id] = Time.get_date_string_from_system()
			var r: Dictionary = t["reward"]
			if r.has("color") and not colors.has(r["color"]):
				colors.append(r["color"])
			if r.has("helmet") and not helmets.has(r["helmet"]):
				helmets.append(r["helmet"])
			if r.has("emblem") and not emblems.has(r["emblem"]):
				emblems.append(r["emblem"])
			colors.sort()
			helmets.sort()
			emblems.sort()
			trophy_earned.emit(t)
			return true
	return false


func reward_text(t: Dictionary) -> String:
	var parts: Array[String] = []
	var r: Dictionary = t["reward"]
	if r.has("color"):
		parts.append(Cosmetics.color_name(r["color"]) + " ARMOUR")
	if r.has("helmet"):
		parts.append(Cosmetics.HELMETS[r["helmet"]] + " HELMET")
	if r.has("emblem"):
		parts.append(Cosmetics.EMBLEMS[r["emblem"]] + " SHIELD")
	return ", ".join(parts)


func check_milestones() -> Array:
	var earned: Array = []
	if int(stats["unhorsings"]) >= 10 and award("unhorse10"):
		earned.append("unhorse10")
	if int(stats["events_played"]) >= 25 and award("veteran"):
		earned.append("veteran")
	var all_won := true
	for e in Tournament.ALL_EVENTS:
		if int(stats.get("won_" + e, 0)) <= 0:
			all_won = false
	if all_won and award("all_events"):
		earned.append("all_events")
	return earned
