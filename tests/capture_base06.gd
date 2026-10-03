extends SceneTree
var game
func _initialize() -> void: call_deferred("run")
func shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run() -> void:
	root.size=Vector2i(1440,900)
	game=load("res://scripts/epoch_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await create_timer(.5).timeout
	await shot("06-menu")
	game.show_friends()
	await shot("06-friends")
	game.show_solo()
	game.begin_game()
	await create_timer(.6).timeout
	await shot("06-game")
	game.change_page("build")
	game.refresh_ui()
	await create_timer(.3).timeout
	await shot("06-build")
	game.change_page("main")
	game.refresh_ui()
	game.toggle_help()
	await shot("06-help")
	game.help_panel.hide()
	game.sim.deposits=[]
	for r in game.sim.rules.resources: game.sim.players[0].resources[r]=5000
	game.wall_start=game.sim.entities[0].pos+Vector2(170,150)
	game.view.zoom=65
	game.view.update_camera()
	game.build_kind="wall"
	game.mouse=game.view.screen_position(game.wall_start+Vector2(200,120))
	await create_timer(.4).timeout
	await shot("06-walls")
	game.build_kind=""
	game.wall_start=Vector2.INF
	for corner in [Vector2.ZERO,Vector2(game.sim.rules.world.width,0),Vector2(game.sim.rules.world.width,game.sim.rules.world.height),Vector2(0,game.sim.rules.world.height)]:
		game.view.focus=corner
		game.view.zoom=130
		game.view.update_camera()
		if not game.MAP.has_point(game.view.screen_position(corner)): push_error("Unreachable corner")
	game.free()
	quit()
