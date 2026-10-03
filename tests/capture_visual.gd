extends SceneTree
## Capturas para revisar o visual: início, visão ampla, costa, tropas, era moderna e Marte.
## Uso: godot --path . --script res://tests/capture_visual.gd -- --prefix=antes
var game
var prefix := "visual"

func _initialize() -> void: call_deferred("run")

func shot(title: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/%s-%s.png" % [prefix, title])

func look(pos: Vector2, zoom: float) -> void:
	game.view.focus = pos
	game.view.zoom = zoom
	game.view.update_camera()
	await create_timer(.35).timeout

func nearest_coast(origin: Vector2) -> Vector2:
	var best := origin
	var best_distance := INF
	for y in range(0, int(game.sim.rules.world.height), 48):
		for x in range(0, int(game.sim.rules.world.width), 48):
			var p := Vector2(x, y)
			if not game.sim.is_water(p) or game.sim.is_water(p + Vector2(0, 48)) and game.sim.is_water(p - Vector2(0, 48)) and game.sim.is_water(p + Vector2(48, 0)) and game.sim.is_water(p - Vector2(48, 0)): continue
			var d := p.distance_to(origin)
			if d < best_distance:
				best_distance = d
				best = p
	return best

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prefix="): prefix = arg.get_slice("=", 1)
	root.size = Vector2i(1440, 900)
	game = load("res://scripts/expansion_interface.gd").new()
	game.silent_test = true
	root.add_child(game)
	await create_timer(.5).timeout
	game.show_solo()
	game.ai_choice.select(4)
	game.begin_game()
	game.launch_draft()
	await create_timer(.5).timeout
	game.paused = true
	await shot("inicio")
	var base: Vector2 = game.sim.entities[0].pos
	await look(base, 110)
	await shot("longe")
	# Costa próxima, com neblina revelada para ver o litoral.
	var coast := nearest_coast(base)
	for y in range(-6, 7):
		for x in range(-8, 9):
			var cell := Vector2i(coast / 64.0) + Vector2i(x, y)
			game.sim.seen[0][cell] = true
			if absi(x) < 5 and absi(y) < 4: game.sim.visible_cells[0][cell] = true
	game.view.update_fog()
	await look(coast, 60)
	await shot("costa")
	# Tropas medievais dos dois lados perto da cidade.
	game.sim.players[0].era = 4
	game.sim.players[1].era = 4
	var kinds := ["swordsman", "archer", "spearman", "knight", "swordsman", "archer"]
	for i in range(kinds.size()):
		game.sim.spawn(kinds[i], 0, base + Vector2(-140 + i * 38, 150))
		game.sim.spawn(kinds[i], 1, base + Vector2(-140 + i * 38, 230))
	for i in range(4): game.sim.spawn("worker", 0, base + Vector2(90 + i * 25, -40))
	game.sim.spawn("barracks", 0, base + Vector2(-220, -60), true)
	game.sim.spawn("house", 0, base + Vector2(200, 60), true)
	game.sim.update_visibility()
	game.selected = [game.sim.entities[1].id]
	await look(base + Vector2(0, 90), 34)
	await shot("tropas")
	# Era moderna.
	game.sim.players[0].era = 10
	for e in game.sim.entities:
		if e.owner == 0 and e.building: e.visual_era = 10
	game.sim.spawn("factory", 0, base + Vector2(230, -200), true)
	game.sim.spawn("main_tank", 0, base + Vector2(40, -170))
	game.sim.spawn("modern_infantry", 0, base + Vector2(80, -150))
	game.sim.update_visibility()
	await look(base + Vector2(40, -40), 48)
	await shot("moderno")
	var mars = game.sim.create_territory("mars")
	mars.players[0].era = 13
	var origin := Vector2(mars.rules.opening.bases[0][0], mars.rules.opening.bases[0][1])
	mars.spawn("habitat", 0, origin, true)
	mars.spawn("worker", 0, origin + Vector2(90, 60))
	mars.update_visibility()
	game.switch_world("mars")
	await create_timer(.4).timeout
	await shot("marte")
	game.free()
	quit()
