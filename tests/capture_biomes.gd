extends SceneTree
## Climas do mapa-múndi sem neblina: um quadro por região.
## Uso: godot --path . --script res://tests/capture_biomes.gd -- --prefix=biomas
var game
var prefix := "biomas"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prefix="): prefix = arg.get_slice("=", 1)
	root.size = Vector2i(1440, 900)
	game = load("res://scripts/expansion_interface.gd").new()
	game.silent_test = true
	root.add_child(game)
	await create_timer(.5).timeout
	game.show_solo()
	game.begin_game()
	game.launch_draft()
	await create_timer(.5).timeout
	game.paused = true
	game.sim.fog_enabled = false
	game.view.update_fog()
	var size := Vector2(game.sim.rules.world.width, game.sim.rules.world.height)
	var places := {"norte": Vector2(.18, .16), "africa": Vector2(.50, .45), "sul": Vector2(.30, .62), "oceania": Vector2(.86, .74), "mundo": Vector2(.5, .5)}
	for title in places:
		game.view.focus = places[title] * size
		game.view.zoom = 130 if title == "mundo" else 70
		game.view.update_camera()
		await create_timer(.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://captures/%s-%s.png" % [prefix, title])
	game.free()
	quit()
