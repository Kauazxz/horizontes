extends SceneTree
func _initialize() -> void:
	var file := FileAccess.open("res://assets/LICENSE-Godot.txt",FileAccess.WRITE)
	file.store_string("Godot Engine 4.6\nhttps://godotengine.org\n\n" + Engine.get_license_text() + "\n\nThird-party components\n\n")
	for component in Engine.get_copyright_info():
		file.store_string(str(component) + "\n\n")
	for name in Engine.get_license_info():
		file.store_string(name + "\n" + Engine.get_license_info()[name] + "\n\n")
	file.close()
	quit()
