extends SceneTree
const Simulation = preload("res://scripts/epoch_simulation.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")

func check(value: bool, detail: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + detail)

func run() -> void:
	var s = Simulation.new()
	s.start("neutral", 200, 12, 13)
	s.ai_clock = 100000
	s.fog_enabled = false
	var civilizations: Array = []
	for i in range(21): civilizations.append(s.ai_civilization(i))
	check(civilizations.size() == 21 and civilizations.all(func(id): return civilizations.count(id) == 1 and id not in ["neutral", "custom"]), "AI rotation includes all 21 predefined civilizations")
	var worker: Dictionary = s.entities[1]
	worker.action = "build"
	check(s.build_wall(Vector2(1400, 2000), Vector2(1550, 2000), worker.id) == 0, "Unfunded wall reports zero even while worker builds another site")
	s.players[0].resources.pedra = 130
	var walls: int = s.build_wall(Vector2(1400, 2000), Vector2(1550, 2000), worker.id)
	check(walls == 0 and s.players[0].resources.pedra==130, "Unaffordable complete trace preserves resources")
	check(worker.build_queue.is_empty(), "Rejected wall does not alter builder queue")
	var priest: Dictionary = s.spawn("priest", 0, Vector2(2000, 2200))
	var captured: Dictionary = s.spawn("barracks", 1, Vector2(2040, 2200), true)
	captured.hp *= .5
	check(s.conversion_reason(priest, captured) != "", "Building conversion requires technology")
	s.players[0].techs.append("conversion_buildings")
	s.command([priest.id], "convert", captured.id)
	for i in range(500): s.unit_tick(priest, .1)
	check(captured.owner == 0 and is_equal_approx(captured.hp / captured.max_hp, .5), "Building conversion preserves damage")
	check(s.conversion_reason(priest, s.entities[2]) != "", "Enemy capital cannot be converted")
	var caster: Dictionary = s.spawn("storm_operator", 0, Vector2(2400, 2300))
	var target: Dictionary = s.spawn("modern_infantry", 1, Vector2(2440, 2300))
	var temple: Dictionary = s.spawn("temple", 1, Vector2(2500, 2300), true)
	s.rebuild_spatial()
	s.command([caster.id], "calamity", -1, target.pos)
	s.unit_tick(caster, .1)
	check(s.special_effects.size() == 1 and caster.power < 150, "Calamity creates an effect and consumes energy")
	var hp: float = target.hp
	s.tick(.1)
	check(target.hp == hp, "Completed temple protects nearby ally from calamity")
	temple.hp = 0
	s.tick(.1)
	check(target.hp < hp, "Destroyed temple stops protecting against calamity")
	s.start("neutral", 200, 12, 13)
	s.ai_clock = 100000
	s.fog_enabled = false
	var support: Dictionary = s.spawn("support_mech", 1, Vector2(2000, 2200))
	var oracle: Dictionary = s.spawn("storm_operator", 1, Vector2(2080, 2200))
	s.spawn("modern_infantry", 0, Vector2(2040, 2220))
	s.players[1].techs.append("energy_shields")
	s.rebuild_spatial()
	s.ai_tick(1)
	check(support.action == "shield" and oracle.action == "calamity", "AI uses researched shields and calamity near enemies")
	s.unit_tick(support, .1)
	s.unit_tick(oracle, .1)
	check(support.shield_until > s.elapsed and s.special_effects.size() == 2, "AI special orders execute")
	print("Release system checks: %d; failures: %d" % [checks, failures])
	quit(1 if failures else 0)
