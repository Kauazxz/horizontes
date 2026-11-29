extends SceneTree
## Capturas da etapa 0.9.1: extratoras, geradores, medidor de energia e aviso de parada.
var game
func _initialize() -> void: call_deferred("run")
func shot(title: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/091-"+title+".png")
func run() -> void:
	root.size=Vector2i(1440,900)
	game=load("res://scripts/classic_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await create_timer(.5).timeout
	game.show_solo()
	game.ai_choice.select(0)
	game.begin_game()
	game.launch_draft()
	await create_timer(.5).timeout
	game.paused=true
	var sim=game.sim
	var base: Vector2=sim.entities[0].pos
	sim.fog_enabled=false
	sim.players[0].era=11
	for key in sim.players[0].resources: sim.players[0].resources[key]=3000
	for id in ["cobre","estanho","carvao","quartzo","litio"]: sim.players[0].techs.append("identify_"+id)
	var kinds: Array=["extract_cobre","extract_estanho","extract_carvao","extract_quartzo","extract_litio","windmill","coal_plant","solar_panel","water_wheel"]
	var placed: Array=[]
	for index in range(kinds.size()):
		for step in range(48):
			var point: Vector2=base+Vector2.from_angle((index*5+step)*TAU/48)*(190 if index%2==0 else 300)
			if sim.can_build(kinds[index],point) or (kinds[index]=="water_wheel" and not sim.is_water(point) and step==47):
				var b: Dictionary=sim.spawn(kinds[index],0,point,true)
				if b.kind.begins_with("extract_"): b.city=sim.entities[0].id
				placed.append(b)
				break
	placed[0].level=3
	placed[1].level=2
	for i in range(21): game.Extraction.tick(sim)
	game.view.focus=base
	game.view.zoom=24
	game.selected=[placed[0].id]
	game.page="main"
	game.action_signature=""
	game.refresh_ui()
	await create_timer(.4).timeout
	await shot("extratoras")
	sim.players[0].resources.comida=0
	for i in range(21): game.Extraction.tick(sim)
	game.selected=[placed[1].id]
	game.action_signature=""
	game.refresh_ui()
	await create_timer(.3).timeout
	await shot("parada")
	sim.players[0].resources.comida=3000
	var builder: Dictionary=sim.spawn("worker",0,base+Vector2(60,60))
	game.selected=[builder.id]
	game.action_signature=""
	game.refresh_ui()
	await create_timer(.3).timeout
	await shot("construir")
	for tab in ["military","industry"]:
		game.build_tab=tab
		game.action_signature=""
		game.refresh_ui()
		await create_timer(.3).timeout
		await shot("aba-"+tab)
	var school: Dictionary=sim.spawn("academy",0,base+Vector2(-420,-60),true)
	var camp: Dictionary=sim.spawn("barracks",0,base+Vector2(420,260),true)
	var foundry: Dictionary=sim.spawn("smelter",0,base+Vector2(-420,260),true)
	for entry in [["universidade",school],["quartel",camp],["fundicao",foundry],["cidade",sim.entities[0]]]:
		game.selected=[entry[1].id]
		game.view.focus=entry[1].pos
		game.action_signature=""
		game.refresh_ui()
		await create_timer(.3).timeout
		await shot(entry[0])
	var troops: Array=[]
	for i in range(4): troops.append(sim.spawn(sim.current_unit(0,"melee") if sim.current_unit(0,"melee")!="" else "clubman",0,base+Vector2(120+i*30,-120)).id)
	game.selected=troops
	game.view.focus=base
	game.action_signature=""
	game.refresh_ui()
	await create_timer(.3).timeout
	await shot("tropas")
	game.free()
	quit()
