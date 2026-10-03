extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	AudioServer.set_bus_mute(0,true)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(.6).timeout
	if not game.menu.visible or game.playing or game.sim.eras.size()!=14 or game.sim.units.size()!=148 or game.sim.Catalog.WORLDS.size()!=10:
		printerr("FAIL: Packaged main scene did not open correctly")
		quit(1)
		return
	game.sound.set_volumes(.6,.3)
	await process_frame
	if not game.sound.music.playing:
		printerr("FAIL: Packaged ambient audio did not start")
		quit(1)
		return
	game.begin_game()
	game.launch_draft()
	await process_frame
	game.refresh_ui()
	if not game.playing or game.sim.population(0)!=1 or not game.goal_button.visible or not game.goal_button.text.contains("segundo"):
		printerr("FAIL: Packaged match or progression guide did not start")
		quit(1)
		return
	game.open_goal()
	await process_frame
	if game.world_hit(Vector2(700,400)):
		printerr("FAIL: Packaged guide allowed map input through the panel")
		quit(1)
		return
	print("Packaged menu, data, audio, match and progression guide: 0 failures; closing through the normal window handler")
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
