extends SceneTree
const Simulation=preload("res://scripts/epoch_simulation.gd")
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,description: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+description)
func run() -> void:
	var s=Simulation.new()
	s.start("neutral",200,0,13)
	s.ai_clock=100000
	for resource in s.rules.resources: s.players[0].resources[resource]=10000000.0
	var index:=0
	for line_id in s.unit_lines:
		var line: Dictionary=s.unit_lines[line_id]
		var first: String=line.units[0]
		s.players[0].era=int(s.units[first].era)
		var building: Dictionary=s.spawn(line.building,0,Vector2(500+index%8*180,2400+index/8*170),true)
		var soldier: Dictionary=s.spawn(first,0,building.pos+Vector2(0,80))
		soldier.hp=soldier.max_hp*.6
		check(s.improve_line(building.id,line_id,"hp"),"HP research available for "+line_id)
		s.building_tick(building,10000)
		for next in line.units.slice(1):
			s.players[0].era=int(s.units[next].era)
			check(s.research_upgrade(building.id,line_id),"research successor "+next)
			s.building_tick(building,10000)
			check(soldier.kind==next,"existing successor "+next)
			check(is_equal_approx(soldier.hp/soldier.max_hp,.6),"successor retains damage "+next)
			check(s.bonus(0,"hp",s.definition(soldier).tags)>1.1,"successor retains improvements "+next)
		if s.units[soldier.kind].get("unique",false): check(not s.enqueue(building.id,soldier.kind),"unique leader cannot duplicate "+line_id)
		else: check(s.enqueue(building.id,soldier.kind),"successor recruitable "+line_id)
		# Keep a pending research-free production queue for serialization checks.
		index+=1
	check(s.save_match("user://epoch-roster-test.hzn"),"save all lines and queues")
	var loaded=Simulation.new()
	check(loaded.load_match("user://epoch-roster-test.hzn"),"load all lines and queues")
	if loaded.players.is_empty():
		printerr(loaded.message)
		quit(1)
		return
	check(loaded.players==s.players,"civilization and upgrades preserved")
	for e in s.entities:
		var copy: Dictionary=loaded.find_entity(e.id)
		check(not copy.is_empty() and copy.kind==e.kind and copy.owner==e.owner and copy.pos==e.pos and copy.action==e.action and copy.order==e.order and copy.target==e.target and copy.tasks==e.tasks and copy.hp==e.hp and copy.power==e.power,"entity state preserved "+str(e.id))
	for i in range(20): loaded.tick(.1)
	check(loaded.elapsed>s.elapsed,"loaded world simulates")
	var payload: Dictionary=s.save_extra()
	var file:=FileAccess.open("user://invalid-epoch.hzn",FileAccess.WRITE)
	file.store_var({"version":4})
	file.close()
	var time: float=loaded.elapsed
	check(not loaded.load_match("user://invalid-epoch.hzn") and loaded.elapsed==time,"old version rejected without touching current match")
	# Sonar and containment shields change live behavior, not just labels.
	s.start("neutral",200,12,13)
	s.ai_clock=100000
	s.fog_enabled=false
	var sub: Dictionary=s.spawn("submarine",1,Vector2(1200,120))
	check(not s.is_visible(sub,0),"enemy submarine concealed without sonar")
	var escort: Dictionary=s.spawn("destroyer",0,Vector2(950,120))
	check(not s.is_visible(sub,0),"base sonar cannot reach 250")
	s.players[0].techs.append("sonar")
	s.bonus_cache.clear()
	s.definition_cache.clear()
	check(s.is_visible(sub,0),"sonar research extends detection to 260")
	s.rebuild_spatial()
	check(s.can_target(escort,sub),"upgraded sonar also permits targeting at 250")
	escort.pos.x=939
	check(not s.is_visible(sub,0) and not s.can_target(escort,sub),"submarine concealed beyond upgraded sonar range")
	escort.pos.x=950
	escort.hp=0
	check(not s.can_target(escort,sub),"destroyed sonar cannot reveal a submarine")
	var support: Dictionary=s.spawn("support_mech",0,Vector2(800,1800))
	s.rebuild_spatial()
	s.command([support.id],"shield",-1,support.pos)
	s.unit_tick(support,1)
	check(support.shield_until==0,"shield locked before research")
	s.players[0].techs.append("energy_shields")
	s.command([support.id],"shield",-1,support.pos)
	s.unit_tick(support,1)
	check(support.shield_until>s.elapsed and support.power<100,"researched shield consumes energy and protects")
	print("Roster and persistence checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
