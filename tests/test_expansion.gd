extends SceneTree
const Sim=preload("res://scripts/expansion_simulation.gd")
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(value: bool,description: String) -> void:
	checks+=1
	if not value: failures+=1; printerr("FAIL: "+description)
func abundant(s,side: int=0) -> void:
	for r in s.players[side].resources: s.players[side].resources[r]=10000
func finish(s,b: Dictionary,id: String) -> void:
	check(s.produce(b.id,id),"Recipe accepted: "+id)
	if b.tasks.is_empty(): return
	s.building_tick(b,60)
func run() -> void:
	var s=Sim.new()
	s.configure({"map_kind":"earth"})
	s.start("british",200,0,13,"standard",[{"type":"human","continent":5,"color_id":4},{"type":"human","continent":3,"color_id":1}])
	check(s.entities[0].pos==Vector2(s.rules.opening.bases[0][0],s.rules.opening.bases[0][1]) and not s.is_water(s.entities[0].pos),"Random land position controls start")
	check(s.players[0].color_id==4,"Selected color persists")
	check(s.deposits.any(func(d): return d.resource=="litio"),"New materials exist from start")
	var copper: Dictionary=s.deposits.filter(func(d): return d.resource=="cobre")[0]
	var worker: Dictionary=s.entities[1]
	worker.pos=copper.pos
	s.command([worker.id],"gather",copper.id)
	s.gather_tick(worker,10)
	check(worker.cargo==0 and worker.action=="idle","Unknown mineral cannot be gathered")
	check(s.snapshot_for(0).deposits.any(func(d): return d.id==copper.id and d.resource=="desconhecido"),"Snapshot hides unknown mineral identity")
	s.players[0].techs.append("identify_cobre")
	s.command([worker.id],"gather",copper.id)
	s.gather_tick(worker,10)
	check(worker.cargo>0,"Identified mineral can be gathered")
	check(s.snapshot_for(1).deposits.any(func(d): return d.id==copper.id and d.resource=="desconhecido"),"Discovery belongs to the correct civilization")
	abundant(s)
	s.players[0].era=13
	var workshop: Dictionary=s.spawn("workshop",0,Vector2(3000,4000),true)
	var factory: Dictionary=s.spawn("factory",0,Vector2(3200,4000),true)
	check(not s.produce(factory.id,"car"),"Car requires the cart milestone")
	finish(s,workshop,"cart")
	var stock: float=s.players[0].resources.aco
	finish(s,factory,"car")
	check(s.entities.any(func(e): return e.kind=="civil_car") and s.players[0].resources.aco==stock-40,"Paid recipe creates exactly one car")
	var center: Dictionary=s.spawn("launch_center",0,s.entities[0].pos+Vector2(150,0),true)
	s.players[0].milestones.satellite=true
	s.players[0].milestones.internet=true
	s.players[0].techs.append_array(["space_robotics","space_navigation"])
	var crew: Array=[]
	for i in range(11): crew.append(s.spawn("worker",0,center.pos+Vector2(i*5,70)).id)
	var cargo: Dictionary={"aco":120,"aluminio":80,"comida":100,"agua":100,"oxigenio":100,"propelente":100,"pecas":50,"computadores":30,"compostos":70,"titanio":40}
	check(not s.launch(0,"orbit",crew,cargo),"Orbital rocket rejects eleventh passenger")
	var before_pop: int=s.population(0)
	var before_stock: float=s.players[0].resources.aco
	check(s.launch(0,"orbit",crew.slice(0,10),cargo),"Orbital launch accepted")
	check(s.population(0)==before_pop and s.players[0].resources.aco==before_stock-120,"Passenger count preserved and cargo debited once")
	var orbit=s.territory("orbit")
	check(orbit.players[0].resources.aco==0,"Destination receives nothing during transit")
	var earth_time: float=s.elapsed
	for i in range(36): s.tick(1)
	check(s.elapsed>=earth_time+35 and s.voyages.is_empty(),"All territories run on the same match clock")
	check(orbit.entities.filter(func(e): return e.kind=="worker").size()==10,"Ten crew members arrive exactly once")
	check(orbit.players[0].resources.aco==60,"Initial habitat consumes delivered material")
	abundant(orbit)
	var colony_crew: Array=orbit.entities.filter(func(e): return e.kind=="worker").map(func(e): return e.id)
	check(not orbit.launch(0,"mars",colony_crew.slice(0,5),cargo),"Mars requires lunar and orbital progression")
	check(orbit.launch(0,"moon",colony_crew.slice(0,5),cargo),"Lunar expedition uses terrestrial equipment")
	for i in range(36): s.tick(1)
	var moon=s.territory("moon")
	abundant(moon)
	var habitat: Dictionary=moon.entities.filter(func(e): return e.kind=="habitat")[0]
	finish(moon,habitat,"lunar_analysis")
	var station: Dictionary=orbit.entities.filter(func(e): return e.kind=="habitat")[0]
	check(not orbit.produce(station.id,"orbital_upgrade"),"Orbital upgrade requires physically returned lunar samples")
	var lunar_workers: Array=moon.entities.filter(func(e): return e.kind=="worker").map(func(e): return e.id)
	check(moon.launch(0,"orbit",lunar_workers.slice(0,1),{"regolito":40,"gelo":20}),"Lunar sample return accepted")
	for i in range(36): s.tick(1)
	finish(orbit,station,"orbital_upgrade")
	check(s.milestone(0,"orbit2"),"Lunar mission unlocks orbital phase two globally")
	colony_crew=orbit.entities.filter(func(e): return e.kind=="worker").map(func(e): return e.id)
	check(not orbit.launch(0,"mars",colony_crew.slice(0,4),cargo),"Colonization requires five crew")
	check(orbit.launch(0,"mars",colony_crew.slice(0,5),cargo),"Five crew can colonize Mars")
	check(s.save_match("user://expansion-test.hzn"),"Save while in transit")
	var restored=Sim.new()
	restored.start()
	check(restored.load_match("user://expansion-test.hzn"),"Restore worlds and voyage")
	check(restored.voyages.size()==1 and restored.population(0)==s.population(0),"Saved passengers preserved once")
	for i in range(61): restored.tick(1)
	var mars=restored.territory("mars")
	check(mars!=null and mars.entities.filter(func(e): return e.kind=="worker").size()==5,"Transit resumes and lands five people")
	abundant(mars)
	var base: Dictionary=mars.entities.filter(func(e): return e.kind=="habitat")[0]
	check(not mars.produce(base.id,"colony3"),"Cannot skip local industry")
	finish(mars,base,"colony2")
	var smelter: Dictionary=mars.spawn("smelter",0,base.pos+Vector2(170,0),true)
	finish(mars,smelter,"local_alloy")
	finish(mars,base,"colony3")
	var electronics: Dictionary=mars.spawn("electronics",0,base.pos+Vector2(0,170),true)
	finish(mars,electronics,"local_electronics")
	var yard: Dictionary=mars.spawn("shipyard",0,base.pos+Vector2(-170,0),true)
	finish(mars,yard,"colony4")
	check(mars.milestone(0,"colony4"),"Four local colony phases work")
	var town: Dictionary=restored.entities.filter(func(e): return e.owner==0 and e.kind=="town")[0]
	restored.complete_task(town,{"type":"tech","id":"identify_niobio"})
	check(mars.knows("niobio",0),"Research propagates to other territories")
	check(mars.is_water(Vector2(10,10))==false,"Reloaded planetary terrain stays traversable")
	for id in ["aurora","brasa","boreal","cobalto","vespera","veridia"]:
		var world=restored.create_territory(id)
		check(world!=null and world.deposits.size()>0,"Additional colonizable planet: "+id)
	check(restored.colonies.size()==9,"Six additional planets plus Mars, Moon and orbit")
	for e in restored.entities:
		if e.owner==0 and e.building: e.hp=0
	restored.global_victory()
	check(not restored.players[0].eliminated,"Losing Earth does not eliminate viable colonies")
	var client=Sim.new()
	client.start()
	client.apply_snapshot(restored.snapshot_for(0),true)
	check(client.colonies.size()==9 and client.territory("mars").players[0].local_milestones.has("colony4"),"Network state includes every world and local progression")
	for world in s.colonies.values(): world.coordinator=null
	for world in restored.colonies.values(): world.coordinator=null
	for world in client.colonies.values(): world.coordinator=null
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://expansion-test.hzn"))
	print("Expansion checks: %d; failures: %d"%[checks,failures])
	quit(1 if failures else 0)
