extends "res://scripts/world_simulation.gd"
## Historical progression and civilian systems, shared by solo and network matches.
var unit_lines: Dictionary
var traditions: Dictionary
var definition_cache: Dictionary = {}
var wonder_clock := 0.0
var match_options := {"difficulty":"normal", "seed":7319, "wonder_victory":false}
var territory_clock := 0.0
var special_effects: Array = []
var events: Array = []
var economy_buildings: Dictionary = {}
var economy_stamp := -1.0
var vision_offsets: Dictionary = {}

func idle_workers(owner_id: int=0) -> Array:
	return entities.filter(func(e): return e.owner==owner_id and e.kind=="worker" and e.hp>0 and e.aboard<0 and e.action=="idle" and e.build_queue.is_empty() and e.upgrade.is_empty())

func refresh_economy_index() -> void:
	if economy_stamp==elapsed: return
	economy_stamp=elapsed
	economy_buildings.clear()
	for e in entities:
		if e.building and e.hp>0 and e.construction>=1:
			if not economy_buildings.has(e.owner): economy_buildings[e.owner]=[]
			economy_buildings[e.owner].append(e)

func _init() -> void:
	super()
	unit_lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/unit_lines.json"))
	traditions = JSON.parse_string(FileAccess.get_file_as_string("res://data/traditions.json"))

func start(civ: String = "british", limit: int = 200, first: int = 0, last: int = 13, profile: String = "standard", slots: Array = []) -> void:
	rules.map_seed=int(match_options.seed)
	rules.map_kind=match_options.get("map_kind","coast")
	rules.map_scale=match_options.get("map_scale",1.0)
	definition_cache.clear()
	special_effects.clear()
	events.clear()
	economy_stamp=-1
	super.start(civ,limit,first,last,profile,slots)
	for owner_id in range(players.size()):
		var p: Dictionary = players[owner_id]
		p.line_levels = {}
		p.improvements = {}
		p.traditions = valid_traditions(slots[owner_id].get("traditions",[])) if owner_id < slots.size() else ["wood","research"]
		p.team = clampi(int(slots[owner_id].get("team",0)),0,3) if owner_id < slots.size() else 0
		p.relations = {}
		p.victorious = false
		p.wonder_time = 0.0
		p.stats = {"gathered":0.0,"created":0,"lost":0,"kills":0,"built":0}
		for line_id in unit_lines:
			var choices: Array = unit_lines[line_id].units.filter(func(kind): return units[kind].era <= initial_era)
			if not choices.is_empty(): p.line_levels[line_id] = choices.back()
	bonus_cache.clear()
	definition_cache.clear()
	refresh_health()
	territory_clock = 0
	for side in ai_players:
		ai_states[side] = {"build":25.0,"raid":1000.0 if match_options.difficulty=="easy" else (440.0 if match_options.difficulty=="hard" else 650.0)}
	update_visibility()

func valid_traditions(value: Variant) -> Array:
	var result: Array=[]
	if value is Array:
		for id in value:
			if id is String and id in traditions and id not in result and result.size()<2: result.append(id)
	for id in ["wood","research"]:
		if id not in result and result.size()<2: result.append(id)
	return result

func ai_civilization(index: int, seed_value: int = 7319) -> String:
	var choices: Array = civilizations.keys().filter(func(id): return id not in ["neutral", "custom"])
	return choices[posmod(seed_value + index, choices.size())]

func configure(options: Dictionary) -> void:
	match_options={"difficulty":"normal","seed":7319,"wonder_victory":false}
	if options.get("difficulty") in ["easy","normal","hard"]: match_options.difficulty=options.difficulty
	if options.get("seed") is int: match_options.seed=clampi(options.seed,1,999999999)
	if options.get("wonder_victory") is bool: match_options.wonder_victory=options.wonder_victory
	match_options.map_kind=options.get("map_kind","coast") if options.get("map_kind","coast") in ["coast","lakes","islands","continents","earth"] else "coast"
	match_options.map_scale=float(options.get("map_scale",1.0)) if options.get("map_scale",1.0) in [1,1.0,1.5,2,2.0] else 1.0

func announce(text: String) -> void:
	message = text
	events.append({"time":elapsed,"text":text})
	if events.size()>30: events.pop_front()

func is_allied(a: int,b: int) -> bool:
	if a==b: return true
	if players[a].get("team",0)>0 and players[a].get("team",0)==players[b].get("team",0): return true
	return players[a].get("relations",{}).get(b,"")=="ally" and players[b].get("relations",{}).get(a,"")=="ally"

func can_target(attacker: Dictionary,target: Dictionary) -> bool:
	if is_allied(attacker.owner,target.owner): return false
	return super.can_target(attacker,target)

func effect_matches(effect: Dictionary,stat: String,tags: Array,resource: String) -> bool:
	return effect.stat==stat and (not effect.has("tag") or effect.tag in tags) and (not effect.has("resource") or effect.resource==resource)

func bonus(owner_id: int,stat: String,tags: Array=[],resource: String="") -> float:
	# Cache em níveis, sem montar texto: esta função roda várias vezes por unidade a cada passo.
	var by_owner=bonus_cache.get(owner_id)
	if by_owner==null:
		by_owner={}
		bonus_cache[owner_id]=by_owner
	var by_stat=by_owner.get(stat)
	if by_stat==null:
		by_stat={}
		by_owner[stat]=by_stat
	var by_resource=by_stat.get(resource)
	if by_resource==null:
		by_resource={}
		by_stat[resource]=by_resource
	var cached=by_resource.get(tags)
	if cached!=null: return cached
	var p: Dictionary = players[owner_id]
	var value := 1.0
	var groups: Array = []
	var modifiers: Array = civilizations[p.civilization].bonuses.duplicate(true)
	if p.civilization=="custom":
		for id in p.get("traditions",[]):
			if id in traditions: modifiers.append_array(traditions[id].effects)
	for id in p.get("techs",[]):
		if id in technologies: modifiers.append_array(technologies[id].effects)
	for effect in modifiers:
		if effect_matches(effect,stat,tags,resource):
			if effect.has("group") and effect.group in groups: continue
			value *= effect.multiplier
			if effect.has("group"): groups.append(effect.group)
	for line_id in p.get("improvements",{}):
		if "line_"+line_id in tags and stat in rules.improvements:
			value *= pow(rules.improvements[stat].multiplier,p.improvements[line_id].get(stat,0))
	by_resource[tags]=value
	return value

func definition(e: Dictionary) -> Dictionary:
	var base: Dictionary = buildings[e.kind] if e.building else units[e.kind]
	var owner_id: int = e.get("owner",0)
	if players.is_empty(): return base
	var era: int = clampi(int(e.get("visual_era",players[owner_id].get("era",0))),0,13)
	# Chave numérica por tipo: sem texto, porque a definição é consultada a cada passo de cada unidade.
	var slot: int=owner_id*1000+era*10+int(e.get("city_rank",0))*2+int(e.building)
	var by_kind=definition_cache.get(e.kind)
	if by_kind==null:
		by_kind={}
		definition_cache[e.kind]=by_kind
	var known=by_kind.get(slot)
	if known!=null: return known
	var result: Dictionary = base.duplicate(true)
	if e.building:
		var factor: float = eras[era].building_strength
		result.hp *= factor
		if e.kind=="town" and e.get("city_rank",1)>=2: result.hp *= 1.3
		if result.has("damage"): result.damage *= sqrt(factor)
		if result.has("range"): result.range *= 1+era*.015
	for stat in ["range","aoe","mission_seconds","sonar"]:
		if result.has(stat): result[stat] *= bonus(owner_id,"mission" if stat=="mission_seconds" else stat,result.tags)
	if result.has("cadence"): result.cadence /= bonus(owner_id,"attack_speed",result.tags)
	by_kind[slot]=result
	return result

func spawn(kind: String,owner_id: int,position: Vector2,is_building: bool=false) -> Dictionary:
	var e := super.spawn(kind,owner_id,position,is_building)
	e.tasks=[]
	e.rally=position+Vector2(0,95)
	e.rally_target=-1
	e.staff=0
	e.city_rank=1 if kind=="town" else 0
	e.gate_open=false
	e.power=float(definition(e).get("power_max",0))
	e.conversion=0.0
	e.special_target=-1
	e.shield_until=0.0
	e.build_queue=[]
	e.last_attacker=-1
	var hp: float = definition(e).hp * bonus(owner_id,"hp",definition(e).tags)
	if is_building:
		hp *= modes[mode].building_hp
		if "fortification" in definition(e).tags: hp *= modes[mode].fortification_hp
	e.hp=hp
	e.max_hp=hp
	if owner_id<players.size() and players[owner_id].has("stats"):
		players[owner_id].stats["built" if is_building else "created"]+=1
	if kind=="farm":
		deposits.append({"id":200000+e.id,"resource":"comida","source":"farm","owner":owner_id,"farm":e.id,"pos":position,"remaining":1000000000.0})
	return e

func refresh_health(owner_id: int=-1) -> void:
	definition_cache.clear()
	for e in entities:
		if owner_id>=0 and e.owner!=owner_id: continue
		var fraction: float = clampf(e.hp/e.max_hp,0,1)
		var hp: float = definition(e).hp * bonus(e.owner,"hp",definition(e).tags)
		if e.building:
			hp*=modes[mode].building_hp
			if "fortification" in definition(e).tags: hp*=modes[mode].fortification_hp
		e.max_hp=hp
		e.hp=hp*fraction

func available_buildings(owner_id: int) -> Array:
	var era: int = players[owner_id].era
	return buildings.keys().filter(func(kind): return kind!="town" and buildings[kind].era<=era and era<buildings[kind].get("retire_era",14))

func current_unit(owner_id: int,line_id: String) -> String:
	var p: Dictionary = players[owner_id]
	if p.get("line_levels",{}).has(line_id): return p.line_levels[line_id]
	for kind in unit_lines[line_id].units:
		if units[kind].era<=p.era: return kind
	return ""

func available_units(building: Dictionary) -> Array:
	var result: Array = ["worker"] if building.kind=="town" else []
	var era: int = players[building.owner].era
	for line_id in unit_lines:
		var line: Dictionary = unit_lines[line_id]
		if line.building!=building.kind or era>=line.retire_era: continue
		var kind := current_unit(building.owner,line_id)
		if kind!="": result.append(kind)
	return result

func task(building: Dictionary,kind: String,id: String,price: Dictionary,seconds: float,extra: Dictionary={}) -> bool:
	if building.construction<1 or building.tasks.size()>=12 or players[building.owner].get("eliminated",false): return false
	if not pay(building.owner,price):
		message="Recursos insuficientes."
		return false
	var job := {"type":kind,"id":id,"remaining":seconds,"total":seconds,"paid":price.duplicate(true)}
	job.merge(extra)
	building.tasks.append(job)
	sync_queue(building)
	return true

func sync_queue(e: Dictionary) -> void:
	e.queue=e.tasks.filter(func(job): return job.type=="unit").map(func(job): return job.id)
	e.progress=0.0 if e.tasks.is_empty() else e.tasks[0].total-e.tasks[0].remaining

func enqueue(building_id: int,kind: String) -> bool:
	if remote_order.is_valid(): return remote_order.call("enqueue",[building_id,kind])
	var e := find_entity(building_id)
	if e.is_empty() or kind not in units or kind not in available_units(e): return false
	if population(e.owner)+units[kind].population>population_limit:
		message="Limite de população atingido, incluindo a fila."
		return false
	if units[kind].get("unique",false):
		if entities.any(func(unit): return unit.owner==e.owner and not unit.building and units[unit.kind].line==units[kind].line):
			message="Você já possui um líder desta função."
			return false
		for b in entities:
			if b.owner==e.owner and b.get("tasks",[]).any(func(job): return job.type=="unit" and units[job.id].line==units[kind].line): return false
	return task(e,"unit",kind,cost(kind,e.owner),units[kind].production_time/bonus(e.owner,"production_speed",units[kind].tags))

func has_task(owner_id: int,type: String,id: String) -> bool:
	return entities.any(func(e): return e.owner==owner_id and e.get("tasks",[]).any(func(job): return job.type==type and job.id==id))

func available_techs(building: Dictionary) -> Array:
	var p: Dictionary = players[building.owner]
	return technologies.keys().filter(func(id): return technologies[id].building==building.kind and technologies[id].era<=p.era and id not in p.techs and not has_task(building.owner,"tech",id) and technologies[id].get("requires",[]).all(func(required): return required in p.techs))

func research(building_id: int,technology: String) -> bool:
	if remote_order.is_valid(): return remote_order.call("research",[building_id,technology])
	var e := find_entity(building_id)
	if e.is_empty() or technology not in available_techs(e): return false
	var t: Dictionary = technologies[technology]
	return task(e,"tech",technology,scaled_cost(t.cost,modes[mode].research_cost),t.time*modes[mode].research_time/bonus(e.owner,"research_speed"))

func upgrade_options(building: Dictionary) -> Array:
	var result: Array=[]
	for line_id in unit_lines:
		if unit_lines[line_id].building!=building.kind or has_task(building.owner,"upgrade",line_id): continue
		var current := current_unit(building.owner,line_id)
		if current=="": continue
		var target: String=units[current].get("upgrade_to","")
		if target!="" and units[target].era<=players[building.owner].era: result.append({"line":line_id,"from":current,"target":target})
	return result

func line_upgrade_cost(owner_id: int,line_id: String,target: String) -> Dictionary:
	return scaled_cost(cost(target,owner_id),unit_lines[line_id].upgrade_multiplier*modes[mode].research_cost)

func research_upgrade(building_id: int,line_id: String) -> bool:
	if remote_order.is_valid(): return remote_order.call("line_upgrade",[building_id,line_id])
	var e:=find_entity(building_id)
	if e.is_empty(): return false
	for option in upgrade_options(e):
		if option.line==line_id:
			return task(e,"upgrade",line_id,line_upgrade_cost(e.owner,line_id,option.target),(22+units[option.target].era*3)*modes[mode].research_time/bonus(e.owner,"research_speed"),{"target":option.target})
	return false

func modernize(id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("modernize",[id])
	var unit:=find_entity(id)
	if unit.is_empty() or unit.building: return false
	for building in entities:
		if building.owner==unit.owner and building.kind==units[unit.kind].building and building.construction>=1:
			return research_upgrade(building.id,units[unit.kind].line)
	message="Construa o edifício responsável por essa linha para pesquisar sua modernização."
	return false

func improvement_used(owner_id: int,line_id: String) -> int:
	var used:=0
	for stat in players[owner_id].get("improvements",{}).get(line_id,{}):
		used+=int(players[owner_id].improvements[line_id][stat])*int(rules.improvements[stat].step)
	for e in entities:
		if e.owner!=owner_id: continue
		for job in e.get("tasks",[]):
			if job.type=="improve" and job.id==line_id: used+=int(rules.improvements[job.stat].step)
	return used

func improve_line(building_id: int,line_id: String,stat: String) -> bool:
	if remote_order.is_valid(): return remote_order.call("improve",[building_id,line_id,stat])
	var e:=find_entity(building_id)
	if e.is_empty() or line_id not in unit_lines or stat not in rules.improvements or unit_lines[line_id].building!=e.kind: return false
	var current:=current_unit(e.owner,line_id)
	if current=="" or (stat=="range" and units[current].range<50) or (stat=="mission" and units[current].domain!="air"): return false
	var level: int=players[e.owner].get("improvements",{}).get(line_id,{}).get(stat,0)
	if level>=3 or improvement_used(e.owner,line_id)+rules.improvements[stat].step>unit_lines[line_id].improvement_budget: return false
	for b in entities:
		if b.owner==e.owner and b.tasks.any(func(job): return job.type=="improve" and job.id==line_id and job.stat==stat): return false
	var factor: float=(1.6+level*1.3)*(1+players[e.owner].era*.06)
	return task(e,"improve",line_id,scaled_cost(cost(current,e.owner),factor*modes[mode].research_cost),(20+level*10)*modes[mode].research_time,{"stat":stat})

func advance_reason(owner_id: int) -> String:
	var p: Dictionary=players[owner_id]
	if p.era>=end_era: return "Você já chegou à era final desta partida."
	if not p.advance.is_empty(): return "Um avanço já está em andamento."
	if not entities.any(func(e): return e.owner==owner_id and e.kind=="town" and e.construction>=1): return "É preciso ter uma cidade concluída."
	var relevant: Dictionary={}
	for e in entities:
		if e.owner==owner_id and e.building and e.construction>=1 and buildings[e.kind].get("advance_relevant",false) and p.era<buildings[e.kind].get("retire_era",14): relevant[e.kind]=true
	return "Construa dois tipos de edifícios relevantes (como quartel, campo de tiro ou templo)." if relevant.size()<2 else ""

func advance_era(owner_id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("advance",[])
	message=advance_reason(owner_id)
	if message!="": return false
	var next: Dictionary=eras[players[owner_id].era+1]
	var city: Dictionary=entities.filter(func(e): return e.owner==owner_id and e.kind=="town" and e.construction>=1)[0]
	var seconds: float=next.time*modes[mode].research_time/bonus(owner_id,"research_speed")
	if not task(city,"advance",str(next.id),scaled_cost(next.cost,modes[mode].advance_cost),seconds): return false
	players[owner_id].advance={"building":city.id,"remaining":seconds,"total":seconds}
	return true

func cancel_task(building_id: int,index: int=0) -> bool:
	if remote_order.is_valid(): return remote_order.call("cancel_task",[building_id,index])
	var e:=find_entity(building_id)
	if e.is_empty() or index<0 or index>=e.tasks.size(): return false
	var job: Dictionary=e.tasks[index]
	var fraction: float=job.remaining/job.total
	for resource in job.paid: players[e.owner].resources[resource]+=floori(job.paid[resource]*fraction)
	if job.type=="advance": players[e.owner].advance={}
	e.tasks.remove_at(index)
	sync_queue(e)
	message="Fila cancelada. Recursos da parte não concluída devolvidos."
	return true

func complete_task(e: Dictionary,job: Dictionary) -> void:
	var p: Dictionary=players[e.owner]
	match job.type:
		"unit":
			var kind: String=job.id
			if kind!="worker": kind=current_unit(e.owner,units[kind].line)
			var position: Vector2=e.pos+Vector2(0,80)
			if units[kind].domain=="sea":
				position=closest_domain(e.pos,true)
				if not position.is_finite(): return
			elif units[kind].domain=="air": position=e.pos
			var unit:=spawn(kind,e.owner,position)
			if e.rally_target>=0 and not find_deposit(e.rally_target).is_empty() and unit.kind=="worker": command([unit.id],"gather",e.rally_target)
			elif units[kind].domain!="air": command([unit.id],"move",-1,e.rally)
		"tech":
			p.techs.append(job.id)
			bonus_cache.clear()
			refresh_health(e.owner)
			if e.owner==0: announce("Pesquisa concluída: "+technologies[job.id].name)
		"upgrade":
			p.line_levels[job.id]=job.target
			for unit in entities:
				if unit.owner==e.owner and not unit.building and units[unit.kind].line==job.id and units[unit.kind].era<=units[job.target].era:
					var action: String=unit.action
					var order: String=unit.order
					change_unit(unit,job.target)
					unit.action=action
					unit.order=order
			if e.owner==0: announce("Linha modernizada: "+unit_lines[job.id].name+". Unidades existentes e futuras atualizadas.")
		"improve":
			if not p.improvements.has(job.id): p.improvements[job.id]={}
			p.improvements[job.id][job.stat]=p.improvements[job.id].get(job.stat,0)+1
			bonus_cache.clear()
			refresh_health(e.owner)
			if e.owner==0: announce("Melhoria concluída: "+rules.improvements[job.stat].name+" · "+unit_lines[job.id].name)
		"advance":
			p.era=int(job.id)
			p.advance={}
			for unit in entities:
				if unit.owner==e.owner and (unit.building or unit.kind=="worker"): unit.visual_era=p.era
			bonus_cache.clear()
			refresh_health(e.owner)
			if e.owner==0: announce("Você chegou à "+eras[p.era].name+". Consulte a árvore de evolução para ver as novidades.")

func progression_tick(_delta: float) -> void:
	for p in players:
		if not p.advance.is_empty() and find_entity(p.advance.building).is_empty(): p.advance={}

func building_tick(e: Dictionary,delta: float) -> void:
	if e.construction<1: return
	service_area(e,delta)
	if definition(e).has("damage"):
		var enemy:=acquire(e)
		if not enemy.is_empty(): attack_tick(e,enemy,delta)
	if e.tasks.is_empty(): return
	var job: Dictionary=e.tasks[0]
	job.remaining=maxf(0,job.remaining-delta)
	if job.type=="advance": players[e.owner].advance.remaining=job.remaining
	if job.remaining<=0:
		e.tasks.pop_front()
		complete_task(e,job)
	sync_queue(e)

func can_build(kind: String,pos: Vector2,ignore_ids: Array=[]) -> bool:
	if kind not in buildings or not pos.is_finite(): return false
	var radius: float=buildings[kind].radius
	if not Rect2(48,48,rules.world.width-96,rules.world.height-96).has_point(pos) or is_water(pos): return false
	if buildings[kind].get("shore",false):
		var water:=closest_domain(pos,true,6)
		if not water.is_finite() or water.distance_to(pos)>105: return false
	else:
		for i in range(8):
			if is_water(pos+Vector2.from_angle(i*TAU/8)*radius): return false
	for e in entities:
		if not e.building or e.hp<=0 or e.id in ignore_ids: continue
		var clearance := -2.0 if kind in ["wall","gate"] and e.kind in ["wall","gate"] else 22.0
		if pos.distance_to(e.pos)<radius+buildings[e.kind].radius+clearance: return false
	for deposit in deposits:
		if deposit.get("source","")=="farm": continue
		if pos.distance_to(deposit.pos)<radius+42: return false
	return true

func build(kind: String,pos: Vector2,worker_id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("build",[kind,pos,worker_id])
	var worker:=find_entity(worker_id)
	if worker.is_empty() or kind not in available_buildings(worker.owner): return false
	return super.build(kind,pos,worker_id)

func wall_plan(from: Vector2,to: Vector2,owner_id: int=0) -> Dictionary:
	var result: Dictionary={"points":[],"valid":[],"cost":{},"affordable":false,"ok":false,"reason":"Traçado inválido.","orientation":0.0}
	if not from.is_finite() or not to.is_finite(): return result
	# Reuse existing endpoints without charging for them again.
	for endpoint in range(2):
		var point: Vector2=from if endpoint==0 else to
		var nearest: Dictionary={}
		var distance:=28.0
		for e in entities:
			if e.hp<=0 or e.owner!=owner_id or e.kind not in ["wall","gate"]: continue
			if point.distance_to(e.pos)<distance:
				distance=point.distance_to(e.pos)
				nearest=e
		if not nearest.is_empty():
			if endpoint==0: from=nearest.pos
			else: to=nearest.pos
	var length:=from.distance_to(to)
	if length>2160:
		result.reason="Divida o muro em trechos menores (até 60 segmentos)."
		return result
	var steps:=maxi(1,ceili(length/36.0))
	result.orientation=atan2(to.x-from.x,to.y-from.y)
	for i in range(steps+1 if length>18 else 1):
		var point:=from.lerp(to,float(i)/steps)
		if entities.any(func(e): return e.hp>0 and e.owner==owner_id and e.kind in ["wall","gate"] and e.pos.distance_to(point)<2): continue
		result.points.append(point)
		# Only a snapped friendly endpoint may overlap the adjoining new segment.
		var endpoints: Array=entities.filter(func(e): return e.hp>0 and e.owner==owner_id and e.kind in ["wall","gate"] and (e.pos.distance_to(from)<2 or e.pos.distance_to(to)<2))
		var valid:=can_build("wall",point,endpoints.map(func(e): return e.id))
		result.valid.append(valid)
	result.cost=scaled_cost(cost("wall",owner_id),result.points.size())
	result.affordable=result.cost.keys().all(func(r): return players[owner_id].resources[r]>=result.cost[r])
	result.ok=not result.points.is_empty() and result.valid.all(func(v): return v) and result.affordable and "wall" in available_buildings(owner_id)
	result.reason="Solte para construir. Esc ou botão direito cancela."
	if result.points.is_empty(): result.reason="Prolongue o muro para adicionar novos segmentos."
	elif not result.valid.all(func(v): return v): result.reason="Trecho bloqueado: afaste de recursos, construções ou água."
	elif not result.affordable: result.reason="Recursos insuficientes para o traçado completo."
	elif "wall" not in available_buildings(owner_id): result.reason="Muralha indisponível nesta era."
	return result

func build_wall(from: Vector2,to: Vector2,worker_id: int) -> int:
	if remote_order.is_valid():
		remote_order.call("wall",[from,to,worker_id])
		return 0
	var worker:=find_entity(worker_id)
	if worker.is_empty() or worker.kind!="worker" or worker.aboard>=0: return 0
	var plan:=wall_plan(from,to,worker.owner)
	if not plan.ok:
		message=plan.reason
		return 0
	if not pay(worker.owner,plan.cost): return 0
	var sites: Array=[]
	for point in plan.points:
		var site:=spawn("wall",worker.owner,point,true)
		site.construction=0.0
		site.orientation=plan.orientation
		sites.append(site.id)
	var placed: int=sites.size()
	if placed>0:
		if worker.action=="build": worker.build_queue.append_array(sites)
		else:
			command([worker_id],"build",sites.pop_front())
			worker.build_queue=sites
		rebuild_navigation()
		message="%d segmentos na fila de construção."%placed
	return placed

func rebuild_navigation() -> void:
	route_cache.clear()
	# Farms and an open gate are walkable; walls can meet without leaving a gap.
	navigation.fill_solid_region(navigation.region,false)
	for e in entities:
		if not e.building or e.hp<=0 or e.kind=="farm" or (e.kind=="gate" and e.get("gate_open",false)): continue
		var center:=Vector2i(e.pos/float(rules.world.cell))
		var radius:=maxi(0,ceili(buildings[e.kind].radius/rules.world.cell)-1)
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var point:=center+Vector2i(x,y)
				if navigation.is_in_boundsv(point): navigation.set_point_solid(point)
	prepare_terrain()
	for cell in terrain_water: navigation.set_point_solid(cell,true)
	# Fill links between neighboring segments: point footprints alone left gaps
	# whenever the 36-unit wall spacing skipped a 24-unit navigation cell.
	var wall_cells: Dictionary={}
	for e in entities:
		if e.hp<=0 or e.kind not in ["wall","gate"] or e.get("gate_open",false): continue
		var bucket:=Vector2i(e.pos/56.0)
		if not wall_cells.has(bucket): wall_cells[bucket]=[]
		wall_cells[bucket].append(e)
	for bucket in wall_cells:
		for e in wall_cells[bucket]:
			for y in range(-1,2):
				for x in range(-1,2):
					for other in wall_cells.get(bucket+Vector2i(x,y),[]):
						if other.id<=e.id or other.owner!=e.owner or e.pos.distance_to(other.pos)>54: continue
						for i in range(9):
							var cell:=Vector2i(e.pos.lerp(other.pos,i/8.0)/float(rules.world.cell))
							if navigation.is_in_boundsv(cell): navigation.set_point_solid(cell,true)
	land_regions=region_map(navigation)
	for e in entities:
		e.path=[]
		e.repath=0.0
	aura_valid=false

func toggle_gate(id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("gate",[id])
	var e:=find_entity(id)
	if e.is_empty() or e.kind!="gate" or e.construction<1: return false
	e.gate_open=not e.gate_open
	rebuild_navigation()
	return true

func set_rally(id: int,point: Vector2,target: int=-1) -> bool:
	if remote_order.is_valid(): return remote_order.call("rally",[id,point,target])
	var e:=find_entity(id)
	if e.is_empty() or not e.building or not point.is_finite(): return false
	e.rally=point.clamp(Vector2(20,20),Vector2(rules.world.width-20,rules.world.height-20))
	var deposit:=find_deposit(target)
	e.rally_target=target if not deposit.is_empty() else -1
	return true

func nearest_city(e: Dictionary) -> Dictionary:
	refresh_economy_index()
	var best: Dictionary={}
	var distance:=INF
	for candidate in economy_buildings.get(e.owner,[]):
		if not candidate.building or candidate.owner!=e.owner or candidate.hp<=0 or candidate.construction<1: continue
		if domain(e)=="sea" and candidate.kind not in ["dock","naval_yard"]: continue
		if domain(e)!="sea" and candidate.kind not in ["town","settlement","granary"]: continue
		if candidate.kind=="granary" and e.get("cargo_resource","")!="comida": continue
		var value: float=e.pos.distance_squared_to(candidate.pos)
		if value<distance:
			distance=value
			best=candidate
	return best

func gather_tick(e: Dictionary,delta: float) -> void:
	var deposit:=find_deposit(e.target)
	if deposit.is_empty() or (deposit.get("source","")=="fish")!=(domain(e)=="sea"):
		e.action="idle"
		return
	var source: String=deposit.get("source",deposit.resource)
	if source=="farm":
		var field:=find_entity(deposit.farm)
		if field.is_empty() or field.owner!=e.owner or field.construction<1:
			e.action="idle"
			return
		# One active farmer per plot, including the trip to deposit a harvest.
		if entities.any(func(other): return other.id<e.id and other.owner==e.owner and other.kind=="worker" and other.action=="gather" and other.target==deposit.id):
			e.action="idle"
			return
	var capacity: float=(rules.economy.fish_carry_capacity if domain(e)=="sea" else rules.economy.carry_capacity)*bonus(e.owner,"carry",definition(e).tags)
	if e.cargo>=capacity or (e.cargo>0 and (deposit.remaining<=0 or e.cargo_resource!=deposit.resource)):
		var city:=nearest_city(e)
		if not city.is_empty():
			var goal: Vector2=city.pos
			if domain(e)=="sea":
				goal=closest_domain(city.pos,true)
				if not goal.is_finite(): return
			if move(e,goal,delta,buildings[city.kind].radius+24):
				var amount: float=e.cargo*(1+city.get("staff",0)*rules.city.staff_bonus)
				players[e.owner].resources[e.cargo_resource]+=amount
				players[e.owner].stats.gathered+=amount
				e.cargo=0.0
		return
	if deposit.remaining<=0:
		var choices: Array=deposits.filter(func(d): return d.remaining>0 and d.resource==deposit.resource and d.get("source","")==source)
		choices.sort_custom(func(a,b): return a.pos.distance_squared_to(e.pos)<b.pos.distance_squared_to(e.pos))
		if choices.is_empty(): e.action="idle"
		else: e.target=choices[0].id
		return
	var offset:=Vector2.from_angle(float(e.id%8)*TAU/8.0)*20
	if not move(e,deposit.pos+offset,delta,22): return
	var rate: float=rules.economy.fish_per_second if source=="fish" else rules.economy.gather_per_second
	if source=="farm":
		rate=rules.farm.gather_per_second
		refresh_economy_index()
		if economy_buildings.get(e.owner,[]).any(func(b): return b.kind=="granary" and b.pos.distance_to(e.pos)<rules.farm.storage_radius): rate*=rules.farm.granary_bonus
	rate*=modes[mode].gather*bonus(e.owner,"gather",definition(e).tags,source)
	if source!=deposit.resource: rate*=bonus(e.owner,"gather",[],deposit.resource)/bonus(e.owner,"gather",[],"")
	refresh_economy_index()
	if economy_buildings.get(e.owner,[]).any(func(b): return b.kind=="wonder"): rate*=rules.wonder.gather_multiplier
	var amount:=minf(deposit.remaining,minf(capacity-e.cargo,rate*delta))
	if source!="farm": deposit.remaining-=amount
	e.cargo+=amount
	e.cargo_resource=deposit.resource

func command(ids: Array,action: String,target: int=-1,destination: Vector2=Vector2.ZERO) -> void:
	if remote_order.is_valid():
		remote_order.call("command",[ids,action,target,destination,formation])
		return
	if action=="gather":
		var field:=find_entity(target)
		if not field.is_empty() and field.kind=="farm": target=200000+field.id
	if action in ["repair","staff","heal","convert","calamity","shield","gather"]:
		for id in ids:
			var e:=find_entity(id)
			if e.is_empty() or e.building or e.aboard>=0: continue
			if action in ["repair","staff"] and e.kind!="worker": continue
			if action=="gather" and e.kind!="worker" and units[e.kind].get("line","")!="fishing": continue
			if action in ["heal","convert","calamity","shield"] and action not in definition(e).get("abilities",[]): continue
			e.action=action
			e.order=action
			e.target=target
			e.order_target=target
			e.destination=destination
			e.order_point=destination
			e.conversion=0.0
			e.path=[]
			e.build_queue=[]
		return
	for id in ids:
		var e:=find_entity(id)
		if not e.is_empty(): e.build_queue=[]
	super.command(ids,action,target,destination)

func unit_tick(e: Dictionary,delta: float) -> void:
	if e.kind=="worker" and e.action=="idle": return
	var spec:=definition(e)
	if spec.get("power_max",0)>0: e.power=minf(spec.power_max,e.power+spec.get("power_regen",0)*delta)
	match e.action:
		"staff": staff_tick(e,delta)
		"repair": repair_tick(e,delta)
		"heal","convert","calamity","shield": special_tick(e,delta)
		"embark": embark_tick(e,delta)
		"build":
			var site:=find_entity(e.target)
			if site.is_empty() or site.construction>=1:
				if not e.build_queue.is_empty(): e.target=e.build_queue.pop_front()
				elif not site.is_empty() and site.kind=="farm": command([e.id],"gather",site.id)
				else: e.action="idle"
			elif move(e,site.pos,delta,buildings[site.kind].radius+28):
				site.construction=minf(1,site.construction+delta*bonus(e.owner,"build_speed",["worker"])/buildings[site.kind].build_time)
				aura_valid=false
		_:
			if e.action=="idle" and "heal" in definition(e).get("abilities",[]):
				var wounded: Array=nearby(e.pos,rules.special.heal_range).filter(func(other): return is_allied(e.owner,other.owner) and not other.building and other.hp<other.max_hp and other.hp>0 and other.aboard<0 and domain(other)=="land")
				if not wounded.is_empty():
					e.action="heal"
					e.target=wounded[0].id
			super.unit_tick(e,delta)

func staff_tick(e: Dictionary,delta: float) -> void:
	var city:=find_entity(e.target)
	if city.is_empty() or city.owner!=e.owner or city.kind not in ["town","settlement"] or city.construction<1 or city.get("city_rank",0)>=2:
		e.action="idle"
		return
	if not move(e,city.pos,delta,buildings[city.kind].radius+24): return
	city.staff+=1
	if city.kind=="settlement" and city.staff>=rules.city.settlement_workers:
		city.kind="town"
		city.city_rank=1
		city.founded=true
		if e.owner==0: announce("O assentamento virou uma cidade e pode formar trabalhadores.")
	elif city.kind=="town" and city.staff>=rules.city.capital_workers+(rules.city.settlement_workers if city.get("founded",false) else 0):
		city.city_rank=2
		if e.owner==0: announce("Cidade promovida a capital. Defesa e influência ampliadas.")
	if e.cargo>0:
		players[e.owner].resources[e.cargo_resource]+=e.cargo
		players[e.owner].stats.gathered+=e.cargo
	e.retired=true
	e.hp=0.0
	refresh_health(city.owner)
	aura_valid=false

func repair_tick(e: Dictionary,delta: float) -> void:
	var target:=find_entity(e.target)
	if target.is_empty() or not is_allied(e.owner,target.owner) or target.hp>=target.max_hp or target.construction<1 or (not target.building and "machine" not in definition(target).tags and domain(target)!="sea"):
		e.action="idle"
		return
	var radius: float=definition(target).get("radius",20)+28
	if not move(e,target.pos,delta,radius): return
	var restored:=minf(target.max_hp-target.hp,rules.repair.per_second*bonus(e.owner,"build_speed",[])*delta)
	var price: Dictionary={}
	for resource in cost(target.kind,e.owner):
		if resource=="comida": continue
		price[resource]=cost(target.kind,e.owner)[resource]*restored/target.max_hp*rules.repair.resource_fraction
	if pay(e.owner,price): target.hp+=restored

func service_area(e: Dictionary,delta: float) -> void:
	if e.kind not in ["hospital","dock","naval_yard","airport","fortress"]: return
	var radius: float=rules.repair.hospital_radius if e.kind=="hospital" else rules.repair.dock_radius
	for target in nearby(e.pos,radius):
		if target.building or target.hp>=target.max_hp or target.hp<=0 or not is_allied(e.owner,target.owner): continue
		if e.kind=="hospital" and domain(target)!="land": continue
		if e.kind in ["dock","naval_yard"] and domain(target)!="sea": continue
		if e.kind=="airport" and domain(target)!="air": continue
		if e.kind=="fortress" and target.aboard!=e.id: continue
		target.hp=minf(target.max_hp,target.hp+rules.repair.healing_per_second*bonus(e.owner,"healing",definition(target).tags)*delta)

func embark(unit_id: int,transport_id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("embark",[unit_id,transport_id])
	var unit:=find_entity(unit_id)
	var transport:=find_entity(transport_id)
	if unit.is_empty() or transport.is_empty() or unit.owner!=transport.owner or domain(unit)!="land" or unit.aboard>=0 or transport.construction<1 or not definition(transport).has("transport_capacity"): return false
	var used:=0
	for id in transport.passengers:
		var passenger:=find_entity(id)
		if not passenger.is_empty(): used+=int(definition(passenger).population)
	if used+definition(unit).population>definition(transport).transport_capacity: return false
	unit.action="embark"
	unit.target=transport_id
	unit.order="embark"
	unit.path=[]
	return true

func embark_tick(e: Dictionary,delta: float) -> void:
	if e.aboard>=0: return
	var transport:=find_entity(e.target)
	if transport.is_empty() or transport.owner!=e.owner:
		e.action="idle"
		return
	var goal: Vector2=transport.pos if transport.building else closest_domain(transport.pos,false,5)
	if not goal.is_finite():
		e.blocked="Aproxime o transporte da costa."
		return
	if e.pos.distance_to(transport.pos)>definition(transport).get("radius",30)+45:
		move(e,goal,delta,definition(transport).get("radius",30)+28 if transport.building else 18)
		return
	var used:=0
	for id in transport.passengers:
		var passenger:=find_entity(id)
		if not passenger.is_empty(): used+=int(definition(passenger).population)
	if used+definition(e).population<=definition(transport).transport_capacity:
		e.aboard=transport.id
		e.pos=transport.pos
		transport.passengers.append(e.id)
	else: e.action="idle"

func unload(id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("unload",[id])
	var transport:=find_entity(id)
	if transport.is_empty() or not definition(transport).has("transport_capacity"): return false
	var landing: Vector2=closest_domain(transport.pos,false,5)
	if not landing.is_finite() or (not transport.building and landing.distance_to(transport.pos)>100):
		message="Aproxime o transporte da costa para desembarcar."
		return false
	for passenger_id in transport.passengers:
		var e:=find_entity(passenger_id)
		if e.is_empty(): continue
		e.aboard=-1
		e.pos=landing
		e.action="idle"
		e.order="idle"
	transport.passengers.clear()
	return true

func conversion_reason(priest: Dictionary,target: Dictionary) -> String:
	if is_allied(priest.owner,target.owner): return "Esta unidade é aliada."
	if not is_visible(target,priest.owner) or target.aboard>=0: return "Alvo fora de visão."
	if definition(target).get("unique",false) or "machine" in definition(target).tags or domain(target) in ["air","sea"]: return "Este alvo não pode ser convertido."
	if target.building:
		if "conversion_buildings" not in players[priest.owner].techs: return "Pesquise Influência territorial no templo."
		if target.kind in ["town","settlement","wonder"]: return "Cidades e monumentos não podem ser convertidos."
	else:
		if population(priest.owner)+definition(target).population>population_limit: return "Sua população está no limite."
	return ""

func special_tick(e: Dictionary,delta: float) -> void:
	var ability: String=e.action
	if ability not in definition(e).get("abilities",[]):
		e.action="idle"
		return
	if ability in ["heal","convert"]:
		var target:=find_entity(e.target)
		if target.is_empty():
			e.action="idle"
			return
		if ability=="heal":
			if target.building or not is_allied(e.owner,target.owner) or target.hp>=target.max_hp or domain(target)!="land":
				e.action="idle"
				return
			if not move(e,target.pos,delta,rules.special.heal_range): return
			var amount:=minf(target.max_hp-target.hp,minf(e.power,rules.special.heal_per_second*bonus(e.owner,"healing",definition(target).tags)*delta))
			target.hp+=amount
			e.power-=amount
		else:
			if conversion_reason(e,target)!="":
				e.action="idle"
				e.conversion=0.0
				return
			if not move(e,target.pos,delta,rules.special.convert_range+definition(target).get("radius",0)): return
			if e.power<delta*3: return
			e.power-=delta*3
			e.conversion+=delta/bonus(target.owner,"conversion_resistance",definition(target).tags)
			if e.conversion>=rules.special.convert_seconds*(2 if target.building else 1):
				var old_owner: int=target.owner
				target.owner=e.owner
				target.action="idle"
				target.order="idle"
				target.target=-1
				target.tasks=[]
				target.queue=[]
				target.build_queue=[]
				target.visual_era=players[e.owner].era if target.building else target.visual_era
				# Captured garrisons are released under their original allegiance.
				for passenger_id in target.passengers:
					var passenger:=find_entity(passenger_id)
					if not passenger.is_empty():
						passenger.aboard=-1
						passenger.pos=target.pos+Vector2(0,80)
				target.passengers=[]
				if target.kind=="farm": find_deposit(200000+target.id).owner=e.owner
				e.action="idle"
				e.conversion=0
				refresh_health(e.owner)
				aura_valid=false
				if e.owner==0 or old_owner==0: announce("Conversão concluída: "+definition(target).name+" mudou de lado.")
		return
	var price: float=rules.special.calamity_power if ability=="calamity" else rules.special.shield_power
	if ability=="shield" and "energy_shields" not in players[e.owner].techs:
		e.action="idle"
		if e.owner==0: message="Pesquise Escudos de contenção no laboratório avançado."
		return
	if e.power<price:
		e.action="idle"
		if e.owner==0: message="Energia insuficiente para esta habilidade."
		return
	if ability=="calamity":
		if not move(e,e.destination,delta,rules.special.calamity_range): return
		if fog_enabled and not visible_cells[e.owner].has(Vector2i(e.destination/64.0)):
			e.action="idle"
			return
		special_effects.append({"type":"calamity","owner":e.owner,"source":e.id,"pos":e.destination,"radius":rules.special.calamity_radius,"remaining":rules.special.calamity_seconds})
	else:
		for ally in nearby(e.pos,rules.special.shield_radius):
			if is_allied(e.owner,ally.owner): ally.shield_until=elapsed+rules.special.shield_seconds
		special_effects.append({"type":"shield","owner":e.owner,"source":e.id,"pos":e.pos,"radius":rules.special.shield_radius,"remaining":rules.special.shield_seconds})
	e.power-=price
	e.action="idle"

func refresh_auras() -> void:
	if aura_valid: return
	super.refresh_auras()
	for e in entities:
		if e.hp<=0 or e.aboard>=0 or e.construction<1: continue
		if e.kind=="town" and e.get("city_rank",0)>=2:
			for source in aura_sources:
				if source.owner==e.owner and source.pos==e.pos: source.effects.damage_reduction+=rules.city.capital_morale_bonus
		if (buildings[e.kind] if e.building else units[e.kind]).has("aura"):
			var modifiers: Dictionary={}
			for effect in definition(e).aura.effects:
				modifiers[effect.stat]=1-effect.multiplier if effect.stat=="received_damage" else effect.multiplier-1
			aura_sources.append({"owner":e.owner,"pos":e.pos,"radius":definition(e).aura.radius,"effects":modifiers})

func move(e: Dictionary,goal: Vector2,delta: float,stop_range: float=5) -> bool:
	var factor: float=aura_system.sample(e.pos,e.owner,aura_sources,{"speed":.15}).get("speed",0)
	return super.move(e,goal,delta*(1+factor),stop_range)

func damage(attacker: Dictionary,target: Dictionary) -> float:
	var amount:=super.damage(attacker,target)
	var protection: float=aura_system.sample(target.pos,target.owner,aura_sources,{"received_damage":.2}).get("received_damage",0)
	amount*=1-protection
	if target.get("shield_until",0)>elapsed: amount*=.6
	target.last_attacker=attacker.owner
	return amount

func tick(delta: float) -> void:
	if winner!=-1: return
	for effect in special_effects:
		effect.remaining-=delta
		if effect.type!="calamity": continue
		for target in nearby(effect.pos,effect.radius):
			if is_allied(effect.owner,target.owner) or target.aboard>=0: continue
			var protected: bool=entities.any(func(e): return e.owner==target.owner and e.kind=="temple" and e.construction>=1 and e.hp>0 and e.pos.distance_to(target.pos)<=220)
			if not protected:
				target.hp-=rules.special.calamity_damage_per_second*delta
				target.last_attacker=effect.owner
				target.last_hit=elapsed
	for e in entities:
		if e.aboard>=0:
			var transport:=find_entity(e.aboard)
			if not transport.is_empty(): e.pos=transport.pos
	special_effects=special_effects.filter(func(effect): return effect.remaining>0)
	# Conferido uma vez por segundo: percorrer todas as entidades por jogador a cada passo era desperdício.
	wonder_clock+=delta
	if wonder_clock>=1.0:
		for side in range(players.size()):
			if entities.any(func(e): return e.owner==side and e.kind=="wonder" and e.construction>=1 and e.hp>0): players[side].wonder_time+=wonder_clock
			else: players[side].wonder_time=0.0
		wonder_clock=0.0
	super.tick(delta)

func entity_died(e: Dictionary) -> void:
	if e.get("retired",false): return
	players[e.owner].stats.lost+=1
	if e.get("last_attacker",-1)>=0 and e.last_attacker!=e.owner: players[e.last_attacker].stats.kills+=1
	if e.kind=="farm":
		var deposit:=find_deposit(200000+e.id)
		if not deposit.is_empty(): deposit.remaining=0.0

func check_victory() -> void:
	var survivors: Array=[]
	for side in range(players.size()):
		if not entities.any(func(e): return e.owner==side and e.kind in ["town","settlement"] and e.hp>0): players[side].eliminated=true
		if not players[side].eliminated: survivors.append(side)
		if match_options.wonder_victory and not players[side].eliminated and players[side].wonder_time>=rules.wonder.hold_seconds:
			winner=side
	if survivors.size()>0 and survivors.all(func(side): return is_allied(survivors[0],side)): winner=survivors[0]
	if survivors.is_empty(): winner=-2
	if winner>=0:
		for side in range(players.size()): players[side].victorious=is_allied(side,winner) and not players[side].eliminated
		message="Vitória! Seu lado venceu a partida." if players[0].victorious else "Derrota. Seu lado foi eliminado."
	elif winner==-2: message="Empate. Todos os lados foram eliminados."

func set_relation(owner_id: int,other: int,relation: String) -> bool:
	if remote_order.is_valid(): return remote_order.call("relation",[other,relation])
	if other<0 or other>=players.size() or owner_id==other or relation not in ["ally","enemy"]: return false
	if players[owner_id].get("team",0)>0:
		message="As equipes desta partida são fixas."
		return false
	players[owner_id].relations[other]=relation
	if other in ai_players and players[other].get("team",0)==0: players[other].relations[owner_id]=relation
	update_visibility()
	return true

func tribute(owner_id: int,other: int,resource: String,amount: float) -> bool:
	if remote_order.is_valid(): return remote_order.call("tribute",[other,resource,amount])
	if other<0 or other>=players.size() or other==owner_id or players[other].eliminated or resource not in rules.resources or not is_finite(amount) or amount<=0: return false
	if not pay(owner_id,{resource:amount}): return false
	players[other].resources[resource]+=amount
	if owner_id==0 or other==0: announce("Tributo: "+str(int(amount))+" "+resource+" enviado a "+players[other].name+".")
	return true

func update_visibility() -> void:
	visible_cells=[]
	var origins: Array=[]
	for side in range(players.size()):
		visible_cells.append({})
		origins.append({})
	for e in entities:
		if e.hp>0 and e.aboard<0: origins[e.owner][Vector2i(e.pos/64.0)]=true
	for side in range(players.size()):
		var radius: float=rules.navigation.vision_radius*bonus(side,"vision",[])
		if entities.any(func(e): return e.owner==side and e.kind=="wonder" and e.construction>=1): radius*=rules.wonder.vision_multiplier
		var cells:=ceili(radius/64)
		if not vision_offsets.has(radius):
			var offsets: Array[Vector2i]=[]
			for y in range(-cells,cells+1):
				for x in range(-cells,cells+1):
					if Vector2(x,y).length_squared()*4096<=radius*radius: offsets.append(Vector2i(x,y))
			vision_offsets[radius]=offsets
		for origin in origins[side]:
			for offset in vision_offsets[radius]:
				var cell: Vector2i=origin+offset
				visible_cells[side][cell]=true
	var original:=visible_cells.duplicate(true)
	for side in range(players.size()):
		for other in range(players.size()):
			if side!=other and is_allied(side,other): visible_cells[side].merge(original[other])
		seen[side].merge(visible_cells[side])

func is_visible(e: Dictionary,viewer: int=0) -> bool:
	if not super.is_visible(e,viewer): return false
	if e.owner==viewer or is_allied(e.owner,viewer) or not definition(e).get("submerged",false): return true
	return sonar_detects(e,viewer)

func sonar_detects(target: Dictionary,viewer: int) -> bool:
	return entities.any(func(ally): return is_allied(viewer,ally.owner) and ally.hp>0 and ally.aboard<0 and definition(ally).get("sonar",0)>0 and ally.pos.distance_to(target.pos)<=definition(ally).sonar)

func save_extra() -> Dictionary:
	return {"match_options":match_options,"special_effects":special_effects,"events":events,"geography":geography}

func validate_extra(payload: Dictionary) -> bool:
	if payload.get("initial",-1)<0 or payload.get("end",14)>13 or payload.initial>payload.end: return false
	if not payload.get("match_options") is Dictionary or not payload.get("special_effects") is Array: return false
	for player in payload.players:
		if not player is Dictionary or player.get("civilization","") not in civilizations: return false
		if not ["resources","era","techs","advance","line_levels","improvements","traditions","stats","team","relations","wonder_time"].all(func(key): return player.has(key)): return false
		if not player.resources is Dictionary or not rules.resources.all(func(key): return player.resources.has(key) and (player.resources[key] is float or player.resources[key] is int) and is_finite(player.resources[key]) and player.resources[key]>=0): return false
		if not player.era is int or player.era<0 or player.era>13 or not player.line_levels is Dictionary or not player.improvements is Dictionary or not player.techs is Array: return false
		if not player.techs.all(func(id): return id in technologies): return false
		for line in player.line_levels:
			if line not in unit_lines or player.line_levels[line] not in unit_lines[line].units: return false
		for line in player.improvements:
			if line not in unit_lines or not player.improvements[line] is Dictionary: return false
			for stat in player.improvements[line]:
				if stat not in rules.improvements or not player.improvements[line][stat] is int or player.improvements[line][stat]<0 or player.improvements[line][stat]>3: return false
	var ids: Dictionary={}
	for e in payload.entities:
		if not ["max_hp","tasks","rally","rally_target","city_rank","staff","gate_open","power","conversion","shield_until","build_queue","passengers","aboard","action","order","target","destination","path","repath","cooldown","cargo","cargo_resource","progress","construction","last_hit","stance","visual_era","anchor","upgrade","mission","service","base","order_point","order_target","patrol_origin","patrol_out"].all(func(key): return e.has(key)): return false
		if ids.has(e.id) or not e.pos.is_finite() or e.max_hp<=0 or not is_finite(e.hp) or not e.tasks is Array or e.tasks.size()>12: return false
		ids[e.id]=true
		for job in e.tasks:
			if not job is Dictionary or not ["type","id","remaining","total","paid"].all(func(key): return job.has(key)): return false
			if job.type not in ["unit","tech","advance","upgrade","improve"] or not is_finite(job.remaining) or job.remaining<0 or job.total<=0: return false
			if job.type=="unit" and job.id not in units: return false
			if job.type=="tech" and job.id not in technologies: return false
			if job.type in ["upgrade","improve"] and job.id not in unit_lines: return false
			if job.type=="upgrade" and job.get("target","") not in unit_lines[job.id].units: return false
			if job.type=="improve" and job.get("stat","") not in rules.improvements: return false
	return true

func load_extra(payload: Dictionary) -> void:
	configure(payload.match_options)
	geography=payload.get("geography",{"kind":"coast"})
	terrain_signature=""
	economy_stamp=-1
	special_effects=payload.special_effects
	events=payload.get("events",[])
	definition_cache.clear()
	territory_clock=0

func snapshot_for(viewer: int) -> Dictionary:
	var state:=super.snapshot_for(viewer)
	var order: Array=range(players.size())
	order[0]=viewer
	order[viewer]=0
	for player in state.players:
		var mapped: Dictionary={}
		for target in player.relations: mapped[order.find(target)]=player.relations[target]
		player.relations=mapped
	state.deposits=[]
	for deposit in deposits:
		var copy: Dictionary=deposit.duplicate(true)
		if copy.get("source","")=="farm":
			var field:=find_entity(copy.farm)
			if field.is_empty() or not is_visible(field,viewer): continue
			copy.owner=order.find(copy.owner)
		state.deposits.append(copy)
	state.match_options=match_options.duplicate(true)
	state.geography=geography
	state.special_effects=[]
	for effect in special_effects:
		if not fog_enabled or effect.owner==viewer or visible_cells[viewer].has(Vector2i(effect.pos/64.0)):
			var copy: Dictionary=effect.duplicate(true)
			copy.owner=order.find(copy.owner)
			state.special_effects.append(copy)
	state.events=events.duplicate(true) if viewer==0 else []
	state.effects=[]
	for effect in effects:
		if not fog_enabled or visible_cells[viewer].has(Vector2i(effect.to/64.0)):
			var copy: Dictionary=effect.duplicate(true)
			copy.owner=order.find(effect.owner)
			state.effects.append(copy)
	return state

func apply_snapshot(state: Dictionary,first: bool=false) -> void:
	definition_cache.clear()
	geography=state.get("geography",{"kind":"coast"})
	economy_stamp=-1
	match_options=state.match_options
	special_effects=state.special_effects
	events=state.events
	effects=state.get("effects",[])
	super.apply_snapshot(state,first)

func dismiss(ids: Array) -> bool:
	if remote_order.is_valid(): return remote_order.call("dismiss",[ids])
	for id in ids:
		var e:=find_entity(id)
		if not e.is_empty(): e.hp=0
	return not ids.is_empty()

func ai_affords(side: int,price: Dictionary,reserve: Dictionary={}) -> bool:
	return price.keys().all(func(resource): return players[side].resources[resource]-price[resource]>=reserve.get(resource,0))

func ai_place(side: int,kind: String,workers: Array,base: Vector2) -> bool:
	var builders: Array=workers.filter(func(e): return e.action not in ["build","staff"] and e.aboard<0)
	if builders.is_empty() or not ai_affords(side,cost(kind,side)): return false
	if buildings[kind].get("shore",false):
		var coast:=shore_near(base)
		if not coast.is_finite(): return false
		for i in range(24):
			var spot:=coast+Vector2.from_angle(i*TAU/24)*48
			if can_build(kind,spot): return build(kind,spot,builders[0].id)
		return false
	var rows: Array=[rules.navigation.water_y+36] if buildings[kind].get("shore",false) else [base.y+180,base.y-180,base.y+340,base.y-340,base.y+510,base.y-510,base.y+680]
	if kind=="settlement": rows=[base.y+780,base.y-780,base.y+1000]
	for y in rows:
		for x in [base.x-180,base.x+180,base.x-340,base.x+340,base.x-520,base.x+520,base.x,base.x-700,base.x+700]:
			var point:=Vector2(x,y)
			if not can_build(kind,point): continue
			builders.sort_custom(func(a,b): return a.pos.distance_squared_to(point)<b.pos.distance_squared_to(point))
			return build(kind,point,builders[0].id)
	return false

func ai_tick(side: int=1) -> void:
	var saved_message: String=message
	var p: Dictionary=players[side]
	var state: Dictionary=ai_states.get(side,{"build":0.0,"raid":650.0})
	var worker_goal:=20 if match_options.difficulty=="easy" else (34 if match_options.difficulty=="hard" else 28)
	var workers: Array=entities.filter(func(e): return e.owner==side and e.kind=="worker" and e.hp>0)
	var own: Array=entities.filter(func(e): return e.owner==side and e.building and e.hp>0)
	var base:=Vector2(rules.opening.bases[side][0],rules.opening.bases[side][1])
	var expansion: Array=own.filter(func(e): return e.kind=="settlement" and e.construction>=1)
	if not expansion.is_empty() and workers.size()>12:
		var city: Dictionary=expansion[0]
		var assigned: int=workers.filter(func(e): return e.action=="staff" and e.target==city.id).size()
		for e in workers:
			if city.staff+assigned>=rules.city.settlement_workers: break
			if e.action in ["build","staff"]: continue
			command([e.id],"staff",city.id)
			assigned+=1
	var gatherers: Array=workers.filter(func(e): return e.action not in ["build","staff","repair"] and not e.get("expedition_reserved",false))
	var cycle: Array=["comida","madeira","comida","madeira","pedra","ouro","comida","ferro","ouro","madeira"]
	if p.era>=8: cycle=["comida","ouro","madeira","comida","ferro","pedra","ouro","ferro","comida","madeira"]
	for i in range(gatherers.size()):
		var e: Dictionary=gatherers[i]
		var resource: String=cycle[i%cycle.size()]
		if workers.size()<3: resource="comida" if i==0 else "madeira"
		var current:=find_deposit(e.target)
		if e.action=="gather" and not current.is_empty() and current.resource==resource and current.remaining>0: continue
		var candidates: Array=deposits.filter(func(d): return d.remaining>0 and d.get("source","")!="fish" and d.resource==resource and (d.get("source","")!="farm" or (d.get("owner",-1)==side and not find_entity(d.farm).is_empty() and find_entity(d.farm).construction>=1 and not workers.any(func(w): return w.action=="gather" and w.target==d.id))))
		candidates.sort_custom(func(a,b): return a.pos.distance_squared_to(e.pos)<b.pos.distance_squared_to(e.pos))
		if not candidates.is_empty(): command([e.id],"gather",candidates[0].id)
	var choices: Array=["barracks","house","temple","granary","archery","academy","workshop","stable","hospital","tower","factory","airport","naval_yard","cyber_factory","cyber_lab"]
	if geography.kind in ["islands","continents","earth"] and workers.size()>=10: choices.insert(2,"dock")
	if p.era>=2 and workers.size()>=12 and own.filter(func(e): return e.kind=="farm").size()<mini(12,workers.size()/3): choices.insert(3,"farm")
	if elapsed>rules.ai.expansion_after and own.filter(func(e): return e.kind in ["town","settlement"]).size()<2: choices.insert(5,"settlement")
	# The ocean is distant; naval construction follows a functioning land economy.
	if workers.size()>=worker_goal: choices.append("dock")
	var next_build: String=""
	for kind in choices:
		if kind not in available_buildings(side): continue
		if kind in ["farm","settlement"] or not own.any(func(e): return e.kind==kind):
			next_build=kind
			break
	var reserve: Dictionary=cost(next_build,side) if next_build!="" else {}
	var spacing:=300.0 if match_options.difficulty=="easy" else (185.0 if match_options.difficulty=="hard" else 230.0)
	var saving: bool=workers.size()>=12 and elapsed>spacing*(p.era-initial_era+1) and p.era<end_era and p.advance.is_empty() and advance_reason(side)==""
	if saving:
		reserve=scaled_cost(eras[p.era+1].cost,modes[mode].advance_cost)
		if advance_era(side): saving=false
	state.build-=rules.ai.decision_interval
	if state.build<=0 and next_build!="" and not saving and workers.filter(func(e): return e.action=="build").size()<2:
		if ai_place(side,next_build,workers,base): state.build=rules.ai.construction_interval
	for building in own:
		if building.construction<1 or not building.tasks.is_empty(): continue
		if building.kind=="town" and workers.size()<worker_goal:
			enqueue(building.id,"worker")
			continue
		if saving: continue
		var upgrades:=upgrade_options(building)
		var upgraded:=false
		for option in upgrades:
			if ai_affords(side,line_upgrade_cost(side,option.line,option.target),reserve) and research_upgrade(building.id,option.line):
				upgraded=true
				break
		if upgraded: continue
		if workers.size()>=14 and elapsed>rules.ai.research_after:
			for id in available_techs(building):
				if ai_affords(side,scaled_cost(technologies[id].cost,modes[mode].research_cost),reserve):
					research(building.id,id)
					break
		if not building.tasks.is_empty(): continue
		var options: Array=available_units(building).filter(func(kind): return kind!="worker" and (units[kind].damage>0 or entities.filter(func(e): return e.owner==side and e.kind==kind).size()<2))
		if not options.is_empty():
			var kind: String=options[random.randi_range(0,options.size()-1)]
			if ai_affords(side,cost(kind,side),reserve): enqueue(building.id,kind)
		if building.tasks.is_empty() and population(side)>population_limit*.7:
			for line in unit_lines:
				if unit_lines[line].building==building.kind and current_unit(side,line)!="" and p.era<unit_lines[line].retire_era:
					var unit: String=current_unit(side,line)
					if ai_affords(side,scaled_cost(cost(unit,side),8),reserve): improve_line(building.id,line,"damage" if units[unit].damage>0 else "hp")
	var army: Array=[]
	for e in entities:
		if e.owner!=side or e.building or e.kind=="worker" or e.hp<=0: continue
		if units[e.kind].line=="fishing" and e.action=="idle":
			var fish: Array=deposits.filter(func(d): return d.get("source","")=="fish" and d.remaining>0)
			fish.sort_custom(func(a,b): return a.pos.distance_squared_to(e.pos)<b.pos.distance_squared_to(e.pos))
			if not fish.is_empty(): command([e.id],"gather",fish[0].id)
		if units[e.kind].damage>0:
			if p.era>=units[e.kind].retire_era and population(side)>population_limit*.9 and e.action=="idle":
				e.retired=true
				e.hp=0
				continue
			army.append(e)
			if e.action=="idle":
				var threats: Array=nearby(base,400).filter(func(enemy): return can_target(e,enemy))
				if not threats.is_empty(): command([e.id],"attack",threats[0].id)
		if e.action=="idle" and "convert" in definition(e).get("abilities",[]):
			var targets: Array=nearby(e.pos,200).filter(func(enemy): return conversion_reason(e,enemy)=="")
			if not targets.is_empty(): command([e.id],"convert",targets[0].id)
		if e.action=="idle":
			var abilities: Array=definition(e).get("abilities",[])
			if "calamity" not in abilities and "shield" not in abilities: continue
			var threats: Array=nearby(e.pos,rules.special.calamity_range).filter(func(enemy): return enemy.hp>0 and enemy.aboard<0 and not is_allied(side,enemy.owner) and is_visible(enemy,side))
			if "calamity" in abilities and e.power>=rules.special.calamity_power and not threats.is_empty():
				command([e.id],"calamity",-1,threats[0].pos)
			elif "shield" in abilities and "energy_shields" in p.techs and e.power>=rules.special.shield_power and e.shield_until<=elapsed and not threats.is_empty():
				command([e.id],"shield",-1,e.pos)
	if elapsed>=state.raid and army.size()>=rules.ai.squad_size:
		var opponents: Array=entities.filter(func(e): return e.kind=="town" and not is_allied(side,e.owner) and not players[e.owner].eliminated)
		opponents.sort_custom(func(a,b): return a.pos.distance_squared_to(base)<b.pos.distance_squared_to(base))
		if not opponents.is_empty():
			for e in army:
				if e.aboard>=0 or e.action=="embark": continue
				if domain(e)=="sea":
					var coast:=shore_near(opponents[0].pos)
					if coast.is_finite(): command([e.id],"attack_move",-1,closest_domain(coast,true))
				elif region_at(e.pos)==region_at(opponents[0].pos) or domain(e)=="air":
					command([e.id],"attack_move",-1,opponents[0].pos)
			state.raid=elapsed+rules.ai.attack_interval*(1.5 if match_options.difficulty=="easy" else 1)
	if geography.kind in ["islands","continents","earth"]: ai_transport(side,base,army)
	ai_states[side]=state
	message=saved_message

func ai_transport(side: int,base: Vector2,army: Array) -> void:
	var opponents: Array=entities.filter(func(e): return e.kind=="town" and e.hp>0 and not is_allied(side,e.owner) and not players[e.owner].eliminated)
	if opponents.is_empty(): return
	opponents.sort_custom(func(a,b): return a.pos.distance_squared_to(base)<b.pos.distance_squared_to(base))
	var target: Dictionary=opponents[0]
	for ship in entities.filter(func(e): return e.owner==side and not e.building and domain(e)=="sea" and units[e.kind].has("transport_capacity")):
		if not ship.has("ai_home_coast"):
			ship.ai_home_coast=shore_near(base)
			ship.ai_target_coast=shore_near(target.pos)
			ship.ai_target_id=target.id
			ship.ai_trip="load"
		var enemy:=find_entity(ship.ai_target_id)
		if enemy.is_empty():
			ship.erase("ai_home_coast")
			continue
		if not ship.ai_home_coast.is_finite() or not ship.ai_target_coast.is_finite(): continue
		var home_water:=closest_domain(ship.ai_home_coast,true)
		var target_water:=closest_domain(ship.ai_target_coast,true)
		if not home_water.is_finite() or not target_water.is_finite(): continue
		if ship.ai_trip=="sail":
			if ship.pos.distance_to(target_water)<45:
				var passengers: Array=ship.passengers.duplicate()
				if unload(ship.id):
					command(passengers,"attack_move",-1,enemy.pos)
					ship.ai_trip="load"
					command([ship.id],"move",-1,home_water)
			elif ship.action=="idle": command([ship.id],"move",-1,target_water)
			continue
		if ship.pos.distance_to(home_water)>45:
			if ship.action=="idle": command([ship.id],"move",-1,home_water)
			continue
		var available: Array=army.filter(func(e): return domain(e)=="land" and e.aboard<0 and e.action!="embark" and e.pos.distance_to(base)<1800)
		var assigned: int=entities.filter(func(e): return e.owner==side and e.action=="embark" and e.target==ship.id and e.aboard<0).size()
		if ship.passengers.size()>=4 or (ship.passengers.size()>0 and available.is_empty() and assigned==0):
			ship.ai_trip="sail"
			command([ship.id],"move",-1,target_water)
		elif assigned+ship.passengers.size()<4:
			for e in available.slice(0,4-assigned-ship.passengers.size()): embark(e.id,ship.id)
