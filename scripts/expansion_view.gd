extends "res://scripts/epoch_view.gd"
const Catalog=preload("res://scripts/expansion_catalog.gd")
var resource_signature:=""

func shape(parent: Node,mesh: Mesh,pos: Vector3,color: Color) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material(color)
	node.position=pos
	parent.add_child(node)
	return node

func block(parent: Node,pos: Vector3,size: Vector3,color: Color) -> void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	shape(parent,mesh,pos,color)

func rocket(parent: Node,pos: Vector3,owner_id: int,scale_value: float=1.0) -> void:
	var group:=Node3D.new()
	group.position=pos
	group.scale=Vector3.ONE*scale_value
	parent.add_child(group)
	var body:=CylinderMesh.new()
	body.top_radius=.48
	body.bottom_radius=.48
	body.height=3.5
	shape(group,body,Vector3(0,1.9,0),Color("d4dadb"))
	var nose:=CylinderMesh.new()
	nose.top_radius=0
	nose.bottom_radius=.48
	nose.height=1.2
	shape(group,nose,Vector3(0,4.25,0),sim.player_color(owner_id))
	for angle in range(4):
		var fin:=BoxMesh.new()
		fin.size=Vector3(.12,1.1,.8)
		var node:=shape(group,fin,Vector3(sin(angle*PI/2)*.5,.6,cos(angle*PI/2)*.5),sim.player_color(owner_id))
		node.rotation.y=angle*PI/2

## Extratoras e geradores: silhueta própria por função, minério na cor do material e marca na cor do jogador.
func utility_model(e: Dictionary) -> Node3D:
	var node:=Node3D.new()
	var team: Color=sim.player_color(e.owner)
	var def: Dictionary=sim.buildings[e.kind]
	var wood:=Color("7d6a52")
	var dark:=Color("4b4336")
	if def.has("extracts"):
		var ore:=Color(Catalog.MATERIALS[def.extracts].color)
		block(node,Vector3(0,.06,0),Vector3(4,.12,4),Color("5d5343"))
		block(node,Vector3(-.9,.7,-.6),Vector3(1.8,1.4,1.6),wood)
		block(node,Vector3(-.9,1.5,-.6),Vector3(2.0,.2,1.8),team)
		for x in [.5,1.5]:
			for z in [.2,1.2]: block(node,Vector3(x,1.4,z),Vector3(.14,2.8,.14),dark)
		block(node,Vector3(1,2.9,.7),Vector3(1.3,.2,1.3),dark)
		block(node,Vector3(1,3.25,.7),Vector3(.55,.5,.55),ore)
		for pile in [Vector3(-1.2,.3,1.3),Vector3(-.5,.25,1.5),Vector3(-.9,.2,.9)]: block(node,pile,Vector3(.6,.5,.6),ore)
	else:
		match e.kind:
			"windmill":
				block(node,Vector3(0,1.6,0),Vector3(1.1,3.2,1.1),Color("b9ab8f"))
				block(node,Vector3(0,3.4,0),Vector3(1.3,.4,1.3),team)
				block(node,Vector3(0,3.0,.7),Vector3(3.4,.22,.08),Color("e8dfc8"))
				block(node,Vector3(0,3.0,.7),Vector3(.22,3.4,.08),Color("e8dfc8"))
			"water_wheel":
				block(node,Vector3(-.6,.8,0),Vector3(2,1.6,2),wood)
				block(node,Vector3(-.6,1.7,0),Vector3(2.2,.2,2.2),team)
				block(node,Vector3(1.3,.05,0),Vector3(1.2,.1,2.8),Color("4d8fb3"))
				var wheel:=CylinderMesh.new()
				wheel.top_radius=1.2
				wheel.bottom_radius=1.2
				wheel.height=.35
				shape(node,wheel,Vector3(1.3,1.15,0),Color("5a4632")).rotation.z=PI/2
			"coal_plant":
				block(node,Vector3(0,1.1,0),Vector3(3.4,2.2,2.6),Color("6d5a4e"))
				block(node,Vector3(0,2.3,0),Vector3(3.5,.2,2.7),team)
				for x in [-.9,.9]: block(node,Vector3(x,3.0,-.6),Vector3(.6,3.2,.6),Color("4a3f3a"))
				block(node,Vector3(1.9,.3,1.5),Vector3(.9,.6,.9),Color("26262b"))
			_:
				block(node,Vector3(0,.05,0),Vector3(4,.1,4),Color("5d6a6c"))
				for x in [-1.0,1.0]:
					for z in [-1.0,1.0]:
						block(node,Vector3(x,.35,z),Vector3(.12,.7,.12),dark)
						var panel:=BoxMesh.new()
						panel.size=Vector3(1.7,.08,1.5)
						shape(node,panel,Vector3(x,.75,z),Color("23466e")).rotation.x=-.45
				block(node,Vector3(0,.2,1.9),Vector3(4,.1,.12),team)
	flag(node,e.owner)
	return node

func entity_model(e: Dictionary) -> Node3D:
	if e.kind!="oil_platform" and (sim.buildings.get(e.kind,{}).has("extracts") or sim.buildings.get(e.kind,{}).has("generates")):
		return finish_model(utility_model(e),e)
	if e.kind in Catalog.STRUCTURES or e.kind in ["civil_car","farm_drone","colony_assault"]:
		var node:=Node3D.new()
		var team: Color=sim.player_color(e.owner)
		match e.kind:
			"forester":
				block(node,Vector3(0,.04,0),Vector3(4,.08,4),Color("66543b"))
				for x in [-1.1,1.1]:
					for z in [-1.1,1.1]:
						natural_materials(part(node,"natural/tree",Vector3(x,0,z),2.8),e.owner)
				flag(node,e.owner)
			"launch_center":
				block(node,Vector3(0,.12,0),Vector3(5,.24,5),Color("60696c"))
				rocket(node,Vector3.ZERO,e.owner)
				block(node,Vector3(1.4,2,0),Vector3(.35,4,.35),team)
			"oil_platform":
				block(node,Vector3(0,1.2,0),Vector3(4,.35,4),Color("667477"))
				for x in [-1.6,1.6]:
					for z in [-1.6,1.6]: block(node,Vector3(x,.6,z),Vector3(.2,1.2,.2),Color("79766b"))
				block(node,Vector3(0,2.7,0),Vector3(.5,3,.5),team)
			"habitat","orbital_garden":
				part(node,"epochs/future_dome",Vector3.ZERO,2.7)
				part(node,"epochs/solar",Vector3(2.4,.1,0),1.3)
				if e.kind=="orbital_garden": part(node,"epochs/crops",Vector3(0,.1,2),.7,Vector3(2,.7,1.5))
				flag(node,e.owner)
			"shipyard":
				part(node,"epochs/future_long",Vector3.ZERO,2.5)
				rocket(node,Vector3(2,0,1),e.owner,.7)
				flag(node,e.owner)
			"civil_car":
				block(node,Vector3(0,.5,0),Vector3(1.3,.5,2.5),team)
				block(node,Vector3(0,.95,-.2),Vector3(1.1,.45,1.2),Color("667f88"))
				for x in [-.65,.65]:
					for z in [-.8,.8]:
						var wheel:=CylinderMesh.new()
						wheel.top_radius=.3
						wheel.bottom_radius=.3
						wheel.height=.15
						shape(node,wheel,Vector3(x,.3,z),Color("272b2d")).rotation.z=PI/2
			"farm_drone":
				block(node,Vector3(0,1.5,0),Vector3(.5,.2,.7),team)
				for x in [-.6,.6]:
					for z in [-.6,.6]:
						block(node,Vector3(x,1.5,z),Vector3(.9,.05,.12),Color("a8bec5"))
			"colony_assault":
				part(node,"vehicles/jet",Vector3(0,1,0),1.4,Vector3(4,1.4,5))
				block(node,Vector3(0,1.4,0),Vector3(1,.2,2),team)
			_:
				part(node,"epochs/future_round" if e.kind in ["electronics","fusion_forge","recycler"] else "survival/structure-metal",Vector3.ZERO,2.7)
				if e.kind in ["smelter","refinery"]:
					block(node,Vector3(1,2,0),Vector3(.6,4,.6),Color("726857"))
				if e.kind=="extractor": block(node,Vector3(0,2.5,0),Vector3(.25,3,.25),team)
				flag(node,e.owner)
		return finish_model(node,e)
	var result:=super.entity_model(e)
	if not e.building and e.kind=="worker":
		# The worker keeps team-coloured shorts in every era; the tool signals progress.
		if e.visual_era>=8:
			block(result,Vector3(.36,.72,.18),Vector3(.18,.35,.18),Color("738792"))
			block(result,Vector3(.36,.72,.38),Vector3(.10,.12,.28),Color("d1d9dc"))
		elif e.visual_era>=3:
			block(result,Vector3(.36,1,.12),Vector3(.44,.10,.13),Color("a2a9ae"))
	if not e.building and sim.domain(e)=="land" and e.kind!="worker" and "cavalry" not in sim.units[e.kind].tags:
		var role: String=sim.units[e.kind].get("line","")
		if role in ["healers","firearms","spears","melee","bows","anti_tank","priests","prophets"]:
			# Capacete em cúpula, do tamanho da cabeça (o disco largo parecia um prato).
			var hat:=SphereMesh.new()
			hat.radius=.17
			hat.height=.15
			hat.is_hemisphere=true
			hat.radial_segments=12
			hat.rings=4
			shape(result,hat,Vector3(0,1.66,0),Color("e5e4d7") if role=="healers" else (Color("b7a56c") if role in ["priests","prophets"] else (Color("705647") if e.visual_era<3 else Color("8a9397"))))
			if role in ["priests","prophets"]:
				var robe:=CylinderMesh.new()
				robe.top_radius=.23
				robe.bottom_radius=.34
				robe.height=.85
				shape(result,robe,Vector3(0,.65,0),Color("d9c39d"))
				block(result,Vector3(0,1.02,.26),Vector3(.10,.38,.04),sim.player_color(e.owner))
				var hood:=CylinderMesh.new()
				hood.top_radius=.10
				hood.bottom_radius=.22
				hood.height=.28
				shape(result,hood,Vector3(0,1.78,0),Color("d9c39d"))
			if role=="healers":
				block(result,Vector3(0,1.10,.22),Vector3(.22,.07,.025),Color("468e8a"))
				block(result,Vector3(0,1.10,.22),Vector3(.07,.22,.025),Color("468e8a"))
				block(result,Vector3(.34,.75,.05),Vector3(.25,.32,.20),Color("dfe5da"))
				block(result,Vector3(.34,.77,.16),Vector3(.15,.04,.015),Color("468e8a"))
				block(result,Vector3(.34,.77,.16),Vector3(.04,.15,.015),Color("468e8a"))
	return result

func lush_world() -> bool:
	return sim.world_id == "earth"

func cargo_color(key: String) -> String:
	if Catalog.MATERIALS.has(key): return Catalog.MATERIALS[key].color
	return super.cargo_color(key)

func minimap_land_color() -> Color:
	if sim.world_id=="earth": return super.minimap_land_color()
	return Color(Catalog.WORLDS[sim.world_id].color).lightened(.12)

func reset_world() -> void:
	super.reset_world()
	resource_signature=""
	if sim.world_id!="earth":
		ground_material.set_shader_parameter("alien_world",true)
		ground_material.set_shader_parameter("alien_color",Color(Catalog.WORLDS[sim.world_id].color))
		for decoration in decorations: decoration.node.hide()
	update_mineral_colors()

func update_mineral_colors() -> void:
	var signature: String=str([sim.players[0].techs,sim.deposit_revision,sim.world_id])
	if signature==resource_signature: return
	resource_signature=signature
	for d in sim.deposits:
		if not deposit_nodes.has(d.id) or d.resource not in Catalog.MATERIALS and d.resource!="desconhecido": continue
		var color:=Color("676d72") if not sim.knows(d.resource) else Color(Catalog.MATERIALS[d.resource].color)
		tint(deposit_nodes[d.id],color)

func sync(delta: float) -> void:
	super.sync(delta)
	if sim!=null and sim.has_method("knows") and not sim.players.is_empty(): update_mineral_colors()
	if sim!=null and sim.world_id!="earth":
		for decoration in decorations: decoration.node.hide()
