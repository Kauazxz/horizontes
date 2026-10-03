extends SceneTree
const Game = preload("res://scripts/frontier.gd")
var game
func _initialize() -> void: call_deferred("run")
func capture_image(filename: String) -> void:
	await create_timer(.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/" + filename + ".png")
func run() -> void:
	root.size = Vector2i(1440,900)
	game = Game.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.ai_choice.select(4)
	await capture_image("menu-06")
	game.show_friends()
	game.connection_choice.select(1)
	game.refresh_network_help()
	await capture_image("menu-friends")
	game.begin_game()
	game.sim.players[0].resources.madeira = 500
	game.sim.players[0].resources.pedra = 500
	game.page = "build"
	game.refresh_ui()
	game.view.sync(.01)
	game.view.show_placement("wall", game.sim.entities[0].pos + Vector2(200,150), true)
	game.build_kind = "wall"
	game.refresh_ui()
	await capture_image("wall-preview")
	var scroll: ScrollContainer = game.actions.get_parent()
	scroll.scroll_vertical = 135
	await capture_image("wall-actions")
	for e in game.sim.entities:
		if e.owner == 0 and e.kind == "town": e.hp = 0
	game.sim.tick(.05)
	game.view.sync(.01)
	game.refresh_ui()
	await capture_image("defeat-screen")
	game.free()
	quit()
