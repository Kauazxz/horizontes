extends SceneTree
const Game = preload("res://scripts/epoch_interface.gd")
var host_game
var guest_game
var checks := 0
var failures := 0
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)
func _initialize() -> void: call_deferred("run")
func pump(seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds*1000)
	while Time.get_ticks_msec() < deadline:
		if host_game.playing: host_game.sim.tick(.025)
		await create_timer(.025).timeout
func run() -> void:
	root.size = Vector2i(1440,900)
	host_game = Game.new()
	guest_game = Game.new()
	host_game.silent_test = true
	guest_game.silent_test = true
	root.add_child(host_game)
	root.add_child(guest_game)
	host_game.set_process(false)
	guest_game.set_process(false)
	host_game.show_friends()
	guest_game.show_friends()
	host_game.network.host("Anfitrião","british",4,{"limit":150,"first":1,"last":2,"mode":"epic","map_kind":"islands","map_scale":1.5},24963)
	guest_game.network.join("127.0.0.1","Convidado","japanese",24963)
	await pump(.4)
	check(guest_game.ready_button.visible and guest_game.host_button.disabled, "Guest sees readiness control after joining")
	check(guest_game.first_choice.selected == 1 and guest_game.last_choice.selected == 2 and guest_game.population_choice.selected == 1 and guest_game.mode_choice.selected == 2, "Guest setup displays actual host rules")
	check(guest_game.map_choice.selected==2 and guest_game.size_choice.selected==1,"Guest sees actual terrain and size")
	guest_game.ready_button.button_pressed = true
	await pump(.3)
	check(not host_game.room_start.disabled, "Ready guest enables host start button")
	host_game.room_start.pressed.emit()
	await pump(.5)
	check(host_game.playing and guest_game.playing and not guest_game.menu.visible, "Lobby buttons enter the world on both computers")
	check(guest_game.sim.geography==host_game.sim.geography and guest_game.sim.geography.kind=="islands","Island geography reaches the connected interface")
	check(guest_game.sim.players[0].civilization == "japanese" and guest_game.view.interpolate_remote, "Guest controls chosen civilization with smooth rendering")
	var base := Vector2(guest_game.sim.rules.opening.bases[0][0],guest_game.sim.rules.opening.bases[0][1])
	check(guest_game.view.focus.distance_to(base) < 100, "Guest camera starts at their own village")
	guest_game.refresh_ui()
	check(guest_game.title_label.text == "Trabalhador" and guest_game.selected.size() == 1, "Own worker selected on guest")
	var owner_id: int = host_game.network.peer_owners[guest_game.network.peer.get_unique_id()]
	for e in host_game.sim.entities:
		if e.owner == owner_id and e.kind == "town": e.hp = 0
	await pump(.4)
	guest_game.refresh_ui()
	check(guest_game.result_panel.visible and not guest_game.guide_panel.visible and not guest_game.replay_button.visible, "Guest defeat opens result and removes invalid solo replay")
	check(host_game.sim.winner == -1 and not host_game.local_finished(), "Remaining players continue after guest defeat")
	host_game.return_to_menu()
	await pump(.4)
	check(guest_game.menu.visible and not guest_game.playing and "encerrada" in guest_game.network_label.text, "Host exit restores guest menu with explanation")
	host_game.free()
	guest_game.free()
	print("%d connected-interface checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)
