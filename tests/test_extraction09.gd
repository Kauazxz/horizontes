extends SceneTree
## 0.9.1 — materiais sem jazida, extratoras com níveis e energia por território.
const Sim=preload("res://scripts/expansion_simulation.gd")
const Extraction=preload("res://scripts/extraction_system.gd")
const Catalog=preload("res://scripts/expansion_catalog.gd")
const Network=preload("res://scripts/match_network.gd")
var checks:=0
var failures:=0

func _initialize() -> void: call_deferred("run")

func check(ok: bool,title: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL: "+title)

func seconds(s,count: int=1) -> void:
	for i in range(count): Extraction.tick(s)

func stock(s,key: String) -> float: return s.players[0].resources[key]

## Primeiro ponto livre em volta de `center` que aceita `kind` para o jogador 0.
func free_spot(s,kind: String,center: Vector2,near: float,far: float) -> Vector2:
	for ring in range(8):
		var distance: float=lerpf(near,far,ring/7.0)
		for step in range(24):
			var point:=center+Vector2.from_angle(step*TAU/24)*distance
			if s.can_build(kind,point) and Extraction.place_reason(s,kind,point,0)=="": return point
	return Vector2.INF

func finish(b: Dictionary) -> void:
	b.construction=1.0
	b.hp=b.max_hp

func run() -> void:
	var rules: Dictionary=Extraction.rules()
	var cycle: int=rules.cycle
	var s=Sim.new()
	s.configure({"map_kind":"earth"})
	s.start("neutral",200,0,13,"standard",[{"type":"human"},{"type":"human"}])
	var town: Dictionary=s.entities[0]
	var base: Vector2=town.pos
	var worker: Dictionary=s.entities[1]
	for key in s.players[0].resources: s.players[0].resources[key]=5000

	# Mapa: só os cinco básicos.
	check(not s.deposits.any(func(d): return d.resource in Catalog.MATERIALS),"Earth has no advanced deposits")
	check(s.deposits.any(func(d): return d.resource=="ferro"),"Basic deposits remain")

	# Descoberta na Universidade.
	s.players[0].era=2
	var university: Dictionary=s.spawn("academy",0,base+Vector2(0,-1400),true)
	check(s.buildings.academy.name=="Universidade","Academy is renamed")
	check("identify_cobre" in s.available_techs(university),"Discovery is researched at the university")
	check("identify_cobre" not in s.available_techs(town),"Discovery left the town")
	check("extract_cobre" not in s.available_buildings(0),"Unknown material has no extractor")
	check(Extraction.place_reason(s,"extract_cobre",base+Vector2(0,230),0)!="","Unknown material is refused")
	s.players[0].techs.append("identify_cobre")
	check("extract_cobre" in s.available_buildings(0),"Discovered material unlocks its extractor")
	check("extract_cobre" not in s.available_buildings(1),"Discovery belongs to one civilization")

	# Regra de cidade: dentro do raio, uma por material.
	check(Extraction.place_reason(s,"extract_cobre",base+Vector2(0,rules.radius+300),0)!="","Outside the city radius is refused")
	var spot:=free_spot(s,"extract_cobre",base,150,rules.radius-40)
	check(spot.is_finite(),"A valid extractor spot exists near the town")
	worker.pos=spot+Vector2(60,0)
	check(s.build("extract_cobre",spot,worker.id),"Extractor placement accepted")
	var mines: Array=s.entities.filter(func(e): return e.kind=="extract_cobre")
	check(mines.size()==1 and mines[0].get("city",-1)==town.id,"Extractor remembers its city")
	var mine: Dictionary=mines[0]
	finish(mine)
	var second_spot:=Vector2.INF
	for step in range(24):
		var point:=base+Vector2.from_angle(step*TAU/24)*260
		if s.can_build("extract_cobre",point): second_spot=point; break
	check(second_spot.is_finite() and Extraction.place_reason(s,"extract_cobre",second_spot,0).contains("já tem"),"Second extractor of the same material in the same city is refused")
	check(not s.build("extract_cobre",second_spot,worker.id),"Refused placement creates nothing")
	check(s.entities.filter(func(e): return e.kind=="extract_cobre").size()==1,"Still one copper extractor")

	# Rendimento e comida.
	s.players[0].resources.cobre=0
	s.players[0].resources.comida=100
	seconds(s,cycle)
	check(stock(s,"cobre")==8 and stock(s,"comida")==96,"Level 1 yields 8 for 4 food per cycle")
	mine.level=2
	seconds(s,cycle)
	check(stock(s,"cobre")==16 and stock(s,"comida")==88,"Level 2 without energy yields like level 1")

	# Energia.
	s.players[0].era=5
	var mill: Dictionary=s.spawn("windmill",0,base+Vector2(0,-1700),true)
	seconds(s,cycle)
	check(stock(s,"cobre")==28,"Level 2 with energy yields 12")
	check(s.energy_state[0].supply==3 and s.energy_state[0].demand==1,"Energy meter counts supply and demand")
	mine.level=3
	seconds(s,cycle)
	check(stock(s,"cobre")==44,"Level 3 with energy yields 16")

	# Fome: para e volta sozinha.
	s.players[0].resources.comida=0
	seconds(s,cycle)
	check(stock(s,"cobre")==44 and mine.get("starved",false),"Without food the extractor stops")
	s.players[0].resources.comida=100
	seconds(s,1)
	check(stock(s,"cobre")==60 and not mine.get("starved",true),"With food back it resumes without any order")

	# Níveis comprados.
	mine.level=1
	check(Extraction.level_cost(s,mine)==rules.level_costs[0],"Level 2 has the first price")
	var wood: float=stock(s,"madeira")
	check(s.level_up(mine.id) and mine.level==2 and stock(s,"madeira")==wood-rules.level_costs[0].madeira,"Level up is paid once")
	check(s.level_up(mine.id) and mine.level==3,"Level 3 can be bought")
	check(not s.level_up(mine.id) and Extraction.level_cost(s,mine).is_empty(),"There is no level 4")

	# Era 8 com zero de carvão: energia nunca para a extratora.
	s.players[0].era=8
	s.players[0].resources.carvao=0
	var smelter: Dictionary=s.spawn("smelter",0,base+Vector2(300,-1400),true)
	Extraction.refresh_energy(s)
	check(s.energy_state[0].demand==4 and not Extraction.powered(s,0),"Industry asks for energy from era 8")
	var copper: float=stock(s,"cobre")
	seconds(s,cycle)
	check(stock(s,"cobre")==copper+8,"Without enough energy the extractor keeps running at level 1")

	# Indústria na metade da velocidade.
	check(s.produce(smelter.id,"charcoal"),"Recipe accepted")
	s.building_tick(smelter,12)
	check(not smelter.tasks.is_empty(),"Unpowered industry runs at half speed")
	s.building_tick(smelter,12)
	check(smelter.tasks.is_empty(),"Unpowered industry still finishes")

	# Usina a carvão.
	var plant: Dictionary=s.spawn("coal_plant",0,base+Vector2(600,-1400),true)
	seconds(s,1)
	check(s.energy_state[0].supply==3,"Coal plant without coal generates nothing")
	s.players[0].resources.carvao=10
	seconds(s,1)
	check(stock(s,"carvao")==6 and s.energy_state[0].supply==15 and Extraction.powered(s,0),"Coal plant burns 4 coal and generates 12")
	check(s.produce(smelter.id,"charcoal"),"Recipe accepted again")
	s.building_tick(smelter,12)
	check(smelter.tasks.is_empty(),"Powered industry runs at full speed")
	s.players[0].resources.carvao=0
	seconds(s,cycle+1)
	check(s.energy_state[0].supply==3,"Coal plant stops generating when coal runs out")
	check(mill.hp>0 and plant.hp>0,"Generators are never damaged by shortage")

	# Petróleo: plataforma junto a um Porto.
	s.players[0].era=9
	s.players[0].techs.append("identify_petroleo")
	var coast: Vector2=s.shore_near(base,40000)
	var sea: Vector2=s.closest_domain(coast,true)
	check(Extraction.place_reason(s,"oil_platform",sea,0).contains("Porto"),"Oil platform needs a dock")
	var dock: Dictionary=s.spawn("dock",0,coast,true)
	var rig_spot:=free_spot(s,"oil_platform",dock.pos,120,rules.dock_radius-20)
	check(rig_spot.is_finite(),"A valid platform spot exists near the dock")
	var builder: Dictionary=s.spawn("worker",0,coast)
	check(s.build("oil_platform",rig_spot,builder.id),"Platform placement accepted without any deposit")
	var rig: Dictionary=s.entities.filter(func(e): return e.kind=="oil_platform")[0]
	check(rig.get("city",-1)==dock.id,"Platform remembers its dock")
	finish(rig)
	var other_spot:=Vector2.INF
	for step in range(24):
		var point: Vector2=rig_spot+Vector2.from_angle(step*TAU/24)*150
		if s.can_build("oil_platform",point) and point.distance_to(dock.pos)<rules.dock_radius: other_spot=point; break
	check(not other_spot.is_finite() or Extraction.place_reason(s,"oil_platform",other_spot,0).contains("já tem"),"One platform per dock")
	s.players[0].resources.petroleo=0
	s.players[0].resources.comida=100
	rig.extract_clock=0
	mine.extract_clock=0
	seconds(s,cycle)
	check(stock(s,"petroleo")==8,"Platform extracts oil on the same cycle")

	# Salvar e carregar.
	mine.level=2
	mine.extract_clock=7
	check(s.save_match("user://extraction09.hzn"),"Match saves with extractors")
	var loaded=Sim.new()
	check(loaded.load_match("user://extraction09.hzn"),"Match loads with extractors")
	var restored: Dictionary=loaded.find_entity(mine.id)
	check(restored.get("level",0)==2 and restored.get("extract_clock",0)==7 and restored.get("city",-1)==town.id,"Level, clock and city persist")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://extraction09.hzn"))

	# Refino ligado por padrão.
	var refinery: Dictionary=s.spawn("refinery",0,base+Vector2(900,-1400),true)
	s.expansion_clock=0
	s.local_tick(.1)
	check(refinery.get("repeat_production",false),"Refining structures repeat by default")
	var lodge: Dictionary=s.spawn("launch_center",0,base+Vector2(1200,-1400),true)
	var rival: Dictionary=s.spawn("refinery",1,base+Vector2(1500,-1400),true)
	s.ai_players=[1]
	s.expansion_clock=0
	s.local_tick(.1)
	check(not lodge.get("repeat_production",false),"Other structures do not repeat by default")
	check(not rival.get("repeat_production",false),"AI structures choose a recipe each time")
	s.ai_players=[]

	# Rede: a ordem de nível passa pela validação do anfitrião.
	var net=Network.new()
	net.sim=s
	mine.level=1
	for key in s.players[0].resources: s.players[0].resources[key]=5000
	check(net.execute_order(0,"level",[mine.id]) and mine.level==2,"Owner can level up through a network order")
	check(not net.execute_order(1,"level",[mine.id]) and mine.level==2,"Another player cannot level up my extractor")
	check(not net.execute_order(0,"level",[mine.id,"x"]),"Malformed level order is refused")
	net.free()

	# Estado para a interface.
	check(Extraction.status(s,mine).contains("Nível 2"),"Status line names the level")
	var snapshot: Dictionary=s.snapshot_for(0)
	check(snapshot.get("energy",{}).has("supply"),"Snapshot carries the viewer's energy meter")

	# Colônia: extrator junto à jazida, mesma comida e mesmo ciclo.
	var mars=s.create_territory("mars")
	var ice: Dictionary=mars.deposits.filter(func(d): return d.resource=="gelo")[0]
	var before: float=ice.remaining
	for key in mars.players[0].resources: mars.players[0].resources[key]=0
	mars.players[0].resources.comida=100
	mars.spawn("extractor",0,ice.pos+Vector2(70,0),true)
	seconds(mars,cycle)
	check(mars.players[0].resources.gelo==8 and ice.remaining==before-8 and mars.players[0].resources.comida==96,"Colonial extractor follows the same cycle and drains its deposit")
	check(mars.deposits.any(func(d): return d.resource=="titanio"),"Colonies keep their deposits")
	for world in s.colonies.values(): world.coordinator=null

	# IA: descobre e constrói extratora sozinha.
	var ai=Sim.new()
	ai.configure({"map_kind":"earth"})
	ai.start("neutral",200,2,13,"standard",[{"type":"human"},{"type":"ai","civilization":"neutral","name":"IA"}])
	for key in ai.players[1].resources: ai.players[1].resources[key]=20000
	ai.players[1].techs.append("identify_cobre")
	var ai_town: Dictionary=ai.entities.filter(func(e): return e.owner==1 and e.kind=="town")[0]
	for i in range(6): ai.spawn("worker",1,ai_town.pos+Vector2(60+i*12,90))
	for i in range(3000): ai.tick(.1)
	check(ai.entities.any(func(e): return e.owner==1 and e.kind=="extract_cobre"),"AI builds an extractor for a discovered material")

	print("Extraction09: %d checks; %d failures"%[checks,failures])
	quit(1 if failures else 0)
