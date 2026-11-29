extends SceneTree
var checks:=0
var failures:=0
var game
func _initialize() -> void: call_deferred("run")
func check(value: bool,text: String) -> void:
	checks+=1
	if not value: failures+=1; printerr("FAIL: "+text)
func run() -> void:
	root.size=Vector2i(1440,900)
	game=load("res://scripts/classic_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.ai_choice.select(4)
	var previous_seed: int=int(game.seed_input.value)
	game.begin_game()
	check(int(game.seed_input.value)!=previous_seed,"New match automatically draws a fresh position seed")
	check(game.draft_panel.visible and not game.playing,"Draft precedes game")
	check(game.solo_slots.size()==6,"Five AIs plus player")
	game.pick_continent(5)
	game.pick_color(4)
	check(game.solo_slots[0].continent==0 and game.solo_slots[0].color_id==4,"Only color is selectable")
	var regions: Dictionary={}
	var colors: Dictionary={}
	for slot in game.solo_slots: regions[slot.continent]=true; colors[slot.color_id]=true
	check(regions.size()==6 and colors.size()==6,"Solo swaps preserve uniqueness")
	for i in range(8): game.refresh_draft()
	check(game.draft_panel.get_children().filter(func(c): return c is OptionButton).size()==2,"Only color and AI count dropdowns")
	game.launch_draft()
	check(game.playing and not game.draft_panel.visible,"Start enters game")
	check(game.sim.players.size()==6 and game.sim.players[0].color_id==4,"Selected setup used")
	var town: Dictionary=game.sim.entities[0]
	game.sim.players[0].resources.comida=100
	game.sim.enqueue(town.id,"worker")
	game.sim.building_tick(town,3)
	game.selected=[town.id]
	game.refresh_ui()
	await process_frame
	check(game.selection_panel.get_global_rect().encloses(game.progress.get_global_rect()),"Progress bar stays inside selection card")
	check(game.progress.size.y<=8,"Progress bar is thin")
	check("%" in game.selection_label.text,"Progress shows percent and seconds")
	var focus: Vector2=game.view.focus
	game.mouse=game.action_panel.get_global_rect().get_center()
	game._process(.05)
	check(game.view.focus==focus,"Hover commands does not scroll map")
	game.open_stock()
	check(not game.world_hit(Vector2(700,400)),"Stock blocks world clicks")
	game.stock_panel.hide()
	game.open_journeys()
	game.initial_manifest()
	var weight:=0
	for key in game.manifest(): weight+=game.manifest()[key]
	check(weight<=1000,"Suggested initial cargo fits rocket")
	check(not game.world_hit(Vector2(700,400)),"Journey blocks world clicks")
	game.journey_panel.hide()
	var moon=game.sim.create_territory("moon")
	var home: Dictionary=moon.spawn("habitat",0,Vector2(900,1800),true)
	moon.spawn("worker",0,Vector2(980,1870))
	moon.update_visibility()
	game.switch_world("moon")
	game.go_home()
	check(game.sim==moon and game.selected==[home.id],"Home selects local habitat")
	game.refresh_ui()
	check(game.actions.get_children().any(func(b): return "Criar trabalhador" in b.get_meta("label","")),"Habitat can recruit from main commands")
	game.change_page("production")
	game.refresh_ui()
	check(game.actions.get_children().any(func(b): return "Analisar amostras" in b.get_meta("label","")),"Lunar research is one click away on the habitat")
	game.sim.save_match("user://ui-expansion.hzn")
	check(game.sim.universe().load_match("user://ui-expansion.hzn"),"Saving from Moon preserves universe")
	game.enter_world()
	check(game.sim.world_id=="earth","Loading returns to restored Earth")
	game.network.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ui-expansion.hzn"))
	await create_timer(.4).timeout
	game.free()
	print("Expansion UI: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
