extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var view = load("res://scripts/world_view.gd").new()
	for id in ["horse", "rifle"]:
		var model: Node3D = load("res://assets/models/natural/" + id + ".glb").instantiate()
		root.add_child(model)
		var bounds: Array = []
		view.asset_bounds(model, Transform3D.IDENTITY, bounds)
		var total: AABB = bounds[0]
		for box in bounds: total = total.merge(box)
		print(id, " bounds=", total)
		for player in model.find_children("*", "AnimationPlayer", true, false): print(player.get_animation_list())
		for skeleton in model.find_children("*", "Skeleton3D", true, false):
			for i in range(skeleton.get_bone_count()):
				if "Hand" in skeleton.get_bone_name(i): print(skeleton.get_bone_name(i))
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			var materials: Array = []
			for i in range(mesh.mesh.get_surface_count()):
				var mat: Material = mesh.mesh.surface_get_material(i)
				materials.append(mat.resource_name if mat != null else "null")
			print(mesh.name, " ", materials)
		model.free()
	view.free()
	quit()
