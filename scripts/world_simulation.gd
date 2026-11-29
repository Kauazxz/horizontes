extends "res://scripts/simulation.gd"
## Full match layer: progression, domains, orders, transport and persistence.

var eras: Array
var technologies: Dictionary
var end_era := 3
var initial_era := 0
var formation := "box"
var sea_navigation := AStarGrid2D.new()
var by_id: Dictionary = {}
var spatial: Dictionary = {}
var aura_sources: Array = []
var aura_valid := false
var bonus_cache: Dictionary = {}
var ai_build_clock := 0.0
var seen: Array = [{}, {}]
var visible_cells: Array = [{}, {}]
var visibility_clock := 0.0
var fog_enabled := false
const MAX_PLAYERS := 8 ## participantes por partida (0.9.4: de 6 para 8)
var performance: Dictionary = {}
var ai_players: Array = [1]
var ai_states: Dictionary = {}
var remote_order: Callable
const Geography=preload("res://scripts/geography.gd")
var terrain_water: Dictionary={}
var land_regions: Dictionary={}
var sea_regions: Dictionary={}
var geography: Dictionary={"kind":"coast"}
var terrain_signature := ""
var route_cache: Dictionary={}

func region_map(grid: AStarGrid2D) -> Dictionary:
	var result: Dictionary={}
	var region_id:=0
	for y in range(grid.region.size.y):
		for x in range(grid.region.size.x):
			var origin:=Vector2i(x,y)
			if grid.is_point_solid(origin) or result.has(origin): continue
			region_id+=1
			var queue: Array[Vector2i]=[origin]
			result[origin]=region_id
			var cursor:=0
			while cursor<queue.size():
				var cell:=queue[cursor]
				cursor+=1
				for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var next: Vector2i=cell+offset
					if grid.is_in_boundsv(next) and not grid.is_point_solid(next) and not result.has(next):
						result[next]=region_id
						queue.append(next)
	return result

func prepare_terrain() -> void:
	var signature:=str([rules.world,geography])
	if signature==terrain_signature: return
	terrain_signature=signature
	terrain_water.clear()
	sea_navigation.region=navigation.region
	sea_navigation.cell_size=navigation.cell_size
	sea_navigation.offset=navigation.offset
	sea_navigation.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	sea_navigation.update()
	sea_navigation.fill_solid_region(sea_navigation.region,true)
	var ground:=AStarGrid2D.new()
	ground.region=navigation.region
	ground.update()
	for y in range(navigation.region.size.y):
		for x in range(navigation.region.size.x):
			var cell:=Vector2i(x,y)
			if is_water(navigation.get_point_position(cell)):
				terrain_water[cell]=true
				sea_navigation.set_point_solid(cell,false)
				ground.set_point_solid(cell,true)
	land_regions=region_map(ground)
	sea_regions=region_map(sea_navigation)

func is_water(point: Vector2) -> bool:
	return Geography.water(geography,point,float(rules.navigation.water_y))

func region_at(point: Vector2,water: bool=false) -> int:
	var valid:=closest_domain(point,water)
	if not valid.is_finite(): return -1
	return (sea_regions if water else land_regions).get(Vector2i(valid/float(rules.world.cell)),-1)

func closest_domain(point: Vector2, water: bool, radius: int=12) -> Vector2:
	var grid: AStarGrid2D=sea_navigation if water else navigation
	var center:=Vector2i(point/float(rules.world.cell)).clamp(Vector2i.ZERO,grid.region.size-Vector2i.ONE)
	var best:=Vector2.INF
	var distance:=INF
	for ring in range(radius+1):
		for y in range(-ring,ring+1):
			for x in range(-ring,ring+1):
				if maxi(absi(x),absi(y))!=ring: continue
				var cell:=center+Vector2i(x,y)
				if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): continue
				var pos:=grid.get_point_position(cell)
				if pos.distance_squared_to(point)<distance:
					distance=pos.distance_squared_to(point)
					best=pos
		if best.is_finite(): return best
	return best

func shore_near(point: Vector2, max_radius: float=3000) -> Vector2:
	if geography.kind=="earth":
		var edge:=Vector2.INF
		var closest:=max_radius*max_radius
		for polygon in geography.polygons:
			for i in range(polygon.size()):
				var candidate:=Geometry2D.get_closest_point_to_segment(point,polygon[i],polygon[(i+1)%polygon.size()])
				if candidate.distance_squared_to(point)<closest:
					closest=candidate.distance_squared_to(point)
					edge=candidate
		if edge.is_finite(): return closest_domain(edge+(point-edge).normalized()*64,false,4)
		return Vector2.INF
	var best:=Vector2.INF
	var distance:=max_radius*max_radius
	for cell in terrain_water:
		var pos:=navigation.get_point_position(cell)
		if pos.distance_squared_to(point)>distance: continue
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var land: Vector2i=cell+offset*2
			if not navigation.is_in_boundsv(land) or navigation.is_point_solid(land): continue
			var candidate:=navigation.get_point_position(land)
			if candidate.distance_squared_to(point)<distance:
				best=candidate
				distance=candidate.distance_squared_to(point)
	return best

func _init() -> void:
	super()
	eras = JSON.parse_string(FileAccess.get_file_as_string("res://data/eras.json"))
	technologies = JSON.parse_string(FileAccess.get_file_as_string("res://data/technologies.json"))

func start(civ: String = "british", limit: int = 200, first: int = 0, last: int = 3, profile: String = "standard", slots: Array = []) -> void:
	if slots.is_empty():
		slots = [{"type":"human", "civilization":civ, "name":"Você"}, {"type":"ai", "civilization":"japanese" if civ == "british" else "british", "name":"IA 1"}]
	slots = slots.slice(0,MAX_PLAYERS)
	if slots.size() == 1:
		slots.append({"type":"ai", "civilization":"japanese", "name":"IA 1"})
	rules.world.width = 7200 if slots.size() > 2 else 4800
	rules.world.height = 5400 if slots.size() > 2 else 3600
	rules.opening.bases = [[720,1800],[4080,1200]]
	if slots.size() > 2:
		rules.opening.bases = []
		for i in range(slots.size()):
			var angle := PI + i * TAU / slots.size()
			rules.opening.bases.append([3600 + cos(angle)*2400, 2800 + sin(angle)*1900])
	initial_era = clampi(first, 0, eras.size() - 1)
	var scale_value: float=rules.get("map_scale",1.0)
	rules.world.width*=scale_value
	rules.world.height*=scale_value
	for base in rules.opening.bases:
		base[0]*=scale_value
		base[1]*=scale_value
	rules.world.cell=24
	if rules.get("map_kind","") in Geography.CLASSIC_KINDS:
		# 0.9.4: o tamanho vem da escolha do jogador, não do número de participantes.
		var extent: Vector2=Geography.SIZES.get(rules.get("map_size","medium"),Geography.SIZES.medium)
		rules.world.width=extent.x
		rules.world.height=extent.y
		rules.world.cell=48 if extent.x>=12000 else 24
	if rules.get("map_kind","")=="earth":
		rules.world.width=Geography.EARTH_SIZE.x
		rules.world.height=Geography.EARTH_SIZE.y
		rules.world.cell=48
	geography=Geography.generate(rules.get("map_kind","coast"),Vector2(rules.world.width,rules.world.height),slots.size(),int(rules.get("map_seed",7319)),rules.opening.bases)
	end_era = clampi(last, initial_era, eras.size() - 1)
	mode = profile if profile in modes else "standard"
	by_id.clear()
	bonus_cache.clear()
	seen = []
	visible_cells = []
	ai_players = []
	ai_states = {}
	visibility_clock = 0
	aura_valid = false
	ai_build_clock = 25
	formation = "box"
	entities.clear()
	deposits.clear()
	effects.clear()
	players.clear()
	next_id = 1
	elapsed = 0
	winner = -1
	ai_clock = 0
	raid_clock = float(rules.ai.first_attack_seconds)
	population_limit = limit if rules.population_limits.any(func(value): return int(value) == limit) else int(rules.balance_population)
	random.seed = int(rules.get("map_seed",7319))
	for i in range(slots.size()):
		var civilization: String = slots[i].get("civilization", "british")
		if civilization not in civilizations: civilization = "british"
		players.append({"civilization": civilization, "name": slots[i].get("name", "Jogador %d" % (i+1)), "type": slots[i].get("type", "ai"), "eliminated": false, "resources": rules.starting_resources.duplicate(true), "era": initial_era, "techs": eras[initial_era].basic_techs.duplicate(), "advance": {}, "research": {}})
		players[i].color_id = clampi(int(slots[i].get("color_id",i)),0,MAX_PLAYERS-1)
		players[i].continent = clampi(int(slots[i].get("continent",i)),0,MAX_PLAYERS-1)
		seen.append({})
		visible_cells.append({})
		if players[i].type == "ai": ai_players.append(i)
		ai_states[i] = {"build":25.0, "raid":float(rules.ai.first_attack_seconds)}
	navigation.region = Rect2i(0, 0, int(rules.world.width / rules.world.cell), int(rules.world.height / rules.world.cell))
	navigation.cell_size = Vector2.ONE * rules.world.cell
	navigation.offset = Vector2.ONE * rules.world.cell / 2
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for owner_id in range(players.size()):
		var base := Vector2(rules.opening.bases[owner_id][0], rules.opening.bases[owner_id][1])
		spawn("town", owner_id, base, true)
		spawn("worker", owner_id, base + Vector2(75, 40))
		for i in range(rules.resources.size()):
			var offset := Vector2(rules.opening.resource_offsets[i][0], rules.opening.resource_offsets[i][1])
			if Geography.modern(geography.kind):
				var reach: float=[200.0,240.0,280.0,310.0,330.0][i]
				offset=Vector2.from_angle(random.randf()*TAU)*reach
				var tries:=0
				while tries<60 and (deposits.any(func(d): return d.pos.distance_to(base+offset)<100) or is_water(base+offset)):
					offset=Vector2.from_angle(random.randf()*TAU)*reach
					tries+=1
			add_deposit(rules.resources[i], base + offset)
	var scatter: int=34 if players.size() == 2 else 90
	if geography.kind=="earth": scatter=1400
	elif geography.kind in Geography.CLASSIC_KINDS: scatter=maxi(40,int(rules.world.width*rules.world.height/1.0e6*2.4*Geography.RICHNESS.get(geography.kind,1.0)))
	for i in range(scatter):
		# Os mapas antigos tinham uma faixa de mar no topo; os novos usam o mapa inteiro.
		var point := Vector2(random.randf_range(260, rules.world.width - 260), random.randf_range(240.0 if Geography.modern(geography.kind) else 580.0, rules.world.height - 240))
		if entities.any(func(e): return e.kind == "town" and point.distance_to(e.pos) < 550):
			continue
		if Geography.modern(geography.kind) and (is_water(point) or deposits.any(func(d): return d.pos.distance_to(point)<145)): continue
		add_deposit(rules.resources[i % 5], point)
	deposits=deposits.filter(func(d): return not is_water(d.pos))
	for x in range(300, int(rules.world.width), 650):
		if is_water(Vector2(x,135)): add_deposit("comida", Vector2(x, 135), "fish")
	if geography.kind!="coast":
		for i in range(120):
			var point:=Vector2(random.randf_range(80,rules.world.width-80),random.randf_range(80,rules.world.height-80))
			if is_water(point): add_deposit("comida",point,"fish")
	for i in range(deposits.size()): deposits[i].id=10000+i
	fog_enabled = true
	message = "Seu povo começa com uma cabana e um trabalhador. Selecione-o para coletar comida."
	rebuild_navigation()
	rebuild_spatial()
	update_visibility()

func add_deposit(resource: String, pos: Vector2, source: String = "") -> void:
	var node := {"id": 10000 + deposits.size(), "resource": resource, "pos": pos, "remaining": float(rules.economy.node_capacity)}
	if source != "":
		node.source = source
	deposits.append(node)

func spawn(kind: String, owner_id: int, position: Vector2, is_building: bool = false) -> Dictionary:
	var e := super.spawn(kind, owner_id, position, is_building)
	e.merge({"visual_era": int(players[owner_id].get("era", initial_era)), "anchor": position, "order": "idle", "order_target": -1, "order_point": position, "patrol_origin": position, "patrol_out": true, "upgrade": {}, "aboard": -1, "passengers": [], "mission": 0.0, "service": 0.0, "base": -1, "mission_order": {}})
	e.sense = float(e.id % 8) * 0.03
	if is_building and "fortification" in definition(e).tags:
		e.max_hp *= modes[mode].fortification_hp
		e.hp = e.max_hp
	by_id[e.id] = e
	aura_valid = false
	return e

func find_entity(id: int) -> Dictionary:
	var e: Dictionary = by_id.get(id, {})
	return e if not e.is_empty() and e.hp > 0 else {}

func bonus(owner_id: int, stat: String, tags: Array = [], resource: String = "") -> float:
	var key := str([owner_id, stat, tags, resource])
	if bonus_cache.has(key):
		return bonus_cache[key]
	var value := super.bonus(owner_id, stat, tags, resource)
	for tech in players[owner_id].get("techs", []):
		for effect in technologies[tech].effects:
			if effect.stat == stat and (not effect.has("tag") or effect.tag in tags):
				value *= effect.multiplier
	bonus_cache[key] = value
	return value

func available_units(building: Dictionary) -> Array:
	var result: Array = []
	var era: int = players[building.owner].era
	for kind in buildings[building.kind].production:
		if units[kind].era <= era and units[kind].retire_era > era:
			result.append(kind)
	return result

func enqueue(building_id: int, kind: String) -> bool:
	if remote_order.is_valid(): return remote_order.call("enqueue", [building_id, kind])
	var e := find_entity(building_id)
	if e.is_empty() or not e.building or kind not in available_units(e):
		message = "Esta unidade não está disponível na era atual."
		return false
	return super.enqueue(building_id, kind)

func scaled_cost(price: Dictionary, multiplier: float) -> Dictionary:
	var result: Dictionary = {}
	for resource in price:
		result[resource] = ceili(price[resource] * multiplier)
	return result

func advance_reason(owner_id: int) -> String:
	var p: Dictionary = players[owner_id]
	if p.era >= end_era:
		return "Era final da partida alcançada."
	if not p.advance.is_empty():
		return "Avanço já está em pesquisa."
	var has_city := false
	var relevant: Dictionary = {}
	for e in entities:
		if e.owner != owner_id or not e.building or e.hp <= 0 or e.construction < 1:
			continue
		if "city" in definition(e).tags:
			has_city = true
		if buildings[e.kind].get("advance_relevant", false) and e.visual_era == p.era:
			relevant[e.kind] = true
	if not has_city:
		return "Construa um centro urbano."
	if relevant.size() < rules.advance.required_relevant_buildings:
		return "Exige dois tipos de edifícios relevantes além da cidade (ex.: quartel e oficina)."
	return ""

func advance_era(owner_id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("advance", [])
	message = advance_reason(owner_id)
	if message != "":
		return false
	var p: Dictionary = players[owner_id]
	var next: Dictionary = eras[p.era + 1]
	if not pay(owner_id, scaled_cost(next.cost, modes[mode].advance_cost)):
		message = "Recursos insuficientes para avançar."
		return false
	p.advance = {"remaining": next.time * modes[mode].research_time, "total": next.time * modes[mode].research_time}
	message = "Pesquisa de avanço iniciada. O exército existente será preservado."
	return true

func available_techs(building: Dictionary) -> Array:
	var result: Array = []
	var p: Dictionary = players[building.owner]
	for id in technologies:
		var t: Dictionary = technologies[id]
		if t.building != building.kind or t.era > p.era or id in p.techs:
			continue
		if not t.get("requires", []).all(func(required): return required in p.techs):
			continue
		result.append(id)
	return result

func research(building_id: int, technology: String) -> bool:
	if remote_order.is_valid(): return remote_order.call("research", [building_id, technology])
	var e := find_entity(building_id)
	if e.is_empty() or not e.building or e.construction < 1 or technology not in available_techs(e):
		return false
	var p: Dictionary = players[e.owner]
	if not p.research.is_empty():
		message = "Uma tecnologia já está em pesquisa."
		return false
	var t: Dictionary = technologies[technology]
	if not pay(e.owner, scaled_cost(t.cost, modes[mode].research_cost)):
		message = "Recursos insuficientes para pesquisar."
		return false
	p.research = {"id": technology, "building": e.id, "remaining": t.time * modes[mode].research_time, "total": t.time * modes[mode].research_time}
	message = "Pesquisa iniciada: " + t.name
	return true

func upgrade_target(e: Dictionary) -> String:
	if e.building or not e.upgrade.is_empty() or e.aboard >= 0:
		return ""
	var id: String = units[e.kind].get("upgrade_to", "")
	if id == "" or units[id].era > players[e.owner].era:
		return ""
	return id

func modernize(id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("modernize", [id])
	var e := find_entity(id)
	if e.is_empty():
		return false
	var target := upgrade_target(e)
	if target == "":
		message = "Esta linha não possui modernização compatível disponível."
		return false
	var extra: int = int(units[target].population - units[e.kind].population)
	if population(e.owner) + extra > population_limit:
		return false
	if not pay(e.owner, scaled_cost(cost(target, e.owner), rules.modernization.cost_fraction)):
		message = "Recursos insuficientes para modernizar."
		return false
	e.upgrade = {"target": target, "remaining": float(rules.modernization.seconds), "extra_population": maxi(extra, 0)}
	e.action = "idle"
	e.order = "idle"
	message = "Modernização paga iniciada. Tecnologias pesquisadas serão mantidas."
	return true

func population(owner_id: int, include_queue: bool = true) -> int:
	var total := super.population(owner_id, include_queue)
	for e in entities:
		if e.owner == owner_id and e.hp > 0 and not e.get("upgrade", {}).is_empty():
			total += int(e.upgrade.extra_population)
	return total

func change_unit(e: Dictionary, kind: String) -> void:
	var fraction: float = e.hp / e.max_hp
	e.kind = kind
	e.max_hp = units[kind].hp * bonus(e.owner, "hp", units[kind].tags)
	e.hp = e.max_hp * fraction
	e.visual_era = units[kind].era
	e.upgrade = {}
	e.action = "idle"
	e.path = []

func progression_tick(delta: float) -> void:
	for owner_id in range(players.size()):
		var p: Dictionary = players[owner_id]
		if p.get("eliminated", false): continue
		if not p.advance.is_empty():
			p.advance.remaining -= delta
			if p.advance.remaining <= 0:
				p.era += 1
				p.advance = {}
				for e in entities:
					if e.owner == owner_id and (e.building or e.kind == "worker"):
						e.visual_era = p.era
				if owner_id == 0:
					message = "Você alcançou a " + eras[p.era].name + ". Novas unidades e tecnologias disponíveis."
		if not p.research.is_empty():
			var laboratory := find_entity(p.research.building)
			if laboratory.is_empty():
				p.research = {}
				continue
			p.research.remaining -= delta
			if p.research.remaining <= 0:
				p.techs.append(p.research.id)
				p.research = {}
				bonus_cache.clear()

func can_build(kind: String, pos: Vector2) -> bool:
	if kind not in buildings or pos.y < rules.navigation.water_y + buildings[kind].radius:
		return false
	if buildings[kind].get("shore", false) and absf(pos.y - (rules.navigation.water_y + 36)) > 12:
		return false
	return super.can_build(kind, pos)

func build(kind: String, pos: Vector2, worker_id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("build", [kind, pos, worker_id])
	var e := find_entity(worker_id)
	if e.is_empty() or kind not in buildings or buildings[kind].era > players[e.owner].era:
		message = "Construção indisponível nesta era."
		return false
	return super.build(kind, pos, worker_id)

func rebuild_navigation() -> void:
	route_cache.clear()
	super.rebuild_navigation()
	var sea_rows := int(rules.navigation.water_y / rules.world.cell)
	navigation.fill_solid_region(Rect2i(0, 0, navigation.region.size.x, sea_rows), true)
	sea_navigation.region = navigation.region
	sea_navigation.cell_size = navigation.cell_size
	sea_navigation.offset = navigation.offset
	sea_navigation.update()
	sea_navigation.fill_solid_region(Rect2i(0, sea_rows, navigation.region.size.x, navigation.region.size.y - sea_rows), true)
	aura_valid = false

func domain(e: Dictionary) -> String:
	return "building" if e.building else units[e.kind].domain

func move(e: Dictionary, goal: Vector2, delta: float, stop_range: float = 5) -> bool:
	var d := domain(e)
	if d == "air":
		goal = goal.clamp(Vector2(16, 16), Vector2(rules.world.width - 16, rules.world.height - 16))
		var speed: float = units[e.kind].speed * bonus(e.owner, "speed", units[e.kind].tags)
		e.pos = e.pos.move_toward(goal, speed * delta)
		return e.pos.distance_to(goal) <= stop_range
	if e.pos.distance_to(goal)<=maxf(stop_range,18):
		e.path=[]
		return true
	var grid: AStarGrid2D=sea_navigation if d=="sea" else navigation
	e.repath-=delta
	var changed: bool=e.get("path_goal",Vector2.INF).distance_to(goal)>24
	if changed or (e.path.is_empty() and e.repath<=0):
		var start:=closest_domain(e.pos,d=="sea")
		var end:=closest_domain(goal,d=="sea")
		e.path=[]
		e.path_goal=goal
		e.repath=2.0
		if not start.is_finite() or not end.is_finite(): return false
		var a:=Vector2i(start/float(rules.world.cell))
		var b:=Vector2i(end/float(rules.world.cell))
		var regions: Dictionary=sea_regions if d=="sea" else land_regions
		if regions.get(a,-1)!=regions.get(b,-2):
			e.blocked="Destino separado por água ou obstáculos."
			return false
		var route_key: String=str([d,a,b])
		if not route_cache.has(route_key):
			if route_cache.size()>=512: route_cache.clear()
			route_cache[route_key]=Array(grid.get_point_path(a,b))
		e.path=route_cache[route_key].duplicate()
		if e.path.size()>1: e.path.pop_front()
		e.blocked="Sem caminho até o destino." if e.path.is_empty() else ""
	if not e.path.is_empty():
		var next: Vector2=e.path[0]
		var speed: float=units[e.kind].speed*bonus(e.owner,"speed",units[e.kind].tags)
		e.pos=e.pos.move_toward(next,speed*delta)
		if e.pos.distance_to(next)<2: e.path.pop_front()
	# A coarse world grid must still reach the exact resource interaction point.
	# Otherwise a worker can stop at its cell centre, outside the 22-unit gather radius.
	if e.path.is_empty() and e.pos.distance_to(goal)<=maxf(stop_range,18)+float(rules.world.cell)*1.5:
		var speed: float=units[e.kind].speed*bonus(e.owner,"speed",units[e.kind].tags)
		var next: Vector2=e.pos.move_toward(goal,speed*delta)
		var cell:=Vector2i(next/float(rules.world.cell))
		if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell) and is_water(next)==(d=="sea"):
			e.pos=next
	return e.pos.distance_to(goal)<=maxf(stop_range,18)

func formation_offset(index: int, count: int, shape: String) -> Vector2:
	var spacing: float = rules.navigation.formation_spacing
	var columns := maxi(1, ceili(sqrt(count)))
	match shape:
		"line": return Vector2(0, (index - (count - 1) / 2.0) * spacing)
		"column": return Vector2((index - (count - 1) / 2.0) * spacing, 0)
		"wedge": return Vector2(-ceili(index / 2.0) * spacing, ceili(index / 2.0) * spacing * (-1 if index % 2 == 0 else 1))
		"spread": return Vector2(index % columns - (columns - 1) / 2.0, index / columns - (columns - 1) / 2.0) * spacing * 1.8
	return Vector2(index % columns - (columns - 1) / 2.0, index / columns - (columns - 1) / 2.0) * spacing

func command(ids: Array, action: String, target: int = -1, destination: Vector2 = Vector2.ZERO) -> void:
	if remote_order.is_valid():
		remote_order.call("command", [ids, action, target, destination, formation])
		return
	var index := 0
	for id in ids:
		var e := find_entity(id)
		if e.is_empty() or e.building or e.aboard >= 0 or not e.upgrade.is_empty():
			continue
		if action == "gather" and e.kind not in ["worker", "fishing_boat"]:
			continue
		if action == "build" and e.kind != "worker":
			continue
		if domain(e) == "air" and e.action in ["return", "service"]:
			continue
		e.order = action
		e.order_target = target
		e.order_point = destination + formation_offset(index, ids.size(), formation) if action in ["move", "attack_move", "patrol"] else destination
		e.destination = e.order_point
		e.anchor = e.pos
		e.patrol_origin = e.pos
		e.patrol_out = true
		e.target = target
		e.action = action
		e.path = []
		e.repath = 0
		index += 1

func set_stance(ids: Array, stance: String) -> void:
	if remote_order.is_valid():
		remote_order.call("stance", [ids, stance])
		return
	if stance not in rules.stance_names: return
	for id in ids:
		var e := find_entity(id)
		if not e.is_empty() and not e.building:
			e.stance = stance
			e.anchor = e.pos

func snapshot_for(viewer: int) -> Dictionary:
	# Each recipient sees their own civilization as owner zero in the local UI.
	var order: Array = range(players.size())
	order[0] = viewer
	order[viewer] = 0
	var state := {"players":[], "entities":[], "deposits":deposits, "seen":[], "visible":[], "bases":[], "world":rules.world, "elapsed":elapsed, "winner":winner, "initial":initial_era, "end":end_era, "limit":population_limit, "mode":mode, "fog":fog_enabled}
	for side in order:
		state.players.append(players[side].duplicate(true))
		state.seen.append(seen[side].duplicate() if side == viewer else {})
		state.visible.append(visible_cells[side].duplicate() if side == viewer else {})
		state.bases.append(rules.opening.bases[side])
	for e in entities:
		if not is_visible(e, viewer): continue
		var copy: Dictionary = e.duplicate(true)
		copy.owner = order.find(e.owner)
		copy.path = []
		state.entities.append(copy)
	if winner >= 0: state.winner = order.find(winner)
	return state

func apply_snapshot(state: Dictionary, first: bool = false) -> void:
	players = state.players
	entities = state.entities
	deposits = state.deposits
	seen = state.seen
	visible_cells = state.visible
	rules.world = state.world
	rules.opening.bases = state.bases
	elapsed = state.elapsed
	winner = state.winner
	initial_era = state.initial
	end_era = state.end
	population_limit = state.limit
	mode = state.mode
	fog_enabled = state.fog
	by_id.clear()
	for e in entities: by_id[e.id] = e
	bonus_cache.clear()
	aura_valid = false
	if first:
		navigation.region = Rect2i(0, 0, int(rules.world.width / rules.world.cell), int(rules.world.height / rules.world.cell))
		navigation.cell_size = Vector2.ONE * rules.world.cell
		navigation.offset = Vector2.ONE * rules.world.cell / 2
		navigation.update()
		rebuild_navigation()
		rebuild_spatial()
		message = "Partida conectada. Selecione seu trabalhador para coletar comida."

func nearest_city(e: Dictionary) -> Dictionary:
	if domain(e) != "sea":
		return super.nearest_city(e)
	var best: Dictionary = {}
	var distance := INF
	for candidate in entities:
		if candidate.kind == "dock" and candidate.owner == e.owner and candidate.hp > 0 and candidate.construction >= 1:
			var d: float = e.pos.distance_to(candidate.pos)
			if d < distance:
				distance = d
				best = candidate
	return best

func gather_tick(e: Dictionary, delta: float) -> void:
	var deposit := find_deposit(e.target)
	if deposit.is_empty() or (deposit.get("source", "land") == "fish") != (domain(e) == "sea"):
		e.action = "idle"
		e.order = "idle"
		return
	var capacity: float = rules.economy.fish_carry_capacity if domain(e) == "sea" else rules.economy.carry_capacity
	if e.cargo >= capacity or (e.cargo > 0 and (deposit.remaining <= 0 or e.cargo_resource != deposit.resource)):
		var city := nearest_city(e)
		if not city.is_empty():
			var goal: Vector2 = city.pos
			if domain(e) == "sea":
				goal.y = rules.navigation.ship_spawn_y
			if move(e, goal, delta, rules.economy.deposit_range):
				players[e.owner].resources[e.cargo_resource] += e.cargo
				e.cargo = 0
		return
	if deposit.remaining <= 0:
		var candidates: Array = deposits.filter(func(d): return d.remaining > 0 and d.resource == deposit.resource and d.get("source", "land") == deposit.get("source", "land"))
		if candidates.is_empty():
			e.action = "idle"
		else:
			candidates.sort_custom(func(a, b): return a.pos.distance_squared_to(e.pos) < b.pos.distance_squared_to(e.pos))
			e.target = candidates[0].id
		return
	var offset := Vector2.from_angle(float(e.id % 8) * TAU / 8.0) * 20
	var goal: Vector2 = deposit.pos + offset
	if move(e, goal, delta, 22):
		var source: String = deposit.get("source", deposit.resource)
		var rate: float = rules.economy.fish_per_second if source == "fish" else rules.economy.gather_per_second
		var amount := minf(deposit.remaining, minf(capacity - e.cargo, rate * modes[mode].gather * bonus(e.owner, "gather", [], source) * delta))
		deposit.remaining -= amount
		e.cargo += amount
		e.cargo_resource = deposit.resource

func rebuild_spatial() -> void:
	spatial.clear()
	var cell: float = rules.navigation.spatial_cell
	for e in entities:
		if e.hp <= 0 or e.aboard >= 0:
			continue
		var key := Vector2i(e.pos / cell)
		if not spatial.has(key):
			spatial[key] = []
		spatial[key].append(e)

func nearby(pos: Vector2, radius: float) -> Array:
	var result: Array = []
	var cell: float = rules.navigation.spatial_cell
	var from := Vector2i((pos - Vector2.ONE * radius) / cell)
	var to := Vector2i((pos + Vector2.ONE * radius) / cell)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			for e in spatial.get(Vector2i(x, y), []):
				if e.hp > 0 and e.aboard < 0 and e.pos.distance_squared_to(pos) <= radius * radius:
					result.append(e)
	return result

func can_target(attacker: Dictionary, target: Dictionary) -> bool:
	if players[attacker.owner].get("eliminated", false) or players[target.owner].get("eliminated", false): return false
	if target.hp <= 0 or attacker.owner == target.owner or target.aboard >= 0 or attacker.aboard >= 0:
		return false
	if fog_enabled and not is_visible(target, attacker.owner):
		return false
	var d := definition(attacker)
	if domain(target) not in d.get("targets", []):
		return false
	if not d.has("attack") or d.get("damage", 0) <= 0 or combat.matrix[d.attack][combat.armors.find(definition(target).armor)] <= 0:
		return false
	if definition(target).get("submerged", false):
		return sonar_detects(target, attacker.owner)
	return true

func sonar_detects(target: Dictionary, viewer: int) -> bool:
	return entities.any(func(ally): return ally.owner == viewer and ally.hp > 0 and ally.aboard < 0 and definition(ally).get("sonar", 0) > 0 and ally.pos.distance_to(target.pos) <= definition(ally).sonar)

func acquire(e: Dictionary) -> Dictionary:
	var d := definition(e)
	var search: float = maxf(rules.combat.acquire_range, d.get("range", 0))
	var best: Dictionary = {}
	var score := INF
	for target in nearby(e.pos, search):
		if not can_target(e, target):
			continue
		var distance: float = e.pos.distance_to(target.pos)
		if e.stance == "hold" and distance > d.range + 10:
			continue
		if e.stance == "defensive" and target.pos.distance_to(e.anchor) > rules.navigation.defense_leash:
			continue
		for tag in d.get("priorities", []):
			if tag in definition(target).tags:
				distance -= 65
		if distance < score:
			score = distance
			best = target
	return best

func refresh_auras() -> void:
	aura_sources.clear()
	for city in entities:
		if city.kind != "town" or city.hp <= 0 or city.construction < 1:
			continue
		var amount: float = rules.moral.base
		for house in entities:
			if house.kind == "house" and house.owner == city.owner and house.hp > 0 and house.construction >= 1 and house.pos.distance_to(city.pos) <= rules.moral.radius:
				amount += rules.moral.per_house
		aura_sources.append({"owner": city.owner, "pos": city.pos, "radius": rules.moral.radius, "effects": {"damage_reduction": amount}})
	aura_valid = true

func moral(e: Dictionary) -> float:
	if not aura_valid:
		refresh_auras()
	return aura_system.sample(e.pos, e.owner, aura_sources, {"damage_reduction": rules.moral.maximum * modes[mode].moral_cap}).get("damage_reduction", 0.0)

func damage(attacker: Dictionary, target: Dictionary) -> float:
	var d := definition(attacker)
	var defense := definition(target)
	var multiplier: float = combat.matrix[d.attack][combat.armors.find(defense.armor)]
	for tag in d.get("target_multipliers", {}):
		if tag in defense.tags:
			multiplier *= d.target_multipliers[tag]
	if multiplier <= 0:
		return 0
	return maxf(rules.combat.minimum_damage, d.damage * multiplier * bonus(attacker.owner, "damage", d.tags) * bonus(target.owner, "received_damage", defense.tags) * (1 - moral(target)))

func attack_tick(e: Dictionary, target: Dictionary, delta: float) -> void:
	if not can_target(e, target) or e.stance == "passive":
		resume_order(e)
		return
	var d := definition(e)
	var radius: float = buildings[target.kind].radius + 22 if target.building else 10
	if e.stance == "defensive" and target.pos.distance_to(e.anchor) > rules.navigation.defense_leash:
		e.action = "move"
		e.destination = e.anchor
		return
	if e.pos.distance_to(target.pos) > d.range + radius:
		if not e.building and e.stance != "hold":
			move(e, target.pos, delta, d.range + radius)
		else:
			resume_order(e)
		return
	if e.cooldown > 0:
		return
	e.cooldown = d.cadence
	effects.append({"from": e.pos, "to": target.pos, "life": 0.22, "owner": e.owner,"at":elapsed,"attack":d.attack,"damage":d.damage,"from_height":4.3 if domain(e)=="air" else 1.0,"to_height":4.3 if domain(target)=="air" else 1.0})
	if random.randf() > minf(1, d.accuracy * bonus(e.owner, "accuracy", d.tags)):
		return
	var victims: Array = [target]
	if d.aoe > 0:
		victims = nearby(target.pos, d.aoe)
	for victim in victims:
		if can_target(e, victim):
			victim.hp -= damage(e, victim)
			victim.last_hit = elapsed

func resume_order(e: Dictionary) -> void:
	if e.order in ["attack_move", "patrol", "escort", "explore"]:
		e.action = e.order
		e.target = e.order_target
	else:
		e.action = "idle"

func base_for(e: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var distance := INF
	for base in entities:
		if base.owner != e.owner or base.hp <= 0 or base.construction < 1 or not definition(base).get("air_base", false):
			continue
		var d: float = e.pos.distance_to(base.pos)
		if d < distance:
			distance = d
			result = base
	return result

func aircraft_tick(e: Dictionary, delta: float) -> bool:
	var base := base_for(e)
	if e.action == "service":
		base = find_entity(e.base)
		if base.is_empty() or base.owner != e.owner or not definition(base).get("air_base", false):
			e.action = "return"
			return true
		e.pos = base.pos
		e.service -= delta
		e.hp = minf(e.max_hp, e.hp + e.max_hp / units[e.kind].service_seconds * delta)
		if e.service <= 0:
			e.mission = 0
			e.cooldown = 0
			e.action = "idle"
			e.order = "idle"
		return true
	# Idle aircraft at a base are parked; airborne loitering consumes autonomy.
	if not base.is_empty() and e.action == "idle" and e.pos.distance_to(base.pos) < 24:
		e.mission = 0
		return false
	e.mission += delta
	var return_time: float = e.pos.distance_to(base.pos) / units[e.kind].speed + 2 if not base.is_empty() else 0
	if e.mission >= definition(e).mission_seconds - return_time and e.action != "return":
		e.action = "return"
	if e.action == "return":
		if not base.is_empty() and move(e, base.pos, delta, 20):
			e.action = "service"
			e.service = units[e.kind].service_seconds
			e.base = base.id
		elif e.mission > definition(e).mission_seconds:
			e.hp = 0
		return true
	return false

func embark(unit_id: int, transport_id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("embark", [unit_id, transport_id])
	var e := find_entity(unit_id)
	var ship := find_entity(transport_id)
	if e.is_empty() or ship.is_empty() or domain(e) != "land" or e.owner != ship.owner or e.aboard >= 0 or not definition(ship).has("transport_capacity"):
		return false
	var used := 0
	for id in ship.passengers:
		var passenger := find_entity(id)
		if not passenger.is_empty():
			used += int(units[passenger.kind].population)
	if used + units[e.kind].population > units[ship.kind].transport_capacity:
		message = "Transporte sem espaço."
		return false
	e.action = "embark"
	e.target = ship.id
	e.order = "embark"
	return true

func unload(ship_id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("unload", [ship_id])
	var ship := find_entity(ship_id)
	if ship.is_empty() or ship.pos.y < rules.navigation.water_y - 40:
		message = "Aproxime o transporte da costa para desembarcar."
		return false
	for id in ship.passengers:
		var e := find_entity(id)
		if not e.is_empty():
			e.aboard = -1
			e.pos = navigation.get_point_position(walkable(Vector2(ship.pos.x, rules.navigation.water_y + 35)))
			e.action = "idle"
			e.order = "idle"
	ship.passengers.clear()
	return true

func tick(delta: float) -> void:
	if winner != -1:
		return
	var phase_start := Time.get_ticks_usec()
	elapsed += delta
	progression_tick(delta)
	rebuild_spatial()
	visibility_clock -= delta
	if fog_enabled and visibility_clock <= 0:
		update_visibility()
		visibility_clock = 0.4
	aura_valid = false
	refresh_auras()
	performance.preparation = Time.get_ticks_usec() - phase_start
	phase_start = Time.get_ticks_usec()
	for effect in effects:
		effect.life -= delta
	effects = effects.filter(func(effect): return effect.life > 0)
	for e in entities.duplicate():
		if e.hp <= 0 or e.aboard >= 0 or players[e.owner].get("eliminated", false):
			continue
		e.cooldown = e.cooldown - delta
		# Resíduo de ponto flutuante não pode custar um passo inteiro de espera.
		if e.cooldown < 0.0001: e.cooldown = 0.0
		if e.building:
			building_tick(e, delta)
			continue
		if not e.upgrade.is_empty():
			e.upgrade.remaining -= delta
			if e.upgrade.remaining <= 0:
				change_unit(e, e.upgrade.target)
			continue
		if domain(e) == "air" and aircraft_tick(e, delta):
			continue
		if e.hp<e.max_hp and elapsed - e.last_hit > rules.moral.out_of_combat_seconds and moral(e)>0:
			e.hp = minf(e.max_hp, e.hp + rules.moral.heal_per_second * delta)
		e.sense = e.get("sense", 0.0) - delta
		if e.sense <= 0 and e.action in ["idle", "attack_move", "patrol", "escort", "explore"] and e.stance != "passive" and units[e.kind].damage > 0 and e.kind != "worker":
			e.sense = 0.24
			var enemy := acquire(e)
			if not enemy.is_empty():
				e.action = "attack"
				e.target = enemy.id
		unit_tick(e, delta)
	performance.orders = Time.get_ticks_usec() - phase_start
	phase_start = Time.get_ticks_usec()
	separate_units(delta)
	performance.separation = Time.get_ticks_usec() - phase_start
	var dead_building := false
	for e in entities:
		if e.hp <= 0:
			entity_died(e)
			by_id.erase(e.id)
			dead_building = dead_building or e.building
			for id in e.passengers:
				var passenger := find_entity(id)
				if not passenger.is_empty():
					passenger.hp = 0
	entities = entities.filter(func(e): return e.hp > 0)
	if dead_building:
		rebuild_navigation()
	check_victory()
	ai_clock -= delta
	if ai_clock <= 0:
		ai_clock = rules.ai.decision_interval
		for side in ai_players:
			if not players[side].get("eliminated", false): ai_tick(side)

func entity_died(_e: Dictionary) -> void:
	pass

func check_victory() -> void:
	var survivors: Array = []
	for side in range(players.size()):
		if not entities.any(func(e): return e.owner == side and e.kind == "town"):
			players[side].eliminated = true
		if not players[side].get("eliminated", false): survivors.append(side)
	if survivors.size() == 1:
		winner = survivors[0]
		message = "Vitória! As cidades adversárias caíram." if winner == 0 else "Derrota. Suas cidades foram destruídas."
	elif survivors.is_empty():
		winner = -2
		message = "Empate. Todas as cidades foram destruídas."

func building_tick(e: Dictionary, delta: float) -> void:
	if e.construction < 1:
		return
	if definition(e).has("damage"):
		var enemy := acquire(e)
		if not enemy.is_empty():
			attack_tick(e, enemy, delta)
	if e.queue.is_empty():
		return
	var kind: String = e.queue[0]
	e.progress += delta * bonus(e.owner, "production_speed", units[kind].tags)
	if e.progress >= units[kind].production_time:
		e.progress = 0
		e.queue.pop_front()
		var pos: Vector2 = navigation.get_point_position(walkable(e.pos + Vector2(0, 66)))
		if units[kind].domain == "sea":
			pos = Vector2(e.pos.x, rules.navigation.ship_spawn_y)
		elif units[kind].domain == "air":
			pos = e.pos
		spawn(kind, e.owner, pos)

func unit_tick(e: Dictionary, delta: float) -> void:
	match e.action:
		"move", "attack_move":
			if move(e, e.destination, delta, 18):
				e.action = "idle"
				e.order = "idle"
				e.anchor = e.pos
		"gather": gather_tick(e, delta)
		"build":
			var site := find_entity(e.target)
			if site.is_empty() or site.construction >= 1:
				e.action = "idle"
			elif move(e, site.pos, delta, buildings[site.kind].radius + 36):
				site.construction = minf(1, site.construction + delta / buildings[site.kind].build_time)
				aura_valid = false
		"attack":
			var target := find_entity(e.target)
			if target.is_empty():
				resume_order(e)
			else:
				attack_tick(e, target, delta)
		"patrol":
			var point: Vector2 = e.order_point if e.patrol_out else e.patrol_origin
			if move(e, point, delta, 20):
				e.patrol_out = not e.patrol_out
		"escort":
			var ally := find_entity(e.order_target)
			if ally.is_empty() or ally.owner != e.owner:
				e.action = "idle"
			else:
				move(e, ally.pos + Vector2(-28, 24), delta, 45)
		"explore":
			if e.pos.distance_to(e.destination) < 25:
				var y := random.randf_range(rules.navigation.water_y + 60, rules.world.height - 60) if domain(e) == "land" else random.randf_range(24, rules.navigation.water_y - 24 if domain(e) == "sea" else rules.world.height - 60)
				e.destination = Vector2(random.randf_range(60, rules.world.width - 60), y)
			move(e, e.destination, delta, 20)
		"embark":
			var ship := find_entity(e.target)
			if ship.is_empty():
				e.action = "idle"
			elif e.pos.distance_to(ship.pos) < 80:
				var used := 0
				for id in ship.passengers:
					used += int(units[find_entity(id).kind].population)
				if used + units[e.kind].population <= units[ship.kind].transport_capacity:
					e.aboard = ship.id
					ship.passengers.append(e.id)
				else:
					e.action = "idle"
			else:
				move(e, Vector2(ship.pos.x, rules.navigation.water_y + 26), delta, 18)

func separate_units(delta: float) -> void:
	var radius: float = rules.navigation.separation_radius
	var buckets: Dictionary = {}
	var pushes: Dictionary = {}
	var movable: Array = []
	for e in entities:
		if e.building or e.aboard >= 0 or e.action == "service":
			continue
		movable.append(e)
		var cell := Vector2i(e.pos / radius)
		if not buckets.has(cell):
			buckets[cell] = []
		buckets[cell].append(e)
		pushes[e.id] = Vector2.ZERO
	for e in movable:
		var cell := Vector2i(e.pos / radius)
		for y in range(-1, 2):
			for x in range(-1, 2):
				for other in buckets.get(cell + Vector2i(x, y), []):
					if other.id <= e.id or units[other.kind].domain != units[e.kind].domain:
						continue
					var offset: Vector2 = e.pos - other.pos
					if offset.length_squared() >= radius * radius:
						continue
					if offset.length_squared() < 0.01:
						offset = Vector2.from_angle(float(e.id) * 2.4)
					var push := offset.normalized() * (1 - offset.length() / radius)
					pushes[e.id] += push
					pushes[other.id] -= push
	for e in movable:
		var candidate: Vector2 = e.pos + pushes[e.id].limit_length() * rules.navigation.separation_speed * delta
		candidate = candidate.clamp(Vector2(12, 12), Vector2(rules.world.width - 12, rules.world.height - 12))
		if domain(e) in ["land","sea"]:
			var grid: AStarGrid2D=sea_navigation if domain(e)=="sea" else navigation
			var cell := Vector2i(candidate / float(rules.world.cell))
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
				continue
		e.pos = candidate

func ai_tick(owner_id: int = 1) -> void:
	var original_clocks := Vector2(ai_build_clock, raid_clock)
	if owner_id != 1:
		ai_build_clock = ai_states[owner_id].build
		raid_clock = ai_states[owner_id].raid
	var saved_message := message
	var workers: Array = entities.filter(func(e): return e.owner == owner_id and e.kind == "worker")
	var own: Array = entities.filter(func(e): return e.owner == owner_id and e.building and e.construction >= 1)
	var choices: Array = ["barracks", "workshop", "house", "stable", "academy", "factory", "airport", "tower", "dock"]
	if elapsed > rules.ai.expansion_after and entities.filter(func(e): return e.owner == owner_id and e.kind == "town").size() < 2:
		choices.insert(4, "town")
	var infrastructure_reserve: Dictionary = {}
	for kind in choices:
		if buildings[kind].era <= players[owner_id].era and (kind == "town" or not entities.any(func(e): return e.owner == owner_id and e.kind == kind)):
			infrastructure_reserve = cost(kind, owner_id)
			break
	var saving_for_era: bool = elapsed > rules.ai.advance_after * (players[owner_id].era + 1) and players[owner_id].era < end_era and players[owner_id].advance.is_empty() and advance_reason(owner_id) == ""
	if saving_for_era and advance_era(owner_id):
		saving_for_era = false
	for i in range(workers.size()):
		var e: Dictionary = workers[i]
		if e.action == "idle":
			var resource_cycle: Array = ["comida", "madeira", "comida", "madeira", "pedra", "ouro", "ferro"]
			var candidates: Array = deposits.filter(func(d): return d.remaining > 0 and d.get("source", "land") != "fish" and d.resource == resource_cycle[i % resource_cycle.size()])
			candidates.sort_custom(func(a, b): return a.pos.distance_squared_to(e.pos) < b.pos.distance_squared_to(e.pos))
			if not candidates.is_empty():
				command([e.id], "gather", candidates[0].id)
	ai_build_clock -= rules.ai.decision_interval
	if ai_build_clock <= 0 and not workers.is_empty() and not saving_for_era:
		ai_build_clock = rules.ai.construction_interval
		for kind in choices:
			if buildings[kind].era > players[owner_id].era or (kind != "town" and entities.any(func(e): return e.owner == owner_id and e.kind == kind)):
				continue
			var placed := false
			var base := Vector2(rules.opening.bases[owner_id][0], rules.opening.bases[owner_id][1])
			var rows: Array = [rules.navigation.water_y + 36] if buildings[kind].get("shore", false) else [base.y - 160, base.y + 180, base.y + 340, base.y - 320]
			for y in rows:
				for x in [base.x - 160, base.x + 180, base.x - 340, base.x + 340]:
					var worker: Dictionary = workers[workers.size() - 1]
					if worker.action == "build":
						continue
					if can_build(kind, Vector2(x, y)) and build(kind, Vector2(x, y), worker.id):
						placed = true
						break
				if placed:
					break
			break
	for building in own:
		if building.queue.is_empty() and not saving_for_era:
			if building.kind == "town" and workers.size() < rules.ai.workers_target:
				enqueue(building.id, "worker")
			elif building.kind != "town":
				var options: Array = available_units(building)
				if not options.is_empty():
					var kind: String = options[random.randi_range(0, options.size() - 1)]
					var price := cost(kind, owner_id)
					if price.keys().all(func(resource): return players[owner_id].resources[resource] - price[resource] >= infrastructure_reserve.get(resource, 0)):
						enqueue(building.id, kind)
		if elapsed > rules.ai.research_after and workers.size() >= rules.ai.workers_target and players[owner_id].research.is_empty() and not saving_for_era:
			var options := available_techs(building)
			if not options.is_empty():
				var price := scaled_cost(technologies[options[0]].cost, modes[mode].research_cost)
				if price.keys().all(func(resource): return players[owner_id].resources[resource] - price[resource] >= infrastructure_reserve.get(resource, 0)):
					research(building.id, options[0])
	for e in entities:
		if e.owner != owner_id or e.building:
			continue
		if e.kind == "fishing_boat" and e.action == "idle":
			var fish: Array = deposits.filter(func(d): return d.get("source", "") == "fish" and d.remaining > 0)
			if not fish.is_empty():
				command([e.id], "gather", fish.back().id)
		elif e.action == "idle" and units[e.kind].damage > 0:
			var threats: Array = nearby(Vector2(rules.opening.bases[owner_id][0], rules.opening.bases[owner_id][1]), 350).filter(func(enemy): return enemy.owner != owner_id and not players[enemy.owner].get("eliminated", false))
			if not threats.is_empty() and can_target(e, threats[0]):
				command([e.id], "attack", threats[0].id)
		if upgrade_target(e) != "" and e.action == "idle" and not saving_for_era:
			modernize(e.id)
	if elapsed >= raid_clock:
		var army: Array = entities.filter(func(e): return e.owner == owner_id and not e.building and e.kind != "worker" and units[e.kind].damage > 0)
		if army.size() >= rules.ai.squad_size:
			var opponents: Array = entities.filter(func(e): return e.owner != owner_id and e.kind == "town" and not players[e.owner].get("eliminated", false))
			if not opponents.is_empty():
				opponents.sort_custom(func(a,b): return a.pos.distance_squared_to(army[0].pos) < b.pos.distance_squared_to(army[0].pos))
				var target_base: Vector2 = opponents[0].pos
				for e in army:
					command([e.id], "attack_move", -1, Vector2(target_base.x, target_base.y) if domain(e) != "sea" else Vector2(target_base.x, rules.navigation.ship_spawn_y))
				raid_clock = elapsed + rules.ai.attack_interval
	message = saved_message
	ai_states[owner_id] = {"build":ai_build_clock, "raid":raid_clock}
	if owner_id != 1:
		ai_build_clock = original_clocks.x
		raid_clock = original_clocks.y

func save_match(path: String = "user://partida.hzn") -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		message = "Não foi possível salvar."
		return false
	var payload := {"version": 6, "players": players, "entities": entities, "deposits": deposits, "elapsed": elapsed, "next_id": next_id, "mode": mode, "limit": population_limit, "initial": initial_era, "end": end_era, "winner": winner, "formation": formation, "random_state": random.state, "ai_clock": ai_clock, "raid_clock": raid_clock, "ai_build_clock": ai_build_clock, "ai_states":ai_states, "ai_players":ai_players, "world":rules.world, "bases":rules.opening.bases, "fog": fog_enabled, "seen": seen}
	payload.merge(save_extra())
	file.store_var(payload,false)
	message = "Partida salva. F9 carrega o último salvamento."
	return true

func load_match(path: String = "user://partida.hzn") -> bool:
	if not FileAccess.file_exists(path):
		message = "Nenhuma partida salva."
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var payload = file.get_var(false)
	if not payload is Dictionary or payload.get("version", 0) != 6:
		message = "Salvamento incompatível."
		return false
	var required := ["players", "entities", "deposits", "elapsed", "next_id", "mode", "limit", "initial", "end", "winner", "formation", "random_state", "ai_clock", "raid_clock", "ai_build_clock"]
	if not required.all(func(key): return payload.has(key)) or not payload.players is Array or payload.players.size() < 2 or payload.players.size() > MAX_PLAYERS or not payload.entities is Array or not payload.deposits is Array or payload.mode not in modes:
		message = "Salvamento incompleto. A partida atual foi preservada."
		return false
	for e in payload.entities:
		if not e is Dictionary or not ["kind", "building", "owner", "pos", "id", "hp"].all(func(key): return e.has(key)):
			return false
		if e.kind not in (buildings if e.building else units) or e.owner < 0 or e.owner >= payload.players.size() or not e.pos is Vector2:
			return false
	if not validate_extra(payload):
		message="Salvamento incompleto. A partida atual foi preservada."
		return false
	load_extra(payload)
	players = payload.players
	entities = payload.entities
	deposits = payload.deposits
	elapsed = payload.elapsed
	next_id = payload.next_id
	mode = payload.mode
	population_limit = payload.limit
	initial_era = payload.initial
	end_era = payload.end
	winner = payload.winner
	formation = payload.formation
	random.state = payload.random_state
	ai_clock = payload.ai_clock
	raid_clock = payload.raid_clock
	ai_build_clock = payload.ai_build_clock
	ai_players = payload.get("ai_players", [1])
	ai_states = payload.get("ai_states", {1:{"build":ai_build_clock,"raid":raid_clock}})
	rules.world = payload.get("world", rules.world)
	rules.opening.bases = payload.get("bases", [[720,1800],[4080,1200]])
	navigation.region = Rect2i(0, 0, int(rules.world.width / rules.world.cell), int(rules.world.height / rules.world.cell))
	navigation.cell_size = Vector2.ONE * rules.world.cell
	navigation.offset = Vector2.ONE * rules.world.cell / 2
	navigation.update()
	fog_enabled = payload.get("fog", false)
	seen = payload.get("seen", [{}, {}])
	by_id.clear()
	for e in entities:
		by_id[e.id] = e
	bonus_cache.clear()
	effects.clear()
	rebuild_navigation()
	rebuild_spatial()
	update_visibility()
	message = "Partida carregada."
	return true

func save_extra() -> Dictionary:
	return {}

func validate_extra(_payload: Dictionary) -> bool:
	return true

func load_extra(_payload: Dictionary) -> void:
	pass

func update_visibility() -> void:
	visible_cells = []
	var origins: Array = []
	for i in range(players.size()):
		visible_cells.append({})
		origins.append({})
	for e in entities:
		if e.hp > 0 and e.aboard < 0:
			origins[e.owner][Vector2i(e.pos / 64.0)] = true
	for owner_id in range(players.size()):
		for origin in origins[owner_id]:
			for y in range(-ceili(rules.navigation.vision_radius / 64), ceili(rules.navigation.vision_radius / 64) + 1):
				for x in range(-ceili(rules.navigation.vision_radius / 64), ceili(rules.navigation.vision_radius / 64) + 1):
					if Vector2(x, y).length() * 64 > rules.navigation.vision_radius:
						continue
					var cell: Vector2i = origin + Vector2i(x, y)
					visible_cells[owner_id][cell] = true
					seen[owner_id][cell] = true

func is_visible(e: Dictionary, viewer: int = 0) -> bool:
	if e.owner == viewer:
		return true
	return not fog_enabled or visible_cells[viewer].has(Vector2i(e.pos / 64.0))

func player_color(owner_id: int) -> Color:
	var colors: Array = ["4c9bdf","db6654","d8b652","73b871","ab81cf","55c5c1","e38f4f","d874ae"]
	return Color(colors[int(players[owner_id].get("color_id", owner_id)) % colors.size()])

