extends SceneTree

func _initialize() -> void:
	var sim = load("res://scripts/epoch_simulation.gd").new()
	var slots: Array = []
	for i in range(6): slots.append({"type":"human","civilization":"british","name":str(i)})
	sim.start("british",200,8,13,"standard",slots)
	for side in range(6):
		var base := Vector2(sim.rules.opening.bases[side][0],sim.rules.opening.bases[side][1])
		for i in range(150):
			var e: Dictionary = sim.spawn("worker",side,base+Vector2((i%15)*25,(i/15)*25))
			if i<40: sim.command([e.id],"gather",sim.deposits[side*5+i%5].id)
	sim.rebuild_spatial()
	var samples: Array = []
	var phases: Dictionary = {}
	for i in range(360):
		var start := Time.get_ticks_usec()
		sim.tick(1.0/30)
		if i<30: continue
		samples.append((Time.get_ticks_usec()-start)/1000.0)
		for key in sim.performance: phases[key]=phases.get(key,0.0)+sim.performance[key]/330000.0
	samples.sort()
	var total := 0.0
	for value in samples: total+=value
	print(JSON.stringify({"entities":sim.entities.size(),"mean_ms":total/samples.size(),"p95_ms":samples[int(samples.size()*.95)],"max_ms":samples.back(),"phase_mean_ms":phases}))
	quit()
