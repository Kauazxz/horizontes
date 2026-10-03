extends SceneTree
const Sim=preload("res://tests/campaign_sim08.gd")
func _initialize() -> void:
	var s=Sim.new()
	if not s.load_match("res://captures/campaign08-checkpoint.hzn"): quit(1); return
	var launchers=s.entities.filter(func(e): return e.owner==0 and e.kind=="launch_center" and e.construction>=1)
	print("Elapsed=",s.elapsed," techs=",s.players[0].techs)
	print("Launchers=",launchers.map(func(e): return [e.id,e.pos,e.tasks]))
	var team=s.entities.filter(func(e): return e.owner==0 and e.kind=="worker" and e.get("expedition_reserved",false))
	print("Team=",team.map(func(e): return [e.id,e.pos,e.action,e.get("blocked_reason",""),e.get("path",[]).size(),e.pos.distance_to(launchers[0].pos) if not launchers.is_empty() else -1]))
	print("Launch reason=",s.launch_reason(0,"orbit",team.map(func(e): return e.id),{"aco":140,"aluminio":80,"comida":100,"agua":100,"oxigenio":70,"pecas":60,"computadores":60,"propelente":120,"compostos":100,"titanio":40}))
	for w in s.colonies.values():
		print(w.world_id," milestones=",w.players[0].local_milestones," stock=",w.players[0].resources)
		print("Workers=",w.entities.filter(func(e): return e.owner==0 and e.kind=="worker").map(func(e): return [e.id,e.action,e.pos,e.get("expedition_reserved",false)]))
		for e in w.entities.filter(func(e): return e.owner==0 and e.kind=="worker"):
			var d: Dictionary=w.find_deposit(e.target)
			print("Gatherer ",e.id," cargo=",e.cargo," path=",e.path.size()," target=",d)
		print("Buildings=",w.entities.filter(func(e): return e.owner==0 and e.building).map(func(e): return [e.kind,e.construction,e.tasks]))
		var habitat: Array=w.entities.filter(func(e): return e.owner==0 and e.kind=="habitat")
		if not habitat.is_empty(): print("Recipe reasons: melt=",w.recipe_reason("melt",habitat[0])," local_water=",w.recipe_reason("local_water",habitat[0])," era=",w.players[0].era)
		if w.is_colony():
			print("Before ai water=",w.players[0].resources.agua)
			w.expansion_ai(0)
			print("After ai water=",w.players[0].resources.agua," jobs=",habitat[0].tasks)
	quit()
