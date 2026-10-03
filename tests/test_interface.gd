extends SceneTree

var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.menu.visible and not game.playing, "Setup opens before game")
	game.civ_choice.select(1)
	game.population_choice.select(0)
	game.begin_game()
	check(game.sim.players[0].civilization == "japanese", "Civilization selection reaches simulation")
	check(game.sim.population_limit == 100, "Population selection reaches simulation")
	check(game.playing and not game.menu.visible, "Start closes setup")
	game.selected = [game.sim.entities[0].id]
	game.refresh_actions()
	await process_frame
	game.actions.get_child(0).pressed.emit()
	check(game.sim.entities[0].queue == ["worker"], "Production button orders correct unit")
	game.selected = [game.sim.entities[2].id]
	game.refresh_actions()
	await process_frame
	check(game.actions.get_child_count() == 8, "Primitive worker exposes all unlocked construction actions")
	game.actions.get_child(3).pressed.emit()
	check(game.build_kind == "workshop", "Construction callback preserves selected building type")
	game.toggle_pause()
	var elapsed: float = game.sim.elapsed
	game._process(0.5)
	check(is_equal_approx(game.sim.elapsed, elapsed), "Pause freezes simulation")
	game.toggle_pause()
	game._process(0.05)
	check(game.sim.elapsed > elapsed, "Resume advances simulation")
	game.first_choice.select(2)
	game.last_choice.select(3)
	game.mode_choice.select(1)
	game.fog_choice.button_pressed = true
	game.begin_game()
	check(game.sim.players[0].era == 2 and game.sim.end_era == 3, "Era selectors configure the world")
	check(game.sim.mode == "tournament" and game.sim.fog_enabled, "Mode and fog configure the world")
	game.selected = [game.sim.entities[2].id]
	game.refresh_actions()
	await process_frame
	check(game.actions.get_child_count() == 11, "Industrial worker unlocks all building actions")
	var click := InputEventMouseButton.new()
	click.position = game.MAP_ORIGIN + game.sim.entities[0].pos
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	game._unhandled_input(click)
	click.pressed = false
	game._unhandled_input(click)
	check(game.selected == [game.sim.entities[0].id], "Map click selects town via mouse input")
	game.selected = [game.sim.entities[8].id]
	game.order_mode = "patrol"
	click.position = game.MAP_ORIGIN + Vector2(500, 420)
	click.pressed = true
	game._unhandled_input(click)
	check(game.sim.entities[8].order == "patrol" and game.order_mode == "", "Map click commits patrol order")
	game.queue_free()
	await process_frame
	print("%d interface checks; %d failures" % [checks, failures])
	quit(1 if failures else 0)
