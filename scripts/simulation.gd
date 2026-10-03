extends RefCounted
## Simulation is independent of presentation; all balance numbers live in data/.

var rules: Dictionary
var units: Dictionary
var buildings: Dictionary
var civilizations: Dictionary
var modes: Dictionary
var combat: Dictionary
var players: Array = []
var entities: Array = []
var deposits: Array = []
var effects: Array = []
var navigation := AStarGrid2D.new()
var aura_system = preload("res://scripts/aura_system.gd").new()
var random := RandomNumberGenerator.new()
var next_id := 1
var elapsed := 0.0
var ai_clock := 0.0
var raid_clock := 0.0
var winner := -1
var population_limit := 200
var mode := "standard"
var message := "Selecione trabalhadores e clique com o botão direito em um recurso."

func _init() -> void:
	for file in ["rules", "units", "buildings", "civilizations", "modes", "combat"]:
		set(file, JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file)))

func start(civ: String = "british", limit: int = 200) -> void:
	entities.clear()
	deposits.clear()
	effects.clear()
	players.clear()
	next_id = 1
	elapsed = 0
	ai_clock = 0
	raid_clock = float(rules.ai.first_attack_seconds)
	winner = -1
	population_limit = limit if rules.population_limits.any(func(value): return int(value) == limit) else int(rules.balance_population)
	random.seed = 7319
	for civilization in [civ, "japanese" if civ == "british" else "british"]:
		var stock: Dictionary = rules.starting_resources.duplicate(true)
		for resource in stock:
			stock[resource] *= modes[mode].initial_resources
		players.append({"civilization": civilization, "resources": stock})
	navigation.region = Rect2i(0, 0, int(rules.world.width / rules.world.cell), int(rules.world.height / rules.world.cell))
	navigation.cell_size = Vector2.ONE * rules.world.cell
	navigation.offset = Vector2.ONE * rules.world.cell / 2.0
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for side in range(2):
		var base := Vector2(144, 336) if side == 0 else Vector2(1008, 336)
		spawn("town", side, base, true)
		spawn("barracks", side, base + Vector2(0, -120), true)
		for i in range(6):
			spawn("worker", side, base + Vector2(-52 + i * 19, 80))
		for i in range(2):
			spawn("spearman", side, base + Vector2(65 if side == 0 else -65, i * 28))
		for i in range(rules.resources.size()):
			var x := 70.0 + i * 55 if side == 0 else 1082.0 - i * 55
			deposits.append({"id": 10000 + deposits.size(), "resource": rules.resources[i], "pos": Vector2(x, 540 + (i % 2) * 60), "remaining": float(rules.economy.node_capacity)})
	for i in range(5):
		deposits.append({"id": 10000 + deposits.size(), "resource": rules.resources[i], "pos": Vector2(490 + i * 44, 140 + (i % 2) * 55), "remaining": float(rules.economy.node_capacity)})
	rebuild_navigation()
	for side in range(2):
		var index := 0
		for e in entities:
			if e.owner == side and e.kind == "worker":
				command([e.id], "gather", deposits[side * 5 + index % (2 if side == 0 else 5)].id)
				index += 1

func definition(e: Dictionary) -> Dictionary:
	return buildings[e.kind] if e.building else units[e.kind]

func bonus(owner_id: int, stat: String, tags: Array = [], resource: String = "") -> float:
	var result := 1.0
	var applied_groups: Array = []
	for modifier in civilizations[players[owner_id].civilization].bonuses:
		if modifier.stat != stat:
			continue
		if modifier.has("tag") and modifier.tag not in tags:
			continue
		if modifier.has("resource") and modifier.resource != resource:
			continue
		if modifier.has("group"):
			if modifier.group in applied_groups:
				continue
			applied_groups.append(modifier.group)
		result *= modifier.multiplier
	return result

func cost(kind: String, owner_id: int) -> Dictionary:
	var d: Dictionary = buildings[kind] if kind in buildings else units[kind]
	var result: Dictionary = d.cost.duplicate()
	for resource in result:
		result[resource] = ceili(result[resource] * bonus(owner_id, "cost", d.tags))
	return result

func pay(owner_id: int, price: Dictionary) -> bool:
	for resource in price:
		if players[owner_id].resources[resource] < price[resource]:
			return false
	for resource in price:
		players[owner_id].resources[resource] -= price[resource]
	return true

func spawn(kind: String, owner_id: int, position: Vector2, is_building: bool = false) -> Dictionary:
	var d: Dictionary = buildings[kind] if is_building else units[kind]
	var hp: float = d.hp * bonus(owner_id, "hp", d.tags)
	if is_building:
		hp *= modes[mode].building_hp
	var e := {"id": next_id, "kind": kind, "owner": owner_id, "pos": position, "building": is_building, "hp": hp, "max_hp": hp, "action": "idle", "target": -1, "destination": position, "path": [], "repath": 0.0, "cooldown": 0.0, "cargo": 0.0, "cargo_resource": "", "queue": [], "progress": 0.0, "construction": 1.0, "last_hit": -100.0, "stance": "aggressive"}
	next_id += 1
	entities.append(e)
	return e

func find_entity(id: int) -> Dictionary:
	for e in entities:
		if e.id == id and e.hp > 0:
			return e
	return {}

func find_deposit(id: int) -> Dictionary:
	for d in deposits:
		if d.id == id:
			return d
	return {}

func population(owner_id: int, include_queue: bool = true) -> int:
	var total := 0
	for e in entities:
		if e.owner != owner_id or e.hp <= 0:
			continue
		if not e.building:
			total += int(units[e.kind].population)
		elif include_queue:
			for kind in e.queue:
				total += int(units[kind].population)
	return total

func enqueue(building_id: int, kind: String) -> bool:
	var e := find_entity(building_id)
	if e.is_empty() or not e.building or e.construction < 1 or kind not in buildings[e.kind].production:
		return false
	if population(e.owner) + units[kind].population > population_limit:
		message = "Limite populacional atingido, incluindo unidades em produção."
		return false
	if not pay(e.owner, cost(kind, e.owner)):
		message = "Recursos insuficientes."
		return false
	e.queue.append(kind)
	message = "%s adicionado à fila." % units[kind].name
	return true

func can_build(kind: String, pos: Vector2) -> bool:
	var radius: float = buildings[kind].radius
	if not Rect2(48, 48, rules.world.width - 96, rules.world.height - 96).has_point(pos):
		return false
	for e in entities:
		if e.building and e.hp > 0 and pos.distance_to(e.pos) < radius + buildings[e.kind].radius + 28:
			return false
	for d in deposits:
		if pos.distance_to(d.pos) < radius + 42:
			return false
	return true

func build(kind: String, pos: Vector2, worker_id: int) -> bool:
	var worker := find_entity(worker_id)
	if worker.is_empty() or worker.kind != "worker" or not can_build(kind, pos):
		message = "Escolha um terreno livre e um trabalhador."
		return false
	if not pay(worker.owner, cost(kind, worker.owner)):
		message = "Recursos insuficientes para construir."
		return false
	var e := spawn(kind, worker.owner, pos, true)
	e.construction = 0.0
	rebuild_navigation()
	command([worker.id], "build", e.id)
	message = "Construção de %s iniciada." % buildings[kind].name
	return true

func rebuild_navigation() -> void:
	navigation.fill_solid_region(navigation.region, false)
	for e in entities:
		if e.building and e.hp > 0:
			var cell := Vector2i(e.pos / float(rules.world.cell))
			for y in range(-1, 2):
				for x in range(-1, 2):
					var point := cell + Vector2i(x, y)
					if navigation.is_in_boundsv(point):
						navigation.set_point_solid(point)

func walkable(point: Vector2) -> Vector2i:
	var cell := Vector2i(point / float(rules.world.cell))
	cell = cell.clamp(Vector2i.ZERO, navigation.region.size - Vector2i.ONE)
	if not navigation.is_point_solid(cell):
		return cell
	for radius in range(1, 8):
		var closest := cell
		var distance := INF
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				var candidate := cell + Vector2i(x, y)
				if navigation.is_in_boundsv(candidate) and not navigation.is_point_solid(candidate):
					var candidate_distance := navigation.get_point_position(candidate).distance_squared_to(point)
					if candidate_distance < distance:
						distance = candidate_distance
						closest = candidate
		if distance < INF:
			return closest
	return cell

func command(ids: Array, action: String, target: int = -1, destination: Vector2 = Vector2.ZERO) -> void:
	var index := 0
	for id in ids:
		var e := find_entity(id)
		if e.is_empty() or e.building:
			continue
		if action in ["gather", "build"] and e.kind != "worker":
			continue
		e.action = action
		e.target = target
		e.destination = destination + Vector2((index % 5) * 19, (index / 5) * 19) if action == "move" else destination
		e.path = []
		e.repath = 0.0
		index += 1

func move(e: Dictionary, goal: Vector2, delta: float, stop_range: float = 5) -> bool:
	if e.pos.distance_to(goal) <= stop_range:
		e.path = []
		return true
	e.repath -= delta
	if e.path.is_empty() or e.repath <= 0:
		var points := navigation.get_point_path(walkable(e.pos), walkable(goal))
		e.path = Array(points)
		if e.path.size() > 1:
			e.path.pop_front()
		e.repath = 0.8
	if not e.path.is_empty():
		var next: Vector2 = e.path[0]
		var speed: float = units[e.kind].speed * bonus(e.owner, "speed", units[e.kind].tags)
		e.pos = e.pos.move_toward(next, speed * delta)
		if e.pos.distance_to(next) < 2:
			e.path.pop_front()
	return e.pos.distance_to(goal) <= stop_range

func nearest_city(e: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var distance := INF
	for city in entities:
		if city.owner == e.owner and city.kind == "town" and city.hp > 0 and city.construction >= 1:
			var d: float = e.pos.distance_to(city.pos)
			if d < distance:
				distance = d
				best = city
	return best

func moral(e: Dictionary) -> float:
	var sources: Array = []
	for city in entities:
		if city.kind != "town" or city.owner != e.owner or city.hp <= 0 or city.construction < 1:
			continue
		if e.pos.distance_to(city.pos) > rules.moral.radius:
			continue
		var amount: float = rules.moral.base
		for house in entities:
			if house.kind == "house" and house.owner == e.owner and house.hp > 0 and house.construction >= 1 and house.pos.distance_to(city.pos) <= rules.moral.radius:
				amount += rules.moral.per_house
		sources.append({"owner": city.owner, "pos": city.pos, "radius": rules.moral.radius, "effects": {"damage_reduction": amount}})
	return aura_system.sample(e.pos, e.owner, sources, {"damage_reduction": rules.moral.maximum * modes[mode].moral_cap}).get("damage_reduction", 0.0)

func damage(attacker: Dictionary, target: Dictionary) -> float:
	var d: Dictionary = units[attacker.kind]
	var defense: Dictionary = definition(target)
	var multiplier: float = combat.matrix[d.attack][combat.armors.find(defense.armor)]
	for tag in d.get("target_multipliers", {}):
		if tag in defense.tags:
			multiplier *= d.target_multipliers[tag]
	if multiplier <= 0:
		return 0.0
	return maxf(rules.combat.minimum_damage, d.damage * multiplier * (1.0 - moral(target)))

func acquire(e: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_score := INF
	var priorities: Array = units[e.kind].priorities
	for target in entities:
		if target.owner == e.owner or target.hp <= 0:
			continue
		var distance: float = e.pos.distance_to(target.pos)
		if distance > rules.combat.acquire_range:
			continue
		var radius: float = buildings[target.kind].radius + 22 if target.building else 10
		if e.stance == "hold" and distance > units[e.kind].range + radius:
			continue
		var score := distance
		for tag in priorities:
			if tag in definition(target).tags:
				score -= 80.0
		if score < best_score:
			best_score = score
			best = target
	return best

func tick(delta: float) -> void:
	if winner >= 0:
		return
	elapsed += delta
	for effect in effects:
		effect.life -= delta
	effects = effects.filter(func(effect): return effect.life > 0)
	for e in entities.duplicate():
		if e.hp <= 0:
			continue
		if e.building:
			if e.construction >= 1 and not e.queue.is_empty():
				var kind: String = e.queue[0]
				e.progress += delta * bonus(e.owner, "production_speed", units[kind].tags)
				if e.progress >= units[kind].production_time:
					e.progress = 0.0
					e.queue.pop_front()
					var point := walkable(e.pos + Vector2(0, 66))
					spawn(kind, e.owner, navigation.get_point_position(point))
			continue
		e.cooldown = maxf(0, e.cooldown - delta)
		if moral(e) > 0 and elapsed - e.last_hit > rules.moral.out_of_combat_seconds:
			e.hp = minf(e.max_hp, e.hp + rules.moral.heal_per_second * delta)
		match e.action:
			"move":
				if move(e, e.destination, delta, 16):
					e.action = "idle"
			"gather":
				gather_tick(e, delta)
			"build":
				var site := find_entity(e.target)
				if site.is_empty() or site.construction >= 1:
					e.action = "idle"
				elif move(e, site.pos, delta, buildings[site.kind].radius + 36):
					site.construction = minf(1, site.construction + delta / buildings[site.kind].build_time)
			"attack":
				var target := find_entity(e.target)
				if target.is_empty():
					e.action = "idle"
				else:
					attack_tick(e, target, delta)
			"idle":
				if e.kind != "worker" and e.stance != "passive":
					var target := acquire(e)
					if not target.is_empty():
						e.action = "attack"
						e.target = target.id
	var destroyed_building := false
	for e in entities:
		if e.hp <= 0 and e.building:
			destroyed_building = true
	entities = entities.filter(func(e): return e.hp > 0)
	if destroyed_building:
		rebuild_navigation()
	for side in range(2):
		if not entities.any(func(e): return e.owner == side and e.kind == "town"):
			winner = 1 - side
			message = "Vitória! O centro urbano adversário caiu." if winner == 0 else "Derrota. Seu centro urbano foi destruído."
	ai_clock -= delta
	if ai_clock <= 0:
		ai_clock = rules.ai.decision_interval
		ai_tick()

func gather_tick(e: Dictionary, delta: float) -> void:
	var deposit := find_deposit(e.target)
	if deposit.is_empty():
		e.action = "idle"
		return
	if e.cargo >= rules.economy.carry_capacity or (e.cargo > 0 and (deposit.remaining <= 0 or e.cargo_resource != deposit.resource)):
		var city := nearest_city(e)
		if not city.is_empty() and move(e, city.pos, delta, rules.economy.deposit_range):
			players[e.owner].resources[e.cargo_resource] += e.cargo
			e.cargo = 0.0
		return
	if deposit.remaining <= 0:
		e.action = "idle"
		return
	if move(e, deposit.pos, delta, rules.economy.gather_range):
		var amount := minf(deposit.remaining, minf(rules.economy.carry_capacity - e.cargo, rules.economy.gather_per_second * modes[mode].gather * bonus(e.owner, "gather", [], deposit.resource) * delta))
		deposit.remaining -= amount
		e.cargo += amount
		e.cargo_resource = deposit.resource

func attack_tick(e: Dictionary, target: Dictionary, delta: float) -> void:
	var d: Dictionary = units[e.kind]
	var radius: float = buildings[target.kind].radius + 22 if target.building else 10
	if e.pos.distance_to(target.pos) > d.range + radius:
		if e.stance != "hold":
			move(e, target.pos, delta, d.range + radius)
		else:
			e.action = "idle"
		return
	if e.cooldown > 0 or e.stance == "passive":
		return
	e.cooldown = d.cadence
	effects.append({"from": e.pos, "to": target.pos, "life": 0.18, "owner": e.owner})
	if random.randf() <= minf(1, d.accuracy * bonus(e.owner, "accuracy", d.tags)):
		target.hp -= damage(e, target)
		target.last_hit = elapsed

func ai_tick() -> void:
	var player_message := message
	var workers: Array = entities.filter(func(e): return e.owner == 1 and e.kind == "worker")
	for i in range(workers.size()):
		var e: Dictionary = workers[i]
		if e.action == "idle":
			var resource_index := i % 5
			command([e.id], "gather", deposits[5 + resource_index].id)
	for e in entities.duplicate():
		if e.owner != 1 or not e.building or not e.queue.is_empty():
			continue
		if e.kind == "town" and workers.size() < rules.ai.workers_target:
			enqueue(e.id, "worker")
		elif e.kind == "barracks":
			var choices: Array = buildings.barracks.production
			enqueue(e.id, choices[random.randi_range(0, choices.size() - 1)])
	if elapsed >= raid_clock:
		var army: Array = entities.filter(func(e): return e.owner == 1 and not e.building and e.kind != "worker")
		var towns: Array = entities.filter(func(e): return e.owner == 0 and e.kind == "town")
		if army.size() >= rules.ai.squad_size and not towns.is_empty():
			for soldier in army:
				command([soldier.id], "attack", towns[0].id)
				raid_clock = elapsed + rules.ai.attack_interval
	message = player_message
