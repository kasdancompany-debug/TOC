extends Node
## Loads every script and scene in the project so parse errors surface in CI/headless runs.
## Run: godot --headless --path . res://tests/check_all.tscn

func _ready() -> void:
	var bad := 0
	var files: Array = []
	_collect("res://scripts", files)
	_collect("res://scenes", files)
	for f in files:
		var r = load(f)
		if r == null:
			bad += 1
			print("FAILED: ", f)
		elif r is GDScript and not (r as GDScript).can_instantiate():
			bad += 1
			print("FAILED (script error): ", f)
	print("CHECK: %d files, %d failed" % [files.size(), bad])
	get_tree().quit(1 if bad > 0 else 0)


func _collect(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		_collect(dir + "/" + sub, out)
