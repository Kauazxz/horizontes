extends SceneTree
## Mede o custo do visual: atualização da neblina/minimapa (CPU) e tempo médio de quadro.
var game

func _initialize() -> void: call_deferred("run")

func run() -> void:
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
	var sim = game.sim
	# Meio de partida: um terço do mapa explorado.
	var w := ceili(sim.rules.world.width / 64.0)
	var h := ceili(sim.rules.world.height / 64.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in range(h):
		for x in range(w):
			if (x + y * 3) % 3 == 0: sim.seen[0][Vector2i(x, y)] = true
	var reset_start := Time.get_ticks_usec()
	game.view.reset_world()
	var reset_ms := (Time.get_ticks_usec() - reset_start) / 1000.0
	var start := Time.get_ticks_usec()
	for i in range(20): game.view.update_fog()
	var fog_ms := (Time.get_ticks_usec() - start) / 20000.0
	await create_timer(.5).timeout
	var frames := 0
	start = Time.get_ticks_usec()
	while frames < 90:
		await process_frame
		frames += 1
	var frame_ms := (Time.get_ticks_usec() - start) / 1000.0 / frames
	print("PERF update_fog_ms=%.2f frame_ms=%.2f cells=%d reset_world_ms=%.1f" % [fog_ms, frame_ms, w * h, reset_ms])
	game.free()
	quit()
