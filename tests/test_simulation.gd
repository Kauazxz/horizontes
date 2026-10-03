extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func fresh():
	var sim = Simulation.new()
	sim.start()
	sim.ai_clock = 100000
	return sim

func advance(sim, seconds: float) -> void:
	for i in range(int(seconds * 10)):
		sim.tick(0.1)

func _initialize() -> void:
	var sim = fresh()
	check(sim.rules.resources == ["comida", "madeira", "pedra", "ouro", "ferro"], "Exactly five global resources")
	check(sim.population_limit == 200, "Default population is 200")
	for limit in sim.rules.population_limits:
		var configured = Simulation.new()
		configured.start("british", int(limit))
		check(configured.population_limit == int(limit), "All configured population limits accepted")
	for row in sim.combat.matrix.values():
		check(row.size() == sim.combat.armors.size(), "Complete attack/armor matrix row")
	check(is_equal_approx(sim.bonus(0, "gather", [], "madeira"), 1.1), "British wood bonus")
	check(is_equal_approx(sim.bonus(1, "production_speed", ["infantry"]), 1.1), "Japanese infantry production speed")
	check(sim.cost("rider", 0).comida == 92, "Cavalry surcharge rounded upward")
	check(sim.population(0) == 8, "Initial population")
	var town: Dictionary = sim.entities[0]
	var worker: Dictionary = sim.entities[2]
	var initial_food: float = sim.players[0].resources.comida
	advance(sim, 35)
	check(sim.players[0].resources.comida > initial_food, "Workers gather, navigate and deposit food")
	check(sim.players[0].resources.madeira > sim.rules.starting_resources.madeira, "Workers deliver wood")
	check(sim.deposits[0].remaining < sim.rules.economy.node_capacity, "Deposits deplete")
	var used: int = sim.population(0)
	check(sim.enqueue(town.id, "worker"), "Production accepts funded unit")
	check(sim.population(0) == used + 1, "Queued population is reserved")
	check(sim.population(0, false) == used, "Queued unit is not alive yet")
	advance(sim, 10)
	check(sim.population(0, false) == used + 1, "Production completes")
	sim.population_limit = sim.population(0)
	var before: Dictionary = sim.players[0].resources.duplicate()
	check(not sim.enqueue(town.id, "worker"), "Population limit blocks queue")
	check(sim.players[0].resources == before, "Rejected queue does not charge")
	sim.population_limit = 200
	var original_moral: float = sim.moral(town)
	var used_before_house: int = sim.population(0)
	check(sim.build("house", Vector2(250, 350), worker.id), "Valid foundation with selected worker")
	var house: Dictionary = sim.entities.back()
	check(house.construction == 0, "Building requires worker construction")
	advance(sim, 25)
	check(house.construction == 1, "Worker reaches foundation and completes building")
	check(sim.population(0) == used_before_house, "House does not increase population")
	check(sim.moral(town) > original_moral, "Completed local house increases moral")
	check(not sim.can_build("house", town.pos), "Overlapping buildings rejected")
	for i in range(10):
		sim.spawn("house", 0, Vector2(150 + i, 370), true)
	check(sim.moral(town) <= sim.rules.moral.maximum, "Moral is capped")
	var spear: Dictionary = sim.spawn("spearman", 0, Vector2(500, 300))
	var rider: Dictionary = sim.spawn("rider", 1, Vector2(540, 300))
	var sword: Dictionary = sim.spawn("swordsman", 1, Vector2(540, 330))
	check(sim.damage(spear, rider) > sim.damage(spear, sword) * 2, "Tag-driven anti-cavalry advantage")
	var ram: Dictionary = sim.spawn("ram", 0, Vector2(850, 330))
	check(sim.damage(ram, town) > sim.damage(spear, town) * 5, "Siege specializes against structures")
	sim.command([spear.id], "attack", rider.id)
	var rider_hp: float = rider.hp
	advance(sim, 2)
	check(rider.hp < rider_hp, "Combat deals damage")
	sim = fresh()
	worker = sim.entities[2]
	sim.command([worker.id], "move", -1, Vector2(144, 130))
	advance(sim, 12)
	check(worker.pos.distance_to(Vector2(144, 130)) < 25, "Navigation routes around town and barracks")
	# Switching resources with cargo must deposit the old type, never transmute it.
	worker.cargo = 7.0
	worker.cargo_resource = "madeira"
	worker.pos = Vector2(105, 310)
	var wood: float = sim.players[0].resources.madeira
	sim.command([worker.id], "gather", sim.deposits[0].id)
	sim.gather_tick(worker, 0.1)
	check(is_equal_approx(sim.players[0].resources.madeira, wood + 7), "Resource reassignment preserves cargo type")
	sim = fresh()
	sim.ai_clock = 0
	advance(sim, 125)
	check(sim.population(1) > 8, "AI produces units using its economy")
	check(sim.entities.any(func(e): return e.owner == 1 and e.action == "attack"), "AI starts an offensive")
	for resource in sim.rules.resources:
		check(sim.players[1].resources[resource] >= 0, "AI does not overspend " + resource)
	for e in sim.entities:
		if e.owner == 1 and e.kind == "town":
			e.hp = 0
	sim.tick(0.1)
	check(sim.winner == 0, "Destroying opponent city ends match")
	print("%d checks; %d failures" % [checks, failures])
	quit(1 if failures else 0)
