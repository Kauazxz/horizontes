extends SceneTree
## Captura as telas de menu e de comando (não o mundo 3D) para comparar o visual.
## Uso: --script res://tests/capture_interface.gd -- --out=<pasta absoluta> --size=1440x900
var game
var out:="res://captures"
var extent:=Vector2i(1440,900)
func _initialize() -> void: call_deferred("run")
func shot(title: String) -> void:
	await create_timer(.25).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("interface-"+title+".png"))
func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="): out=argument.trim_prefix("--out=")
		if argument.begins_with("--size="):
			var parts:=argument.trim_prefix("--size=").split("x")
			extent=Vector2i(int(parts[0]),int(parts[1]))
	root.size=extent
	game=load("res://scripts/expansion_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await create_timer(.6).timeout
	await shot("01-menu-ia")
	game.civ_choice.show_popup()
	await shot("01b-lista-aberta")
	game.civ_choice.get_popup().hide()
	game.show_friends()
	await shot("02-menu-amigos")
	game.show_solo()
	game.open_atlas("eras")
	game.atlas_era=5
	game.show_era()
	await shot("03-eras")
	game.open_atlas("civilizations")
	await shot("04-civilizacoes")
	game.open_atlas("options")
	await shot("05-opcoes")
	game.open_atlas("help")
	await shot("06-manual")
	game.close_atlas()
	game.ai_choice.select(4)
	game.begin_game()
	await shot("07-preparacao")
	game.launch_draft()
	await create_timer(.5).timeout
	game.sim.ai_clock=100000
	game.paused=true
	game.refresh_ui()
	await shot("08-partida")
	for key in game.sim.players[0].resources: game.sim.players[0].resources[key]=1000
	game.sim.players[0].era=4
	game.change_page("build")
	game.refresh_ui()
	await shot("09-construir")
	game.selected=[game.sim.entities[0].id]
	game.change_page("main")
	game.sim.enqueue(game.selected[0],"worker")
	game.sim.building_tick(game.sim.entities[0],4)
	game.refresh_ui()
	await shot("10-cidade")
	game.delete_dialog.popup_centered(Vector2i(480,160))
	await shot("10b-confirmacao")
	game.delete_dialog.hide()
	game.shortcut_button.show_popup()
	await shot("10c-guia-e-opcoes")
	game.shortcut_button.get_popup().hide()
	game.toggle_help()
	await shot("11-ajuda")
	game.toggle_help()
	game.open_pause_menu()
	await shot("12-pausa")
	game.pause_panel.hide()
	game.open_goal()
	await shot("13-objetivo")
	game.goal_panel.hide()
	game.open_stock()
	await shot("14-estoque")
	game.stock_panel.hide()
	game.open_journeys()
	await shot("15-expedicoes")
	game.journey_panel.hide()
	for e in game.sim.entities:
		if e.owner!=0 and e.kind=="town": e.hp=0
	game.paused=false
	game.sim.tick(.05)
	game.refresh_ui()
	await shot("16-resultado")
	game.network.close()
	game.free()
	quit()
