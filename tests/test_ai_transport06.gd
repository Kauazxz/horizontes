extends SceneTree
func _initialize() -> void:
	var s=load("res://scripts/epoch_simulation.gd").new()
	s.configure({"map_kind":"islands"})
	s.start("neutral",200,2,13)
	var base: Vector2=s.entities[2].pos
	var enemy_base: Vector2=s.entities[0].pos
	var coast: Vector2=s.shore_near(base)
	var ship: Dictionary=s.spawn("transport",1,s.closest_domain(coast,true))
	var army: Array=[]
	var kinds: Array=s.units.keys().filter(func(k): return s.units[k].domain=="land" and s.units[k].damage>0 and s.units[k].era<=2 and k!="worker")
	for i in range(4): army.append(s.spawn(kinds[0],1,base+Vector2(80,i*24)))
	var embarked:=false
	var landed:=false
	for i in range(16000):
		if i%40==0: s.ai_transport(1,base,army)
		if ship.action=="move": s.unit_tick(ship,.1)
		for unit in army:
			if unit.action=="embark" and unit.aboard<0: s.embark_tick(unit,.1)
		if ship.passengers.size()>=4: embarked=true
		if embarked and ship.passengers.is_empty():
			landed=army.all(func(e): return e.aboard<0 and s.region_at(e.pos)==s.region_at(enemy_base) and e.action=="attack_move")
			break
	if not landed: printerr("FAIL: AI amphibious crossing; ship=",ship.ai_trip," passengers=",ship.passengers," pos=",ship.pos)
	print("AI transport failures: ",0 if landed else 1)
	quit(0 if landed else 1)
