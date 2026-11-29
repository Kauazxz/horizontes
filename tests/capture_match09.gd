extends SceneTree
## Capturas da etapa 0.9.4: menu com mapa/tamanho/unidades, preparação com 8 participantes e um mapa de ilhas em jogo.
var game
func _initialize() -> void: call_deferred("run")
func shot(title: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/094-"+title+".png")
func run() -> void:
	root.size=Vector2i(1440,900)
	game=load("res://scripts/classic_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await create_timer(.5).timeout
	game.custom_traits=["cb_infantry_hp","cb_cavalry_speed","cb_gather_madeira","cb_research_speed"]
	game.open_atlas("civilizations")
	game.show_civilization("custom")
	await shot("criador")
	game.close_atlas()
	game.show_solo()
	game.ai_choice.select(6)
	game.kind_choice.select(6)
	game.refresh_match_choices()
	game.extent_choice.select(3)
	await shot("menu")
	game.begin_game()
	await shot("preparacao")
	game.launch_draft()
	await create_timer(.6).timeout
	game.paused=true
	game.sim.fog_enabled=false
	game.view.zoom=120
	game.view.focus=Vector2(game.sim.rules.world.width,game.sim.rules.world.height)*.5
	await create_timer(.6).timeout
	await shot("ilhas")
	game.view.zoom=34
	game.view.focus=game.sim.entities[0].pos
	await create_timer(.4).timeout
	await shot("base")
	game.free()
	quit()
