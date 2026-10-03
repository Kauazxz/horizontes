extends SceneTree
const Sim = preload("res://scripts/epoch_simulation.gd")
func _initialize() -> void:
	var sim = Sim.new()
	var slots: Array = [{"type":"human","civilization":"british","name":"Jogador"}]
	for i in range(5): slots.append({"type":"ai","civilization":sim.ai_civilization(i),"name":"IA"})
	sim.start("british",200,0,13,"standard",slots)
	var began := Time.get_ticks_msec()
	for i in range(3000): sim.tick(.1)
	var failures := 0
	for owner_id in sim.ai_players:
		var population: int = sim.population(owner_id,false)
		var structures: Array = sim.entities.filter(func(e): return e.owner == owner_id and e.building)
		print("IA %d: population %d, buildings %s, resources %s" % [owner_id,population,structures.map(func(e): return e.kind),sim.players[owner_id].resources])
		if population < 8 or not structures.any(func(e): return e.kind == "barracks" and e.construction == 1): failures += 1
	print("Five-minute six-player economy; %d failures; %.2fs wall time" % [failures,(Time.get_ticks_msec()-began)/1000.0])
	quit(1 if failures else 0)
