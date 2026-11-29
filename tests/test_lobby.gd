extends SceneTree
const Game = preload("res://scripts/frontier.gd")
var checks := 0
var failures := 0
var game
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1440,900)
	game = Game.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(game.menu.visible and not game.playing, "Main menu precedes a match")
	check(game.ai_choice.item_count == 7, "AI selector offers one through seven opponents")
	game.ai_choice.select(4)
	game.begin_game()
	var sim = game.sim
	check(sim.players.size() == 6 and sim.ai_players == [1,2,3,4,5], "One human plus five independent AIs")
	check(sim.entities.size() == 12, "All six start with exactly a hut and a person")
	for owner_id in range(6):
		var own: Array = sim.entities.filter(func(e): return e.owner == owner_id)
		check(own.size() == 2 and own[0].kind == "town" and own[1].kind == "worker", "Starting village for slot " + str(owner_id))
		check(sim.players[owner_id].resources.values().all(func(amount): return amount == 0), "No free resources for slot " + str(owner_id))
		check(sim.seen[owner_id].size() > 0 and sim.visible_cells[owner_id].size() > 0, "Independent exploration for slot " + str(owner_id))
		for other in sim.entities.filter(func(e): return e.kind == "town" and e.owner != owner_id):
			check(own[0].pos.distance_to(other.pos) > 1500, "Bases separated for slots %d / %d" % [owner_id,other.owner])
	sim.tick(.1)
	for owner_id in sim.ai_players:
		check(sim.entities.any(func(e): return e.owner == owner_id and e.kind == "worker" and e.action == "gather"), "AI begins gathering " + str(owner_id))
	check(sim.save_match("user://six-test.hzn"), "Save six-player match")
	sim.start()
	check(sim.load_match("user://six-test.hzn") and sim.players.size() == 6 and sim.rules.world.width == 7200 and sim.ai_players.size() == 5, "Restore map, participants and AI controllers")
	game.view.reset_world()
	game.view.update_camera()
	for edge in [Vector2.ZERO,Vector2(7200,0),Vector2(0,5400),Vector2(7200,5400)]:
		game.view.focus = edge
		game.view.zoom = 90
		game.view.update_camera()
		for corner in [Vector2.ZERO,Vector2(1440,0),Vector2(0,900),Vector2(1440,900)]:
			var point: Vector2 = game.view.screen_to_world(corner)
			check(point.x >= 0 and point.y >= 0 and point.x <= 7200 and point.y <= 5400, "Full camera viewport remains inside map at maximum zoom")
	game.go_home()
	game.view.zoom = 39
	game.view.update_camera()
	var focus: Vector2 = game.view.focus
	for pos in [Vector2(900,760),Vector2(1439,880),Vector2(10,880)]:
		game.mouse = pos
		game._process(.05)
		check(game.view.focus.distance_to(focus) < 0.01, "Hovering command area does not move camera")
	game.selected = [sim.entities[1].id]
	game.page = "build"
	game.refresh_ui()
	for child in game.actions.get_children():
		if child.has_meta("model_kind"):
			check(child.icon != null and child.get_meta("model_kind") in sim.buildings, "Building action has its actual model thumbnail")
	game.view.show_placement("wall", Vector2(1500,3000), true)
	check(game.view.preview.get_meta("kind") == "wall", "Wall preview is a wall")
	var count: int = game.view.preview.get_child_count()
	game.view.show_placement("house", Vector2(1500,3000), true)
	check(game.view.preview.get_meta("kind") == "house" and game.view.preview_kind == "house:0", "Changing building replaces the ghost model")
	game.view.show_placement("wall", Vector2(1500,3000), true)
	check(game.view.preview.get_child_count() == count, "Returning to wall restores correct geometry")
	for e in sim.entities:
		if e.owner == 1 and e.kind == "town": e.hp = 0
	sim.tick(.05)
	check(sim.winner == -1 and sim.players[1].eliminated, "One defeated AI does not end six-player match")
	for e in sim.entities:
		if e.owner == 0 and e.kind == "town": e.hp = 0
	sim.tick(.05)
	game.refresh_ui()
	check(game.result_panel.visible and game.result_title.text == "Sua civilização caiu", "Destroyed last town opens a clear defeat screen")
	check(not game.guide_panel.visible and game.actions.get_child_count() == 0, "Defeat hides tutorial and obsolete commands")
	check(game.build_kind == "" and not game.dragging, "Defeat clears pending placement and drags")
	var time: float = sim.elapsed
	game._process(.05)
	check(sim.elapsed == time, "Solo defeat stops simulation")
	game.begin_game()
	check(not game.result_panel.visible and not game.local_finished() and sim.entities.size() == 12, "Replay starts a fresh configured six-player match")
	for e in sim.entities:
		if e.owner != 0 and e.kind == "town": e.hp = 0
	sim.tick(.05)
	game.refresh_ui()
	check(sim.winner == 0 and game.result_title.text == "Vitória!", "Victory only after all adversary cities fall")
	game.return_to_menu()
	check(game.menu.visible and not game.playing and not game.result_panel.visible, "Result can return to main menu")
	game.show_friends()
	check(game.friends_panel.visible and not game.solo_panel.visible, "Friends has its own functional setup")
	check(game.connection_choice.item_count == 2, "Both LAN and internet instructions available")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://six-test.hzn"))
	game.free()
	print("%d lobby and regression checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)
