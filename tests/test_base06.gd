extends SceneTree
const Sim=preload("res://scripts/epoch_simulation.gd")
var checks:=0
var failures:=0

func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var s=Sim.new()
	s.start()
	var worker: Dictionary=s.entities[1]
	check(s.idle_workers().size()==1,"Opening worker is idle")
	s.command([worker.id],"gather",s.deposits[0].id)
	check(s.idle_workers().is_empty(),"Gatherers are not idle")
	s.command([worker.id],"idle")
	worker.aboard=1
	check(s.idle_workers().is_empty(),"Embarked workers are not idle")
	worker.aboard=-1
	worker.build_queue=[123]
	check(s.idle_workers().is_empty(),"Pending construction is not idle")
	worker.build_queue=[]
	s.deposits=[]
	for r in s.rules.resources: s.players[0].resources[r]=50000
	var from:=Vector2(1100,2000)
	var to:=Vector2(1280,2000)
	var plan: Dictionary=s.wall_plan(from,to)
	check(plan.ok,"Clear wall plan is valid")
	var stock: float=s.players[0].resources.pedra
	var count: int=s.build_wall(from,to,worker.id)
	check(count==plan.points.size() and count>1,"All preview segments are built")
	check(is_equal_approx(stock-s.players[0].resources.pedra,plan.cost.pedra),"Exact total cost charged")
	var tail: Dictionary=s.wall_plan(to,to+Vector2(180,0))
	check(tail.ok and not tail.points.has(to),"Extension reuses existing endpoint")
	var queued: int=worker.build_queue.size()
	var extended: int=s.build_wall(to,to+Vector2(180,0),worker.id)
	check(worker.build_queue.size()==queued+extended,"Extension appends builder queue")
	stock=s.players[0].resources.pedra
	check(s.build_wall(from,s.entities[0].pos,worker.id)==0,"Blocked trace rejected atomically")
	check(stock==s.players[0].resources.pedra,"Rejected trace costs nothing")
	s.players[0].resources.pedra=1
	var before: int=s.entities.size()
	check(s.build_wall(Vector2(1300,2300),Vector2(1600,2300),worker.id)==0 and s.entities.size()==before,"Unaffordable trace never partially builds")
	for kind in ["lakes","islands","continents","earth"]:
		var slots: Array=[]
		for i in range(6): slots.append({"type":"human","name":str(i),"civilization":"british"})
		s.configure({"map_kind":kind,"map_scale":1.5,"seed":7319})
		s.start("british",200,1,13,"standard",slots)
		check(s.rules.world.width==10800 and s.rules.world.height==8100,"Large map dimensions: "+kind)
		for side in range(6):
			var base: Vector2=s.entities[side*2].pos
			check(not s.is_water(base),"Dry opening: %s/%d"%[kind,side])
			for resource in s.rules.resources:
				check(s.deposits.any(func(d): return d.resource==resource and d.pos.distance_to(base)<400 and not s.is_water(d.pos)),"Opening resource: %s/%d/%s"%[kind,side,resource])
		if kind=="lakes": check(not s.geography.lakes.is_empty(),"Interior lakes exist")
		if kind=="islands":
			var base0: Vector2=s.entities[0].pos
			var base1: Vector2=s.entities[2].pos
			check(s.region_at(base0)!=s.region_at(base1),"Players separated by water")
			var coast0: Vector2=s.shore_near(base0)
			var coast1: Vector2=s.shore_near(base1)
			var sea0: Vector2=s.closest_domain(coast0,true)
			var sea1: Vector2=s.closest_domain(coast1,true)
			check(coast0.is_finite() and coast1.is_finite(),"Each island has a coast")
			check(s.can_build("dock",coast0),"Dock can be built on island coast")
			var ship: Dictionary=s.spawn("transport",0,sea0)
			var passenger: Dictionary=s.entities[1]
			passenger.pos=coast0
			check(s.embark(passenger.id,ship.id),"Embark accepted on island")
			for i in range(160): s.embark_tick(passenger,.05)
			check(passenger.aboard==ship.id and ship.passengers.count(passenger.id)==1,"Embarks without duplicate")
			var arrived:=false
			for i in range(10000):
				if s.move(ship,sea1,.1,20):
					arrived=true
					break
				if not s.is_water(ship.pos):
					check(false,"Ship crossed land")
					break
			check(arrived,"Transport reaches another island through water")
			check(s.unload(ship.id) and passenger.aboard<0 and not s.is_water(passenger.pos),"Disembarks on destination land")
			check(s.region_at(passenger.pos)==s.region_at(base1),"Passenger reaches correct island")
			var client=Sim.new()
			client.start()
			client.apply_snapshot(s.snapshot_for(1),true)
			check(client.geography==s.geography and client.is_water(sea1),"Network snapshot preserves geography")
			check(s.save_match("user://base06-test.hzn"),"Save island match")
			var loaded=Sim.new()
			loaded.start()
			check(loaded.load_match("user://base06-test.hzn") and loaded.geography==s.geography and loaded.is_water(sea1),"Restore island match")
	print("Base 0.6 checks: %d; failures: %d"%[checks,failures])
	quit(1 if failures else 0)
