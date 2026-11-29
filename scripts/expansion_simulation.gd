extends "res://scripts/epoch_simulation.gd"
const Catalog=preload("res://scripts/expansion_catalog.gd")
const Extraction=preload("res://scripts/extraction_system.gd")
const CivBuilder=preload("res://scripts/civ_builder.gd")
var world_id:="earth"
## Energia por jogador neste território: {dono: {"supply", "demand"}}.
var energy_state: Dictionary={}
var coordinator
var colonies: Dictionary={}
var voyages: Array=[]
var expansion_clock:=0.0
var deposit_revision:=0
var separation_clock:=0.0
var deposit_index: Dictionary={}
var indexed_deposits:=-1

func find_deposit(id: int) -> Dictionary:
	if indexed_deposits!=deposits.size():
		deposit_index.clear()
		for d in deposits: deposit_index[d.id]=d
		indexed_deposits=deposits.size()
	return deposit_index.get(id,{})

func separate_units(delta: float) -> void:
	separation_clock+=delta
	if separation_clock<.1: return
	super.separate_units(separation_clock)
	separation_clock=0

func _init() -> void:
	super()
	Catalog.install(self)
	Extraction.install(self)
	CivBuilder.install(self)

## 0.9.4: a civilização personalizada compra bônus com um saldo de pontos, em vez de duas tradições fixas.
func valid_traditions(value: Variant) -> Array:
	return CivBuilder.valid(self,value)

## Limites totais de unidades oferecidos no menu; cada participante recebe a sua parte igual.
const UNIT_LIMITS: Array=[800,1200,1600]

func configure(options: Dictionary) -> void:
	super.configure(options)
	match_options.unit_limit=int(options.get("unit_limit",0)) if int(options.get("unit_limit",0)) in UNIT_LIMITS else 0
	# 0.9.4: sete mapas clássicos e seis tamanhos, além da Terra.
	if options.get("map_kind","") in Geography.CLASSIC_KINDS: match_options.map_kind=options.map_kind
	match_options.map_size=options.get("map_size","medium") if options.get("map_size","medium") in Geography.SIZES else "medium"

func universe():
	return self if coordinator==null else coordinator.get_ref()

func is_water(point: Vector2) -> bool:
	return super.is_water(point) if world_id=="earth" else false

func cost(kind: String,owner_id: int) -> Dictionary:
	if world_id!="earth" and kind in Catalog.COLONY_COSTS: return Catalog.COLONY_COSTS[kind].duplicate()
	var price: Dictionary=super.cost(kind,owner_id)
	if kind in units and units[kind].get("line","")=="armor":
		price["baterias" if units[kind].era>=12 else "gasolina"]=20
	return price

func save_match(path: String="user://partida.hzn") -> bool:
	if coordinator!=null: return universe().save_match(path)
	return super.save_match(path)

func load_match(path: String="user://partida.hzn") -> bool:
	if coordinator!=null: return universe().load_match(path)
	return super.load_match(path)

func unit_tick(e: Dictionary,delta: float) -> void:
	if (e.kind=="civil_car" or units[e.kind].get("line","")=="armor") and e.action not in ["idle","embark"]:
		var fuel: String="baterias" if units[e.kind].get("line","")=="armor" and units[e.kind].era>=12 else "gasolina"
		var needed:=delta*.08
		if players[e.owner].resources[fuel]<needed:
			e.blocked="Sem "+fuel+". Produza combustível ou baterias neste território."
			return
		players[e.owner].resources[fuel]-=needed
		e.blocked=""
	super.unit_tick(e,delta)

func aircraft_tick(e: Dictionary,delta: float) -> bool:
	if e.kind=="farm_drone": return false
	if e.kind=="colony_assault":
		if e.action=="idle": return false
		if players[e.owner].resources.propelente<delta*.06:
			e.blocked="Sem propelente no território. Reabasteça para operar a nave."
			return true
		players[e.owner].resources.propelente-=delta*.06
		e.blocked=""
		return false
	return super.aircraft_tick(e,delta)

func territory(id: String):
	var root=universe()
	return root if id=="earth" else root.colonies.get(id)

func worlds() -> Array:
	var root=universe()
	return [root]+root.colonies.values()

func start(civ: String="british",limit: int=200,first: int=0,last: int=13,profile: String="standard",slots: Array=[]) -> void:
	indexed_deposits=-1
	colonies.clear()
	voyages.clear()
	rules.map_size=match_options.get("map_size","medium")
	super.start(civ,limit,first,last,profile,slots)
	# 0.9.4: limite total de unidades dividido igualmente entre os participantes.
	if int(match_options.get("unit_limit",0))>0: population_limit=maxi(20,int(match_options.unit_limit)/players.size())
	for p in players:
		p.milestones={}
		p.local_milestones={}
		for resource in Catalog.MATERIALS.keys()+Catalog.PRODUCTS.keys(): p.resources[resource]=0.0
		for material in Catalog.MATERIALS:
			if Catalog.MATERIALS[material].era<first and "identify_"+material in technologies: p.techs.append("identify_"+material)
		if first>=9: p.milestones.cart=true
		if first>=13:
			p.milestones.satellite=true
			p.milestones.internet=true
	energy_state.clear()
	if world_id=="earth":
		# 0.9: a Terra só tem os cinco recursos básicos. Os materiais avançados vêm de
		# descoberta na Universidade e de extratoras (extraction_system.gd), não de jazidas.
		# Every sizeable unoccupied island offers an economic reason to send a boat.
		for polygon in geography.polygons:
			var center:=Vector2.ZERO
			for point in polygon: center+=point
			center/=polygon.size()
			if is_water(center) or entities.any(func(e): return e.pos.distance_to(center)<800): continue
			for index in range(5):
				var point:=center+Vector2.from_angle(index*TAU/5)*100
				if not is_water(point): add_deposit(rules.resources[index],point)
		for d in deposits: d.reserve=d.remaining
		deposit_revision+=1
	update_visibility()

func knows(resource: String,owner_id: int=0) -> bool:
	if resource=="desconhecido": return false
	return resource not in Catalog.MATERIALS or "identify_"+resource not in technologies or "identify_"+resource in players[owner_id].techs

func deposit_name(d: Dictionary, owner_id: int=0) -> String:
	if not knows(d.resource,owner_id): return "? · material desconhecido"
	return Catalog.MATERIALS.get(d.resource,{}).get("name",d.resource.capitalize())

func gather_tick(e: Dictionary,delta: float) -> void:
	var d:=find_deposit(e.target)
	if not d.is_empty() and (not knows(d.resource,e.owner) or d.resource=="petroleo"):
		e.action="idle"
		if e.owner==0: message="Descubra este material na Universidade." if d.resource!="petroleo" else "Petróleo exige plataforma na costa."
		return
	super.gather_tick(e,delta)

func nearest_city(e: Dictionary) -> Dictionary:
	var result:=super.nearest_city(e)
	for b in economy_buildings.get(e.owner,[]):
		if b.owner==e.owner and b.kind=="habitat" and b.hp>0 and b.construction>=1 and (result.is_empty() or b.pos.distance_to(e.pos)<result.pos.distance_to(e.pos)): result=b
	return result

func is_colony() -> bool: return world_id not in ["earth","orbit","moon"]

func milestone(owner_id: int,key: String) -> bool:
	return players[owner_id].get("local_milestones",{}).has(key) or universe().players[owner_id].get("milestones",{}).has(key)

func recipe_reason(id: String,building: Dictionary) -> String:
	if id not in Catalog.RECIPES: return "Receita inexistente."
	if building.is_empty() or building.get("hp",0)<=0: return "Instalação indisponível."
	if building.get("construction",0)<1: return "Aguarde a conclusão da construção."
	if building.get("tasks",[]).size()>=12: return "Fila cheia. Aguarde ou cancele uma ordem."
	var r: Dictionary=Catalog.RECIPES[id]
	var owner_id: int=building.owner
	if building.kind!=r.at: return "Produção em "+buildings[r.at].name
	if players[owner_id].era<r.era: return "Disponível na era "+eras[r.era].name
	if r.has("world") and r.world!=world_id: return "Faça esta pesquisa em "+Catalog.WORLDS[r.world].name
	if id.begins_with("local_") and world_id=="earth": return "Receita para habitats extraterrestres."
	if r.get("colony",false) and not is_colony(): return "Disponível nas colônias planetárias."
	if r.has("needs") and not milestone(owner_id,r.needs): return "Conclua: "+Catalog.RECIPES.get(r.needs,{}).get("name",r.needs)
	if id=="orbital_upgrade" and not milestone(owner_id,"lunar_return"): return "Traga amostras da Lua para a órbita em uma expedição de retorno."
	if r.has("milestone") and milestone(owner_id,r.milestone): return "Marco já concluído."
	if r.has("unit") and population(owner_id)+units[r.unit].population>population_limit: return "Limite de população."
	for resource in r["in"]:
		if players[owner_id].resources.get(resource,0)<r["in"][resource]: return "Falta %d de %s neste território."%[ceili(r["in"][resource]-players[owner_id].resources.get(resource,0)),Catalog.PRODUCTS.get(resource,Catalog.MATERIALS.get(resource,{}).get("name",resource))]
	return ""

func produce(building_id: int,id: String) -> bool:
	if remote_order.is_valid(): return remote_order.call("produce",[building_id,id])
	var b:=find_entity(building_id)
	if b.is_empty(): return false
	var reason:=recipe_reason(id,b)
	if reason!="": message=reason; return false
	if b.tasks.any(func(job): return job.type=="recipe" and job.id==id) and Catalog.RECIPES[id].has("milestone"): return false
	var accepted:=task(b,"recipe",id,Catalog.RECIPES[id]["in"],Catalog.RECIPES[id].get("time",30 if Catalog.RECIPES[id].has("milestone") else 12))
	if accepted and not Catalog.RECIPES[id].has("milestone") and not Catalog.RECIPES[id].has("unit"): b.repeat_recipe=id
	return accepted

func set_repeat(building_id: int,enabled: bool) -> bool:
	if remote_order.is_valid(): return remote_order.call("repeat",[building_id,enabled])
	var b:=find_entity(building_id)
	if b.is_empty() or not b.building: return false
	b.repeat_production=enabled
	return true

func complete_task(e: Dictionary,job: Dictionary) -> void:
	if job.type!="recipe":
		super.complete_task(e,job)
		if job.type in ["advance","tech","upgrade","improve"]:
			var source: Dictionary=players[e.owner].duplicate(true)
			for world in worlds():
				if world==self: continue
				for key in ["era","techs","line_levels","improvements"]: world.players[e.owner][key]=source[key].duplicate(true) if source[key] is Array or source[key] is Dictionary else source[key]
				world.bonus_cache.clear()
				world.definition_cache.clear()
				for unit in world.entities:
					if unit.owner!=e.owner: continue
					if unit.building or unit.kind=="worker": unit.visual_era=source.era
					elif job.type=="upgrade" and world.units[unit.kind].line==job.id and world.units[unit.kind].era<=world.units[job.target].era:
						var action: String=unit.action
						world.change_unit(unit,job.target)
						unit.action=action
				world.refresh_health(e.owner)
		return
	var r: Dictionary=Catalog.RECIPES[job.id]
	for resource in r.out: players[e.owner].resources[resource]+=r.out[resource]
	players[e.owner].local_milestones[job.id]=true
	if r.has("milestone"):
		if r.get("colony",false): players[e.owner].local_milestones[r.milestone]=true
		else: universe().players[e.owner].milestones[r.milestone]=true
	if r.has("unit"):
		spawn(r.unit,e.owner,closest_domain(e.pos+Vector2(80,80),false))
	if e.owner==0: announce(r.name+" concluído.")

func available_buildings(owner_id: int) -> Array:
	var result:=super.available_buildings(owner_id)
	# Extratora só aparece depois de o material ser descoberto na Universidade.
	if world_id=="earth": return result.filter(func(id): return id not in ["habitat","orbital_garden","extractor","shipyard"] and (not buildings[id].has("extracts") or knows(buildings[id].extracts,owner_id)))
	return result.filter(func(id): return id in ["habitat","orbital_garden","extractor","solar_panel","smelter","electronics","refinery","recycler","shipyard","fusion_forge","tower","wall","barracks","factory"])

func available_units(b: Dictionary) -> Array:
	if b.kind=="habitat": return ["worker"]
	return super.available_units(b)

func can_build(kind: String,pos: Vector2,ignore_ids: Array=[]) -> bool:
	if kind=="oil_platform":
		# Sem jazida: basta água junto à costa. O Porto próximo é conferido em place_reason, que conhece o dono.
		return pos.is_finite() and is_water(pos) and closest_domain(pos,false,3).distance_to(pos)<100 and not entities.any(func(e): return e.building and e.hp>0 and e.id not in ignore_ids and e.pos.distance_to(pos)<110)
	return super.can_build(kind,pos,ignore_ids)

## Regras que dependem do dono: material descoberto, cidade ou Porto no raio, uma por âncora.
func place_reason(kind: String,pos: Vector2,owner_id: int) -> String:
	return Extraction.place_reason(self,kind,pos,owner_id)

func build(kind: String,pos: Vector2,worker_id: int) -> bool:
	if remote_order.is_valid(): return super.build(kind,pos,worker_id)
	var worker:=find_entity(worker_id)
	if worker.is_empty(): return false
	var reason:=place_reason(kind,pos,worker.owner)
	if reason!="":
		if worker.owner==0: message=reason
		return false
	var anchor:=Extraction.anchor_for(self,kind,pos,worker.owner) if buildings.get(kind,{}).has("extracts") and world_id=="earth" else {}
	var known:=next_id
	if not super.build(kind,pos,worker_id): return false
	if not anchor.is_empty():
		for e in entities:
			if e.id>=known and e.kind==kind and e.owner==worker.owner: e.city=anchor.id
	return true

func level_up(building_id: int) -> bool:
	if remote_order.is_valid(): return remote_order.call("level",[building_id])
	return Extraction.level_up(self,building_id)

func building_tick(e: Dictionary,delta: float) -> void:
	super.building_tick(e,delta*Extraction.work_speed(self,e))

func local_population(owner_id: int,include_queue: bool=true) -> int:
	var total:=super.population(owner_id,include_queue)
	if include_queue:
		for b in entities:
			if b.owner!=owner_id or b.hp<=0: continue
			for job in b.get("tasks",[]):
				if job.type=="recipe" and Catalog.RECIPES[job.id].has("unit"): total+=units[Catalog.RECIPES[job.id].unit].population
	return total

func population(owner_id: int,include_queue: bool=true) -> int:
	var total:=0
	for world in worlds(): total+=world.local_population(owner_id,include_queue)
	for voyage in universe().voyages:
		if voyage.owner==owner_id:
			for e in voyage.crew: total+=int(units[e.kind].population)
	return total

func create_territory(id: String):
	var root=universe()
	if territory(id)!=null: return territory(id)
	if id not in Catalog.WORLDS: return null
	var child=get_script().new()
	child.world_id=id
	child.coordinator=weakref(root)
	child.configure({"map_kind":"coast","seed":int(match_options.seed)+Catalog.WORLDS.keys().find(id)*101})
	var slots: Array=[]
	for p in root.players: slots.append({"type":p.type,"name":p.name,"civilization":p.civilization,"color_id":p.color_id,"team":p.team,"traditions":p.traditions})
	child.start(root.players[0].civilization,population_limit,initial_era,end_era,mode,slots)
	# O limite de unidades é um só para todos os mundos (start() só aceita os três valores antigos).
	child.population_limit=root.population_limit
	child.entities.clear()
	child.by_id.clear()
	child.deposits.clear()
	child.rules.navigation.water_y=-100
	child.geography={"kind":"coast"}
	child.terrain_signature=""
	child.elapsed=root.elapsed
	for side in range(root.players.size()):
		child.players[side].era=root.players[side].era
		child.players[side].techs=root.players[side].techs.duplicate()
		child.players[side].milestones=root.players[side].milestones
		child.players[side].eliminated=false
	var material_list: Array=Catalog.WORLDS[id].resources.duplicate()
	if id!="orbit":
		# Common trace deposits keep every colony's four-stage chain reachable.
		for common in ["regolito","gelo","silicato","ferro","titanio"]:
			if common not in material_list: material_list.append(common)
		for side in range(root.players.size()):
			var origin:=Vector2(child.rules.opening.bases[side][0],child.rules.opening.bases[side][1])
			for i in range(material_list.size()):
				child.add_deposit(material_list[i],origin+Vector2.from_angle(i*TAU/material_list.size())*250)
				# Equal totals per world; specializations affect reserve, not free income.
				child.deposits[-1].remaining=3000.0 if material_list[i] in Catalog.WORLDS[id].resources else 3000.0/maxi(1,material_list.size()-Catalog.WORLDS[id].resources.size())
	child.rebuild_navigation()
	child.update_visibility()
	child.visibility_clock=float(Catalog.WORLDS.keys().find(id)%8)*.05
	child.separation_clock=float(Catalog.WORLDS.keys().find(id)%2)*.05
	root.colonies[id]=child
	return child

func launch_reason(owner_id: int,destination: String,crew: Array,cargo: Dictionary) -> String:
	if owner_id<0 or owner_id>=players.size() or not crew.all(func(id): return id is int): return "Equipe inválida."
	if destination not in Catalog.WORLDS or destination==world_id: return "Destino inválido."
	if players[owner_id].era<13: return "O programa espacial exige a Era Nanotecnológica."
	if not milestone(owner_id,"satellite") or not milestone(owner_id,"internet"): return "Conclua satélite e rede de comunicação na Terra."
	if not ["space_robotics","space_navigation"].all(func(id): return id in players[owner_id].techs): return "Pesquise robótica espacial na eletrônica e drones de navegação no centro de lançamento."
	if world_id=="earth" and destination!="orbit": return "Da Terra, viaje primeiro à estação orbital."
	if destination not in ["earth","orbit","moon"] and not milestone(owner_id,"orbit2"): return "Melhore a estação para a fase 2 após estudar a Lua."
	if destination=="earth" and world_id!="orbit": return "Retorne primeiro à órbita terrestre."
	var interplanetary: bool=destination not in ["earth","orbit","moon"]
	var assault: bool=crew.any(func(id): return find_entity(id).get("kind","")=="colony_assault")
	if crew.is_empty() or crew.size()>(5 if interplanetary else 10): return "Capacidade: %d passageiros."%(5 if interplanetary else 10)
	if interplanetary and crew.size()!=5 and not assault: return "Colonização exige exatamente cinco passageiros."
	var ids: Dictionary={}
	for id in crew:
		var e:=find_entity(id)
		if ids.has(id) or e.is_empty() or e.owner!=owner_id or e.building or e.aboard>=0 or not e.passengers.is_empty(): return "Equipe inválida ou veículo ainda ocupado."
		ids[id]=true
		if e.kind!="worker" and not worlds().any(func(w): return w.milestone(owner_id,"colony4")) and not assault: return "Expedições iniciais levam trabalhadores; tropas exigem a frota colonial."
	var launchers: Array=entities.filter(func(b): return b.owner==owner_id and b.hp>0 and b.construction>=1 and b.kind in (["launch_center"] if world_id=="earth" else ["habitat","shipyard"]))
	if launchers.is_empty(): return "Construa um centro de lançamento ou habitat operacional."
	for id in crew:
		if not launchers.any(func(b): return b.pos.distance_to(find_entity(id).pos)<320): return "Reúna os passageiros perto do ponto de lançamento."
	var weight:=0.0
	for id in crew: weight+=find_entity(id).get("cargo",0)
	for resource in cargo:
		if resource not in players[owner_id].resources or not (cargo[resource] is int or cargo[resource] is float) or not is_finite(cargo[resource]) or cargo[resource]<0: return "Carga inválida."
		weight+=cargo[resource]
		if players[owner_id].resources[resource]<cargo[resource]+(40 if resource=="propelente" else 0): return "Falta carga ou combustível neste território."
	if weight>1000: return "Carga máxima: 1000 unidades."
	if players[owner_id].resources.propelente<40: return "Faltam 40 de propelente."
	var target=territory(destination)
	var established: bool=target!=null and target.entities.any(func(b): return b.owner==owner_id and b.kind=="habitat" and b.hp>0)
	if destination!="earth" and not established and not assault:
		if not crew.any(func(id): return find_entity(id).kind=="worker"): return "A primeira expedição precisa de um trabalhador."
		if cargo.get("aco",0)<60 or cargo.get("aluminio",0)<40 or cargo.get("comida",0)<30 or cargo.get("agua",0)<20 or cargo.get("oxigenio",0)<20: return "Primeira base: carregue 60 aço, 40 alumínio, 30 comida, 20 água e 20 oxigênio."
	return ""

func launch(owner_id: int,destination: String,crew: Array,cargo: Dictionary) -> bool:
	if remote_order.is_valid(): return remote_order.call("launch",[destination,crew,cargo])
	var reason:=launch_reason(owner_id,destination,crew,cargo)
	if reason!="": message=reason; return false
	create_territory(destination)
	var price: Dictionary=cargo.duplicate()
	price.propelente=price.get("propelente",0)+40
	if not pay(owner_id,price): return false
	var passengers: Array=[]
	for id in crew:
		var e:=find_entity(id)
		passengers.append(e.duplicate(true))
		entities.erase(e)
		by_id.erase(id)
	universe().voyages.append({"owner":owner_id,"from":world_id,"to":destination,"crew":passengers,"cargo":cargo.duplicate(true),"remaining":35.0 if destination in ["earth","orbit","moon"] else 60.0})
	message="Expedição enviada para "+Catalog.WORLDS[destination].name
	update_visibility()
	return true

func arrive(voyage: Dictionary) -> void:
	var target=territory(voyage.to)
	var owner_id: int=voyage.owner
	var origin:=Vector2(target.rules.opening.bases[owner_id][0],target.rules.opening.bases[owner_id][1])
	for resource in voyage.cargo: target.players[owner_id].resources[resource]+=voyage.cargo[resource]
	if voyage.from=="moon" and voyage.to=="orbit" and voyage.cargo.get("regolito",0)>=40 and voyage.cargo.get("gelo",0)>=20 and milestone(owner_id,"lunar_analysis"):
		universe().players[owner_id].milestones.lunar_return=true
	if voyage.to!="earth" and not target.entities.any(func(b): return b.owner==owner_id and b.kind=="habitat" and b.hp>0):
		if target.pay(owner_id,{"aco":60,"aluminio":40}): target.spawn("habitat",owner_id,origin,true)
	for original in voyage.crew:
		var e: Dictionary=original.duplicate(true)
		e.id=target.next_id
		e.expedition_reserved=false
		target.next_id+=1
		e.merge({"pos":target.closest_domain(origin+Vector2(90+voyage.crew.find(original)*20,80),false),"action":"idle","order":"idle","target":-1,"order_target":-1,"base":-1,"path":[],"aboard":-1,"passengers":[],"build_queue":[]},true)
		target.entities.append(e)
		target.by_id[e.id]=e
	target.rebuild_navigation()
	target.update_visibility()
	target.message="Expedição chegou a "+Catalog.WORLDS[voyage.to].name
	message=target.message

func local_tick(delta: float) -> void:
	if world_id!="earth" and entities.is_empty():
		elapsed+=delta
		return
	super.tick(delta)
	# Acumula em vez de reiniciar, com folga para o resíduo de ponto flutuante: assim o bloco
	# roda uma vez por segundo seja o passo de 0,05 ou de 0,1.
	expansion_clock-=delta
	if expansion_clock>0.0001: return
	expansion_clock=maxf(expansion_clock+1.0,0.5)
	for b in entities:
		if b.hp<=0 or b.construction<1: continue
		if b.kind=="forester" and not b.has("repeat_recipe"):
			b.repeat_production=true
			b.repeat_recipe="forest"
		# 0.9: fundição, refinaria e eletrônica de jogador humano repetem a receita por padrão; ele
		# desliga se quiser. A IA escolhe receita a cada vez, e o habitat não pode prender a fila.
		if b.kind in Extraction.rules().repeat_by_default and b.owner not in ai_players and not b.has("repeat_production"): b.repeat_production=true
		if b.building and b.get("repeat_production",false) and b.tasks.is_empty() and b.get("repeat_recipe","")!="":
			if recipe_reason(b.repeat_recipe,b)=="": produce(b.id,b.repeat_recipe)
		if b.kind=="farm_drone":
			if entities.any(func(f): return f.owner==b.owner and f.kind=="farm" and f.pos.distance_to(b.pos)<260) and players[b.owner].resources.baterias>=.02:
				players[b.owner].resources.baterias-=.02
				players[b.owner].resources.comida+=2
	Extraction.tick(self)
	# Controlled reopening of exhausted deposits, away from occupied building footprints.
	if world_id=="earth" and elapsed<5400:
		for d in deposits:
			if d.remaining>0 or d.get("source","") in ["farm","fish"]: continue
			d["exhausted_seconds"]=d.get("exhausted_seconds",0)+1
			if d.exhausted_seconds>=120 and not entities.any(func(b): return b.building and b.pos.distance_to(d.pos)<130):
				d.remaining=d.get("reserve",1800.0)*.35
				d.exhausted_seconds=0
				deposit_revision+=1
	if int(elapsed)%5==0:
		for side in ai_players:
			if not players[side].eliminated: expansion_ai(side)

func ai_tick(side: int=1) -> void:
	if world_id=="earth": super.ai_tick(side)
	ai_gather_materials(side)

func ai_place(side: int,kind: String,workers: Array,base: Vector2) -> bool:
	if kind!="oil_platform" and buildings.get(kind,{}).has("extracts") and world_id=="earth":
		# A grade padrão da IA pode cair fora do raio da cidade; a extratora é procurada em volta de cada cidade.
		var crew: Array=workers.filter(func(e): return e.action not in ["build","staff"] and e.aboard<0)
		if crew.is_empty() or not ai_affords(side,cost(kind,side)): return false
		for city in entities.filter(func(e): return e.owner==side and e.kind in ["town","settlement"] and e.hp>0 and e.construction>=1):
			if place_reason(kind,city.pos,side)!="": continue
			for ring in [150.0,210.0,270.0,330.0,390.0]:
				for step in range(16):
					var point: Vector2=city.pos+Vector2.from_angle(step*TAU/16+ring)*ring
					if can_build(kind,point) and place_reason(kind,point,side)=="": return build(kind,point,crew[0].id)
		return false
	if kind!="oil_platform": return super.ai_place(side,kind,workers,base)
	# A plataforma fica na água, ao alcance de um Porto próprio que ainda não tenha uma.
	var builders: Array=workers.filter(func(e): return e.action not in ["build","staff"] and e.aboard<0)
	if builders.is_empty() or not ai_affords(side,cost(kind,side)): return false
	for dock in entities.filter(func(e): return e.owner==side and e.kind=="dock" and e.hp>0 and e.construction>=1):
		for ring in [140.0,200.0,260.0]:
			for step in range(16):
				var point: Vector2=dock.pos+Vector2.from_angle(step*TAU/16)*ring
				if can_build(kind,point) and place_reason(kind,point,side)=="": return build(kind,point,builders[0].id)
	return false

func ai_gather_materials(side: int) -> void:
	if world_id=="earth": return # 0.9: na Terra os materiais vêm de extratoras, não de jazidas.
	var workers: Array=entities.filter(func(e): return e.owner==side and e.kind=="worker" and e.aboard<0 and e.action not in ["build","staff","repair"] and not e.get("expedition_reserved",false))
	if world_id=="earth": workers=workers.slice(workers.size()-mini(8,workers.size()/3)) if workers.size()>=10 else []
	var choices: Array=deposits.filter(func(d): return d.remaining>0 and knows(d.resource,side) and d.resource!="petroleo" and (world_id!="earth" or d.resource in Catalog.MATERIALS and players[side].resources.get(d.resource,0)<400) and not is_water(d.pos))
	if choices.is_empty(): return
	var assigned: Dictionary={}
	for e in workers:
		choices.sort_custom(func(a,b): return players[side].resources.get(a.resource,0)+assigned.get(a.resource,0)*100+a.pos.distance_to(e.pos)*.1<players[side].resources.get(b.resource,0)+assigned.get(b.resource,0)*100+b.pos.distance_to(e.pos)*.1)
		var d: Dictionary=choices[0]
		assigned[d.resource]=assigned.get(d.resource,0)+1
		if e.target!=d.id or e.action!="gather": command([e.id],"gather",d.id)

func expansion_ai(side: int) -> void:
	var saved_message:=message
	var own: Array=entities.filter(func(e): return e.owner==side and e.hp>0)
	var workers: Array=own.filter(func(e): return e.kind=="worker" and e.aboard<0)
	var priorities: Array=Catalog.RECIPES.keys()
	var recipe_order: Dictionary={}
	for index in range(priorities.size()): recipe_order[priorities[index]]=index
	priorities.sort_custom(func(a,b):
		var am: bool=Catalog.RECIPES[a].has("milestone")
		var bm: bool=Catalog.RECIPES[b].has("milestone")
		return am if am!=bm else recipe_order[a]<recipe_order[b])
	for b in own:
		if not b.building or b.construction<1 or not b.tasks.is_empty(): continue
		if b.kind=="habitat" and workers.size()<12 and enqueue(b.id,"worker"): continue
		for recipe in priorities:
			var r: Dictionary=Catalog.RECIPES[recipe]
			var needed: bool=r.has("milestone") or r.out.keys().any(func(key): return players[side].resources[key]<(360 if key in ["aco","aluminio","computadores","propelente","compostos"] else 160))
			if recipe=="fleet": needed=own.filter(func(e): return e.kind=="colony_assault").size()<6
			if needed and recipe_reason(recipe,b)=="": produce(b.id,recipe); break
	# Melhora extratoras quando paga o nível e a energia do território comporta mais um.
	var meter: Dictionary=energy_state.get(side,{"supply":0,"demand":0})
	var spare: int=meter.supply-meter.demand
	for b in own:
		if spare<=0: break
		if b.building and b.construction>=1 and Extraction.is_extractor(self,b.kind) and not Extraction.level_cost(self,b).is_empty() and ai_affords(side,Extraction.level_cost(self,b)) and level_up(b.id): spare-=1
	if not workers.is_empty() and workers.filter(func(e): return e.action=="build").size()<2:
		var base: Vector2=Vector2(rules.opening.bases[side][0],rules.opening.bases[side][1])
		var mines: Array=buildings.keys().filter(func(id): return id.begins_with("extract_"))
		var choices: Array=(["forester","smelter"]+mines+["windmill","water_wheel","coal_plant","solar_panel","oil_platform","refinery","electronics","recycler","launch_center","fusion_forge"]) if world_id=="earth" else ["orbital_garden","solar_panel","smelter","refinery","recycler","electronics","shipyard","fusion_forge"] # placa solar cedo: sem energia a indústria colonial anda na metade da velocidade
		for id in choices:
			if id not in available_buildings(side) or own.any(func(b): return b.kind==id): continue
			# Gerador só onde falta energia: num território sem indústria ele só atrasaria a base.
			if Extraction.is_generator(self,id) and meter.supply>=meter.demand: continue
			if ai_place(side,id,workers.filter(func(w): return not w.get("expedition_reserved",false)),base): break
	if players[side].era>=13: ai_expedition(side,workers)
	if is_colony():
		var enemies: Array=entities.filter(func(e): return not is_allied(side,e.owner) and e.building and e.hp>0)
		for e in own:
			if e.kind=="colony_assault" and e.action=="idle" and not enemies.is_empty(): command([e.id],"attack_move",-1,enemies[0].pos)
	message=saved_message

func ai_expedition(side: int,workers: Array) -> void:
	if universe().voyages.any(func(v): return v.owner==side and v.from==world_id): return
	if not milestone(side,"satellite") or not milestone(side,"internet"): return
	for id in ["space_robotics","space_navigation"]:
		if id not in players[side].techs:
			for b in entities:
				if b.owner==side and b.kind==technologies[id].building and b.construction>=1 and not has_task(side,"tech",id): research(b.id,id)
			return
	var destination:="orbit" if world_id=="earth" else ""
	if world_id=="orbit": destination="moon" if not milestone(side,"lunar_return") else "mars"
	if world_id=="moon" and milestone(side,"lunar_analysis"): destination="orbit"
	if is_colony() and milestone(side,"colony4"):
		for id in ["aurora","brasa","boreal","cobalto","vespera","veridia"]:
			var other=territory(id)
			if other==null or not other.entities.any(func(e): return e.owner==side and e.kind=="habitat"): destination=id; break
	if destination=="": return
	var target=territory(destination)
	var established: bool=target!=null and target.entities.any(func(e): return e.owner==side and e.kind=="habitat")
	if established and world_id not in ["earth","moon"]: return
	var launchers: Array=entities.filter(func(b): return b.owner==side and b.construction>=1 and b.kind==("launch_center" if world_id=="earth" else "habitat"))
	if launchers.is_empty() or workers.size()<(1 if world_id=="moon" else (3 if established else (16 if world_id=="earth" else 5))): return
	var cargo: Dictionary={"aco":140,"aluminio":80,"comida":100,"agua":100,"oxigenio":70,"pecas":60,"computadores":60,"propelente":120,"compostos":100,"titanio":40}
	if world_id=="moon": cargo={"regolito":40,"gelo":20}
	if established and cargo.keys().all(func(key): return target.players[side].resources[key]>=cargo[key]): return
	if not ai_affords(side,cargo,{"propelente":40}): return
	if destination not in ["earth","orbit","moon"] and not milestone(side,"orbit2"): return
	var team: Array=workers.filter(func(w): return w.action!="build").slice(0,1 if established else (10 if world_id=="earth" else 5))
	cargo=ai_expedition_cargo(team,cargo,not established)
	for e in team:
		e.expedition_reserved=true
		if e.pos.distance_to(launchers[0].pos)>200: command([e.id],"move",-1,launchers[0].pos+Vector2(110,110))
	if launch(side,destination,team.map(func(e): return e.id),cargo):
		for e in team: e.expedition_reserved=false

func ai_expedition_cargo(team: Array,cargo: Dictionary,first_base: bool) -> Dictionary:
	var manifest: Dictionary=cargo.duplicate()
	var weight:=0.0
	for e in team: weight+=e.get("cargo",0)
	for amount in manifest.values(): weight+=amount
	var minimum: Dictionary={"aco":60,"aluminio":40,"comida":30,"agua":20,"oxigenio":20} if first_base else {}
	# Workers keep their gathered loads. Reduce optional manifest quantities,
	# rather than exceeding the same capacity imposed on human expeditions.
	for resource in ["titanio","compostos","computadores","pecas","comida","agua","oxigenio","aco","aluminio","propelente"]:
		if weight<=1000: break
		var reduction: float=minf(weight-1000,maxf(0,manifest.get(resource,0)-minimum.get(resource,0)))
		if reduction>0: manifest[resource]-=reduction; weight-=reduction
	return manifest

func tick(delta: float) -> void:
	if coordinator!=null: local_tick(delta); return
	if winner!=-1: return
	local_tick(delta)
	for world in colonies.values():
		world.ai_players=ai_players.duplicate()
		world.elapsed=elapsed-delta
		for side in range(players.size()):
			for key in ["era","techs","milestones","eliminated","relations","team"]: world.players[side][key]=players[side][key]
		world.local_tick(delta)
	for voyage in voyages.duplicate():
		voyage.remaining-=delta
		if voyage.remaining<=0:
			arrive(voyage)
			voyages.erase(voyage)
	global_victory()

func check_victory() -> void: pass

func global_victory() -> void:
	var survivors: Array=[]
	for side in range(players.size()):
		var viable: bool=worlds().any(func(w): return w.entities.any(func(e): return e.owner==side and e.hp>0 and e.kind in ["town","settlement","habitat"])) or voyages.any(func(v): return v.owner==side and not v.crew.is_empty())
		players[side].eliminated=not viable
		if viable: survivors.append(side)
	if survivors.is_empty(): winner=-2
	elif survivors.size()>1 or players.size()>1:
		if survivors.all(func(side): return is_allied(survivors[0],side)): winner=survivors[0]
	if match_options.wonder_victory:
		for side in survivors:
			if players[side].wonder_time>=rules.wonder.hold_seconds: winner=side
	for world in worlds():
		world.winner=winner
		for side in range(players.size()):
			world.players[side].eliminated=players[side].eliminated
			world.players[side].victorious=winner>=0 and is_allied(side,winner) and not players[side].eliminated

func snapshot_for(viewer: int) -> Dictionary:
	var state:=super.snapshot_for(viewer)
	state.world_id=world_id
	state.deposit_revision=deposit_revision
	state.energy=energy_state.get(viewer,{"supply":0,"demand":0}).duplicate()
	for d in state.deposits:
		if not knows(d.resource,viewer): d.resource="desconhecido"
	if coordinator==null:
		state.colonies={}
		for id in colonies: state.colonies[id]=colonies[id].snapshot_for(viewer)
		state.voyages=[]
		for v in voyages:
			if v.owner!=viewer: continue
			var copy: Dictionary=v.duplicate(true)
			copy.owner=0
			for e in copy.crew: e.owner=0
			state.voyages.append(copy)
	return state

func apply_snapshot(state: Dictionary,first: bool=false) -> void:
	indexed_deposits=-1
	world_id=state.get("world_id","earth")
	if world_id!="earth": rules.navigation.water_y=-100
	deposit_revision=state.get("deposit_revision",0)
	energy_state={0:state.get("energy",{"supply":0,"demand":0})}
	super.apply_snapshot(state,first)
	if state.has("colonies"):
		for id in state.colonies:
			if not colonies.has(id):
				var child=get_script().new()
				child.coordinator=weakref(self)
				colonies[id]=child
			colonies[id].apply_snapshot(state.colonies[id],first or colonies[id].players.is_empty())
		voyages=state.voyages

func full_state() -> Dictionary:
	var state:=super.snapshot_for(0)
	state.players=players.duplicate(true)
	state.entities=entities.duplicate(true)
	state.deposits=deposits.duplicate(true)
	state.seen=seen.duplicate(true)
	state.visible=visible_cells.duplicate(true)
	state.world_id=world_id
	state.next_id=next_id
	state.ai_players=ai_players.duplicate()
	state.ai_states=ai_states.duplicate(true)
	state.random_state=random.state
	return state

func save_extra() -> Dictionary:
	var result:=super.save_extra()
	result.colonies={}
	for id in colonies: result.colonies[id]=colonies[id].full_state()
	result.voyages=voyages.duplicate(true)
	return result

func validate_extra(payload: Dictionary) -> bool:
	if not payload.get("colonies",{}) is Dictionary or not payload.get("voyages",[]) is Array: return false
	if payload.colonies.size()>9 or payload.voyages.size()>120: return false
	if not validate_local(payload): return false
	for id in payload.colonies:
		if id not in Catalog.WORLDS or id=="earth": return false
		var state=payload.colonies[id]
		if not state is Dictionary or state.get("world_id")!=id: return false
		if not ["players","entities","deposits","seen","visible","world","bases","elapsed","winner","initial","end","limit","mode","fog","match_options","special_effects","events","next_id","ai_players","ai_states","random_state"].all(func(k): return state.has(k)): return false
		if not state.players is Array or state.players.size()!=payload.players.size() or not validate_local(state): return false
	var travelers: Dictionary={}
	for v in payload.voyages:
		if not v is Dictionary or not ["owner","from","to","crew","cargo","remaining"].all(func(k): return v.has(k)): return false
		if not v.owner is int or v.owner<0 or v.owner>=payload.players.size() or v.from not in Catalog.WORLDS or v.to not in Catalog.WORLDS: return false
		if v.to!="earth" and not payload.colonies.has(v.to): return false
		if not v.remaining is float or not is_finite(v.remaining) or v.remaining<0 or v.remaining>60: return false
		if not v.crew is Array or v.crew.is_empty() or v.crew.size()>10 or not valid_stock(v.cargo): return false
		for e in v.crew:
			if not e is Dictionary or e.get("kind","") not in units or e.get("owner",-1)!=v.owner or not e.get("pos") is Vector2 or not e.get("id") is int: return false
			var key: String=v.from+":"+str(e.id)
			if travelers.has(key): return false
			travelers[key]=true
	return true

func valid_stock(stock) -> bool:
	if not stock is Dictionary: return false
	for key in stock:
		if key not in rules.resources and key not in Catalog.MATERIALS and key not in Catalog.PRODUCTS: return false
		if not (stock[key] is int or stock[key] is float) or not is_finite(stock[key]) or stock[key]<0: return false
	return true

func validate_local(payload: Dictionary) -> bool:
	if not payload.get("entities") is Array or not payload.get("deposits") is Array: return false
	for p in payload.players:
		if not p is Dictionary or not valid_stock(p.get("resources")) or not p.get("milestones") is Dictionary or not p.get("local_milestones") is Dictionary: return false
		for key in Catalog.MATERIALS.keys()+Catalog.PRODUCTS.keys():
			if not p.resources.has(key): return false
	for d in payload.deposits:
		if not d is Dictionary or not d.get("pos") is Vector2 or not d.pos.is_finite() or not valid_stock({d.get("resource",""):d.get("remaining",-1)}): return false
	var check: Dictionary=payload.duplicate(true)
	for e in check.entities:
		if not e is Dictionary or not e.get("tasks") is Array or not e.get("owner") is int or e.owner<0 or e.owner>=payload.players.size(): return false
		if e.get("kind","") not in units and e.get("kind","") not in buildings: return false
		if not e.get("pos") is Vector2 or not e.get("id") is int: return false
		for job in e.tasks:
			if not job is Dictionary or not job.has("type"): return false
			if job.type!="recipe": continue
			if job.get("id","") not in Catalog.RECIPES or Catalog.RECIPES[job.id].at!=e.kind or not valid_stock(job.get("paid")): return false
			if not (job.get("remaining") is float or job.get("remaining") is int) or not is_finite(job.remaining) or job.remaining<0: return false
			if not (job.get("total") is float or job.get("total") is int) or not is_finite(job.total) or job.total<=0: return false
		e.tasks=e.tasks.filter(func(job): return job.type!="recipe")
	return super.validate_extra(check)

func load_extra(payload: Dictionary) -> void:
	indexed_deposits=-1
	super.load_extra(payload)
	colonies.clear()
	for id in payload.get("colonies",{}):
		var child=get_script().new()
		child.coordinator=weakref(self)
		var state: Dictionary=payload.colonies[id]
		child.apply_snapshot(state,true)
		child.next_id=state.next_id
		child.ai_players=state.ai_players
		child.ai_states=state.ai_states
		child.random.state=state.random_state
		colonies[id]=child
	voyages=payload.get("voyages",[])
