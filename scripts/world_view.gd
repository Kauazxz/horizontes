extends Node3D
## Original 3D scene composition using licensed CC0 modular game assets.
const SCALE := 20.0
var sim
var camera: Camera3D
var focus := Vector2(720, 1800)
var zoom := 34.0
var entity_nodes: Dictionary = {}
var deposit_nodes: Dictionary = {}
var decorations: Array = []
var selected: Array = []
var models: Dictionary = {}
var bounds_cache: Dictionary = {}
var ground_material: ShaderMaterial
var fog_texture: ImageTexture
var fog_image: Image
var fog_clock := 0.0
var scenery: Node3D
var actors: Node3D
var preview: Node3D
var preview_kind := ""
var marker: MeshInstance3D
var marker_time := 0.0
var cached_materials: Dictionary = {}
var clearing_texture: ImageTexture
var ground_building_count := -1
var textured_materials: Dictionary = {}
var thumbnails: Dictionary = {}
var interpolate_remote := false
var smooth_local := false
var wall_previews: Array[Node3D] = []
var minimap_texture: ImageTexture
var last_camera_focus := Vector2.INF
var last_camera_zoom := -1.0
var last_camera_size := Vector2.ZERO
## Modo multidão: com muitas unidades na tela, sombra individual e animação a cada quadro
## custam mais que todo o resto do jogo. 0 = normal, 1 = de 80 unidades, 2 = de 200.
const CROWD_LIMITS := [80, 200]
var crowd_level := 0
var units_on_screen := 0
var frame_counter := 0

func initialize(simulation) -> void:
	sim = simulation
	var environment := WorldEnvironment.new()
	var config := Environment.new()
	config.background_mode = Environment.BG_COLOR
	config.background_color = Color("121914")
	config.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Céu frio no ambiente e sol quente vindo da frente-esquerda da câmera:
	# as faces que o jogador vê ficam iluminadas e as sombras caem para trás.
	config.ambient_light_color = Color("c9d6e4")
	config.ambient_light_energy = 0.7
	# 0.9.3: curva de tons de cinema e um pouco mais de contraste e cor; custo desprezível.
	config.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	config.tonemap_exposure = 1.02
	config.tonemap_white = 5.0
	config.adjustment_enabled = true
	config.adjustment_contrast = 1.05
	config.adjustment_saturation = 1.04
	# Oclusão de ambiente só existe no Forward+; nos outros renderizadores a linha é ignorada.
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		config.ssao_enabled = true
		config.ssao_radius = 1.4
		config.ssao_intensity = 1.6
	environment.environment = config
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 19, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.12
	sun.shadow_enabled = true
	# Câmera ortogonal e de altura fixa: uma cascata só cobre a tela. As quatro cascatas
	# padrão redesenhavam a cena inteira quatro vezes para a sombra.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 150
	sun.shadow_bias = 0.02
	sun.shadow_blur = 1.5
	sun.shadow_opacity = 0.82
	add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 500
	camera.current = true
	add_child(camera)
	actors = Node3D.new()
	add_child(actors)
	marker = ring(0.7, Color("f7e5a7"))
	marker.visible = false
	add_child(marker)
	reset_world()

func point(pos: Vector2, height: float = 0) -> Vector3:
	return Vector3(pos.x / SCALE, height, pos.y / SCALE)

func screen_to_world(screen: Vector2) -> Vector2:
	var hit = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit == null:
		return focus
	return Vector2(hit.x, hit.z) * SCALE

func screen_position(pos: Vector2, height: float = 0) -> Vector2:
	return camera.unproject_position(point(pos, height))

func pan_screen(direction: Vector2, delta: float) -> void:
	var right: Vector3 = camera.global_basis.x
	var down: Vector3 = camera.global_basis.z
	right.y = 0
	down.y = 0
	var amount: Vector3 = (right.normalized() * direction.x + down.normalized() * direction.y) * zoom * delta * 0.7
	focus += Vector2(amount.x, amount.z) * SCALE
	clamp_camera()

func clamp_camera() -> void:
	# The focus may reach every edge. Clamping the whole footprint made corners
	# unreachable, especially behind the HUD. Outside terrain uses the dark backdrop.
	if camera == null: return
	zoom = clampf(zoom, 18, 130)
	focus = focus.clamp(Vector2.ZERO, Vector2(sim.rules.world.width, sim.rules.world.height))

func update_camera() -> void:
	clamp_camera()
	var size := get_viewport().get_visible_rect().size
	if focus==last_camera_focus and zoom==last_camera_zoom and size==last_camera_size: return
	last_camera_focus=focus
	last_camera_zoom=zoom
	last_camera_size=size
	camera.size = zoom
	var target := point(focus)
	camera.position = target + Vector3(24, 39, 29)
	camera.look_at(target)

func material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if cached_materials.has(key):
		return cached_materials[key]
	var result := StandardMaterial3D.new()
	result.albedo_color = color.srgb_to_linear()
	result.roughness = 0.95
	if color.a < 1:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cached_materials[key] = result
	return result

func asset_bounds(node: Node, transform: Transform3D, boxes: Array) -> void:
	if node is Node3D:
		transform *= node.transform
	if node is MeshInstance3D:
		boxes.append(transform * node.get_aabb())
	for child in node.get_children():
		asset_bounds(child, transform, boxes)

func asset(key: String, height: float = 1.0, dimensions: Vector3 = Vector3.ZERO) -> Node3D:
	if not models.has(key):
		models[key] = load("res://assets/models/" + key.get_slice("#", 0) + ".glb")
	var node: Node3D = models[key].instantiate()
	if "#" in key:
		var mesh: Node3D = node.find_child(key.get_slice("#", 1), true, false).duplicate()
		node.free()
		node = mesh
	if not bounds_cache.has(key):
		var boxes: Array = []
		asset_bounds(node, Transform3D.IDENTITY, boxes)
		var box: AABB = boxes[0]
		for part in boxes:
			box = box.merge(part)
		bounds_cache[key] = box
	var bounds: AABB = bounds_cache[key]
	var wrapper := Node3D.new()
	var pivot := Node3D.new()
	var factor := Vector3.ONE * height / maxf(bounds.size.y, 0.01)
	if dimensions != Vector3.ZERO:
		factor = dimensions / bounds.size.max(Vector3.ONE * 0.01)
	pivot.scale = factor
	pivot.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
	wrapper.add_child(pivot)
	pivot.add_child(node)
	return wrapper

func textured(name: String, scale_value: float = 1.0, shade: Color = Color.WHITE) -> StandardMaterial3D:
	var key := name + str(scale_value) + shade.to_html()
	if textured_materials.has(key): return textured_materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/materials/" + name + ".jpg")
	mat.albedo_color = shade
	mat.roughness = 1
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * scale_value
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	textured_materials[key] = mat
	return mat

func surface_material(node: Node, mat: Material) -> void:
	if node is MeshInstance3D: node.material_override = mat
	for child in node.get_children(): surface_material(child, mat)

var shorts_materials: Dictionary={}
func natural_materials(node: Node, owner_id: int = 0,era: int=0,role: String="") -> void:
	if node is MeshInstance3D:
		for index in range(node.mesh.get_surface_count()):
			var original: Material = node.mesh.surface_get_material(index)
			if original == null: continue
			var color := Color.WHITE
			var name: String = original.resource_name
			if "Leaves" in name:
				color = Color("748545") if "Normal" in name else Color("869756")
			elif "Bark" in name:
				color = Color("6c5941") if "Normal" in name else Color("c0b6a0")
			elif name == "Shirt": color = Color("bd926c") if role=="worker" else (Color("e1e2d5") if role=="healers" else (Color("d9c39d") if role in ["priests","prophets"] else sim.player_color(owner_id).darkened(.25)))
			elif name == "Pants": color = sim.player_color(owner_id)
			elif name == "Skin": color = Color("bd926c")
			elif name == "Hair": color = Color("44382a")
			elif name == "Socks": color = Color("bd926c") if role=="worker" else Color("473e35")
			else: continue
			node.set_surface_override_material(index, material(color))
			if name=="Pants" and role=="worker":
				var key: String=sim.player_color(owner_id).to_html()
				if not shorts_materials.has(key):
					var shorts:=ShaderMaterial.new()
					var shader:=Shader.new()
					shader.code="shader_type spatial; varying float height; uniform vec4 team: source_color; void vertex(){height=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;} void fragment(){ALBEDO=height<0.6?vec3(.74,.57,.42):team.rgb; ROUGHNESS=1.0;}"
					shorts.shader=shader
					shorts.set_shader_parameter("team",sim.player_color(owner_id))
					shorts_materials[key]=shorts
				node.set_surface_override_material(index,shorts_materials[key])
	for child in node.get_children(): natural_materials(child, owner_id,era,role)

func thumbnail(kind: String, era: int, is_building: bool = true) -> Texture2D:
	var key := kind + ":" + str(era)
	if thumbnails.has(key): return thumbnails[key]
	# Dedicated servers have no rendered frames to await or thumbnails to display.
	if DisplayServer.get_name() == "headless":
		var blank := Image.create(96, 80, false, Image.FORMAT_RGBA8)
		thumbnails[key] = ImageTexture.create_from_image(blank)
		return thumbnails[key]
	var viewport := SubViewport.new()
	viewport.size = Vector2i(96, 80)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	var root := Node3D.new()
	viewport.add_child(root)
	var model := entity_model({"kind": kind, "building": is_building, "visual_era": era, "owner": 0})
	root.add_child(model)
	model.get_node("SelectionRing").free()
	if model.has_node("RoleMarker"): model.get_node("RoleMarker").free()
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48,-28,0)
	light.light_energy = 1.9
	root.add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.95
	root.add_child(environment)
	var boxes: Array = []
	asset_bounds(model, Transform3D.IDENTITY, boxes)
	var bounds: AABB = boxes[0]
	for b in boxes: bounds = bounds.merge(b)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	# Enquadramento mais fechado: na grade de comandos a miniatura tem 44 px e precisa encher a casa.
	camera.size = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z)) * 1.18
	root.add_child(camera)
	camera.position = bounds.get_center() + Vector3(7,6,9)
	camera.look_at(bounds.get_center())
	var blank:=Image.create(96,80,false,Image.FORMAT_RGBA8)
	var texture:=ImageTexture.create_from_image(blank)
	thumbnails[key]=texture
	bake_thumbnail.call_deferred(viewport,texture)
	return texture

func bake_thumbnail(viewport: SubViewport,texture: ImageTexture) -> void:
	await RenderingServer.frame_post_draw
	if not is_instance_valid(viewport): return
	texture.update(viewport.get_texture().get_image())
	viewport.queue_free()

func part(parent: Node3D, key: String, pos: Vector3, height: float, dimensions: Vector3 = Vector3.ZERO, angle: float = 0) -> Node3D:
	var item := asset(key, height, dimensions)
	item.position = pos
	item.rotation.y = angle
	parent.add_child(item)
	return item

func tint(node: Node, color: Color) -> void:
	if node is MeshInstance3D:
		node.material_override = material(color)
	for child in node.get_children():
		tint(child, color)

func ring(radius: float, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius
	mesh.outer_radius = radius + 0.075
	mesh.rings = 32
	mesh.ring_segments = 6
	var item := MeshInstance3D.new()
	item.mesh = mesh
	var mat := material(color).duplicate() as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	item.material_override = mat
	item.position.y = 0.045
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item

const CARGO_COLORS := {"comida": "c4473b", "madeira": "8a6240", "pedra": "9a9b92", "ouro": "e0b64c", "ferro": "6f858c"}
var cargo_meshes: Dictionary = {}

func show_cargo(node: Node3D, key: String) -> void:
	# O trabalhador mostra o que carrega: tora no ombro, cesto de frutas ou saco do minério.
	node.set_meta("cargo_key", key)
	var old: Node = node.get_node_or_null("Cargo")
	if old != null: old.free()
	if key == "": return
	if cargo_meshes.is_empty():
		var log := CylinderMesh.new()
		log.top_radius = 0.09
		log.bottom_radius = 0.09
		log.height = 0.85
		log.radial_segments = 6
		log.rings = 1
		var sack := SphereMesh.new()
		sack.radius = 0.2
		sack.height = 0.34
		sack.radial_segments = 8
		sack.rings = 4
		var basket := CylinderMesh.new()
		basket.top_radius = 0.2
		basket.bottom_radius = 0.15
		basket.height = 0.2
		basket.radial_segments = 8
		basket.rings = 1
		var fruit := SphereMesh.new()
		fruit.radius = 0.08
		fruit.height = 0.16
		fruit.radial_segments = 6
		fruit.rings = 3
		cargo_meshes = {"log": log, "sack": sack, "basket": basket, "fruit": fruit}
	var cargo := Node3D.new()
	cargo.name = "Cargo"
	node.add_child(cargo)
	var color := Color(cargo_color(key))
	if key == "madeira":
		var log_node := MeshInstance3D.new()
		log_node.mesh = cargo_meshes.log
		log_node.material_override = material(color)
		log_node.position = Vector3(0, 1.42, -0.12)
		log_node.rotation.z = PI / 2
		cargo.add_child(log_node)
	elif key == "comida":
		var basket_node := MeshInstance3D.new()
		basket_node.mesh = cargo_meshes.basket
		basket_node.material_override = material(Color("b88d52"))
		basket_node.position = Vector3(0, 1.12, -0.24)
		cargo.add_child(basket_node)
		var fruit_node := MeshInstance3D.new()
		fruit_node.mesh = cargo_meshes.fruit
		fruit_node.material_override = material(color)
		fruit_node.position = Vector3(0, 1.24, -0.24)
		fruit_node.scale = Vector3(1.6, 0.8, 1.6)
		cargo.add_child(fruit_node)
	else:
		var sack_node := MeshInstance3D.new()
		sack_node.mesh = cargo_meshes.sack
		sack_node.material_override = material(color)
		sack_node.position = Vector3(0, 1.12, -0.26)
		cargo.add_child(sack_node)

func cargo_color(key: String) -> String:
	return CARGO_COLORS.get(key, "a58f6c")

func army_vehicle(parent: Node3D, height: float, owner_id: int) -> void:
	# Blindado em verde-oliva com faixa da cor do jogador (o modelo original é amarelo).
	var hull := part(parent, "vehicles/tank", Vector3.ZERO, height)
	tint(hull, Color("6f7654"))
	var stripe := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.08, 0.75)
	stripe.mesh = box
	stripe.material_override = material(sim.player_color(owner_id))
	stripe.position = Vector3(0, height * 0.78, -0.1)
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(stripe)

func cabin(big: bool = true, era: int = 0, owner_id: int = 0) -> Node3D:
	var root := Node3D.new()
	var length := 3.3 if big else 2.6
	var phase: int=int(sim.eras[clampi(era,0,13)].visual_phase)
	var wall_height := 1.7 + phase * 0.18
	part(root, "town/wall-wood", Vector3(-length / 2, 0, 0), wall_height, Vector3(0.22, wall_height, length))
	part(root, "town/wall-wood-window-small", Vector3(length / 2, 0, 0), wall_height, Vector3(0.22, wall_height, length), PI)
	part(root, "town/wall-wood", Vector3(0, 0, -length / 2), wall_height, Vector3(0.22, wall_height, length), PI / 2)
	part(root, "town/wall-wood-doorway-square", Vector3(0, 0, length / 2), wall_height, Vector3(0.22, wall_height, length), PI / 2)
	for wall in root.get_children():
		surface_material(wall, textured("wood_planks_grey", 0.65, Color("a99676")))
	var roof := part(root, "town/roof-gable", Vector3(0, wall_height, 0), 1.35, Vector3(length + 0.65, 1.35, length + 0.7))
	surface_material(roof, textured("thatch_roof_angled", 0.9, Color("c8b287") if era == 0 else Color("977653")))
	part(root, "survival/barrel", Vector3(-length / 2 - 0.5, 0, 1), 0.65)
	if big:
		part(root, "survival/resource-wood", Vector3(length / 2 + 0.5, 0, -0.3), 0.6)
		part(root, "survival/campfire-pit", Vector3(0.6, 0, length / 2 + 1.25), 0.28)
		var banner := part(root, "town/banner-green" if owner_id == 0 else "town/banner-red", Vector3(-length / 2 - 0.35, 0.9, length / 2 + 0.1), 1.1)
		tint(banner, sim.player_color(owner_id))
	return root

func entity_model(e: Dictionary) -> Node3D:
	var node := Node3D.new()
	if e.building:
		if e.kind == "wall":
			var wall := part(node, "town/wall", Vector3.ZERO, 2, Vector3(0.65, 2, 3.0))
			tint(wall, Color("8b897b"))
		elif e.kind == "tower":
			# Madeira e palha reais no lugar do laranja-salmão do pacote original.
			var wood := textured("wood_planks_grey", 0.7, Color("dcc6a2"))
			surface_material(part(node, "survival/structure", Vector3.ZERO, 3.7, Vector3(2.2,3.7,2.2)), wood)
			surface_material(part(node, "survival/floor", Vector3(0,2.8,0), .16, Vector3(2.6,.16,2.6)), wood)
			surface_material(part(node, "survival/structure-roof", Vector3(0,2.8,0), 1.4, Vector3(2.8,1.4,2.8)), textured("thatch_roof_angled", 0.9, Color("d9c190")))
			surface_material(part(node, "town/balcony-wall-fence", Vector3(0,2.9,1.15), .6, Vector3(.12,.6,2.3), PI/2), wood)
		elif e.kind == "dock":
			var deck := part(node, "survival/floor", Vector3(0,0.12,0), .25, Vector3(5,.25,5.5))
			surface_material(deck, textured("wood_planks_grey", .7))
			surface_material(part(node, "survival/structure-roof", Vector3(0,.3,1.2), 2, Vector3(3,2,2)), textured("thatch_roof_angled", 0.9, Color("d9c190")))
			part(node, "survival/barrel", Vector3(1.5,.3,-.6), .7)
		elif e.kind == "stable":
			surface_material(part(node, "survival/structure-roof", Vector3.ZERO, 2.7, Vector3(4.2, 2.7, 3.5)), textured("thatch_roof_angled", 0.9, Color("d9c190")))
			part(node, "natural/horse", Vector3(1.6,0,1.5), 1.7)
		elif e.kind in ["factory", "airport"]:
			part(node, "survival/structure-metal", Vector3.ZERO, 2.6, Vector3(4.6,2.6,4))
			part(node, "survival/structure-metal-roof", Vector3(0,2.4,0), .8, Vector3(5,.8,4.4))
			if e.kind == "factory":
				part(node, "survival/workbench-anvil", Vector3(2.2,0,2), 1.1)
			else:
				part(node, "vehicles/jet", Vector3(2.5,0,2), .6, Vector3(2.5,.6,3.5))
		else:
			node.add_child(cabin(e.kind != "house", e.visual_era, e.owner))
			if e.kind == "barracks":
				part(node, "survival/tent", Vector3(3, 0, 0), 2)
			elif e.kind in ["workshop", "factory", "academy"]:
				part(node, "survival/workbench-anvil", Vector3(2.8, 0, 1.2), 1.1)
	elif sim.domain(e) == "sea":
		var ship_model := "boat-row-large"
		if e.kind == "fishing_boat": ship_model = "boat-fishing-small"
		elif e.kind in ["caravel", "war_galley"]: ship_model = "boat-sail-a"
		elif e.kind == "transport": ship_model = "ship-cargo-a"
		elif sim.units[e.kind].era >= 2: ship_model = "ship-large"
		part(node, "boats/" + ship_model, Vector3.ZERO, 1.2 if e.kind == "fishing_boat" else 2.0)
	elif sim.domain(e) == "air":
		part(node, "vehicles/jet", Vector3(0, 4, 0), 0.85, Vector3(3.5, 0.85, 4.5))
	elif "tank" in sim.units[e.kind].tags or "light_vehicle" in sim.units[e.kind].tags:
		army_vehicle(node, 1.5, e.owner)
	elif "siege" in sim.units[e.kind].tags:
		part(node, "town/cart", Vector3.ZERO, 1.4)
		part(node, "survival/resource-wood", Vector3(0, 1, 0), 0.8)
	else:
		var mounted: bool = "cavalry" in sim.units[e.kind].tags
		if mounted:
			var horse := part(node, "natural/horse", Vector3.ZERO, 1.9)
			var horse_players := horse.find_children("*", "AnimationPlayer", true, false)
			if not horse_players.is_empty():
				node.set_meta("horse_player", horse_players[0])
				for animation in ["AnimalArmature|Idle", "AnimalArmature|Walk"]:
					horse_players[0].get_animation(animation).loop_mode = Animation.LOOP_LINEAR
				horse_players[0].play("AnimalArmature|Idle")
		var body := part(node, "natural/man", Vector3(0, .7 if mounted else 0, 0), 1.8)
		node.set_meta("mounted", mounted)
		natural_materials(body, e.owner,e.visual_era,"worker" if e.kind=="worker" else sim.units[e.kind].get("line",""))
		var animations := body.find_children("*", "AnimationPlayer", true, false)
		if not animations.is_empty():
			node.set_meta("animation_player", animations[0])
			for id in animations[0].get_animation_list():
				animations[0].get_animation(id).loop_mode = Animation.LOOP_LINEAR
			animations[0].play("HumanArmature|Man_Idle")
		if e.kind == "worker":
			part(node, "survival/tool-axe", Vector3(0.32, 0.65, 0.15), 0.48)
			node.set_meta("cargo_key", "")
		else:
			var line: String=sim.units[e.kind].get("line","")
			var weapon := "spear" if line in ["spears","cavalry"] else ("bow" if line in ["bows","mounted_ranged"] else "sword")
			if line in ["healers","priests","prophets","strategists"]:
				if line in ["priests","prophets"]:
					var staff:=part(node,"natural/spear",Vector3(.36,1.05,.08),.145)
					staff.rotation.x=-PI/2
			elif line in ["firearms","anti_tank"] or (line=="mounted_ranged" and sim.units[e.kind].era>=6):
				part(node, "natural/rifle", Vector3(.30,.85,.10), .30)
			else:
				var held:=part(node,"natural/"+weapon,Vector3(.36,(1.1 if weapon=="spear" else .2)+(.7 if mounted else 0),.08),.168 if weapon=="spear" else 1.05)
				if weapon=="spear": held.rotation.x=-PI/2
	var selection := ring(2.5 if e.building else 0.7, Color("9fdfbf"))
	selection.name = "SelectionRing"
	selection.visible = false
	node.add_child(selection)
	node.set_meta("kind", e.kind)
	node.set_meta("era", e.visual_era)
	return node

func reset_world() -> void:
	if scenery != null:
		scenery.free()
	for child in actors.get_children():
		child.free()
	entity_nodes.clear()
	deposit_nodes.clear()
	decorations.clear()
	scenery = Node3D.new()
	add_child(scenery)
	focus = Vector2(sim.rules.opening.bases[0][0], sim.rules.opening.bases[0][1]) + Vector2(35, 40)
	zoom = 39
	update_camera()
	make_ground()
	var rng := RandomNumberGenerator.new()
	rng.seed = 34415
	for d in sim.deposits:
		if d.get("source","")=="farm": continue
		var group := Node3D.new()
		group.position = point(d.pos)
		scenery.add_child(group)
		deposit_nodes[d.id] = group
		match d.resource:
			"madeira":
				for i in range(13):
					var angle := i * 2.39996
					var radius := sqrt(float(i)) * 1.45
					var offset := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
					var species := "natural/birch#BirchTree_" if i % 4 == 0 else "natural/tree#NormalTree_"
					var tree := part(group, species + str(i % 5 + 1), offset, rng.randf_range(4.0, 5.5), Vector3.ZERO, rng.randf() * TAU)
					natural_materials(tree)
			"comida":
				if d.get("source", "") == "fish":
					for i in range(4):
						part(group, "survival/fish", Vector3(i % 2, 0.06, i / 2), 0.16, Vector3(0.25, 0.16, 0.6), 0.6)
					continue
				for i in range(7):
					var offset := Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-1.5, 1.5))
					var bush := part(group, "nature/plant_bushDetailed", offset, rng.randf_range(0.55, 0.8))
					tint(bush, Color("5e7339"))
					part(group, "nature/flower_redA", offset + Vector3(0, 0.65, 0), 0.38)
			_:
				for i in range(5):
					var rock := part(group, "survival/rock-" + ["a", "b", "c"][i % 3], Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.3, 1.3)), rng.randf_range(0.9, 1.6))
					if d.resource == "ouro":
						tint(rock, Color("8c8061"))
						for vein in range(3):
							var ore := part(rock, "survival/rock-c", Vector3(0.1 + vein * 0.2, 0.5 + vein * 0.09, -0.1), 0.22)
							tint(ore, Color("bba15c"))
					elif d.resource == "ferro":
						tint(rock, Color("63767a"))
					else:
						tint(rock, Color("92958c"))
	scatter_vegetation()
	update_fog()
	sync(0.0)

func make_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(sim.rules.world.width, sim.rules.world.height) / SCALE
	ground.mesh = mesh
	ground.position = Vector3(mesh.size.x / 2, -0.02, mesh.size.y / 2)
	ground_material = ShaderMaterial.new()
	ground_material.shader = load("res://scripts/terrain.gdshader")
	ground_material.set_shader_parameter("grass_texture", load("res://assets/materials/leafy_grass.jpg"))
	ground_material.set_shader_parameter("soil_texture", load("res://assets/materials/brown_mud_dry.jpg"))
	ground_material.set_shader_parameter("map_size", mesh.size)
	ground_material.set_shader_parameter("shore", sim.rules.navigation.water_y / SCALE)
	ground_material.set_shader_parameter("biomes", uses_biomes())
	# Máscara de água suavizada uma vez (redução/ampliação nativa) para a costa não ficar em degraus.
	var cells: Vector2i=sim.navigation.region.size
	var mask:=Image.create(cells.x,cells.y,false,Image.FORMAT_L8)
	mask.fill(Color.BLACK)
	for cell in sim.terrain_water: mask.set_pixel(cell.x,cell.y,Color.WHITE)
	mask.resize(maxi(1,cells.x/2),maxi(1,cells.y/2),Image.INTERPOLATE_BILINEAR)
	mask.resize(cells.x,cells.y,Image.INTERPOLATE_CUBIC)
	ground_material.set_shader_parameter("water_mask",ImageTexture.create_from_image(mask))
	ground.material_override = ground_material
	scenery.add_child(ground)
	update_clearings()
	prepare_minimap()

# --- Vegetação leve -------------------------------------------------------------
# Tufos, flores e seixos em MultiMesh por blocos do mapa: poucas chamadas de desenho,
# recorte por câmera e neblina resolvida na GPU. Substitui os 150 tufos avulsos.
var vegetation_material: ShaderMaterial
var vegetation_meshes: Dictionary = {}

func lush_world() -> bool:
	return true

func uses_biomes() -> bool:
	return sim.get("geography") != null and sim.geography.get("kind", "") == "earth"

func climate(pos: Vector2) -> Vector3:
	# x = árido, y = frio, z = tropical. Mesma regra do shader do terreno.
	if not uses_biomes(): return Vector3.ZERO
	var uv := pos / Vector2(sim.rules.world.width, sim.rules.world.height)
	var cold := maxf(1.0 - smoothstep(0.07, 0.24, uv.y), smoothstep(0.86, 0.97, uv.y))
	var arid := maxf(1.0 - smoothstep(0.0, 0.13, ((uv - Vector2(0.53, 0.42)) * Vector2(1.0, 1.5)).length()), 1.0 - smoothstep(0.0, 0.10, ((uv - Vector2(0.86, 0.75)) * Vector2(1.0, 1.3)).length()))
	var tropic := maxf(1.0 - smoothstep(0.0, 0.12, uv.distance_to(Vector2(0.30, 0.60))), 1.0 - smoothstep(0.0, 0.10, uv.distance_to(Vector2(0.76, 0.46))))
	return Vector3(arid, cold, tropic)

func build_vegetation_meshes() -> void:
	if not vegetation_meshes.is_empty(): return
	var tool := SurfaceTool.new()
	# Tufo: cinco folhas finas inclinadas para fora (10 triângulos com as duas faces).
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(7):
		var angle := i * TAU / 7.0 + 0.4
		var dir := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-dir.z, 0, dir.x) * 0.07
		var tip := dir * (0.24 + 0.06 * (i % 2)) + Vector3(0, 0.2 + 0.06 * (i % 3), 0)
		tool.set_color(Color(0, 0, 0)); tool.add_vertex(-side)
		tool.set_color(Color(0, 0, 0)); tool.add_vertex(side)
		tool.set_color(Color(1, 0, 0)); tool.add_vertex(tip)
	tool.generate_normals()
	var tuft := tool.commit()
	# Flor: três hastes e uma corola cruzada colorida por instância.
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(3):
		var angle := i * TAU / 3.0
		var dir := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-dir.z, 0, dir.x) * 0.035
		var tip := dir * 0.08 + Vector3(0, 0.3, 0)
		tool.set_color(Color(0, 0, 0)); tool.add_vertex(-side)
		tool.set_color(Color(0, 0, 0)); tool.add_vertex(side)
		tool.set_color(Color(1, 0, 0)); tool.add_vertex(tip)
	for quad in [[Vector3(-0.16, 0.33, 0), Vector3(0.16, 0.33, 0), Vector3(0, 0.36, 0.16), Vector3(0, 0.36, -0.16)]]:
		for tri in [[0, 2, 1], [0, 1, 3]]:
			for k in tri:
				tool.set_color(Color(1, 1, 0))
				tool.add_vertex(quad[k])
	tool.generate_normals()
	var flower := tool.commit()
	var pebble := SphereMesh.new()
	pebble.radius = 0.2
	pebble.height = 0.18
	pebble.radial_segments = 6
	pebble.rings = 2
	vegetation_meshes = {"tuft": tuft, "flower": flower, "pebble": pebble}
	vegetation_material = ShaderMaterial.new()
	vegetation_material.shader = load("res://scripts/vegetation.gdshader")

func scatter_vegetation() -> void:
	build_vegetation_meshes()
	var world_size := Vector2(sim.rules.world.width, sim.rules.world.height)
	vegetation_material.set_shader_parameter("map_size", world_size / SCALE)
	vegetation_material.set_shader_parameter("stem_color", Color("6c8c3c") if lush_world() else Color("8a7a63"))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sim.rules.get("map_seed", 7319)) * 31 + 7
	# Índice das jazidas para não cobrir recursos com plantas.
	var near_deposit: Dictionary = {}
	for d in sim.deposits:
		near_deposit[Vector2i(d.pos / 64.0)] = true
	var chunk := 1280.0
	var lush := lush_world()
	var rock_color := Color("6e6f68") if lush else minimap_land_color().lightened(0.15)
	var petals: Array = [Color("e6d65a"), Color("f2efe4"), Color("d66a5c"), Color("b98ad6")]
	for cy in range(ceili(world_size.y / chunk)):
		for cx in range(ceili(world_size.x / chunk)):
			var batches: Dictionary = {"tuft": [], "flower": [], "pebble": []}
			# Moitas agrupadas parecem mais naturais do que pontos soltos.
			var clusters := 70 if lush else 12
			for c in range(clusters):
				var center := Vector2(cx * chunk + rng.randf() * chunk, cy * chunk + rng.randf() * chunk)
				if center.x >= world_size.x or center.y >= world_size.y or water_at(center): continue
				var weather := climate(center)
				# Cada moita é de um tipo: canteiro de flores, pedregulhos ou capim.
				var roll := rng.randf()
				var kind := "pebble"
				if lush:
					var flowers := 0.16 * (1.0 - weather.y) * (1.0 - weather.x * 0.7)
					var pebbles := 0.12 + weather.x * 0.3 + weather.y * 0.2
					kind = "flower" if roll < flowers else ("pebble" if roll < flowers + pebbles else "tuft")
					if kind == "tuft" and rng.randf() < weather.x * 0.5: continue
				var petal: Color = petals[rng.randi() % petals.size()]
				for i in range(rng.randi_range(4, 8) if kind != "pebble" else rng.randi_range(2, 5)):
					var pos := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, 46)
					if near_deposit.has(Vector2i(pos / 64.0)) or water_at(pos): continue
					scatter_one(batches, kind, pos, weather, lush, rng, rock_color, petal)
			for kind in batches:
				if batches[kind].is_empty(): continue
				var multimesh := MultiMesh.new()
				multimesh.transform_format = MultiMesh.TRANSFORM_3D
				multimesh.use_custom_data = true
				multimesh.mesh = vegetation_meshes[kind]
				multimesh.instance_count = batches[kind].size()
				for i in range(batches[kind].size()):
					multimesh.set_instance_transform(i, batches[kind][i][0])
					multimesh.set_instance_custom_data(i, batches[kind][i][1])
				var layer := MultiMeshInstance3D.new()
				layer.multimesh = multimesh
				layer.material_override = vegetation_material
				layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				scenery.add_child(layer)

func scatter_one(batches: Dictionary, kind: String, pos: Vector2, weather: Vector3, lush: bool, rng: RandomNumberGenerator, rock_color: Color, petal: Color) -> void:
	var size := rng.randf_range(1.0, 1.6) if kind == "tuft" else (rng.randf_range(1.1, 1.6) if kind == "flower" else rng.randf_range(0.7, 1.5))
	var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * (0.8 if kind == "pebble" else 1.0), size))
	var color: Color = petal if kind == "flower" else (rock_color * rng.randf_range(0.8, 1.1) if kind == "pebble" else Color.WHITE)
	var shade := rng.randf_range(0.8, 1.15)
	if kind == "tuft" and lush:
		# Capim mais amarelado no árido.
		shade *= 1.0 + weather.x * 0.25
	color.a = shade
	batches[kind].append([Transform3D(basis, point(pos)), color])

func update_clearings() -> void:
	var buildings: Array = sim.entities.filter(func(e): return e.building)
	ground_building_count = buildings.size()
	var map_size := Vector2(sim.rules.world.width, sim.rules.world.height)
	var image := Image.create(384, 288, false, Image.FORMAT_L8)
	image.fill(Color.BLACK)
	var stamps: Array = []
	for building in buildings:
		stamps.append({"pos": building.pos, "radius": 115.0 if building.kind == "town" else 88.0})
		if building.kind == "town":
			for d in sim.deposits:
				if d.pos.distance_to(building.pos) < 400:
					for i in range(1, 9):
						stamps.append({"pos": building.pos.lerp(d.pos, i / 9.0), "radius": 21.0})
	for stamp in stamps:
		var pixel: Vector2 = stamp.pos / map_size * Vector2(384, 288)
		var radius: float = stamp.radius / map_size.x * 384
		for y in range(maxi(0, floori(pixel.y-radius)), mini(288, ceili(pixel.y+radius)+1)):
			for x in range(maxi(0, floori(pixel.x-radius)), mini(384, ceili(pixel.x+radius)+1)):
				var value := 1.0-smoothstep(radius*.2, radius, Vector2(x,y).distance_to(pixel))
				value = maxf(value, image.get_pixel(x,y).r)
				image.set_pixel(x,y,Color(value,value,value))
	clearing_texture = ImageTexture.create_from_image(image)
	ground_material.set_shader_parameter("clearing_map", clearing_texture)
	if vegetation_material != null: vegetation_material.set_shader_parameter("clearing_map", clearing_texture)

var minimap_base: PackedByteArray
var minimap_unknown: PackedByteArray
var fog_size := Vector2i.ZERO

func prepare_minimap() -> void:
	# Terra e mar calculados uma única vez por mapa; a neblina só escurece/clareia essa base.
	fog_size=Vector2i(ceili(sim.rules.world.width/64.0),ceili(sim.rules.world.height/64.0))
	minimap_base=PackedByteArray()
	minimap_unknown=PackedByteArray()
	minimap_base.resize(fog_size.x*fog_size.y*3)
	minimap_unknown.resize(fog_size.x*fog_size.y*3)
	var land:=minimap_land_color()
	var sea:=Color("3b6f82")
	# Desconhecido: silhueta escura de terra e mar, como um mapa ainda não percorrido.
	var land_dark:=land*0.16
	var sea_dark:=sea*0.22
	for y in range(fog_size.y):
		for x in range(fog_size.x):
			var i:=(y*fog_size.x+x)*3
			var wet: bool=water_at(Vector2(x*64+32,y*64+32))
			var c:=sea if wet else land
			var dark:=sea_dark if wet else land_dark
			minimap_base[i]=c.r8
			minimap_base[i+1]=c.g8
			minimap_base[i+2]=c.b8
			minimap_unknown[i]=dark.r8
			minimap_unknown[i+1]=dark.g8
			minimap_unknown[i+2]=dark.b8

func water_at(pos: Vector2) -> bool:
	# Consulta rápida na grade de navegação já calculada (evita testes de polígono em laço).
	return sim.terrain_water.has(Vector2i(pos / float(sim.rules.world.cell)))

func minimap_land_color() -> Color:
	return Color("6f8752")

func update_fog() -> void:
	if fog_size==Vector2i.ZERO or minimap_base.size()!=fog_size.x*fog_size.y*3: prepare_minimap()
	var width:=fog_size.x
	var height:=fog_size.y
	var count:=width*height
	# Percorre só as células exploradas/visíveis em vez da grade inteira.
	var fog:=PackedByteArray()
	fog.resize(count)
	var mini: PackedByteArray
	if not sim.fog_enabled:
		fog.fill(255)
		mini=minimap_base.duplicate()
	else:
		fog.fill(5)
		mini=minimap_unknown.duplicate()
		for cell in sim.seen[0]:
			if cell.x<0 or cell.y<0 or cell.x>=width or cell.y>=height: continue
			var i: int=cell.y*width+cell.x
			fog[i]=102
			mini[i*3]=int(minimap_base[i*3]*.55)
			mini[i*3+1]=int(minimap_base[i*3+1]*.55)
			mini[i*3+2]=int(minimap_base[i*3+2]*.55)
		for cell in sim.visible_cells[0]:
			if cell.x<0 or cell.y<0 or cell.x>=width or cell.y>=height: continue
			var i: int=cell.y*width+cell.x
			fog[i]=255
			mini[i*3]=minimap_base[i*3]
			mini[i*3+1]=minimap_base[i*3+1]
			mini[i*3+2]=minimap_base[i*3+2]
	fog_image=Image.create_from_data(width,height,false,Image.FORMAT_L8,fog)
	var mini_image:=Image.create_from_data(width,height,false,Image.FORMAT_RGB8,mini)
	if minimap_texture==null or minimap_texture.get_size()!=Vector2(width,height): minimap_texture=ImageTexture.create_from_image(mini_image)
	else: minimap_texture.update(mini_image)
	if fog_texture == null or fog_texture.get_size() != Vector2(width,height) or fog_texture.get_format()!=Image.FORMAT_L8:
		fog_texture = ImageTexture.create_from_image(fog_image)
	else:
		fog_texture.update(fog_image)
	ground_material.set_shader_parameter("fog_map", fog_texture)
	if vegetation_material != null: vegetation_material.set_shader_parameter("fog_map", fog_texture)
	for d in sim.deposits:
		if deposit_nodes.has(d.id): deposit_nodes[d.id].visible = d.remaining > 0 and (not sim.fog_enabled or sim.seen[0].has(Vector2i(d.pos / 64.0)))
	for d in decorations:
		d.node.visible = not sim.fog_enabled or sim.seen[0].has(Vector2i(d.pos / 64.0))

func sync(delta: float) -> void:
	update_camera()
	var living: Dictionary = {}
	var created:=0
	# Calculados uma vez por quadro, não por entidade.
	var screen_rect := get_viewport().get_visible_rect().grow(180)
	var chosen: Dictionary = {}
	for id in selected: chosen[id] = true
	frame_counter += 1
	# Histerese de 10 unidades para o modo não ficar alternando na fronteira.
	if crowd_level < 2 and units_on_screen >= CROWD_LIMITS[crowd_level]: crowd_level += 1
	elif crowd_level > 0 and units_on_screen < CROWD_LIMITS[crowd_level - 1] - 10: crowd_level -= 1
	var stride: int = crowd_level + 1
	units_on_screen = 0
	for e in sim.entities:
		living[e.id] = true
		var on_screen := screen_rect.has_point(screen_position(e.pos))
		var visible: bool = on_screen and sim.is_visible(e) and e.aboard<0
		if not visible:
			if entity_nodes.has(e.id) and entity_nodes[e.id].visible:
				entity_nodes[e.id].hide()
				entity_nodes[e.id].process_mode=Node.PROCESS_MODE_DISABLED
			continue
		if entity_nodes.has(e.id):
			var existing: Node3D = entity_nodes[e.id]
			if existing.get_meta("kind") != e.kind or existing.get_meta("era") != e.visual_era or existing.get_meta("owner",e.owner)!=e.owner or existing.get_meta("rank",0)!=e.get("city_rank",0) or existing.get_meta("gate",false)!=e.get("gate_open",false):
				existing.free()
				entity_nodes.erase(e.id)
		if not entity_nodes.has(e.id):
			if delta>0 and created>=8: continue
			var model := entity_model(e)
			created+=1
			model.position = point(e.pos)
			actors.add_child(model)
			entity_nodes[e.id] = model
		var node: Node3D = entity_nodes[e.id]
		if not node.visible:
			node.visible = true
			node.process_mode=Node.PROCESS_MODE_INHERIT
		var target := point(e.pos)
		var movement: Vector3 = target - node.position
		if not e.building and movement.length() > 0.004:
			node.rotation.y = lerp_angle(node.rotation.y, atan2(movement.x, movement.z), minf(1, delta * 12))
		# Só escreve a posição quando ela muda: cada escrita suja a transformação do boneco inteiro
		# (esqueleto e malhas), e com centenas de unidades paradas isso custava a maior parte do quadro.
		if movement.length_squared() > 0.000001:
			node.position = node.position.lerp(target, minf(1, delta * 18)) if (interpolate_remote or smooth_local) and not e.building and delta>0 else target
		if not node.has_meta("ring"): node.set_meta("ring", node.get_node("SelectionRing"))
		var selection_ring: Node3D = node.get_meta("ring")
		var picked: bool = chosen.has(e.id)
		if selection_ring.visible != picked: selection_ring.visible = picked
		if e.building:
			var rise: float = maxf(0.08, e.construction)
			if not is_equal_approx(node.scale.y, rise): node.scale.y = rise
			if e.has("orientation") and not is_equal_approx(node.rotation.y, e.orientation): node.rotation.y=e.orientation
		if not e.building:
			units_on_screen += 1
			crowd_node(node, e.id, stride, delta)
		if node.has_meta("cargo_key"):
			var cargo_key: String = e.cargo_resource if e.cargo > 0 else ""
			if node.get_meta("cargo_key") != cargo_key: show_cargo(node, cargo_key)
		if node.has_meta("horse_player"):
			var horse_player: AnimationPlayer = node.get_meta("horse_player")
			var horse_animation := "AnimalArmature|Walk" if movement.length() > .008 else "AnimalArmature|Idle"
			if horse_player.current_animation != horse_animation: horse_player.play(horse_animation, .15)
		if node.has_meta("animation_player"):
			var player: AnimationPlayer = node.get_meta("animation_player")
			var animation := "HumanArmature|Man_Walk" if movement.length() > 0.008 else ("HumanArmature|Man_Punch" if e.action in ["gather", "build"] else ("HumanArmature|Man_SwordSlash" if e.action == "attack" else "HumanArmature|Man_Idle"))
			if node.get_meta("mounted", false): animation = "HumanArmature|Man_Sitting"
			if player.current_animation != animation:
				player.play(animation, 0.15)
	for id in entity_nodes.keys():
		if not living.has(id):
			entity_nodes[id].free()
			entity_nodes.erase(id)
	fog_clock -= delta
	if fog_clock <= 0:
		fog_clock = 0.4
		if sim.entities.filter(func(e): return e.building).size() != ground_building_count:
			update_clearings()
		update_fog()
	marker_time -= delta
	marker.visible = marker_time > 0
	if marker.visible:
		marker.scale = Vector3.ONE * (1.0 + (1.0 - marker_time) * 0.4)

## Aplica o modo multidão a um boneco: liga ou desliga a sombra das malhas e passa as
## animações para avanço manual, um quadro a cada `stride`, escalonado pelo id.
func crowd_node(node: Node3D, id: int, stride: int, delta: float) -> void:
	if node.get_meta("stride", 1) != stride:
		node.set_meta("stride", stride)
		# Percorre as malhas a cada troca de modo, sem guardar a lista: a carga do trabalhador
		# é recriada a cada entrega e uma lista antiga apontaria para malhas já removidas.
		# "shadow_base" lembra quem projetava sombra antes, para a marca no chão continuar sem.
		var stack: Array = [node]
		while not stack.is_empty():
			var item: Node = stack.pop_back()
			stack.append_array(item.get_children())
			if not item is MeshInstance3D: continue
			if not item.has_meta("shadow_base"): item.set_meta("shadow_base", item.cast_shadow)
			if item.get_meta("shadow_base") == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: continue
			item.cast_shadow = item.get_meta("shadow_base") if stride == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for key in ["animation_player", "horse_player"]:
			if node.has_meta(key):
				node.get_meta(key).callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE if stride == 1 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if stride > 1 and delta > 0 and (frame_counter + id) % stride == 0:
		for key in ["animation_player", "horse_player"]:
			if node.has_meta(key): node.get_meta(key).advance(delta * stride)

func show_marker(pos: Vector2) -> void:
	marker.position = point(pos, 0.065)
	marker_time = 1.0

func show_placement(kind: String, pos: Vector2, valid: bool) -> void:
	if kind == "":
		if preview != null:
			preview.visible = false
		return
	var signature := kind + ":" + str(sim.players[0].era)
	if preview == null or preview_kind != signature:
		if preview != null:
			preview.free()
		preview = entity_model({"kind": kind, "building": true, "visual_era": sim.players[0].era, "owner": 0})
		add_child(preview)
		preview_kind = signature
	preview.visible = true
	preview.position = point(pos)
	if preview.get_meta("valid",not valid)!=valid:
		tint(preview, Color(0.45, 0.82, 0.61, 0.5) if valid else Color(0.85, 0.33, 0.24, 0.5))
		preview.set_meta("valid",valid)

func show_wall_plan(plan: Dictionary) -> void:
	if preview!=null and not plan.is_empty(): preview.hide()
	var points: Array=plan.get("points",[])
	for i in range(points.size()):
		if i>=wall_previews.size():
			var node:=entity_model({"kind":"wall","building":true,"visual_era":sim.players[0].era,"owner":0})
			add_child(node)
			wall_previews.append(node)
		var node: Node3D=wall_previews[i]
		node.show()
		node.position=point(points[i])
		node.rotation.y=plan.orientation
		var valid: bool=plan.valid[i] and plan.affordable
		if node.get_meta("valid",not valid)!=valid:
			tint(node,Color(.45,.82,.61,.55) if valid else Color(.85,.33,.24,.55))
			node.set_meta("valid",valid)
	for i in range(points.size(),wall_previews.size()): wall_previews[i].hide()
