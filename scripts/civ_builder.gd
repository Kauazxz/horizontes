extends RefCounted
## Criador de civilização por pontos (0.9.4). Um saldo de pontos compra bônus por classe de
## unidade e atributo, bônus de economia e bônus gerais. O catálogo é gerado aqui a partir
## das classes do jogo e entra em `sim.traditions`, o mesmo lugar das tradições antigas,
## para que rede, salvamento e cálculo de bônus continuem os mesmos.
const BUDGET:=100
## [tag das unidades, nome da classe, tem alcance que vale melhorar]
const CLASSES: Array=[["infantry","Infantaria",false],["ranged_infantry","Infantaria de tiro",true],["cavalry","Cavalaria",false],
	["siege","Cerco",true],["artillery","Artilharia",true],["tank","Blindados",true],["ship","Navios",true],["aircraft","Aeronaves",true]]
## [atributo, texto, multiplicador, pontos]
const UNIT_BONUSES: Array=[["damage","Ataque +10%",1.10,10],["hp","Vida +10%",1.10,10],["speed","Velocidade +8%",1.08,6],
	["range","Alcance +8%",1.08,8],["cost","Custo −8%",0.92,8],["production_speed","Produção +10%",1.10,6]]
## [recurso, texto, pontos]
const ECONOMY: Array=[["comida","Coleta de comida +12%",8],["madeira","Corte de madeira +12%",8],["pedra","Extração de pedra +12%",8],
	["ouro","Mineração de ouro +12%",8],["ferro","Mineração de ferro +12%",8],["fish","Pesca +12%",6],["farm","Fazendas +12%",6]]
## [atributo, texto, multiplicador, pontos]
const GENERAL: Array=[["research_speed","Pesquisa +10%",1.10,8],["build_speed","Construção e reparo +10%",1.10,6],["healing","Cura +10%",1.10,4]]
const LEGACY_POINTS:=8

## Acrescenta o catálogo a `sim.traditions`. As doze tradições antigas continuam valendo,
## cada uma por 8 pontos, para que civilizações salvas e partidas em rede as reconheçam.
static func install(sim) -> void:
	for id in sim.traditions:
		sim.traditions[id].points=LEGACY_POINTS
		sim.traditions[id].group="Tradições"
	for entry in CLASSES:
		for bonus in UNIT_BONUSES:
			if bonus[0]=="range" and not entry[2]: continue
			sim.traditions["cb_%s_%s"%[entry[0],bonus[0]]]={"name":entry[1]+": "+bonus[1],"effects":[{"stat":bonus[0],"multiplier":bonus[2],"tag":entry[0]}],"points":bonus[3],"group":entry[1]}
	for entry in ECONOMY:
		sim.traditions["cb_gather_"+entry[0]]={"name":entry[1],"effects":[{"stat":"gather","multiplier":1.12,"resource":entry[0]}],"points":entry[2],"group":"Economia"}
	for entry in GENERAL:
		sim.traditions["cb_"+entry[0]]={"name":entry[1],"effects":[{"stat":entry[0],"multiplier":entry[2]}],"points":entry[3],"group":"Geral"}

static func points(sim,ids: Array) -> int:
	var total:=0
	for id in ids: total+=int(sim.traditions.get(id,{}).get("points",0))
	return total

## Lista limpa: só bônus conhecidos, sem repetição, na ordem recebida, enquanto couberem no saldo.
## É a validação que o anfitrião aplica ao que cada participante envia.
static func valid(sim,value: Variant) -> Array:
	var result: Array=[]
	var spent:=0
	if value is Array:
		for id in value:
			if not id is String or id not in sim.traditions or id in result: continue
			var price: int=int(sim.traditions[id].get("points",LEGACY_POINTS))
			if spent+price>BUDGET: continue
			result.append(id)
			spent+=price
	return result

## Grupos na ordem de exibição, cada um com os ids dos seus bônus.
static func groups(sim) -> Array:
	var order: Array=[]
	var by_group: Dictionary={}
	for id in sim.traditions:
		var group: String=sim.traditions[id].get("group","Tradições")
		if not by_group.has(group):
			by_group[group]=[]
			order.append(group)
		by_group[group].append(id)
	return order.map(func(group): return [group,by_group[group]])

## Quanto valeriam, nesta tabela, os bônus fixos de uma civilização histórica: um ponto por
## ponto percentual a favor, negativo quando o bônus atrapalha. Serve só para comparar.
static func estimate(bonuses: Array) -> int:
	var total:=0.0
	for effect in bonuses:
		var gain: float=(float(effect.multiplier)-1.0)*100.0
		if effect.stat in ["cost","received_damage"]: gain=-gain
		total+=gain
	return roundi(total)
