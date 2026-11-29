extends RefCounted
const WORLDS := {
	"earth":{"name":"Terra","color":"66784c","resources":["cobre","estanho","carvao","petroleo","diamante","esmeralda","zinco","niobio","bauxita","titanio","quartzo","litio"]},
	"orbit":{"name":"Estação orbital","color":"283a50","resources":[]},
	"moon":{"name":"Lua","color":"8c8b88","resources":["gelo","regolito","titanio"]},
	"mars":{"name":"Marte","color":"9b503b","resources":["gelo","regolito","ferro","silicato"]},
	"aurora":{"name":"Aurora","color":"496b70","resources":["gelo","quartzo","litio","silicato"]},
	"brasa":{"name":"Brasa","color":"873b2f","resources":["ferro","titanio","niobio","silicato"]},
	"boreal":{"name":"Boreal","color":"9db5be","resources":["gelo","regolito","litio","quartzo"]},
	"cobalto":{"name":"Cobalto","color":"436085","resources":["cobre","zinco","titanio","silicato"]},
	"vespera":{"name":"Véspera","color":"796885","resources":["diamante","esmeralda","niobio","regolito"]},
	"veridia":{"name":"Verídia","color":"567946","resources":["gelo","bauxita","quartzo","silicato"]}
}
const MATERIALS := {
	"cobre":{"name":"Cobre","era":2,"color":"c77949"}, "estanho":{"name":"Estanho","era":2,"color":"acbbc1"},
	"carvao":{"name":"Carvão mineral","era":8,"color":"393941"}, "petroleo":{"name":"Petróleo","era":9,"color":"312b40"},
	"diamante":{"name":"Diamante","era":6,"color":"a3e2f1"}, "esmeralda":{"name":"Esmeralda","era":6,"color":"32b985"},
	"zinco":{"name":"Zinco","era":7,"color":"82a2ae"}, "niobio":{"name":"Nióbio","era":10,"color":"b292c9"},
	"bauxita":{"name":"Bauxita","era":9,"color":"b47762"}, "titanio":{"name":"Titânio","era":10,"color":"bbc3ce"},
	"quartzo":{"name":"Quartzo","era":6,"color":"e0cbdf"}, "litio":{"name":"Lítio","era":11,"color":"dcc3c3"},
	"gelo":{"name":"Gelo","era":0,"color":"a5d9e8"}, "regolito":{"name":"Regolito","era":0,"color":"a59d87"},
	"silicato":{"name":"Silicato colonial","era":0,"color":"96bac1"}
}
const PRODUCTS := {"bronze":"Bronze","aco":"Aço","gasolina":"Gasolina","aluminio":"Alumínio","silicio":"Silício","circuitos":"Circuitos","baterias":"Baterias","computadores":"Computadores","pecas":"Peças mecânicas","propelente":"Propelente","oxigenio":"Oxigênio","agua":"Água","compostos":"Compósitos","carvao_vegetal":"Carvão vegetal"}
const COLONY_COSTS := {
	"smelter":{"aco":30,"regolito":40},"refinery":{"aco":40,"regolito":40},
	"electronics":{"aco":50,"compostos":30},"recycler":{"aco":50,"computadores":10},
	"tower":{"aco":30,"regolito":60},"solar_panel":{"aluminio":20,"pecas":20},"wall":{"regolito":25},"barracks":{"aco":40,"regolito":60},"factory":{"aco":80,"compostos":40}
}
const STRUCTURES := {
	"forester":["Bosque cultivado",1,{"madeira":100,"pedra":30},"Replanta árvores e fornece 12 madeira a cada 15 segundos. Produção renovável; pode ser destruído."],
	"smelter":["Fundição",2,{"madeira":140,"pedra":90},"Metais e ligas. Escolha uma receita na produção."],
	"refinery":["Refinaria",9,{"madeira":180,"ferro":140,"pedra":120},"Transforma petróleo em gasolina e propelente."],
	"oil_platform":["Plataforma de petróleo",9,{"aco":80,"madeira":100},"Instale na costa junto a uma ocorrência de petróleo. Extração automática."],
	"electronics":["Fábrica de eletrônica",11,{"aco":100,"ferro":120,"ouro":80},"Circuitos, baterias, computadores e drones."],
	"launch_center":["Centro de lançamento",12,{"aco":160,"aluminio":100,"computadores":30},"Foguetes para até dez exploradores. Selecione a equipe e a carga no painel Expedições."],
	"habitat":["Cabana espacial",0,{"aco":60,"aluminio":40},"Habitat e depósito local. Permite criar trabalhadores na colônia."],
	"orbital_garden":["Estufa pressurizada",0,{"aco":35,"agua":30,"pecas":20},"Produz alimentos com água e energia do habitat."],
	"extractor":["Extrator colonial",0,{"aco":40,"pecas":20},"Extrai o depósito mais próximo em um raio de 220."],
	"recycler":["Recicladora",12,{"aco":100,"computadores":20},"Recupera materiais de resíduos minerais, consumindo insumos."],
	"shipyard":["Estaleiro interplanetário",0,{"compostos":90,"computadores":35,"aco":100},"Expedições de cinco pessoas e frotas coloniais."],
	"fusion_forge":["Sintetizador de materiais",13,{"compostos":160,"computadores":60,"niobio":80},"Tecnologia futura: transforma regolito e energia em materiais. Mantém produção local após esgotar jazidas."]
}
const RECIPES := {
	"forest":{"name":"Cultivar madeira","at":"forester","era":1,"in":{},"out":{"madeira":12},"time":15},
	"survey_ores":{"name":"Recuperar metais comuns","at":"recycler","era":12,"in":{"pedra":40,"agua":10},"out":{"ferro":20,"cobre":15,"estanho":10}},
	"survey_crystals":{"name":"Recuperar cristais","at":"recycler","era":12,"in":{"pedra":60,"agua":15},"out":{"diamante":8,"esmeralda":8,"quartzo":20}},
	"charcoal":{"name":"Carvão vegetal","at":"smelter","era":2,"in":{"madeira":25},"out":{"carvao_vegetal":20}},
	"bronze":{"name":"Fundir bronze","at":"smelter","era":2,"in":{"cobre":20,"estanho":10,"carvao_vegetal":5},"out":{"bronze":25}},
	"steel":{"name":"Produzir aço","at":"smelter","era":8,"in":{"ferro":25,"carvao":10},"out":{"aco":25}},
	"parts":{"name":"Peças mecânicas","at":"workshop","era":3,"in":{"ferro":20,"madeira":10},"out":{"pecas":20}},
	"cart":{"name":"Construir primeira carroça","at":"workshop","era":2,"in":{"madeira":80,"bronze":20},"out":{},"milestone":"cart"},
	"fuel":{"name":"Refinar gasolina","at":"refinery","era":9,"in":{"petroleo":30},"out":{"gasolina":25}},
	"aluminium":{"name":"Refinar alumínio","at":"smelter","era":9,"in":{"bauxita":30,"carvao":10},"out":{"aluminio":20}},
	"silicon":{"name":"Purificar silício","at":"smelter","era":11,"in":{"quartzo":25,"carvao":10},"out":{"silicio":20}},
	"chips":{"name":"Circuitos","at":"electronics","era":11,"in":{"silicio":15,"cobre":10,"ouro":5},"out":{"circuitos":15}},
	"battery":{"name":"Baterias","at":"electronics","era":11,"in":{"litio":15,"zinco":10},"out":{"baterias":15}},
	"computer":{"name":"Computadores","at":"electronics","era":11,"in":{"circuitos":15,"aluminio":10},"out":{"computadores":10}},
	"optical_modules":{"name":"Módulos ópticos de cristais","at":"electronics","era":12,"in":{"diamante":10,"esmeralda":10,"quartzo":20},"out":{"circuitos":20,"computadores":10}},
	"car":{"name":"Automóvel","at":"factory","era":9,"in":{"aco":40,"pecas":25,"gasolina":20},"out":{},"needs":"cart","unit":"civil_car"},
	"drone":{"name":"Drone agrícola","at":"electronics","era":12,"in":{"computadores":5,"baterias":10,"aluminio":15},"out":{},"unit":"farm_drone"},
	"satellite":{"name":"Lançar satélite de comunicação","at":"launch_center","era":12,"in":{"computadores":20,"propelente":30,"aluminio":30},"out":{},"milestone":"satellite"},
	"internet":{"name":"Rede de comunicação global","at":"electronics","era":12,"in":{"computadores":30,"circuitos":20},"out":{},"milestone":"internet"},
	"propellant":{"name":"Propelente","at":"refinery","era":12,"in":{"petroleo":25,"agua":15},"out":{"propelente":30}},
	"water":{"name":"Tratar água","at":"town","era":0,"in":{"madeira":10},"out":{"agua":25}},
	"melt":{"name":"Derreter gelo","at":"habitat","era":0,"in":{"gelo":20},"out":{"agua":20}},
	"oxygen":{"name":"Produzir oxigênio","at":"habitat","era":0,"in":{"agua":10},"out":{"oxigenio":20}},
	"earth_oxygen":{"name":"Oxigênio para expedições","at":"refinery","era":12,"in":{"agua":10},"out":{"oxigenio":20}},
	"future_water":{"name":"Recuperar água dos minerais","at":"fusion_forge","era":13,"in":{"regolito":20},"out":{"agua":25,"gelo":15}},
	"garden":{"name":"Cultivar alimentos","at":"orbital_garden","era":0,"in":{"agua":10},"out":{"comida":35}},
	"composite":{"name":"Compósitos espaciais","at":"recycler","era":12,"in":{"regolito":30,"titanio":10},"out":{"compostos":25}},
	"lunar_analysis":{"name":"Analisar amostras lunares","at":"habitat","era":0,"in":{"regolito":40,"gelo":20},"out":{},"milestone":"lunar_analysis","world":"moon"},
	"orbital_upgrade":{"name":"Estação orbital · fase 2","at":"habitat","era":0,"in":{"compostos":50,"computadores":20,"regolito":40,"gelo":20},"out":{},"needs":"lunar_analysis","milestone":"orbit2","world":"orbit"},
	"colony2":{"name":"Colônia · fase 2: indústria","at":"habitat","era":0,"in":{"regolito":80,"gelo":40,"ferro":40},"out":{},"milestone":"colony2","colony":true},
	"local_alloy":{"name":"Liga produzida na colônia","at":"smelter","era":0,"in":{"regolito":30,"silicato":15},"out":{"aco":20,"compostos":10},"needs":"colony2","colony":true},
	"colony3":{"name":"Colônia · fase 3: tecnologia","at":"habitat","era":0,"in":{"compostos":60,"computadores":20},"out":{},"needs":"local_alloy","milestone":"colony3","colony":true},
	"local_electronics":{"name":"Eletrônica colonial","at":"electronics","era":0,"in":{"silicato":20,"regolito":25},"out":{"computadores":10,"baterias":10},"needs":"colony3","colony":true},
	"colony4":{"name":"Colônia · fase 4: frota","at":"shipyard","era":0,"in":{"compostos":100,"computadores":35,"propelente":60},"out":{},"needs":"local_electronics","milestone":"colony4","colony":true},
	"local_fuel":{"name":"Propelente extraterrestre","at":"refinery","era":0,"in":{"gelo":20,"regolito":20},"out":{"propelente":25}},
	"local_parts":{"name":"Peças do habitat","at":"habitat","era":0,"in":{"ferro":20},"out":{"pecas":15}},
	"local_aluminium":{"name":"Alumínio do regolito","at":"smelter","era":0,"in":{"regolito":30},"out":{"aluminio":15}},
	"local_steel":{"name":"Aço extraterrestre","at":"smelter","era":0,"in":{"regolito":20,"ferro":20},"out":{"aco":20}},
	"local_water":{"name":"Recuperar água do habitat","at":"habitat","era":0,"in":{"oxigenio":15},"out":{"agua":10}},
	"fleet":{"name":"Nave de assalto colonial","at":"shipyard","era":0,"in":{"compostos":80,"computadores":25,"propelente":30},"out":{},"needs":"colony4","unit":"colony_assault","colony":true},
	"synthesis":{"name":"Sintetizar materiais básicos","at":"fusion_forge","era":13,"in":{"regolito":50,"agua":15},"out":{"ferro":35,"cobre":20,"titanio":10}},
	"synthesis_electronics":{"name":"Sintetizar minerais eletrônicos","at":"fusion_forge","era":13,"in":{"regolito":70,"agua":20},"out":{"litio":15,"zinco":15,"quartzo":20,"niobio":10}},
	"synthesis_rare":{"name":"Sintetizar cristais e metais raros","at":"fusion_forge","era":13,"in":{"regolito":90,"agua":30},"out":{"diamante":10,"esmeralda":10,"ouro":15,"estanho":15}},
	"synthesis_industry":{"name":"Sintetizar insumos industriais","at":"fusion_forge","era":13,"in":{"regolito":70,"agua":25},"out":{"carvao":25,"bauxita":20,"petroleo":15,"pedra":20,"madeira":15}},
	"deep_mine":{"name":"Prospecção profunda","at":"recycler","era":12,"in":{"agua":15},"out":{"regolito":35}}
}

static func install(sim) -> void:
	for id in STRUCTURES:
		var spec: Array=STRUCTURES[id]
		var b: Dictionary=sim.buildings.workshop.duplicate(true)
		b.merge({"name":spec[0],"era":spec[1],"cost":spec[2],"description":spec[3],"production":[],"radius":36},true)
		if id=="habitat": b.tags=["building","city"]
		if id in ["habitat","orbital_garden","extractor","shipyard"]: b.space_only=true
		if id=="oil_platform": b.radius=65; b.shore=true
		sim.buildings[id]=b
	for id in MATERIALS:
		var m: Dictionary=MATERIALS[id]
		if id in ["gelo","regolito","silicato"]: continue
		sim.technologies["identify_"+id]={"name":"Prospectar "+m.name,"building":"town","era":m.era,"cost":{"madeira":40+m.era*10,"comida":30+m.era*10},"time":15+m.era*2,"effects":[],"requires":[]}
	sim.technologies["space_robotics"]={"name":"Robótica de exploração espacial","building":"electronics","era":13,"cost":{"computadores":30,"baterias":20,"aluminio":40},"time":45,"effects":[],"requires":[]}
	sim.technologies["space_navigation"]={"name":"Drones de navegação e pouso","building":"launch_center","era":13,"cost":{"computadores":20,"circuitos":20,"propelente":20},"time":40,"effects":[],"requires":["space_robotics"]}
	for id in ["civil_car","farm_drone","colony_assault"]:
		var unit: Dictionary=sim.units.worker.duplicate(true)
		unit.merge({"name":{"civil_car":"Automóvel","farm_drone":"Drone agrícola","colony_assault":"Nave de assalto"}[id],"tags":["light_vehicle"],"line":"expansion","production_time":25,"damage":0,"cost":{},"speed":120,"hp":200,"range":150,"targets":["land","building"]},true)
		if id=="civil_car": unit.transport_capacity=4
		if id=="farm_drone": unit.domain="air"; unit.armor="air"
		if id=="colony_assault": unit.merge({"domain":"air","damage":60,"hp":1000,"range":230,"attack":"high_explosive","armor":"air","population":5,"tags":["aircraft"]},true)
		sim.units[id]=unit
