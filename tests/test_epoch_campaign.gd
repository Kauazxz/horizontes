extends SceneTree
const Simulation=preload("res://scripts/epoch_simulation.gd")
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,detail: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: "+detail)
func run() -> void:
	var s=Simulation.new()
	s.start("neutral")
	s.ai_states[1].raid=100000.0
	# Isolate economic progression from combat; no free resources or accelerated income.
	for i in range(54000):
		s.tick(.1)
		if i%6000==0:
			print("Economic soak minute=",int(s.elapsed/60)," AI era=",s.players[1].era," pop=",s.population(1)," stock=",s.players[1].resources)
		if s.players[1].era==13: break
	check(s.players[1].era==13,"AI reaches final era through its economy")
	print("Final AI time=",s.elapsed," era=",s.players[1].era," structures=",s.entities.filter(func(e): return e.owner==1 and e.building).map(func(e): return [e.kind,e.construction]))
	check(s.save_match("user://epoch-campaign-test.hzn"),"save expanded match")
	var loaded=Simulation.new()
	check(loaded.load_match("user://epoch-campaign-test.hzn"),"load expanded match")
	check(loaded.players==s.players,"player progression round trips")
	for e in s.entities:
		var copy: Dictionary=loaded.find_entity(e.id)
		check(not copy.is_empty() and copy.kind==e.kind and copy.owner==e.owner and copy.pos==e.pos and copy.action==e.action and copy.order==e.order and copy.target==e.target and copy.destination==e.destination and copy.tasks==e.tasks and copy.hp==e.hp and copy.power==e.power,"orders, queues and unit state round trip: "+str(e.id))
	for i in range(100): loaded.tick(.1)
	check(loaded.elapsed>s.elapsed,"loaded game continues")
	var state: Dictionary=s.snapshot_for(1)
	var guest=Simulation.new()
	guest.apply_snapshot(state,true)
	check(guest.players[0].era==s.players[1].era,"guest sees own era")
	check(guest.entities.all(func(e): return e.has("tasks") and e.has("power")),"new state reaches guest")
	print("Campaign failures=",failures)
	quit(1 if failures else 0)
