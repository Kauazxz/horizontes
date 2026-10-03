extends SceneTree

const Simulation = preload("res://scripts/world_simulation.gd")
var checks := 0
var failures := 0

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)

func fresh(first: int = 0, last: int = 3, mode: String = "standard"):
	var s = Simulation.new()
	s.start("british", 200, first, last, mode)
	s.ai_clock = 100000
	return s

func rich(s, owner_id: int = 0) -> void:
	for r in s.rules.resources:
		s.players[owner_id].resources[r] = 100000.0

func advance(s, seconds: float) -> void:
	for i in range(ceili(seconds * 10)):
		s.tick(0.1)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var s = fresh()
	check(s.players[0].era == 0 and s.end_era == 3, "Default era range")
	check(s.cost("field_gun", 1).madeira == ceili(s.units.field_gun.cost.madeira * 1.08), "Japanese siege/artillery surcharge applies once")
	for first in range(4):
		for last in range(first, 4):
			var configured = fresh(first, last)
			check(configured.players[0].era == first and configured.end_era == last, "Every legal era interval")
			check(configured.players[0].techs == configured.eras[first].basic_techs, "Earlier basic improvements granted")
	for unit in s.units.values():
		check(unit.domain in ["land", "sea", "air"], "Catalog domain exists: " + unit.name)
		check(unit.attack in s.combat.matrix and unit.armor in s.combat.armors, "Catalog attack and armor exist: " + unit.name)
		check(unit.cost.keys().all(func(resource): return resource in s.rules.resources), "Catalog uses only five resources: " + unit.name)
		if unit.upgrade_to != "":
			check(s.units[unit.upgrade_to].line == unit.line, "Upgrades retain compatible line: " + unit.name)
	rich(s)
	var town: Dictionary = s.entities[0]
	var barracks: Dictionary = s.spawn("barracks", 0, Vector2(950, 2100), true)
	var soldier: Dictionary = s.spawn("spearman", 0, Vector2(900, 2200))
	check(not s.advance_era(0), "A town and a single relevant building are insufficient")
	s.spawn("house", 0, Vector2(240, 350), true)
	s.spawn("barracks", 0, Vector2(300, 350), true)
	check(not s.advance_era(0), "House and duplicate barracks do not satisfy two distinct relevant types")
	s.spawn("workshop", 0, Vector2(330, 450), true)
	check(s.advance_era(0), "Two relevant types unlock paid advancement")
	check(not s.advance_era(0), "Duplicate advancement is rejected")
	check(s.players[0].era == 0, "Advancement takes time")
	advance(s, 46)
	check(s.players[0].era == 1, "Advancement completes")
	check(soldier.kind == "spearman", "Old armies are not modernized freely")
	check(s.entities[1].visual_era == 1 and town.visual_era == 1, "Civil visual era updates")
	check(not s.enqueue(barracks.id, "spearman"), "Obsolete recruitment is retired")
	check(s.enqueue(barracks.id, "pikeman"), "New era recruitment unlocks")
	check(s.research(barracks.id, "infantry_1"), "Available research starts")
	advance(s, 23)
	check("infantry_1" in s.players[0].techs, "Research completes")
	var boost: float = s.bonus(0, "damage", ["infantry"])
	check(boost > 1, "Technology changes effective stats")
	var resources: Dictionary = s.players[0].resources.duplicate()
	check(s.modernize(soldier.id), "Compatible modernization starts")
	check(s.players[0].resources != resources, "Modernization charges resources")
	advance(s, 11)
	check(soldier.kind == "pikeman", "Modernization completes")
	check(is_equal_approx(boost, s.bonus(0, "damage", ["infantry"])), "Researched improvements survive modernization")
	s.players[0].era = 2
	check(s.upgrade_target(soldier) == "", "Pikes do not transform into historically incompatible firearms")
	var fixed = fresh(1, 1)
	rich(fixed)
	check(not fixed.advance_era(0), "End era blocks advancement")
	var normal = fresh()
	var tournament = fresh(0, 3, "tournament")
	var epic = fresh(0, 3, "epic")
	check(tournament.entities[0].max_hp < normal.entities[0].max_hp, "Tournament buildings are weaker")
	check(epic.players[0].resources.comida == 0 and normal.players[0].resources.comida == 0, "All modes respect zero-stock opening")
	check(epic.spawn("tower", 0, Vector2(400, 400), true).max_hp > normal.spawn("tower", 0, Vector2(400, 400), true).max_hp, "Epic fortification resilience")
	s = fresh(3)
	rich(s)
	var worker: Dictionary = s.entities[1]
	worker.pos = Vector2(400, 380)
	check(not s.can_build("barracks", Vector2(400, 60)), "Land buildings cannot be built at sea")
	check(not s.can_build("dock", Vector2(400, 400)), "Ports require shoreline")
	check(s.build("dock", Vector2(400, 324), worker.id), "Worker can build a shoreline port")
	advance(s, 35)
	var dock: Dictionary = s.entities.filter(func(e): return e.kind == "dock" and e.owner == 0)[0]
	check(dock.construction == 1, "Port construction completes")
	check(s.enqueue(dock.id, "destroyer"), "Naval production starts")
	advance(s, 25)
	var ships: Array = s.entities.filter(func(e): return e.kind == "destroyer" and e.owner == 0)
	check(ships.size() == 1, "Naval unit produced")
	check(ships[0].pos.y < s.rules.navigation.water_y, "Naval unit launches into water")
	var ship: Dictionary = ships[0]
	s.command([ship.id], "move", -1, Vector2(650, 500))
	advance(s, 5)
	check(ship.pos.y < s.rules.navigation.water_y, "Ship cannot cross onto land")
	s.command([worker.id], "move", -1, Vector2(650, 40))
	advance(s, 8)
	check(worker.pos.y >= s.rules.navigation.water_y, "Worker cannot walk into water")
	var fishing: Dictionary = s.spawn("fishing_boat", 0, Vector2(400, 240))
	var fish: Dictionary = s.deposits.filter(func(d): return d.get("source", "") == "fish")[0]
	var food: float = s.players[0].resources.comida
	s.command([fishing.id], "gather", fish.id)
	advance(s, 30)
	check(s.players[0].resources.comida > food, "Fishing returns food at port")
	check(is_equal_approx(s.bonus(1, "gather", [], "fish") / s.bonus(1, "gather", [], "madeira"), 1.15), "Japanese fishing bonus applies to fish source")
	var transport: Dictionary = s.spawn("transport", 0, Vector2(650, 240))
	worker.pos = Vector2(650, 302)
	var population_before: int = s.population(0)
	check(s.embark(worker.id, transport.id), "Transport accepts passenger order")
	s.tick(0.1)
	check(worker.aboard == transport.id, "Passenger boards at shore")
	check(s.population(0) == population_before, "Embarked passenger remains in population")
	transport.pos.y = s.rules.navigation.water_y - 25
	check(s.unload(transport.id), "Transport unloads by shore")
	check(worker.aboard == -1 and worker.pos.y >= s.rules.navigation.water_y, "Passenger returns to land")
	var airport: Dictionary = s.spawn("airport", 0, Vector2(400, 400), true)
	var jet: Dictionary = s.spawn("jet", 0, airport.pos)
	jet.hp = jet.max_hp * 0.5
	jet.mission = s.units.jet.mission_seconds - 3
	jet.pos = Vector2(700, 400)
	jet.action = "move"
	jet.destination = Vector2(1100, 400)
	var fuel_keys: Array = s.players[0].resources.keys()
	s.tick(0.1)
	check(jet.action == "return", "Aircraft automatically returns before autonomy ends")
	advance(s, 13)
	check(jet.mission < 1 and jet.hp > jet.max_hp * 0.95, "Aircraft service: mission=%.2f hp=%.2f/%.2f action=%s pos=%s" % [jet.mission, jet.hp, jet.max_hp, jet.action, jet.pos])
	check(s.players[0].resources.keys() == fuel_keys and fuel_keys.size() == 5, "No global fuel resource introduced")
	var carrier: Dictionary = s.spawn("carrier", 0, Vector2(700, 80))
	jet.pos = Vector2(710, 90)
	check(s.base_for(jet).id == carrier.id, "Carrier serves as closest air base")
	var tank: Dictionary = s.spawn("main_tank", 1, Vector2(700, 400))
	var at: Dictionary = s.spawn("anti_tank", 0, Vector2(580, 400))
	var infantry: Dictionary = s.spawn("modern_infantry", 1, Vector2(715, 420))
	var artillery: Dictionary = s.spawn("howitzer", 0, Vector2(560, 420))
	var enemy_bomber: Dictionary = s.spawn("modern_bomber", 1, Vector2(700, 50))
	s.rebuild_spatial()
	check(s.damage(at, tank) > s.damage(at, infantry) * 2, "Anti-tank damage advantage")
	check(not s.can_target(tank, jet), "Tank cannot target aircraft")
	check(s.can_target(jet, enemy_bomber), "Fighter can target bomber")
	check(not s.can_target(ship, enemy_bomber), "Zero-effect attacks do not acquire incompatible targets")
	artillery.cooldown = 0
	s.units.howitzer.accuracy = 1
	var hp: float = infantry.hp
	s.attack_tick(artillery, tank, 0.1)
	check(infantry.hp < hp, "Artillery area damage reaches clustered targets")
	var sub: Dictionary = s.spawn("submarine", 1, Vector2(720, 50))
	var cruiser: Dictionary = s.spawn("cruiser", 0, Vector2(620, 50))
	ship.pos = Vector2(300, 60)
	s.rebuild_spatial()
	check(not s.can_target(cruiser, sub), "Submarine needs sonar detection")
	ship.pos = Vector2(630, 60)
	s.rebuild_spatial()
	check(s.can_target(cruiser, sub), "Destroyer detects submarines for allied ships")
	for shape in s.rules.formation_names:
		var offsets: Dictionary = {}
		for i in range(12):
			offsets[s.formation_offset(i, 12, shape)] = true
		check(offsets.size() == 12, "Formation creates distinct slots: " + shape)
	var scout: Dictionary = s.spawn("scout_car", 0, Vector2(450, 600))
	s.command([scout.id], "patrol", -1, Vector2(540, 600))
	advance(s, 1.5)
	check(scout.order == "patrol", "Patrol order persists")
	s.command([scout.id], "escort", worker.id)
	advance(s, 1)
	check(scout.order_target == worker.id, "Escort tracks ally ID")
	s.command([scout.id], "explore", -1, scout.pos)
	s.tick(0.1)
	check(scout.destination != scout.pos, "Explore picks a destination")
	var path := "user://world-test.hzn"
	check(s.save_match(path), "Match saves")
	var saved_era: int = s.players[0].era
	var saved_elapsed: float = s.elapsed
	var saved_count: int = s.entities.size()
	s.players[0].era = 0
	s.elapsed = 0
	check(s.load_match(path), "Match loads")
	check(s.players[0].era == saved_era and is_equal_approx(s.elapsed, saved_elapsed) and s.entities.size() == saved_count, "Save roundtrip retains match state")
	advance(s, 1)
	check(s.elapsed > saved_elapsed, "Loaded simulation continues")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Dense 200-point armies on both sides: benchmark real simulation, not a mock.
	s = fresh(3)
	for owner_id in range(2):
		while s.population(owner_id) < 200:
			var i: int = s.population(owner_id)
			s.spawn("modern_infantry", owner_id, Vector2(2000 + owner_id * 160 + (i % 12) * 10, 1700 + (i / 12) * 12))
	var started := Time.get_ticks_usec()
	var phases := {"preparation": 0.0, "orders": 0.0, "separation": 0.0}
	for frame in range(90):
		s.tick(1.0 / 30.0)
		for phase in phases:
			phases[phase] += s.performance[phase] / 90000.0
	var frame_ms := float(Time.get_ticks_usec() - started) / 90000.0
	check(s.population(0) <= 200 and s.population(1) <= 200, "200-point armies remain within caps")
	print("400-unit combat simulation average: %.2f ms/tick" % frame_ms)
	print("Phase averages ms: ", phases)
	check(frame_ms < 100, "400-unit simulation avoids severe stalls")
	print("%d expanded-world checks; %d failures" % [checks, failures])
	quit(1 if failures else 0)
