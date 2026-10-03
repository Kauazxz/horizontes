extends SceneTree

const Simulation = preload("res://scripts/epoch_simulation.gd")
var checks := 0
var failures := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: "+detail)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var s = Simulation.new()
	s.start()
	s.ai_clock=100000
	check(s.eras.size()==14,"14 eras loaded")
	check(s.population(0)==1,"one starting worker")
	check(s.players[0].resources.comida==0,"no starting stock")
	for era in range(14):
		s.start("neutral",200,era,13)
		s.ai_clock=100000
		for i in range(5): s.tick(.1)
		for kind in s.units:
			check(s.units[kind].attack in s.combat.matrix,"valid attack for "+kind)
			check(s.units[kind].armor in s.combat.armors,"valid armor for "+kind)
		for line in s.unit_lines:
			var kind: String=s.current_unit(0,line)
			if kind!="": check(s.units[kind].era<=era,"initial unit unlocked at era "+str(era))
	print("Epoch checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
