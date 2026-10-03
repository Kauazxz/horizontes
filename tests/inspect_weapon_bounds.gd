extends SceneTree
func _initialize() -> void:
	var view=preload("res://scripts/world_view.gd").new()
	for key in ["natural/spear","natural/sword","natural/bow","natural/rifle"]:
		var model: Node3D=view.asset(key)
		print(key," ",view.bounds_cache[key])
		model.free()
	view.free()
	quit()
