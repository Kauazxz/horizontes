extends SceneTree
const Game=preload("res://scripts/epoch_interface.gd")
var game
func _initialize() -> void: call_deferred("run")
func capture_image(name: String) -> void:
	await create_timer(.7).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run() -> void:
	root.size=Vector2i(1440,900)
	game=Game.new()
	game.silent_test=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	await capture_image("epoch-menu")
	game.open_atlas("eras")
	game.atlas_era=5
	game.show_era()
	await capture_image("epoch-tree")
	game.open_atlas("civilizations")
	game.show_civilization("custom")
	await capture_image("epoch-civilizations")
	game.open_atlas("options")
	await capture_image("epoch-options")
	game.close_atlas()
	game.first_choice.select(5)
	game.begin_game()
	var base: Vector2=game.sim.entities[0].pos
	for entry in [["temple",Vector2(-230,180)],["barracks",Vector2(210,20)],["granary",Vector2(90,240)],["farm",Vector2(180,260)],["farm",Vector2(250,260)],["gate",Vector2(-130,320)]]:
		game.sim.spawn(entry[0],0,base+entry[1],true)
	game.sim.rebuild_navigation()
	game.sim.rebuild_spatial()
	game.sim.update_visibility()
	game.view.sync(.01)
	game.go_home()
	game.refresh_ui()
	await capture_image("epoch-medieval")
	game.first_choice.select(13)
	game.begin_game()
	base=game.sim.entities[0].pos
	for entry in [["cyber_factory",Vector2(210,20)],["cyber_lab",Vector2(80,240)],["hospital",Vector2(-200,140)]]: game.sim.spawn(entry[0],0,base+entry[1],true)
	for entry in [["nano_mech",Vector2(60,140)],["nano_siege",Vector2(10,150)],["nano_support",Vector2(-40,160)]]: game.sim.spawn(entry[0],0,base+entry[1])
	game.sim.rebuild_spatial()
	game.sim.update_visibility()
	game.view.sync(.01)
	game.go_home()
	game.refresh_ui()
	await capture_image("epoch-nano")
	game.free()
	quit()
