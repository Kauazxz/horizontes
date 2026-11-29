extends SceneTree
## 0.9.4 — criador de civilização por pontos.
const Sim=preload("res://scripts/expansion_simulation.gd")
const Builder=preload("res://scripts/civ_builder.gd")
var checks:=0
var failures:=0

func _initialize() -> void: call_deferred("run")

func check(ok: bool,title: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL: "+title)

func run() -> void:
	var s=Sim.new()
	# Catálogo.
	check(s.traditions.size()>=60,"Catalog has the class, economy and general bonuses (%d)"%s.traditions.size())
	check(s.traditions.has("cb_infantry_hp") and s.traditions.has("cb_ship_range") and not s.traditions.has("cb_infantry_range"),"Range is offered only to classes that shoot")
	check(s.traditions.wood.points==Builder.LEGACY_POINTS and s.traditions.has("research"),"The twelve old traditions still exist, with a price")
	check(s.traditions.values().all(func(entry): return entry.has("points") and entry.has("group") and not entry.effects.is_empty()),"Every bonus has a price, a group and an effect")
	check(Builder.groups(s).size()>=10,"Bonuses are grouped by class")

	# Validação: conhecidos, sem repetição e dentro do saldo.
	check(Builder.valid(s,["cb_infantry_hp","cb_infantry_hp","nada",7,"wood"])==["cb_infantry_hp","wood"],"Unknown and repeated bonuses are dropped")
	var greedy: Array=s.traditions.keys()
	var kept: Array=Builder.valid(s,greedy)
	check(Builder.points(s,kept)<=Builder.BUDGET and Builder.points(s,kept)>=Builder.BUDGET-10,"The budget caps the list (%d of %d)"%[Builder.points(s,kept),Builder.BUDGET])
	check(Builder.valid(s,"texto").is_empty() and Builder.valid(s,[]).is_empty(),"Garbage or nothing gives an empty civilization")
	check(s.valid_traditions(greedy)==kept,"The simulation validates with the same rule")

	# Os bônus comprados valem na partida, só para quem escolheu a civilização personalizada.
	s.configure({"map_kind":"plains","map_size":"tiny"})
	var picks: Array=["cb_infantry_hp","cb_cavalry_cost","cb_gather_madeira","cb_research_speed"]
	s.start("custom",200,5,13,"standard",[{"type":"human","civilization":"custom","traditions":picks},{"type":"human","civilization":"neutral","traditions":picks}])
	check(s.players[0].traditions==picks,"Chosen bonuses reach the match")
	check(is_equal_approx(s.bonus(0,"hp",["infantry"]),1.10) and is_equal_approx(s.bonus(1,"hp",["infantry"]),1.0),"Infantry health +10% only for the custom civilization")
	# A partida começa na era 5, então as pesquisas de coleta já contam para os dois: compara-se a razão.
	check(is_equal_approx(s.bonus(0,"gather",[],"madeira"),s.bonus(1,"gather",[],"madeira")*1.12) and is_equal_approx(s.bonus(0,"gather",[],"pedra"),s.bonus(1,"gather",[],"pedra")),"Gathering bonus applies to its resource only")
	check(is_equal_approx(s.bonus(0,"research_speed"),1.10),"General bonus applies")
	var soldier: String=s.current_unit(0,"melee")
	var rider: String=s.current_unit(0,"cavalry")
	var mine: Dictionary=s.spawn(soldier,0,s.entities[0].pos+Vector2(80,80))
	var theirs: Dictionary=s.spawn(soldier,1,s.entities[2].pos+Vector2(80,80))
	check(is_equal_approx(mine.max_hp,theirs.max_hp*1.10),"A purchased bonus changes the unit on the field")
	var paid: float=0.0
	var listed: float=0.0
	for resource in s.cost(rider,0): paid+=s.cost(rider,0)[resource]
	for resource in s.cost(rider,1): listed+=s.cost(rider,1)[resource]
	check(paid<listed,"Cost bonus makes cavalry cheaper (%d against %d)"%[int(paid),int(listed)])

	# Quem manda mais do que o saldo recebe só o que cabe.
	s.start("custom",200,0,13,"standard",[{"type":"human","civilization":"custom","traditions":greedy},{"type":"ai","civilization":"neutral"}])
	check(Builder.points(s,s.players[0].traditions)<=Builder.BUDGET,"A match never starts over budget")
	check(s.save_match("user://civ09.hzn"),"Match with a built civilization saves")
	var loaded=Sim.new()
	check(loaded.load_match("user://civ09.hzn") and loaded.players[0].traditions==s.players[0].traditions,"Built civilization survives save and load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://civ09.hzn"))

	# Comparação com as civilizações históricas.
	check(Builder.estimate([{"stat":"hp","multiplier":1.10,"tag":"ship"},{"stat":"cost","multiplier":1.08,"tag":"cavalry"}])==2,"Estimate counts drawbacks against benefits")
	var values: Array=s.civilizations.keys().filter(func(id): return id not in ["neutral","custom"]).map(func(id): return Builder.estimate(s.civilizations[id].bonuses))
	check(values.all(func(value): return value>0 and value<=Builder.BUDGET),"Historic civilizations are worth less than the builder budget (%s)"%str(values))

	# Tela do criador.
	root.size=Vector2i(1440,900)
	var game=load("res://scripts/classic_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.custom_traits=[]
	game.open_atlas("civilizations")
	game.show_civilization("custom")
	await process_frame
	var boxes: Array=game.builder_boxes.values()
	check(boxes.size()==game.sim.traditions.size(),"The builder shows one switch per bonus")
	game.builder_boxes["cb_infantry_hp"].button_pressed=true
	game.builder_boxes["cb_infantry_hp"].emit_signal("toggled",true)
	await process_frame
	check("cb_infantry_hp" in game.custom_traits and "10" in game.builder_points.text,"Switching a bonus on spends its points")
	game.custom_traits=Builder.valid(game.sim,game.sim.traditions.keys())
	game.show_civilization("custom")
	await process_frame
	var spare: Array=game.sim.traditions.keys().filter(func(id): return id not in game.custom_traits and int(game.sim.traditions[id].points)>Builder.BUDGET-Builder.points(game.sim,game.custom_traits))
	check(not spare.is_empty() and game.builder_boxes[spare[0]].disabled,"A bonus that does not fit the remaining points is locked")
	game.network.close()
	await create_timer(.2).timeout
	game.free()
	print("Civ09: %d checks; %d failures"%[checks,failures])
	quit(1 if failures else 0)
