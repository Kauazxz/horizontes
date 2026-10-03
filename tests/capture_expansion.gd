extends SceneTree
var game
func _initialize() -> void: call_deferred("run")
func shot(title: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/07-"+title+".png")
func run() -> void:
	root.size=Vector2i(1440,900)
	game=load("res://scripts/expansion_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await create_timer(.5).timeout
	await shot("menu")
	game.show_solo()
	game.ai_choice.select(4)
	game.begin_game()
	await shot("draft")
	game.launch_draft()
	await create_timer(.5).timeout
	game.paused=true
	await shot("game")
	game.open_goal()
	await shot("goal")
	game.goal_panel.hide()
	for key in game.sim.players[0].resources: game.sim.players[0].resources[key]=1000
	game.selected=[game.sim.entities[0].id]
	game.sim.enqueue(game.selected[0],"worker")
	game.sim.building_tick(game.sim.entities[0],4)
	game.refresh_ui()
	await shot("progress")
	game.open_stock()
	await shot("stock")
	game.stock_panel.hide()
	game.open_journeys()
	await shot("journeys")
	game.journey_panel.hide()
	var mars=game.sim.create_territory("mars")
	mars.players[0].era=13
	var origin:=Vector2(mars.rules.opening.bases[0][0],mars.rules.opening.bases[0][1])
	mars.spawn("habitat",0,origin,true)
	mars.spawn("worker",0,origin+Vector2(90,60))
	mars.update_visibility()
	game.switch_world("mars")
	await create_timer(.4).timeout
	await shot("mars")
	game.switch_world("earth")
	game.sim.players[0].era=4
	game.sim.fog_enabled=false
	var land: Vector2=game.sim.entities[0].pos+Vector2(360,180)
	for entry in [["worker",Vector2(-150,0)],["swordsman",Vector2(-50,0)],["healer",Vector2(50,0)],["priest",Vector2(150,0)]]:
		var kind: String=entry[0]
		if kind in game.sim.units: game.sim.spawn(kind,0,land+entry[1])
	game.sim.spawn("forester",0,land+Vector2(0,160),true)
	game.view.focus=land
	game.view.zoom=18
	game.selected.clear()
	await create_timer(.4).timeout
	await shot("roles")
	game.free()
	quit()
