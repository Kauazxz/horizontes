extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var s=load("res://scripts/expansion_simulation.gd").new()
	s.configure({"map_kind":"earth"})
	var slots: Array=[]
	for i in range(6): slots.append({"type":"human","continent":i,"color_id":i})
	s.start("british",200,13,13,"standard",slots)
	for id in ["orbit","moon","mars","aurora","brasa","boreal","cobalto","vespera","veridia"]: s.create_territory(id)
	for w in s.worlds():
		for side in range(6):
			var base:=Vector2(w.rules.opening.bases[side][0],w.rules.opening.bases[side][1])
			if w.world_id!="earth": w.spawn("habitat",side,base,true)
			for i in range(15):
				var e: Dictionary=w.spawn("worker",side,base+Vector2(100+i*5,90+i*2))
				if i<4 and not w.deposits.is_empty():
					var candidates: Array=w.deposits.filter(func(d): return d.pos.distance_to(base)<550 and d.resource!="petroleo")
					if not candidates.is_empty(): w.command([e.id],"gather",candidates[i%candidates.size()].id)
		w.rebuild_spatial()
	var samples: Array=[]
	var phases: Dictionary={}
	for i in range(160):
		var began:=Time.get_ticks_usec()
		s.tick(.05)
		if i>20: samples.append((Time.get_ticks_usec()-began)/1000.0)
		if i>20:
			for w in s.worlds():
				for key in w.performance: phases[key]=phases.get(key,0.0)+w.performance[key]/139000.0
	samples.sort()
	var sum:=0.0
	for value in samples: sum+=value
	var started:=Time.get_ticks_usec()
	var packet:=var_to_bytes(s.snapshot_for(0)).compress(FileAccess.COMPRESSION_GZIP)
	print(JSON.stringify({"worlds":s.worlds().size(),"units":906,"simulation_mean_ms":sum/samples.size(),"simulation_p95_ms":samples[int(samples.size()*.95)],"simulation_max_ms":samples.back(),"snapshot_ms":(Time.get_ticks_usec()-started)/1000.0,"compressed_snapshot_bytes":packet.size(),"phases":phases}))
	quit()
