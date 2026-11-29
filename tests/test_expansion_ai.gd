extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var s=load("res://scripts/expansion_simulation.gd").new()
	s.configure({"map_kind":"earth"})
	s.start("british",200,13,13)
	s.ai_clock=100000
	# Late-game integration fixture: buildings and finite reserves; recipes, costs,
	# passenger movement, launch and landing still run through normal simulation.
	for key in s.players[1].resources: s.players[1].resources[key]=1200
	var origin:=Vector2(s.rules.opening.bases[1][0],s.rules.opening.bases[1][1])
	for i in range(20): s.spawn("worker",1,origin+Vector2(80+i*4,80))
	for entry in [["launch_center",Vector2(0,170)],["electronics",Vector2(170,0)],["refinery",Vector2(-170,0)],["smelter",Vector2(0,-170)],["recycler",Vector2(170,170)]]: s.spawn(entry[0],1,origin+entry[1],true)
	s.rebuild_navigation()
	var reached:=false
	# Limite em segundos de jogo. Medido: 890 s na 0.8 e 915 s na 0.9.1, onde a indústria colonial
	# anda na metade da velocidade até a placa solar da base ficar pronta.
	for i in range(960):
		s.tick(1)
		if i%120==0: print("AI expansion t=",s.elapsed," worlds=",s.colonies.keys()," milestones=",s.players[1].milestones)
		var mars=s.territory("mars")
		if mars!=null and mars.milestone(1,"colony4"): reached=true; break
	print("AI expansion final: ",s.players[1].milestones)
	for w in s.colonies.values(): print(w.world_id,": ",w.players[1].local_milestones," stocks=",w.players[1].resources," buildings=",w.entities.filter(func(e): return e.owner==1 and e.building).map(func(e): return [e.kind,e.construction,e.tasks]))
	if not reached: printerr("FAIL: AI did not complete Mars phase 4")
	quit(0 if reached else 1)
