extends RefCounted
## Materiais sem jazida: descoberta na Universidade, extratoras com níveis e
## energia por território. Os números vêm de data/extraction.json.
const Catalog=preload("res://scripts/expansion_catalog.gd")
static var _rules: Dictionary={}

static func rules() -> Dictionary:
	if _rules.is_empty(): _rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/extraction.json"))
	return _rules

static func whole(price: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for key in price: result[key]=int(price[key])
	return result

static func install(sim) -> void:
	var r:=rules()
	for id in Catalog.WORLDS.earth.resources:
		var material: Dictionary=Catalog.MATERIALS[id]
		if sim.technologies.has("identify_"+id):
			sim.technologies["identify_"+id].building="academy"
			sim.technologies["identify_"+id].name="Descobrir "+material.name
		if id=="petroleo": continue
		sim.buildings["extract_"+id]=structure(sim,{"name":"Extratora de "+material.name,"era":int(material.era),"cost":whole(r.extractor_cost),"extracts":id,
			"description":"Extrai %s sem jazida: %d a cada %d segundos, gastando comida. Uma por cidade. Os níveis 2 e 3 pedem energia."%[material.name,int(r.yield[0]),int(r.cycle)]})
	sim.buildings.oil_platform.extracts="petroleo"
	sim.buildings.oil_platform.description="Extrai petróleo na água, junto à costa e perto de um Porto seu. Uma por Porto."
	for id in r.generators:
		var g: Dictionary=r.generators[id]
		var b:=structure(sim,{"name":g.name,"era":int(g.era),"cost":whole(g.cost),"generates":int(g.output),"description":g.description})
		if g.get("shore",false): b.shore=true
		sim.buildings[id]=b
	sim.buildings.academy.name="Universidade"

static func structure(sim,fields: Dictionary) -> Dictionary:
	var b: Dictionary=sim.buildings.workshop.duplicate(true)
	b.merge({"production":[],"radius":36,"relevant":false,"advance_relevant":false},true)
	b.erase("retire_era")
	b.merge(fields,true)
	return b

## Nível lido sempre dentro da faixa: um salvamento adulterado não pode estourar a tabela.
static func level_of(b: Dictionary) -> int:
	return clampi(int(b.get("level",1)),1,rules().yield.size())

## Rendimento por nível: o extrator colonial mantém os 20 por ciclo que tinha na 0.8.
static func yields(sim,b: Dictionary) -> Array:
	return rules().yield if sim.buildings[b.kind].has("extracts") else rules().colony_yield

static func is_extractor(sim,kind: String) -> bool:
	return kind=="extractor" or sim.buildings.get(kind,{}).has("extracts")

static func is_generator(sim,kind: String) -> bool:
	return sim.buildings.get(kind,{}).has("generates")

## Cidade (ou Porto, para a plataforma) que vai abrigar a extratora: a mais
## próxima dentro do raio que ainda não tem uma do mesmo tipo.
static func anchors(sim,kind: String,pos: Vector2,owner_id: int) -> Array:
	var r:=rules()
	var oil: bool=kind=="oil_platform"
	var reach: float=r.dock_radius if oil else r.radius
	var kinds: Array=["dock"] if oil else ["town","settlement"]
	var found: Array=sim.entities.filter(func(e): return e.owner==owner_id and e.building and e.hp>0 and e.construction>=1 and e.kind in kinds and e.pos.distance_to(pos)<=reach)
	found.sort_custom(func(a,b): return a.pos.distance_squared_to(pos)<b.pos.distance_squared_to(pos))
	return found

static func anchor_for(sim,kind: String,pos: Vector2,owner_id: int) -> Dictionary:
	var found:=anchors(sim,kind,pos,owner_id)
	return {} if found.is_empty() else found[0]

## Uma extratora de cada material por região. Vale a distância entre extratoras, não a
## identidade da cidade: cidades coladas, ou uma cidade refeita, não abrem vaga nova.
static func crowded(sim,kind: String,pos: Vector2,owner_id: int) -> bool:
	var r:=rules()
	var gap: float=r.dock_spacing if kind=="oil_platform" else r.spacing
	return sim.entities.any(func(e): return e.owner==owner_id and e.kind==kind and e.hp>0 and e.pos.distance_to(pos)<gap)

static func place_reason(sim,kind: String,pos: Vector2,owner_id: int) -> String:
	var def: Dictionary=sim.buildings.get(kind,{})
	if not def.has("extracts") or sim.world_id!="earth": return ""
	var label: String=Catalog.MATERIALS[def.extracts].name
	if not sim.knows(def.extracts,owner_id): return "Descubra %s na Universidade."%label
	var oil: bool=kind=="oil_platform"
	if anchors(sim,kind,pos,owner_id).is_empty():
		return "A plataforma precisa ficar perto de um Porto seu." if oil else "A extratora precisa ficar perto de uma cidade sua."
	if crowded(sim,kind,pos,owner_id):
		return "Este trecho de costa já tem uma plataforma sua. Use um Porto mais distante." if oil else "Esta região já tem uma extratora de %s. Para extrair mais, funde uma cidade mais longe."%label
	return ""

static func refresh_energy(sim) -> void:
	var r:=rules()
	var state: Dictionary={}
	for side in range(sim.players.size()): state[side]={"supply":0,"demand":0}
	for b in sim.entities:
		if not b.building or b.hp<=0 or b.construction<1 or not state.has(b.owner): continue
		if is_generator(sim,b.kind):
			if not r.generators[b.kind].has("burn") or b.get("fueled",false): state[b.owner].supply+=int(sim.buildings[b.kind].generates)
		elif is_extractor(sim,b.kind):
			state[b.owner].demand+=(level_of(b)-1)*int(r.energy_per_extra_level)
		elif b.kind in r.industry.kinds and sim.players[b.owner].era>=r.industry.era:
			state[b.owner].demand+=int(r.industry.energy)
	sim.energy_state=state

static func powered(sim,owner_id: int) -> bool:
	var state: Dictionary=sim.energy_state.get(owner_id,{})
	return state.get("supply",0)>=state.get("demand",0)

## Velocidade de trabalho de um prédio: a indústria anda mais devagar sem energia, nunca para.
static func work_speed(sim,b: Dictionary) -> float:
	var industry: Dictionary=rules().industry
	if b.kind not in industry.kinds or sim.players[b.owner].era<industry.era or powered(sim,b.owner): return 1.0
	if b.get("tasks",[]).is_empty() or b.tasks[0].type!="recipe": return 1.0
	return industry.unpowered_speed

## Um segundo de jogo: geradores que queimam insumo, medidor de energia e extratoras.
static func tick(sim) -> void:
	var r:=rules()
	var cycle: int=int(r.cycle)
	for b in sim.entities:
		if not b.building or b.hp<=0 or b.construction<1 or not is_generator(sim,b.kind): continue
		var g: Dictionary=r.generators[b.kind]
		if not g.has("burn"): continue
		var clock: int=b.get("gen_clock",0)
		if clock<=0:
			b.fueled=sim.pay(b.owner,g.burn)
			b.gen_clock=cycle-1 if b.fueled else 0
		else: b.gen_clock=clock-1
	refresh_energy(sim)
	for b in sim.entities:
		if not b.building or b.hp<=0 or b.construction<1 or not is_extractor(sim,b.kind): continue
		b.extract_clock=int(b.get("extract_clock",0))+1
		if b.extract_clock<cycle: continue
		var stock: Dictionary=sim.players[b.owner].resources
		var source: Dictionary=deposit_for(sim,b)
		if not sim.buildings[b.kind].has("extracts") and source.is_empty():
			b.starved=false
			continue
		# Sem energia ela trabalha como nível 1: rende e come como nível 1.
		var level: int=level_of(b) if powered(sim,b.owner) else 1
		var food: float=r.food_per_level*level
		if stock.comida<food:
			# Um aviso por episódio, não um por prédio.
			if not b.get("starved",false) and b.owner==0 and not sim.entities.any(func(o): return o.owner==0 and o.hp>0 and o.get("starved",false)): sim.announce("Extratoras paradas: falta comida.")
			b.starved=true
			continue
		stock.comida-=food
		b.starved=false
		b.extract_clock=0
		var amount: float=yields(sim,b)[level-1]
		var resource: String=sim.buildings[b.kind].get("extracts","")
		if not source.is_empty():
			amount=minf(amount,source.remaining)
			source.remaining-=amount
			resource=source.resource
		stock[resource]+=amount
		b.last_yield=amount

## Extrator colonial: a jazida conhecida mais próxima dentro do alcance.
static func deposit_for(sim,b: Dictionary) -> Dictionary:
	if sim.buildings[b.kind].has("extracts"): return {}
	var reach: float=rules().deposit_reach
	var best: Dictionary={}
	for d in sim.deposits:
		if d.remaining<=0 or d.get("source","")!="" or not sim.knows(d.resource,b.owner): continue
		var distance: float=d.pos.distance_to(b.pos)
		if distance<reach and (best.is_empty() or distance<best.pos.distance_to(b.pos)): best=d
	return best

static func level_cost(sim,b: Dictionary) -> Dictionary:
	var r:=rules()
	var costs: Array=r.level_costs if sim.world_id=="earth" else r.colony_level_costs
	var level: int=level_of(b)
	return costs[level-1] if level-1<costs.size() else {}

static func level_up(sim,building_id: int) -> bool:
	var b: Dictionary=sim.find_entity(building_id)
	if b.is_empty() or not b.building or b.hp<=0 or b.construction<1 or not is_extractor(sim,b.kind): return false
	var price:=level_cost(sim,b)
	if price.is_empty(): return false
	if not sim.pay(b.owner,price):
		sim.message="Recursos insuficientes para melhorar."
		return false
	b.level=level_of(b)+1
	return true

## Linha de estado para a seleção.
static func status(sim,b: Dictionary) -> String:
	var r:=rules()
	if is_generator(sim,b.kind):
		if r.generators[b.kind].has("burn") and not b.get("fueled",false): return "Sem carvão: não gera energia"
		return "Gera %d de energia"%int(sim.buildings[b.kind].generates)
	if not is_extractor(sim,b.kind): return ""
	var level: int=level_of(b)
	var lit: bool=powered(sim,b.owner)
	var text:="Nível %d · rende %d a cada %d s"%[level,int(yields(sim,b)[(level if lit else 1)-1]),int(r.cycle)]
	if b.get("starved",false): text+=" · PARADA: falta comida"
	elif level>1 and not lit: text+=" · sem energia: rende como nível 1"
	return text
