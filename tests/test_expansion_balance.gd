extends SceneTree
const Sim=preload("res://scripts/expansion_simulation.gd")
const Catalog=preload("res://scripts/expansion_catalog.gd")
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(value: bool,text: String) -> void:
	checks+=1
	if not value: failures+=1; printerr("FAIL: "+text)
func run() -> void:
	var s=Sim.new()
	s.configure({"map_kind":"earth"})
	var slots: Array=[]
	for i in range(6): slots.append({"type":"human","continent":i,"color_id":i})
	s.start("british",100,0,13,"standard",slots)
	for side in range(6):
		check(s.population(side)==1 and s.players[side].resources.values().all(func(n): return n==0),"Equal one-worker zero-stock start")
		var origin: Vector2=s.entities[side*2].pos
		for resource in s.rules.resources:
			check(s.deposits.any(func(d): return d.resource==resource and d.pos.distance_to(origin)<420),"Essential resource reachable on each continent: "+resource)
		# 0.9: acesso igual aos materiais vem da regra (descoberta + extratora por cidade), não de jazidas.
		for resource in Catalog.WORLDS.earth.resources:
			check(not s.deposits.any(func(d): return d.resource==resource),"No map deposit for extracted material: "+resource)
			check(not s.knows(resource,side),"Every civilization starts without the discovery: "+resource)
	s.players[0].era=13
	for key in s.players[0].resources: s.players[0].resources[key]=10000
	s.players[0].milestones.cart=true
	var factory: Dictionary=s.spawn("factory",0,s.entities[0].pos+Vector2(160,100),true)
	for i in range(97): s.spawn("worker",0,s.entities[0].pos+Vector2(i*2,90))
	check(s.produce(factory.id,"car") and s.produce(factory.id,"car"),"Two remaining population slots reserved by recipes")
	check(not s.produce(factory.id,"car"),"Queued recipes cannot bypass population cap")
	s.cancel_task(factory.id,0)
	check(s.produce(factory.id,"car"),"Cancellation frees reserved population")
	var water: Dictionary=s.entities[0]
	var wood: float=s.players[0].resources.madeira
	s.produce(water.id,"water")
	s.set_repeat(water.id,true)
	s.building_tick(water,20)
	s.expansion_clock=0
	s.local_tick(.05)
	check(s.players[0].resources.madeira==wood-20 and water.tasks.size()==1,"Repeated production pays every batch")
	s.set_repeat(water.id,false)
	var car: Dictionary=s.spawn("civil_car",0,water.pos+Vector2(140,0))
	s.players[0].resources.gasolina=0
	s.command([car.id],"move",-1,car.pos+Vector2(200,0))
	var pos: Vector2=car.pos
	s.unit_tick(car,1)
	check(car.pos==pos and car.blocked!="","Car requires operating fuel")
	s.players[0].resources.gasolina=1
	s.unit_tick(car,1)
	check(car.pos!=pos and s.players[0].resources.gasolina<1,"Fuel enables movement and is spent")
	var ship: Dictionary=s.spawn("colony_assault",0,water.pos+Vector2(100,100))
	var aa_kind: String=s.units.keys().filter(func(k): return s.units[k].attack=="anti_air").back()
	var aa: Dictionary=s.spawn(aa_kind,1,water.pos+Vector2(150,150))
	s.fog_enabled=false
	check(s.domain(ship)=="air" and s.can_target(aa,ship) and s.damage(aa,ship)>0,"Assault fleet has an effective anti-air counter")
	var ore: Dictionary=s.deposits.filter(func(d): return d.get("source","")!="fish" and not s.entities.any(func(e): return e.building and e.pos.distance_to(d.pos)<130))[0]
	ore.remaining=0
	ore.exhausted_seconds=120
	s.expansion_clock=0
	s.local_tick(.05)
	check(ore.remaining==ore.reserve*.35,"Regeneration is partial")
	ore.remaining=0
	ore.exhausted_seconds=120
	s.elapsed=5500
	s.expansion_clock=0
	s.local_tick(.05)
	check(ore.remaining==0,"Natural regeneration ends after 90 minutes")
	var totals: Array=[]
	for id in ["aurora","brasa","boreal","cobalto","vespera","veridia"]:
		var w=s.create_territory(id)
		var total:=0.0
		for d in w.deposits: total+=d.remaining
		totals.append(total)
		var resources: Array=Catalog.WORLDS[id].resources.duplicate()
		for key in ["regolito","gelo","silicato","ferro","titanio"]:
			check(w.deposits.any(func(d): return d.resource==key),"Colony has essential trace deposits: "+id+"/"+key)
		var basic: Dictionary={"aco":1,"aluminio":1,"comida":1,"agua":1,"oxigenio":1,"computadores":1,"compostos":1,"pecas":1,"propelente":1}
		for d in w.deposits: basic[d.resource]=true
		var unlocked: Dictionary={}
		for _step in range(20):
			for recipe in Catalog.RECIPES:
				var r: Dictionary=Catalog.RECIPES[recipe]
				if r.has("world") and r.world!=id: continue
				if r.has("needs") and not unlocked.has(r.needs): continue
				if not r["in"].keys().all(func(key): return basic.has(key)): continue
				unlocked[recipe]=true
				if r.has("milestone"): unlocked[r.milestone]=true
				for key in r.out: basic[key]=true
		check(unlocked.has("colony4") and unlocked.has("fleet"),"Four-phase chain reachable from initial cargo on "+id)
	check(totals.all(func(n): return is_equal_approx(n,totals[0])),"Same total reserves on six additional planets")
	for w in s.colonies.values(): check(w.deposits.filter(func(d): return d.remaining==3000).size()==24,"Four rich deposits per player on each additional planet")
	var state: Dictionary=s.save_extra()
	s.save_match("user://balance-save.hzn")
	var file:=FileAccess.open("user://balance-save.hzn",FileAccess.READ)
	var payload: Dictionary=file.get_var(false)
	file.close()
	payload.colonies.aurora.entities.append({"kind":"bad"})
	check(not s.validate_extra(payload),"Corrupt colony save rejected before mutation")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://balance-save.hzn"))
	print("Expansion balance invariants: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
