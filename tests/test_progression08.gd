extends SceneTree
const Sim=preload("res://scripts/expansion_simulation.gd")
const Guide=preload("res://scripts/progression_guide.gd")
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,title: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL: "+title)
func run() -> void:
	var s=Sim.new()
	s.configure({"map_kind":"earth"})
	s.start("neutral",200,0,13,"standard",[{"type":"human"},{"type":"human"}])
	check(Guide.goal(s).kind=="town" and Guide.goal(s).title.contains("segundo"),"Opening explains the second worker")
	s.spawn("worker",0,s.entities[0].pos+Vector2(100,80))
	check(Guide.goal(s).page=="build","Guide points to missing relevant building types")
	var base: Vector2=s.entities[0].pos
	s.spawn("barracks",0,base+Vector2(160,0),true)
	s.spawn("archery",0,base+Vector2(-160,0),true)
	check(Guide.relevant(s).size()==2 and Guide.goal(s).page=="research","Guide tracks completed relevant types")
	check(Guide.checklist(s).any(func(row): return not row[1]),"Missing resources are visible")
	s.players[0].era=1
	for key in s.players[0].resources: s.players[0].resources[key]=2000
	var forest: Dictionary=s.spawn("forester",0,base+Vector2(0,180),true)
	var wood: float=s.players[0].resources.madeira
	s.expansion_clock=0
	s.local_tick(.1)
	check(forest.tasks.size()==1,"Forester starts a production batch")
	s.building_tick(forest,15)
	check(s.players[0].resources.madeira==wood+12,"Forest yield is 12 wood per 15 seconds")
	s.set_repeat(forest.id,false)
	s.expansion_clock=0
	s.local_tick(.1)
	check(forest.tasks.is_empty(),"Continuous forest production can be paused")
	s.set_repeat(forest.id,true)
	s.expansion_clock=0
	s.local_tick(.1)
	s.building_tick(forest,5)
	check(s.save_match("user://progression08.hzn"),"Renewable production saves while in progress")
	var loaded=Sim.new()
	check(loaded.load_match("user://progression08.hzn"),"Renewable production restores")
	var restored: Dictionary=loaded.find_entity(forest.id)
	check(restored.tasks.size()==1 and restored.repeat_production,"Forest queue and repeat state persist")
	forest.hp=0
	wood=s.players[0].resources.madeira
	s.expansion_clock=0
	s.local_tick(1)
	check(s.players[0].resources.madeira==wood,"Destroyed producer stops income")
	s.players[0].era=13
	check(s.cost("tank",0).has("gasolina") and s.cost("grav_tank",0).has("baterias"),"Historical tanks use gasoline; future armor uses batteries")
	var tank: Dictionary=s.spawn("tank",0,base+Vector2(180,180))
	s.players[0].resources.gasolina=0
	s.command([tank.id],"move",-1,tank.pos+Vector2(200,0))
	var pos: Vector2=tank.pos
	s.unit_tick(tank,1)
	check(tank.pos==pos and tank.blocked!="","Tank without fuel cannot operate")
	s.players[0].resources.gasolina=10
	s.unit_tick(tank,1)
	check(s.players[0].resources.gasolina<10,"Tank operation consumes fuel")
	check(not s.route_cache.is_empty(),"Movement stores reusable routes")
	s.rebuild_navigation()
	check(s.route_cache.is_empty(),"Changing navigation invalidates cached routes")
	for key in s.players[0].resources: s.players[0].resources[key]=2000
	var center: Dictionary=s.spawn("launch_center",0,base+Vector2(260,0),true)
	var worker: Dictionary=s.spawn("worker",0,center.pos+Vector2(80,80))
	s.players[0].milestones.satellite=true
	s.players[0].milestones.internet=true
	var cargo: Dictionary={"aco":60,"aluminio":40,"comida":30,"agua":20,"oxigenio":20}
	check(s.launch_reason(0,"orbit",[worker.id],cargo).contains("robótica"),"Space program requires robotics and navigation")
	s.players[0].techs.append_array(["space_robotics","space_navigation"])
	s.players[0].era=12
	check(s.launch_reason(0,"orbit",[worker.id],cargo).contains("Nanotecnológica"),"Space follows the fourteenth era")
	s.players[0].era=13
	check(s.launch_reason(0,"orbit",[worker.id],cargo)=="","Research unlocks the paid space journey")
	var crew: Array=[]
	for i in range(10):
		var passenger: Dictionary=s.spawn("worker",0,center.pos+Vector2(80+i*8,80))
		passenger.cargo=40
		passenger.cargo_resource="madeira"
		crew.append(passenger)
	var manifest: Dictionary=s.ai_expedition_cargo(crew,{"aco":140,"aluminio":80,"comida":100,"agua":100,"oxigenio":70,"pecas":60,"computadores":60,"propelente":120,"compostos":100,"titanio":40},true)
	check(s.launch_reason(0,"orbit",crew.map(func(e): return e.id),manifest)=="","AI manifest accounts for workers' existing resource loads")
	check(s.launch(0,"orbit",crew.map(func(e): return e.id),manifest),"Loaded workers can launch without discarding their resources")
	s.players[0].techs.append("identify_petroleo")
	# 0.9: a plataforma não depende de jazida; fica na água ao alcance de um Porto.
	var shore: Vector2=s.shore_near(base,40000)
	var dock: Dictionary=s.spawn("dock",0,shore,true)
	var sea:=Vector2.INF
	for ring in [130.0,180.0,230.0,280.0]:
		for step in range(24):
			var point: Vector2=dock.pos+Vector2.from_angle(step*TAU/24)*ring
			if not sea.is_finite() and s.can_build("oil_platform",point) and s.place_reason("oil_platform",point,0)=="": sea=point
	var builder: Dictionary=s.spawn("worker",0,s.closest_domain(sea,false))
	check(s.build("oil_platform",sea,builder.id),"Offshore oil platform placement accepted")
	var platform: Dictionary=s.entities.filter(func(e): return e.kind=="oil_platform")[0]
	for i in range(600): s.unit_tick(builder,.1)
	check(platform.construction>=1,"Worker can complete platform from the shore")
	var moon=s.create_territory("moon")
	var orbit=s.create_territory("orbit")
	s.players[0].milestones.lunar_analysis=true
	for key in orbit.players[0].resources: orbit.players[0].resources[key]=2000
	var station: Dictionary=orbit.spawn("habitat",0,Vector2(1500,1500),true)
	check(orbit.recipe_reason("orbital_upgrade",station).contains("retorno"),"Stock alone does not bypass lunar return")
	s.arrive({"owner":0,"from":"moon","to":"orbit","cargo":{"regolito":40,"gelo":20},"crew":[]})
	check(orbit.recipe_reason("orbital_upgrade",station)=="","Delivered analyzed lunar samples unlock orbital upgrade")
	s.players[0].milestones.orbit2=true
	var mars=s.create_territory("mars")
	mars.players[0].local_milestones.colony4=true
	for key in mars.players[0].resources: mars.players[0].resources[key]=2000
	var habitat: Dictionary=mars.spawn("habitat",0,Vector2(1500,1500),true)
	var pioneers: Array=[]
	for i in range(5): pioneers.append(mars.spawn("worker",0,habitat.pos+Vector2(80+i*8,80)))
	mars.ai_expedition(0,pioneers)
	check(s.voyages.any(func(v): return v.from=="mars" and v.to=="aurora" and v.crew.size()==5),"AI can colonize with five passengers at the shared population limit")
	var lunar_base: Dictionary=moon.spawn("habitat",0,Vector2(1500,1500),true)
	moon.players[0].resources.gelo=100
	moon.players[0].resources.oxigenio=100
	moon.players[0].resources.agua=0
	moon.expansion_ai(0)
	check(lunar_base.tasks.size()==1 and lunar_base.tasks[0].id=="melt","AI replenishes water from ice before oxygen recycling")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://progression08.hzn"))
	print("Progression08: %d checks; %d failures"%[checks,failures])
	quit(1 if failures else 0)
