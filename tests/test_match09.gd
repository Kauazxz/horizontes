extends SceneTree
## 0.9.4 — regras de partida no padrão clássico: 8 participantes, sete tipos de mapa,
## seis tamanhos e limite total de unidades dividido entre todos.
const Sim=preload("res://scripts/expansion_simulation.gd")
const Geography=preload("res://scripts/geography.gd")
const Network=preload("res://scripts/match_network.gd")
var checks:=0
var failures:=0

func _initialize() -> void: call_deferred("run")

func check(ok: bool,title: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL: "+title)

func slots(count: int) -> Array:
	var result: Array=[]
	for i in range(count): result.append({"type":"human" if i==0 else "ai","name":"J%d"%i,"civilization":"neutral","color_id":i})
	return result

func match_on(options: Dictionary,count: int):
	var s=Sim.new()
	s.configure(options)
	s.start("neutral",200,0,13,"standard",slots(count))
	return s

func bases_of(s) -> Array:
	return s.rules.opening.bases.map(func(b): return Vector2(b[0],b[1]))

func run() -> void:
	# Oito participantes na Terra.
	var earth=match_on({"map_kind":"earth","seed":42},8)
	check(earth.players.size()==8 and earth.MAX_PLAYERS==8 and Network.MAX_PLAYERS==8,"Eight participants are accepted")
	var colors: Dictionary={}
	for side in range(8): colors[earth.player_color(side).to_html()]=true
	check(colors.size()==8,"Eight distinct player colors")
	var homes: Array=bases_of(earth)
	check(homes.size()==8 and homes.all(func(p): return not earth.is_water(p)),"Eight starts on land on Earth")
	var apart:=true
	for i in range(8):
		for j in range(i): apart=apart and homes[i].distance_to(homes[j])>=Geography.START_DISTANCE
	check(apart,"Earth keeps its separation with eight players")
	check(earth.entities.size()==16,"One cabin and one worker each")
	check(match_on({"map_kind":"earth"},11).players.size()==8,"Extra participants beyond eight are dropped")
	check(earth.save_match("user://match09.hzn"),"Eight-player match saves")
	var restored=Sim.new()
	check(restored.load_match("user://match09.hzn") and restored.players.size()==8,"Eight-player match loads")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://match09.hzn"))

	# Limite total de unidades dividido igualmente.
	check(match_on({"map_kind":"plains","map_size":"tiny","unit_limit":1200},8).population_limit==150,"1200 units among eight is 150 each")
	check(match_on({"map_kind":"plains","map_size":"tiny","unit_limit":1200},4).population_limit==300,"1200 units among four is 300 each")
	check(match_on({"map_kind":"plains","map_size":"tiny","unit_limit":800},2).population_limit==400,"800 units between two is 400 each")
	check(match_on({"map_kind":"plains","map_size":"tiny","unit_limit":777},2).population_limit==200,"An unlisted total falls back to the per-player limit")
	check(match_on({"map_kind":"plains","map_size":"tiny"},2).population_limit==200,"Without a total the per-player limit stands")

	# Sete tipos de mapa, do menor ao maior, com 2 e com 8 participantes.
	var resources: Dictionary={}
	for kind in Geography.CLASSIC_KINDS:
		for size_key in ["tiny","medium","gigantic"]:
			for count in ([2,8] if size_key!="gigantic" else [8]):
				var tag:="%s/%s/%d"%[kind,size_key,count]
				var s=match_on({"map_kind":kind,"map_size":size_key,"seed":7+count},count)
				var extent: Vector2=Geography.SIZES[size_key]
				check(s.geography.kind==kind and Vector2(s.rules.world.width,s.rules.world.height)==extent,"Map kind and size are respected: "+tag)
				var starts: Array=bases_of(s)
				check(starts.size()==count and starts.all(func(p): return Rect2(Vector2.ZERO,extent).has_point(p) and not s.is_water(p)),"Every start is on land: "+tag)
				var spread:=INF
				for i in range(count):
					for j in range(i): spread=minf(spread,starts[i].distance_to(starts[j]))
				check(spread>=600,"Starts are not on top of each other (%d): %s"%[int(spread),tag])
				var supplied:=true
				for home in starts:
					for resource in s.rules.resources:
						if not s.deposits.any(func(d): return d.resource==resource and d.pos.distance_to(home)<=360 and not s.is_water(d.pos)): supplied=false
				check(supplied,"Every start has the five basic resources nearby: "+tag)
				check(s.deposits.all(func(d): return d.get("source","")=="fish" or not s.is_water(d.pos)),"No land resource sits in water: "+tag)
				check(not s.deposits.any(func(d): return d.resource in s.Catalog.MATERIALS),"Classic maps also have only basic deposits: "+tag)
				check(s.entities.size()==count*2,"One cabin and one worker each: "+tag)
				var center:=extent*.5
				var corner:=extent*.03
				match kind:
					"plains","highlands": check(s.terrain_water.is_empty(),"No water at all: "+tag)
					"mediterranean": check(s.is_water(center) and not s.is_water(corner),"Inland sea in the middle, land at the edges: "+tag)
					"continental": check(not s.is_water(center) and s.is_water(corner),"Land in the middle, water around: "+tag)
					_: check(s.is_water(corner) and not s.terrain_water.is_empty(),"Islands are surrounded by water: "+tag)
				if size_key=="medium" and count==2:
					resources[kind]=s.deposits.filter(func(d): return d.get("source","")!="fish").size()
					if kind in ["tournament_islands","small_islands"]: check(s.region_at(starts[0])!=s.region_at(starts[1]),"Each player has an island of their own: "+tag)
					if kind=="large_islands": check(s.region_at(starts[0])!=s.region_at(starts[1]),"Two players on large islands get an island each: "+tag)
					if kind in Geography.LAND_KINDS: check(s.deposits.any(func(d): return d.pos.y<500),"Resources also reach the top of a land map: "+tag)
					if kind=="continental": check(s.region_at(starts[0])==s.region_at(starts[1]),"The continent is one landmass: "+tag)
					check(Geography.overseas(kind)==(kind in Geography.SEA_KINDS),"AI knows whether it needs boats: "+tag)
	check(resources.highlands>resources.continental and resources.plains<resources.continental,"Highlands are rich and plains are sparse (%d / %d / %d)"%[resources.highlands,resources.continental,resources.plains])

	var shared=match_on({"map_kind":"large_islands","map_size":"medium","seed":5},4)
	var seats: Array=bases_of(shared)
	check(shared.region_at(seats[0])==shared.region_at(seats[2]) and shared.region_at(seats[0])!=shared.region_at(seats[1]),"With four players each large island holds a pair")
	# O limite dividido vale também nos outros mundos.
	var limited=match_on({"map_kind":"plains","map_size":"tiny","unit_limit":1200},2)
	var moon=limited.create_territory("moon")
	check(limited.population_limit==600 and moon.population_limit==600,"Colony worlds share the divided unit limit (%d)"%moon.population_limit)
	moon.coordinator=null

	# Mesma semente, mesmo mapa; semente diferente, mapa diferente.
	var first=match_on({"map_kind":"small_islands","map_size":"medium","seed":99},4)
	var second=match_on({"map_kind":"small_islands","map_size":"medium","seed":99},4)
	var third=match_on({"map_kind":"small_islands","map_size":"medium","seed":100},4)
	check(first.rules.opening.bases==second.rules.opening.bases and first.geography.land.size()==second.geography.land.size(),"Same seed gives the same map")
	check(first.rules.opening.bases!=third.rules.opening.bases,"Another seed gives another map")
	check(first.save_match("user://match09b.hzn"),"Classic map saves")
	var again=Sim.new()
	check(again.load_match("user://match09b.hzn") and again.geography.kind=="small_islands" and again.is_water(Vector2(20,20)),"Classic map loads with its geography")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://match09b.hzn"))
	var guest=Sim.new()
	guest.apply_snapshot(first.snapshot_for(2),true)
	check(guest.geography==first.geography and guest.rules.world.width==first.rules.world.width,"Network guest receives the same classic map")

	# Sala de rede: vagas até oito.
	var net=Network.new()
	net.sim=Sim.new()
	net.hosting=true
	net.active=true
	net.members=[{"peer":1,"name":"Anfitrião","ready":true,"continent":0,"color_id":0}]
	net.set_ai_count(20)
	check(net.ai_count==7,"A room takes the host plus seven more")
	net.free()
	print("Match09: %d checks; %d failures"%[checks,failures])
	quit(1 if failures else 0)
