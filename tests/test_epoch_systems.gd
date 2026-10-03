extends SceneTree
const Simulation=preload("res://scripts/epoch_simulation.gd")
var checks:=0
var failures:=0

func check(ok: bool,detail: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+detail)

func _initialize() -> void: call_deferred("run")

func stock(s) -> void:
	for resource in s.rules.resources: s.players[0].resources[resource]=10000000.0

func run() -> void:
	var s=Simulation.new()
	s.start("neutral")
	s.ai_clock=100000
	stock(s)
	var city: Dictionary=s.entities[0]
	var barracks: Dictionary=s.spawn("barracks",0,city.pos+Vector2(200,200),true)
	s.spawn("temple",0,city.pos+Vector2(-200,200),true)
	var soldier: Dictionary=s.spawn("clubman",0,barracks.pos+Vector2(0,90))
	var second: Dictionary=s.spawn("clubman",0,barracks.pos+Vector2(50,90))
	soldier.hp=soldier.max_hp*.5
	city.hp=city.max_hp*.6
	check(s.improve_line(barracks.id,"melee","hp"),"attribute research queues")
	check(not s.improve_line(barracks.id,"melee","hp"),"duplicate attribute rejected while pending")
	s.building_tick(barracks,1000)
	check(is_equal_approx(soldier.hp/soldier.max_hp,.5),"attribute health keeps damage ratio")
	check(s.bonus(0,"hp",s.units.clubman.tags)>1.1,"attribute affects original type")
	for era in range(1,14):
		check(s.advance_era(0),"advance request "+str(era))
		s.building_tick(city,1000)
		check(s.players[0].era==era,"era completed "+str(era))
		check(city.visual_era==era and barracks.visual_era==era,"existing buildings updated "+str(era))
		check(is_equal_approx(city.hp/city.max_hp,.6),"building damage preserved "+str(era))
		check(soldier.kind=="clubman","epoch alone does not replace soldier")
	check(not s.advance_era(0),"final epoch capped")
	s.command([soldier.id],"move",-1,city.pos)
	while not s.upgrade_options(barracks).filter(func(o): return o.line=="melee").is_empty():
		check(s.research_upgrade(barracks.id,"melee"),"line upgrade available")
		s.building_tick(barracks,1000)
		check(soldier.kind==second.kind,"all owned units upgraded together")
		check(soldier.action=="move","orders survive modernization")
		check(is_equal_approx(soldier.hp/soldier.max_hp,.5),"unit damage ratio survives modernization")
		check(s.bonus(0,"hp",s.definition(soldier).tags)>1.1,"attribute survives every successor")
	check("man_at_arms" not in s.available_units(barracks),"obsolete line leaves recruitment menu")
	check(soldier.kind=="man_at_arms","obsolete existing troops remain usable")
	# A queue resolves its line after concurrent research completes at a different building.
	s.start("neutral",200,0,13)
	s.ai_clock=100000
	stock(s)
	barracks=s.spawn("barracks",0,Vector2(1100,2200),true)
	var other: Dictionary=s.spawn("barracks",0,Vector2(1250,2200),true)
	s.players[0].era=1
	check(s.enqueue(other.id,"clubman"),"old type queued before upgrade")
	check(s.research_upgrade(barracks.id,"melee"),"global upgrade in separate barracks")
	s.building_tick(barracks,1000)
	s.building_tick(other,1000)
	check(s.entities.any(func(e): return e.owner==0 and e.kind=="stone_warrior"),"queue produces researched successor")
	var before: float=s.players[0].resources.comida
	check(s.enqueue(other.id,"stone_warrior"),"queue a paid recruit")
	s.building_tick(other,s.units.stone_warrior.production_time*.5)
	check(s.cancel_task(other.id),"cancel active queue")
	check(s.players[0].resources.comida>before-s.cost("stone_warrior",0).comida and s.players[0].resources.comida<before,"partial cancellation refunds only unfinished work")
	# Farming, promotion, repairs, powers and an actual gate obstruction.
	s.start("neutral",200,3,13)
	s.ai_clock=100000
	stock(s)
	var farm: Dictionary=s.spawn("farm",0,Vector2(1100,2000),true)
	var granary: Dictionary=s.spawn("granary",0,Vector2(1200,2000),true)
	var worker: Dictionary=s.spawn("worker",0,farm.pos+Vector2(0,30))
	s.rebuild_navigation()
	s.command([worker.id],"gather",farm.id)
	before=s.players[0].resources.comida
	for i in range(800): s.tick(.1)
	check(s.players[0].resources.comida>before+20,"farm harvest reaches granary")
	check(s.find_deposit(200000+farm.id).remaining==1000000000.0,"farm remains renewable")
	var settlement: Dictionary=s.spawn("settlement",0,Vector2(1500,2000),true)
	for i in range(11):
		var citizen: Dictionary=s.spawn("worker",0,settlement.pos+Vector2(0,55))
		s.command([citizen.id],"staff",settlement.id)
		s.unit_tick(citizen,.1)
	check(settlement.kind=="town" and settlement.city_rank==2,"staff promotes settlement through town to capital")
	check(settlement.staff==11,"permanent staff retained")
	var capital: Dictionary=s.entities[0]
	for i in range(7):
		var citizen: Dictionary=s.spawn("worker",0,capital.pos+Vector2(0,55))
		s.command([citizen.id],"staff",capital.id)
		s.unit_tick(citizen,.1)
	check(capital.city_rank==2 and capital.staff==7,"original town requires seven staff")
	granary.hp-=100
	worker.pos=granary.pos+Vector2(0,55)
	s.command([worker.id],"repair",granary.id)
	before=granary.hp
	var wood: float=s.players[0].resources.madeira
	s.unit_tick(worker,1)
	check(granary.hp>before and s.players[0].resources.madeira<wood,"repair restores health for resources")
	var gate: Dictionary=s.spawn("gate",0,Vector2(1700,2000),true)
	s.rebuild_navigation()
	var cell:=Vector2i(gate.pos/s.rules.world.cell)
	check(s.navigation.is_point_solid(cell),"closed gate blocks navigation")
	check(s.toggle_gate(gate.id) and not s.navigation.is_point_solid(cell),"open gate changes navigation")
	var healer: Dictionary=s.spawn("healer",0,Vector2(1800,2000))
	var patient: Dictionary=s.spawn("swordsman",0,healer.pos+Vector2(20,0))
	patient.hp-=30
	s.command([healer.id],"heal",patient.id)
	before=patient.hp
	s.unit_tick(healer,1)
	check(patient.hp>before and healer.power<100,"healing consumes power")
	var priest: Dictionary=s.spawn("priest",0,Vector2(1800,2200))
	var convert: Dictionary=s.spawn("swordsman",1,priest.pos+Vector2(20,0))
	s.fog_enabled=false
	s.command([priest.id],"convert",convert.id)
	for i in range(200): s.unit_tick(priest,.1)
	check(convert.owner==0,"conversion changes allegiance after channel")
	var fortress: Dictionary=s.spawn("fortress",0,Vector2(2000,2200),true)
	patient.pos=fortress.pos+Vector2(0,55)
	var population: int=s.population(0)
	check(s.embark(patient.id,fortress.id),"fortress accepts garrison order")
	s.unit_tick(patient,.1)
	check(patient.aboard==fortress.id and s.population(0)==population,"garrison remains within population limit")
	check(s.unload(fortress.id) and patient.aboard==-1,"fortress unloads safely")
	check(s.tribute(0,1,"madeira",100),"tribute transfers resources")
	check(not s.tribute(0,1,"madeira",NAN),"invalid tribute rejected")
	check(s.set_relation(0,1,"ally"),"reciprocal AI alliance")
	s.check_victory()
	check(s.players[0].victorious and s.players[1].victorious,"allied survivors share victory")
	print("Epoch system checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
