extends SceneTree
## 0.9.2 — HUD clássico: barra fina, grade de ícones a um clique, faixa de recursos com "?",
## minimapa grande com placar.
const Catalog=preload("res://scripts/expansion_catalog.gd")
var game
var checks:=0
var failures:=0

func _initialize() -> void: call_deferred("run")

func check(ok: bool,title: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL: "+title)

func settle() -> void:
	game.action_signature=""
	game.refresh_ui()
	await process_frame
	await process_frame

func action(prefix: String) -> Button:
	for child in game.actions.get_children():
		if child is Button and str(child.get_meta("label","")).begins_with(prefix): return child
	return null

func labels() -> Array:
	return game.actions.get_children().map(func(child): return str(child.get_meta("label","")))

func run() -> void:
	root.size=Vector2i(1440,900)
	game=load("res://scripts/classic_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.ai_choice.select(2)
	game.begin_game()
	game.launch_draft()
	var sim=game.sim
	sim.ai_clock=100000
	var town: Dictionary=sim.entities[0]
	var worker: Dictionary=sim.entities[1]
	for resolution in [Vector2i(1440,900),Vector2i(1920,1080),Vector2i(1280,720)]:
		root.size=resolution
		game.selected=[worker.id]
		await settle()
		var extent: Vector2=root.get_visible_rect().size
		var tag:=" @"+str(resolution.x)
		check(game.header_panel.size.y<=40 and game.MAP.position.y<=40,"Thin top bar"+tag)
		check(game.strip.get_global_rect().end.y<=extent.y+1 and game.strip.position.y>extent.y-60,"Resource strip sits at the base"+tag)
		check(game.MINI.end.x<=extent.x and game.MINI.end.y<=game.strip.position.y,"Minimap stays inside the bar, above the strip"+tag)
		check(game.MINI.position.x>extent.x/2 and game.MINI.size.x>=190,"Minimap is large and on the right"+tag)
		check(game.selection_panel.position.x<20,"Selection is on the left"+tag)
		var grid: Rect2=game.action_panel.get_global_rect()
		check(grid.position.x>=game.selection_panel.get_global_rect().end.x and grid.end.x<=game.minimap_panel.get_global_rect().position.x,"Command grid sits between selection and minimap"+tag)
		check(not game.world_hit(Vector2(extent.x/2,extent.y-10)) and not game.world_hit(Vector2(extent.x/2,extent.y-90)),"Strip and command bar block world clicks"+tag)
		check(game.world_hit(Vector2(extent.x/2,extent.y/2)),"World stays playable in the middle"+tag)
		check(game.actions.get_children().all(func(child): return child.size.x<=game.CELL+1 and child.size.y<=game.CELL+1),"Every command is a square icon"+tag)
		check(game.era_label.visible and sim.eras[sim.players[0].era].name in game.era_label.text,"Era name is centered in the top bar"+tag)
	root.size=Vector2i(1440,900)

	# Trabalhador: construir é um clique, sem página nem "Voltar".
	game.selected=[worker.id]
	game.build_tab="civil"
	await settle()
	check(game.tab_box.visible,"Build tabs appear for a worker")
	check(action("Construir")==null and action("← Voltar")==null and action("Mais")==null,"No build submenu, back button or 'more' page")
	check(action("Casa")!=null and action("Parar")!=null and action("Reparar")!=null,"Buildings and orders share the grid")
	action("Casa").emit_signal("pressed")
	check(game.build_kind=="house","One click picks the building to place")
	await settle()
	check(action("Cancelar colocação")!=null and game.actions.get_child_count()==1,"Placement shows only its cancel")
	game.build_kind=""
	game.tab_buttons.military.emit_signal("pressed")
	await settle()
	check(game.build_tab=="military" and action("Quartel")!=null and action("Casa")==null,"Tabs filter the grid in place")

	# Última era com tudo descoberto: a aba Indústria cabe em duas fileiras a 1440 de largura.
	sim.players[0].era=13
	for id in Catalog.WORLDS.earth.resources: sim.players[0].techs.append("identify_"+id)
	game.build_tab="industry"
	await settle()
	check(action("Extratora de Cobre")!=null and action("Placa solar")!=null,"Extractors and generators live in the industry tab")
	check(game.actions.get_child_count()<=game.actions.columns*2,"Industry tab fits two rows in the last era (%d of %d)"%[game.actions.get_child_count(),game.actions.columns*2])
	check(is_equal_approx(game.action_panel.size.y,game.PANEL),"Command panel keeps its two-row height")

	# Construções: criar, pesquisar e produzir na mesma página.
	game.selected=[town.id]
	await settle()
	check(not game.tab_box.visible and action("Criar trabalhador")!=null and action("Avançar era")==null,"Town shows its commands on one page (last era has no advance)")
	var school: Dictionary=sim.spawn("academy",0,town.pos+Vector2(-400,0),true)
	sim.players[0].techs.erase("identify_litio")
	game.selected=[school.id]
	await settle()
	check(action("Descobrir Lítio")!=null and action("Pesquisas")==null,"University lists discoveries directly")
	var foundry: Dictionary=sim.spawn("smelter",0,town.pos+Vector2(400,0),true)
	game.selected=[foundry.id]
	await settle()
	check(action("Produzir aço")!=null and action("Produção contínua")!=null and action("Produzir materiais")==null,"Foundry lists recipes and the repeat switch directly")
	for key in sim.players[0].resources: sim.players[0].resources[key]=5000
	action("Produzir aço").emit_signal("pressed")
	await settle()
	check(foundry.tasks.size()==1 and action("Fila:")!=null,"One click starts a recipe and the queue becomes reachable")
	action("Fila:").emit_signal("pressed")
	await settle()
	check(action("Cancelar 1:")!=null and action("← Voltar")!=null,"Queue is the only page left for buildings, with a way back")
	game.change_page("main")

	# Tropas: postura e formação trocam com um clique.
	var soldier: Dictionary=sim.spawn("clubman",0,town.pos+Vector2(120,-140))
	game.selected=[soldier.id]
	await settle()
	check(action("Atacar ao mover")!=null and action("Patrulhar")!=null and action("Explorar")!=null,"Unit orders are all on the grid")
	var before: String=soldier.stance
	action("Postura:").emit_signal("pressed")
	check(soldier.stance!=before,"Stance cycles with one click")
	check(game.actions.get_children().all(func(child): return child is Button),"No dropdowns left in the grid")

	# Faixa de recursos: básicos sempre; materiais da era com "?" até a descoberta.
	sim.players[0].era=0
	sim.players[0].techs=sim.players[0].techs.filter(func(id): return not id.begins_with("identify_"))
	await settle()
	check(game.materials_row.get_child_count()==0,"No material row before any material era")
	check(game.strip_values.has("comida") and game.strip_values.has("ferro") and game.strip_values.has("_population"),"Basics and population are on the strip")
	sim.players[0].resources.comida=321
	sim.players[0].era=2
	await settle()
	check(game.strip_values.comida.text=="321","Strip shows the stock")
	check(game.materials_row.get_child_count()==2 and game.strip_values.cobre.text=="?" and game.strip_values.estanho.text=="?","Era 2 shows its two materials as '?'")
	sim.players[0].techs.append("identify_cobre")
	sim.players[0].resources.cobre=77
	await settle()
	check(game.strip_values.cobre.text=="77" and game.strip_values.estanho.text=="?","Discovery replaces '?' with the stock")
	check(game.strip.size.y>game.ROW+1,"Strip grows to two rows when materials appear")

	# Avançar de era pelo HUD: sem requisitos o botão mostra o que falta; com eles, um clique avança.
	sim.players[0].era=0
	for key in sim.players[0].resources: sim.players[0].resources[key]=50000
	game.selected=[town.id]
	await settle()
	check(action("Avançar")!=null,"Town offers the era advance")
	if sim.advance_reason(0)!="":
		action("Avançar").emit_signal("pressed")
		check(game.goal_panel.visible and sim.players[0].era==0,"Without the requirements the button opens the checklist")
		game.goal_panel.hide()
	sim.spawn("barracks",0,town.pos+Vector2(-320,320),true)
	sim.spawn("archery",0,town.pos+Vector2(320,320),true)
	await settle()
	check(sim.advance_reason(0)=="","Fixture meets the requirements to advance (%s)"%sim.advance_reason(0))
	action("Avançar").emit_signal("pressed")
	check(not sim.players[0].advance.is_empty() or town.tasks.any(func(job): return job.type=="advance"),"One click on the town starts the era advance")
	game.follow_goal()
	check(game.page=="main","Following the next step never leaves the grid on a dead page")

	# Modo multidão com trabalhador carregando: a carga muda e as malhas antigas somem.
	var carrier: Dictionary=sim.spawn("worker",0,town.pos+Vector2(90,-60))
	carrier.cargo=10
	carrier.cargo_resource="madeira"
	game.view.focus=town.pos
	game.view.sync(0.016)
	var carrier_node=game.view.entity_nodes.get(carrier.id)
	check(carrier_node!=null,"Carrier has a model on screen")
	if carrier_node!=null:
		game.view.crowd_node(carrier_node,carrier.id,2,0.016)
		carrier.cargo=0
		game.view.sync(0.016)
		await process_frame
		game.view.crowd_node(carrier_node,carrier.id,1,0.016)
		check(carrier_node.get_meta("animation_player").callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE,"Leaving crowd mode restores the animation even after the cargo meshes were replaced")

	# Placar acima do minimapa.
	check(game.score_rows.size()==sim.players.size(),"Scoreboard has one row per participant")
	check(game.score_box.get_global_rect().end.y<=game.minimap_panel.get_global_rect().position.y+1,"Scoreboard sits above the minimap")
	sim.players[0].stats.built+=5
	await settle()
	check(int(game.score_rows[0][2].text)>=100,"Score follows the player's deeds")

	# O "Próximo passo" é uma pílula pequena no canto do mapa; o guia antigo some.
	check(game.goal_button.visible and game.goal_button.size.y<=30 and game.goal_button.position.y<80,"Next step is a small pill at the top-left of the map")
	check(not game.guide_panel.visible,"Legacy five-step guide is hidden")
	game.network.close()
	await create_timer(.3).timeout
	game.free()
	print("Classic HUD: %d checks; %d failures"%[checks,failures])
	quit(1 if failures else 0)
