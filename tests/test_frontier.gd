extends SceneTree
const Game = preload("res://scripts/epoch_interface.gd")
var checks := 0
var failures := 0
var game

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)

func _initialize() -> void:
	call_deferred("run")

func click(pos: Vector2, which: int = MOUSE_BUTTON_LEFT) -> void:
	var down := InputEventMouseButton.new()
	down.position = pos
	down.button_index = which
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventMouseButton.new()
	up.position = pos
	up.button_index = which
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame

func advance(seconds: float) -> void:
	for i in range(ceili(seconds * 20)):
		game.sim.tick(0.05)
	game.view.sync(0)
	game.refresh_ui()

func action(prefix: String) -> Button:
	for child in game.actions.get_children():
		if child is Button and child.text.begins_with(prefix):
			return child
	return null

func run() -> void:
	root.size = Vector2i(1440, 900)
	game = Game.new()
	game.silent_test = true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(not game.playing and game.menu.visible, "Start menu opens before gameplay")
	for section in ["eras", "civilizations", "help", "options"]:
		game.open_atlas(section)
		check(game.atlas.visible and game.atlas_body.get_child_count() > 0, "Menu panel opens: " + section)
		game.close_atlas()
	var before: Vector2 = game.view.focus
	await click(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
	check(game.sim.entities[1].action == "idle" and game.view.focus == before, "Menu blocks world orders")
	game.map_choice.select(0)
	game.size_choice.select(0)
	game.begin_game()
	var s = game.sim
	s.ai_clock = 100000
	check(game.playing and not game.menu.visible, "Start enters the playable 3D world")
	check(s.entities.size() == 4, "Exactly one hut and one worker per player")
	check(s.entities[0].kind == "town" and s.entities[1].kind == "worker", "Minimal opening has no free troops or extra buildings")
	check(s.population(0) == 1, "Player begins with one person")
	var original_focus: Vector2 = game.view.focus
	game.mouse = Vector2(900, 885)
	game._process(.05)
	check(game.view.focus == original_focus, "Mouse over bottom HUD never pans the camera")
	game.open_atlas("eras")
	var atlas_time: float = s.elapsed
	game._process(.05)
	check(s.elapsed == atlas_time and game.paused, "Solo world pauses while reading the atlas")
	game.close_atlas()
	check(not game.paused, "Closing atlas restores play")
	check(s.players[0].resources.values().all(func(value): return value == 0), "All five stocks begin at zero")
	check(s.entities[1].action == "idle", "No automatic player gathering")
	game.select_idle()
	check(game.selected==[s.entities[1].id] and game.view.focus==s.entities[1].pos,"Idle shortcut selects and locates worker")
	game.toggle_help()
	check(game.help_panel.visible and "45" in game.help_text.text,"Quick help explains the opening economy")
	game.toggle_help()
	for corner in [Vector2.ZERO,Vector2(s.rules.world.width,0),Vector2(s.rules.world.width,s.rules.world.height),Vector2(0,s.rules.world.height)]:
		for zoom_value in [18,130]:
			game.view.focus=corner
			game.view.zoom=zoom_value
			game.view.update_camera()
			check(game.MAP.has_point(game.view.screen_position(corner)),"Map corner reachable at zoom %d"%zoom_value)
	game.go_home()
	game.view.zoom=39
	game.view.update_camera()
	check(s.entities[0].pos.distance_to(s.entities[2].pos) > 3000, "Enemy settlement is more than 3000 world units away")
	check(s.rules.world.width >= 4800 and s.rules.world.height >= 3600, "Map covers the larger territory")
	check(s.fog_enabled and not s.is_visible(s.entities[2]), "Unexplored enemy base is hidden")
	check(game.view.entity_nodes.has(s.entities[0].id) and game.view.entity_nodes.has(s.entities[1].id), "Visible player actors have 3D representations")
	check(not game.view.entity_nodes.has(s.entities[2].id) or not game.view.entity_nodes[s.entities[2].id].visible, "Renderer does not leak hidden enemy")
	for d in s.deposits.slice(0, 5):
		check(d.pos.distance_to(s.entities[0].pos) < 400, "Opening resource is within reach: " + d.resource)
		var screen: Vector2 = game.view.screen_position(d.pos)
		check(game.view.screen_to_world(screen).distance_to(d.pos) < 0.1, "Camera projection roundtrip: " + d.resource)
	check(not s.enqueue(s.entities[0].id, "worker"), "Cannot create second worker without food")
	await click(game.view.screen_position(s.entities[0].pos, 1))
	game.refresh_ui()
	check(game.selected == [s.entities[0].id], "Click selects the visible hut")
	check(action("Criar trabalhador") != null and action("Criar trabalhador").disabled, "Recruitment cost is visible and unavailable at zero food")
	await click(game.view.screen_position(s.entities[1].pos, 0.7))
	game.refresh_ui()
	check(game.selected == [s.entities[1].id], "Click selects the person")
	await click(game.view.screen_position(s.deposits[0].pos), MOUSE_BUTTON_RIGHT)
	check(s.entities[1].action == "gather" and s.entities[1].target == s.deposits[0].id, "Right-clicking fruit gives gathering order")
	var worker: Dictionary = s.entities[1]
	var origin: Vector2 = worker.pos
	advance(2)
	check(worker.pos.distance_to(origin) > 15, "Worker walks toward food")
	var saw_cargo := false
	var earned := false
	for i in range(1400):
		s.tick(0.05)
		if worker.cargo > 0: saw_cargo = true
		if s.players[0].resources.comida >= 45:
			earned = true
			break
	check(saw_cargo and earned, "Food is carried and delivered until recruitment is affordable")
	check(s.elapsed < 70, "Second-worker food is reachable within the first minute of gathering")
	game.go_home()
	game.refresh_ui()
	await process_frame
	check(not action("Criar trabalhador").disabled, "Recruitment button enables after real deliveries")
	var food: float = s.players[0].resources.comida
	await click(action("Criar trabalhador").get_global_rect().get_center())
	check(s.entities[0].queue.size() == 1 and is_equal_approx(s.players[0].resources.comida, food - 45), "HUD button pays 45 food and queues a person")
	advance(3)
	check(game.progress.value > 0 and game.progress.value < 100, "Training progress is displayed")
	advance(7)
	check(s.entities.filter(func(e): return e.owner == 0 and e.kind == "worker").size() == 2, "Paid training creates exactly the second worker")
	check(game.guide_title.text.begins_with("03"), "Guide follows actual economic progress")
	game.select_worker()
	game.refresh_ui()
	await process_frame
	await click(action("Construir").get_global_rect().get_center())
	game.refresh_ui()
	await process_frame
	check(game.page == "build" and action("Quartel") != null, "Construction menu opens from the worker")
	check(action("Quartel").disabled, "Cannot order a building without its resource cost")
	s.players[0].resources.madeira = 200
	s.players[0].resources.pedra = 100
	game.refresh_ui()
	await click(action("Quartel").get_global_rect().get_center())
	check(game.build_kind == "barracks", "Building button activates placement")
	var site := Vector2(890, 2070)
	check(s.can_build("barracks", site), "Clear terrain supports the first barracks")
	await click(game.view.screen_position(site))
	check(game.build_kind == "" and worker.action == "build", "Map click starts paid construction with selected worker")
	advance(28)
	check(s.entities.any(func(e): return e.owner == 0 and e.kind == "barracks" and e.construction == 1), "Worker finishes the barracks")
	check(game.guide_title.text.begins_with("04"), "Guide introduces soldiers after the first barracks")
	# A blocked goal must resolve to the nearest edge, not an arbitrary distant corner.
	for kind in ["stable", "tower", "house"]:
		var fixture: Dictionary = s.spawn(kind, 0, Vector2(2600 + ["stable", "tower", "house"].find(kind) * 250, 2500), true)
		fixture.construction = 0
		s.rebuild_navigation()
		var builder: Dictionary = s.spawn("worker", 0, fixture.pos + Vector2(-160, -130))
		s.command([builder.id], "build", fixture.id)
		advance(35)
		check(fixture.construction == 1, "Builder reaches a blocked building footprint: " + kind)
	var focus: Vector2 = game.view.focus
	game.view.pan_screen(Vector2.RIGHT, 1)
	check(game.view.focus.distance_to(focus) > 100, "Camera can pan across the larger world")
	await click(game.MINI.position + game.MINI.size * Vector2(0.75, 0.4))
	check(game.view.focus.distance_to(Vector2(3600, 1440)) < 1, "Minimap click navigates to distant territory")
	game.view.update_camera()
	game.go_home()
	check(game.view.focus.distance_to(s.entities[0].pos) < 100, "Home command returns to own settlement")
	var zoom: float = game.view.zoom
	await click(Vector2(1000, 500), MOUSE_BUTTON_WHEEL_UP)
	check(game.view.zoom < zoom, "Mouse wheel zooms in")
	game.toggle_pause()
	var time: float = s.elapsed
	game._process(0.1)
	check(is_equal_approx(time, s.elapsed), "Pause stops simulation")
	game.toggle_pause()
	game._process(0.05)
	check(s.elapsed > time, "Resume advances simulation")
	var save := "user://frontier-test.hzn"
	check(s.save_match(save), "New opening saves")
	var count: int = s.entities.size()
	s.start()
	check(s.load_match(save) and s.entities.size() == count, "Save restores expanded village")
	game.view.reset_world()
	check(game.view.entity_nodes.has(s.entities[0].id), "Visible base rebuilds correctly after load")
	for kind in s.units:
		var fixture: Dictionary = s.spawn(kind, 0, Vector2(2400, 2500))
		var model: Node3D = game.view.entity_model(fixture)
		check(model.get_child_count() >= 2 and model.has_node("SelectionRing"), "Unit model loads with selection: " + kind)
		model.free()
	for era in range(14):
		for kind in s.buildings:
			if s.buildings[kind].era > era: continue
			var fixture: Dictionary = s.spawn(kind, 0, Vector2(2400, 2500), true)
			fixture.visual_era = era
			fixture.city_rank = 2 if kind == "town" else 0
			var model: Node3D = game.view.entity_model(fixture)
			check(model.get_child_count() >= 2 and model.has_node("SelectionRing"), "Building loads at era %d: %s" % [era, kind])
			model.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	game.free()
	print("%d opening and interface checks; %d failures" % [checks, failures])
	quit(1 if failures else 0)
