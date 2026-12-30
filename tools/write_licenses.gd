extends SceneTree
## Writes THIRD_PARTY_LICENSES.txt (Godot Engine + its bundled components) for distribution.
func _init() -> void:
	var f := FileAccess.open("res://THIRD_PARTY_LICENSES.txt", FileAccess.WRITE)
	f.store_line("Tournament of Crows (c) 2026 Kasdan Studios. Made with Godot Engine " + Engine.get_version_info()["string"])
	f.store_line("")
	f.store_line("==== Godot Engine ====")
	f.store_line(Engine.get_license_text())
	f.store_line("")
	f.store_line("==== Third-party components bundled with Godot ====")
	for c in Engine.get_copyright_info():
		f.store_line("- " + str(c["name"]))
		for p in c["parts"]:
			f.store_line("    " + ", ".join(p["copyright"]) + "  [" + str(p["license"]) + "]")
	f.store_line("")
	var lic := Engine.get_license_info()
	for k in lic:
		f.store_line("==== License: " + str(k) + " ====")
		f.store_line(str(lic[k]))
		f.store_line("")
	f.close()
	print("licenses written")
	quit()
