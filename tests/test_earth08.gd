extends SceneTree
const Geography=preload("res://scripts/geography.gd")
const Sim=preload("res://scripts/expansion_simulation.gd")
var checks:=0
var failures:=0
func check(value: bool,message: String) -> void:
	checks+=1
	if not value: failures+=1; printerr("FAIL: "+message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var began:=Time.get_ticks_msec()
	var last_bases: Array=[]
	for seed_value in [1,42,7319,8888,17901,29361,98991,671231]:
		var bases: Array=[]
		var data:=Geography.generate("earth",Geography.EARTH_SIZE,6,seed_value,bases)
		check(bases.size()==6,"Six starts for seed "+str(seed_value))
		if bases.size()!=6: continue
		for i in range(6):
			var origin:=Vector2(bases[i][0],bases[i][1])
			check(Geography.safe_land(data,origin,Geography.START_MARGIN),"Inland clearance")
			for j in range(i): check(origin.distance_to(Vector2(bases[j][0],bases[j][1]))>=Geography.START_DISTANCE,"Separated players")
		var repeated: Array=[]
		Geography.generate("earth",Geography.EARTH_SIZE,6,seed_value,repeated)
		check(bases==repeated,"Deterministic host generation")
		check(last_bases.is_empty() or bases!=last_bases,"Different map seeds change spawns")
		last_bases=bases
	var s=Sim.new()
	s.configure({"map_kind":"earth","seed":42})
	var slots: Array=[]
	for i in range(6): slots.append({"type":"human","color_id":i,"continent":0})
	s.start("british",200,0,13,"standard",slots)
	check(Vector2(s.rules.world.width,s.rules.world.height)==Geography.EARTH_SIZE,"Earth dimensions")
	check(s.entities.size()==12,"Only one cabin and one worker per player")
	for side in range(6):
		var origin:=Vector2(s.rules.opening.bases[side][0],s.rules.opening.bases[side][1])
		for resource in s.rules.resources:
			var nearby: Array=s.deposits.filter(func(d): return d.resource==resource and not s.is_water(d.pos) and d.pos.distance_to(origin)<=360)
			check(not nearby.is_empty(),"Equal accessible opening "+resource)
			if not nearby.is_empty(): check(absf(nearby[0].pos.distance_to(origin)-[200,240,280,310,330][s.rules.resources.find(resource)])<1,"Same opening distance for all players")
		for resource in s.Catalog.WORLDS.earth.resources:
			if resource=="petroleo": continue
			check(s.deposits.any(func(d): return d.resource==resource and not s.is_water(d.pos) and d.pos.distance_to(origin)<=610),"Nearby advanced resource "+resource)
	check(s.deposits.filter(func(d): return d.resource=="petroleo").size()==6,"Coastal oil for all players")
	check(s.deposits.filter(func(d): return d.resource=="petroleo").all(func(d): return s.is_water(d.pos)),"Oil is offshore")
	check(s.deposits.filter(func(d): return d.get("source","")!="fish" and d.resource!="petroleo").all(func(d): return not s.is_water(d.pos)),"All terrestrial resources are on land")
	check(s.deposits.size()>450,"Resources distributed beyond starting bases")
	var enclosure: Vector2=s.entities[0].pos+Vector2(0,430)
	var walls: Array=[]
	for i in range(9):
		var offset: float=-144+i*36
		walls.append(s.spawn("wall",0,enclosure+Vector2(offset,-144),true))
		walls.append(s.spawn("wall",0,enclosure+Vector2(offset,144),true))
		if i>0 and i<8:
			walls.append(s.spawn("wall",0,enclosure+Vector2(-144,offset),true))
			walls.append(s.spawn("wall",0,enclosure+Vector2(144,offset),true))
	s.rebuild_navigation()
	check(s.region_at(enclosure)!=s.region_at(enclosure+Vector2(260,0)),"Joined walls block crossing on the larger grid")
	for wall in walls: wall.hp=0
	s.rebuild_navigation()
	# Every role-dependent interaction offset must work with the larger navigation cells.
	var stone: Dictionary=s.deposits.filter(func(d): return d.resource=="pedra" and d.pos.distance_to(s.entities[0].pos)<360)[0]
	for i in range(8):
		var worker: Dictionary=s.spawn("worker",0,stone.pos+Vector2(80,80))
		worker.target=stone.id
		worker.action="gather"
		var original: float=s.players[0].resources.pedra
		for tick in range(400): s.gather_tick(worker,.1)
		check(s.players[0].resources.pedra>original,"Gather and deliver for each offset")
	var guest=Sim.new()
	guest.apply_snapshot(s.snapshot_for(3),true)
	check(guest.rules.opening.bases[0]==s.rules.opening.bases[3],"Guest receives host's random position")
	check(guest.geography==s.geography,"Shared geographic world")
	check(guest.navigation.cell_size==s.navigation.cell_size and guest.navigation.offset==s.navigation.offset,"Guest path grid matches host scale")
	check(s.save_match("user://earth08.hzn"),"Save random world")
	var restored=Sim.new()
	check(restored.load_match("user://earth08.hzn"),"Restore random world")
	check(restored.rules.opening.bases==s.rules.opening.bases and restored.navigation.cell_size==s.navigation.cell_size,"Save retains random positions and path scale")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://earth08.hzn"))
	print("Earth08 checks: %d; failures: %d; duration: %.1fs"%[checks,failures,(Time.get_ticks_msec()-began)/1000.0])
	quit(1 if failures else 0)
