extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size=Vector2i(1440,900)
	var view=preload("res://scripts/world_view.gd").new()
	root.add_child(view)
	var background:=ColorRect.new()
	background.color=Color("26302d")
	background.size=Vector2(1440,900)
	root.add_child(background)
	var sources: Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/epoch-art-sources.json"))
	if "--more" in OS.get_cmdline_user_args(): sources=sources.slice(32)
	for i in range(sources.size()):
		var key: String=sources[i].file.trim_prefix("models/").trim_suffix(".glb")
		var viewport:=SubViewport.new()
		viewport.size=Vector2i(180,186)
		viewport.own_world_3d=true
		viewport.transparent_bg=true
		root.add_child(viewport)
		var model: Node3D=view.asset(key,3)
		viewport.add_child(model)
		var camera:=Camera3D.new()
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		var boxes: Array=[]
		view.asset_bounds(model,Transform3D.IDENTITY,boxes)
		var bounds: AABB=boxes[0]
		for b in boxes: bounds=bounds.merge(b)
		camera.size=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))*1.5
		viewport.add_child(camera)
		camera.position=bounds.get_center()+Vector3(7,6,9)
		camera.look_at(bounds.get_center())
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-48,-28,0)
		light.light_energy=1.3
		viewport.add_child(light)
		var environment:=WorldEnvironment.new()
		environment.environment=Environment.new()
		environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		environment.environment.ambient_light_color=Color.WHITE
		environment.environment.ambient_light_energy=.6
		viewport.add_child(environment)
		var image:=TextureRect.new()
		image.texture=viewport.get_texture()
		image.position=Vector2(i%8*180,i/8*225)
		root.add_child(image)
		var caption:=Label.new()
		caption.text=key.trim_prefix("epochs/")
		caption.position=image.position+Vector2(4,188)
		caption.add_theme_font_size_override("font_size",13)
		root.add_child(caption)
	await create_timer(2).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/epoch-art-contact-more.png" if "--more" in OS.get_cmdline_user_args() else "res://captures/epoch-art-contact.png")
	quit()
