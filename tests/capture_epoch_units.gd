extends SceneTree

const OUTPUT_MAIN := "res://captures/epoch-units-showcase.png"
const OUTPUT_FUTURE := "res://captures/epoch-units-future-showcase.png"
const WIDTH := 1440
const TILE_W := 180
const TILE_H := 220
const PREVIEW_H := 160
const COLS := 8

const MAIN_SAMPLES := [
	"worker", "clubman", "spearman", "archer", "swordsman", "knight", "crossbow", "dragoon",
	"catapult", "trebuchet", "arquebus", "musketeer", "rifleman", "modern_infantry", "anti_tank", "medic",
	"cannon", "field_gun", "howitzer", "anti_air", "tank", "main_tank", "scout_car", "grav_tank",
	"fishing_boat", "transport", "galley", "caravel", "destroyer", "battleship", "submarine", "carrier"
]

const FUTURE_SAMPLES := [
	"fighter", "prop_fighter", "jet", "stealth_fighter", "bomber", "plasma_bomber", "gunship", "nano_drone",
	"automatic_rifle", "modern_infantry", "energy_infantry", "nano_infantry", "anti_tank", "rail_team", "missile_aa", "pulse_aa",
	"tank", "main_tank", "coil_tank", "grav_tank", "assault_mech", "nano_mech", "siege_mech", "nano_support"
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var samples := MAIN_SAMPLES
	var output := OUTPUT_MAIN
	if "--future" in OS.get_cmdline_user_args():
		samples = FUTURE_SAMPLES
		output = OUTPUT_FUTURE
	var rows := ceili(float(samples.size()) / float(COLS))
	root.size = Vector2i(WIDTH, rows * TILE_H + 32)

	var background := ColorRect.new()
	background.color = Color("26302d")
	background.size = Vector2(root.size)
	root.add_child(background)

	var simulation = preload("res://scripts/epoch_simulation.gd").new()
	simulation.start("british", 200, 0, 13, "standard", [
		{"type": "human", "civilization": "british", "name": "Voce"},
		{"type": "ai", "civilization": "japanese", "name": "IA"}
	])

	var view = preload("res://scripts/epoch_view.gd").new()
	view.sim = simulation
	root.add_child(view)

	for i in range(samples.size()):
		var kind: String = samples[i]
		var unit: Dictionary = simulation.units[kind]
		var x := i % COLS * TILE_W
		var y := int(i / COLS) * TILE_H + 10
		add_unit_tile(view, unit, kind, Vector2(x, y))

	await create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output)
	quit()

func add_unit_tile(view, unit: Dictionary, kind: String, origin: Vector2) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(TILE_W, PREVIEW_H)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	root.add_child(viewport)

	var model: Node3D = view.entity_model({
		"kind": kind,
		"building": false,
		"visual_era": int(unit.era),
		"owner": 0,
		"action": "idle"
	})
	viewport.add_child(model)
	if model.has_node("SelectionRing"):
		model.get_node("SelectionRing").queue_free()

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -28, 0)
	light.light_energy = 1.5
	viewport.add_child(light)

	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.65
	viewport.add_child(environment)

	var boxes: Array = []
	view.asset_bounds(model, Transform3D.IDENTITY, boxes)
	var bounds: AABB = boxes[0]
	for box in boxes:
		bounds = bounds.merge(box)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z)) * 1.55
	viewport.add_child(camera)
	camera.position = bounds.get_center() + Vector3(7, 6, 9)
	camera.look_at(bounds.get_center())

	var frame := TextureRect.new()
	frame.texture = viewport.get_texture()
	frame.position = origin
	frame.size = Vector2(TILE_W, PREVIEW_H)
	root.add_child(frame)

	var caption := Label.new()
	caption.text = str(unit.name)
	caption.position = origin + Vector2(4, PREVIEW_H + 2)
	caption.size = Vector2(TILE_W - 8, 34)
	caption.clip_text = true
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 13)
	root.add_child(caption)

	var subcaption := Label.new()
	subcaption.text = "Era " + str(int(unit.era) + 1)
	subcaption.position = origin + Vector2(4, PREVIEW_H + 38)
	subcaption.size = Vector2(TILE_W - 8, 20)
	subcaption.add_theme_font_size_override("font_size", 12)
	subcaption.add_theme_color_override("font_color", Color("b9c2af"))
	root.add_child(subcaption)
