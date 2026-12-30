class_name PlayerInfo
extends RefCounted
## One competitor slot (human or CPU). Humans and CPUs share everything except input source.

var slot: int = 0
var device: int = -99
var is_ai: bool = false
var cpu_id: int = -1
var ai: AiProfile
var color_idx: int = 0
var helmet_idx: int = 0
var emblem_idx: int = 0
var custom_name: String = ""   # e.g. "PURPLE KNIGHT" for the signature lineup


func display_name() -> String:
	if custom_name != "":
		return custom_name
	if is_ai and cpu_id >= 0:
		return CpuRoster.get_knight(cpu_id)["short"]
	return "%s KNIGHT" % Cosmetics.color_name(color_idx)


func full_name() -> String:
	if custom_name != "":
		return custom_name
	if is_ai and cpu_id >= 0:
		return CpuRoster.get_knight(cpu_id)["name"]
	return "%s KNIGHT" % Cosmetics.color_name(color_idx)


func tag() -> String:
	return "CPU" if is_ai else "P%d" % (slot + 1)


func tint() -> Color:
	return Cosmetics.tint(color_idx)


func ui_color() -> Color:
	return Cosmetics.ui_color(color_idx)


func copy() -> PlayerInfo:
	var p := PlayerInfo.new()
	p.slot = slot
	p.device = device
	p.is_ai = is_ai
	p.cpu_id = cpu_id
	p.ai = ai
	p.color_idx = color_idx
	p.helmet_idx = helmet_idx
	p.emblem_idx = emblem_idx
	p.custom_name = custom_name
	return p
