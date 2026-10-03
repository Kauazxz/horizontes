extends SceneTree
const Sim=preload("res://tests/campaign_sim08.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var s=Sim.new()
	s.configure({"map_kind":"earth","seed":7319,"difficulty":"normal"})
	s.start("neutral",200,0,13,"tournament",[{"type":"ai","color_id":0}])
	# Economy-only campaign: normal initial hut, worker and zero stock. Combat
	# and victory are isolated; no entity or stock fixtures.
	if "--resume" in OS.get_cmdline_user_args() and FileAccess.file_exists("res://captures/campaign08-checkpoint.hzn"):
		if not s.load_match("res://captures/campaign08-checkpoint.hzn"): printerr("FAIL: Campaign checkpoint"); quit(1); return
		s.winner=-1
		print("Resumed zero-stock campaign checkpoint at ",s.elapsed)
	s.ai_states[0].raid=100000.0
	var reached:=false
	var started: int=Time.get_ticks_msec()
	for i in range(43200):
		s.tick(.5)
		if i%600==0:
			print("Campaign08 minutes=",int(s.elapsed/60)," era=",s.players[0].era," population=",s.population(0)," worlds=",s.colonies.keys()," milestones=",s.players[0].milestones)
			for w in s.colonies.values():
				if w.is_colony(): print(w.world_id," phase4=",w.milestone(0,"colony4"))
			if s.players[0].era>=9:
				print("Industry stock: ",s.players[0].resources)
				print("Industry buildings: ",s.entities.filter(func(e): return e.owner==0 and e.building and e.kind in s.Catalog.STRUCTURES).map(func(e): return [e.kind,e.construction,e.tasks]))
			s.save_match("res://captures/campaign08-checkpoint.hzn")
			await process_frame
		var complete:=true
		for id in ["mars","aurora","brasa","boreal","cobalto","vespera","veridia"]:
			var colony=s.territory(id)
			if colony==null or not colony.milestone(0,"colony4"): complete=false; break
		if complete: reached=true; break
	if not reached:
		printerr("FAIL: Zero-stock campaign did not reach phase 4 on all seven planets")
		print("Final stock: ",s.players[0].resources)
		print("Earth buildings: ",s.entities.filter(func(e): return e.owner==0 and e.building).map(func(e): return [e.kind,e.construction,e.tasks]))
		for w in s.colonies.values(): print(w.world_id,": ",w.players[0].local_milestones," stocks=",w.players[0].resources," buildings=",w.entities.filter(func(e): return e.owner==0 and e.building).map(func(e): return [e.kind,e.construction,e.tasks]))
	if reached:
		for id in ["mars","aurora","brasa","boreal","cobalto","vespera","veridia"]: print("Completed planet: ",id," phase4=",s.territory(id).milestone(0,"colony4"))
		s.save_match("res://captures/campaign08-complete.hzn")
	var saved: bool=s.save_match("user://campaign08.hzn")
	var loaded=Sim.new()
	var restored: bool=saved and loaded.load_match("user://campaign08.hzn")
	if not restored: printerr("FAIL: Campaign restore")
	if restored:
		var stock: Dictionary=loaded.players[0].resources.duplicate()
		if stock!=s.players[0].resources or loaded.population(0)!=s.population(0): printerr("FAIL: Campaign stocks or population changed"); restored=false
		loaded.tick(.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://campaign08.hzn"))
	print("Campaign08: failures=",0 if reached and restored else 1," elapsed=",s.elapsed," wall seconds=",(Time.get_ticks_msec()-started)/1000.0)
	quit(0 if reached and restored else 1)

