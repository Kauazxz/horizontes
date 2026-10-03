extends SceneTree
func _initialize() -> void:
	for key in ["town/wall-wood", "town/wall-wood-doorway-square", "town/roof-gable", "town/roof-gable-end", "survival/structure-roof", "people/character-male-a", "nature/tree_pineTallA"]:
		var scene = load("res://assets/models/" + key + ".glb")
		if scene == null:
			continue
		var node = scene.instantiate()
		root.add_child(node)
		var box := AABB()
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(mesh.global_transform * mesh.get_aabb())
		print(key, " bounds=", box)
		for player in node.find_children("*", "AnimationPlayer", true, false):
			print("animations=", player.get_animation_list())
		node.free()
	quit()
