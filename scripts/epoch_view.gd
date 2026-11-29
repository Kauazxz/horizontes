extends "res://scripts/world_view.gd"

## Marca no chão, na cor do jogador, com uma forma por função: dá para saber de quem é
## e o que faz cada boneco mesmo de longe, em qualquer era.
const ROLE_SHAPES:={"workers":"ring","fishing":"ring","melee":"circle","spears":"circle",
	"bows":"triangle","firearms":"triangle","mounted_ranged":"triangle","cavalry":"square","recon":"square",
	"armor":"hexagon","anti_tank":"hexagon","anti_air":"hexagon","artillery":"hexagon","catapults":"hexagon","rams":"hexagon","mechs":"hexagon","siege_mechs":"hexagon",
	"healers":"cross","support_mechs":"cross","priests":"cross","prophets":"cross","commanders":"pentagon","strategists":"pentagon"}
const ROLE_NAMES:={"ring":"trabalho","circle":"combate corpo a corpo","triangle":"ataque à distância","square":"cavalaria e reconhecimento","hexagon":"cerco e blindados","cross":"cura e fé","pentagon":"liderança"}
var role_meshes: Dictionary={}
var role_materials: Dictionary={}

func role_shape(kind: String) -> String:
	var info: Dictionary=sim.units.get(kind,{})
	if info.is_empty() or info.get("domain","land")!="land": return ""
	return ROLE_SHAPES.get(info.get("line",""),"circle")

func role_mesh(shape: String) -> Mesh:
	if role_meshes.has(shape): return role_meshes[shape]
	var mesh: Mesh
	if shape=="ring":
		var torus:=TorusMesh.new()
		torus.inner_radius=.30
		torus.outer_radius=.44
		torus.rings=20
		torus.ring_segments=4
		mesh=torus
	elif shape=="cross":
		var bar:=BoxMesh.new()
		bar.size=Vector3(.95,.03,.3)
		mesh=bar
	else:
		var disc:=CylinderMesh.new()
		disc.height=.03
		disc.radial_segments={"triangle":3,"square":4,"hexagon":6,"pentagon":5}.get(shape,20)
		disc.top_radius=.56 if disc.radial_segments<20 else .44
		disc.bottom_radius=disc.top_radius
		disc.rings=1
		mesh=disc
	role_meshes[shape]=mesh
	return mesh

func role_material(owner_id: int) -> StandardMaterial3D:
	if not role_materials.has(owner_id):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=sim.player_color(owner_id).srgb_to_linear()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		role_materials[owner_id]=mat
	return role_materials[owner_id]

## Partida nova pode trocar as cores: os materiais das marcas são refeitos.
func reset_world() -> void:
	role_materials.clear()
	super.reset_world()

func add_role_marker(node: Node3D,e: Dictionary) -> void:
	var shape:=role_shape(e.kind)
	if shape=="" or node.has_node("RoleMarker"): return
	var holder:=Node3D.new()
	holder.name="RoleMarker"
	holder.position.y=.03
	for turn in ([0.0,PI/2] if shape=="cross" else [PI/4 if shape=="square" else 0.0]):
		var piece:=MeshInstance3D.new()
		piece.mesh=role_mesh(shape)
		piece.material_override=role_material(e.owner)
		piece.rotation.y=turn
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(piece)
	node.add_child(holder)

func finish_model(node: Node3D,e: Dictionary) -> Node3D:
	if not node.has_node("SelectionRing"):
		var selection:=ring(2.5 if e.building else .8,Color("9fdfbf"))
		selection.name="SelectionRing"
		selection.visible=false
		node.add_child(selection)
	if not e.get("building",false): add_role_marker(node,e)
	node.set_meta("kind",e.kind)
	node.set_meta("era",e.visual_era)
	node.set_meta("owner",e.owner)
	node.set_meta("rank",e.get("city_rank",0))
	node.set_meta("gate",e.get("gate_open",false))
	return node

func flag(node: Node3D,owner_id: int,position: Vector3=Vector3(-1.8,1.2,1.6)) -> void:
	var banner:=part(node,"town/banner-green",position,1.25)
	tint(banner,sim.player_color(owner_id))

func civil_block(kind: String,era: int,owner_id: int) -> Node3D:
	var node:=Node3D.new()
	if era>=12:
		var models_by_role: Dictionary={"town":"future_large","house":"future_house","barracks":"future_long","hospital":"future_round","academy":"future_dome","cyber_lab":"future_dome","cyber_factory":"future_long","factory":"future_long","workshop":"future_long","airport":"future_house","settlement":"future_house","granary":"future_long","dock":"future_long","naval_yard":"future_long","fortress":"future_large"}
		var building:=part(node,"epochs/"+models_by_role.get(kind,"future_round"),Vector3.ZERO,3.5 if kind!="house" else 2.4)
		if kind in ["town","cyber_lab","academy"]: part(node,"epochs/radar",Vector3(0,3.0,0),1.7)
		if kind in ["factory","cyber_factory","workshop"]: part(node,"epochs/solar",Vector3(2.5,0,1),1.4)
		if kind=="airport": part(node,"vehicles/jet",Vector3(2.6,0,2.1),.65,Vector3(3,.65,3.5))
		if kind=="granary": part(node,"epochs/solar",Vector3(2.6,0,1.5),1.5)
		if kind=="fortress": part(node,"epochs/cannon",Vector3(0,3.1,1),1.1)
		if kind in ["dock","naval_yard"]: dock_platform(node)
		# Base circular com aro na cor do jogador: identifica o dono dos prédios futuristas brancos.
		var pad:=1.9 if kind=="house" else 2.9
		kit(node,"cyl",Vector3(pad,.04,pad),Vector3(0,.02,0),sim.player_color(owner_id))
		kit(node,"cyl",Vector3(pad-.3,.06,pad-.3),Vector3(0,.05,0),Color("56646a"))
		flag(node,owner_id)
		return node
	return industrial_block(kind,era,owner_id)

# Kit procedural das eras industrial e moderna: primitivas simples, malhas e materiais
# compartilhados. Cada função tem silhueta própria (prefeitura, casa, quartel, fábrica...),
# com menos nós do que a montagem anterior feita de peças importadas.
var kit_meshes: Dictionary={}

func kit_mesh(kind: String,size: Vector3) -> Mesh:
	var key:=kind+str(size)
	if kit_meshes.has(key): return kit_meshes[key]
	var mesh: Mesh
	match kind:
		"box":
			mesh=BoxMesh.new()
			mesh.size=size
		"roof":
			mesh=PrismMesh.new()
			mesh.size=size
		"cyl":
			mesh=CylinderMesh.new()
			mesh.top_radius=size.x
			mesh.bottom_radius=size.z
			mesh.height=size.y
			mesh.radial_segments=10
			mesh.rings=1
		"dome":
			mesh=SphereMesh.new()
			mesh.radius=size.x
			mesh.height=size.y
			mesh.is_hemisphere=true
			mesh.radial_segments=12
			mesh.rings=4
	kit_meshes[key]=mesh
	return mesh

func kit(parent: Node3D,kind: String,size: Vector3,pos: Vector3,color: Color,angle: float=0.0) -> MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.mesh=kit_mesh(kind,size)
	item.material_override=material(color)
	item.position=pos
	item.rotation.y=angle
	parent.add_child(item)
	return item

func kit_windows(parent: Node3D,width: float,depth: float,y: float,count: int,glass: Color) -> void:
	# Faixa de janelas na fachada frontal e na lateral visível (+z e +x).
	for i in range(count):
		var x:=-width/2+width*(i+.5)/count
		kit(parent,"box",Vector3(width/count*.55,.42,.06),Vector3(x,y,depth/2+.02),glass)
	for i in range(maxi(1,count-1)):
		var z:=-depth/2+depth*(i+.5)/maxi(1,count-1)
		kit(parent,"box",Vector3(.06,.42,depth/maxi(1,count-1)*.55),Vector3(width/2+.02,y,z),glass)

func industrial_block(kind: String,era: int,owner_id: int) -> Node3D:
	var node:=Node3D.new()
	var modern:=era>=11
	var team: Color=sim.player_color(owner_id)
	var wall:=Color("c9ccc6") if modern else Color("a5644c")
	var trim:=Color("e9e4d6") if modern else Color("dccfb4")
	var roof:=Color("8a989c") if modern else Color("7b8481")
	var glass:=Color("7fb0c4") if modern else Color("33424a")
	var dark:=Color("3a4448")
	match kind:
		"town":
			kit(node,"box",Vector3(4.6,.3,3.8),Vector3(0,.15,0),trim)
			kit(node,"box",Vector3(4.2,2.5,3.2),Vector3(0,1.55,0),wall)
			kit(node,"box",Vector3(4.4,.22,3.4),Vector3(0,2.9,0),trim)
			kit_windows(node,4.2,3.2,1.9,5,glass)
			kit(node,"box",Vector3(1.3,2.0,1.3),Vector3(0,3.9,.3),wall)
			kit(node,"roof",Vector3(1.5,.9,1.5),Vector3(0,5.35,.3),team)
			kit(node,"cyl",Vector3(.36,.06,.36),Vector3(0,4.3,.97),trim).rotation.x=PI/2
			kit(node,"box",Vector3(1.4,.9,.5),Vector3(0,.75,1.85),dark)
		"house","settlement":
			kit(node,"box",Vector3(2.8,1.8,2.6),Vector3(0,.9,0),wall)
			kit(node,"roof",Vector3(2.9,1.1,3.1),Vector3(0,2.35,0),roof,PI/2)
			kit_windows(node,2.8,2.6,1.1,2,glass)
			kit(node,"box",Vector3(.6,1.1,.06),Vector3(.7,.55,1.32),dark)
			kit(node,"box",Vector3(.35,1.0,.35),Vector3(-.8,2.6,-.6),wall.darkened(.2))
			kit(node,"box",Vector3(2.9,.12,.1),Vector3(0,1.82,1.33),team)
		"barracks":
			kit(node,"box",Vector3(4.8,1.9,2.6),Vector3(0,.95,-.3),Color("7d8467") if not modern else wall)
			kit(node,"box",Vector3(5.0,.2,2.8),Vector3(0,1.98,-.3),roof)
			kit(node,"box",Vector3(4.9,.16,.12),Vector3(0,1.75,1.02),team)
			kit_windows(node,4.8,2.6,1.2,4,glass)
			kit(node,"box",Vector3(1.0,1.3,.06),Vector3(0,.65,1.02),dark)
			for x in [-2.2,-1.1,1.1,2.2]: kit(node,"box",Vector3(.12,.7,.12),Vector3(x,.35,2.0),Color("8b7a5e"))
			kit(node,"box",Vector3(4.5,.08,.06),Vector3(0,.6,2.0),Color("8b7a5e"))
		"academy","cyber_lab":
			kit(node,"box",Vector3(4.0,.3,3.4),Vector3(0,.15,0),trim)
			kit(node,"box",Vector3(3.6,2.2,2.8),Vector3(0,1.4,-.2),wall if not modern else trim)
			kit(node,"dome",Vector3(1.2,1.0,1.2),Vector3(0,2.5,-.2),Color("9fb3a8") if not modern else Color("8fb9cc"))
			for x in [-1.2,-.4,.4,1.2]: kit(node,"cyl",Vector3(.14,2.2,.14),Vector3(x,1.4,1.45),trim)
			kit(node,"box",Vector3(3.2,.3,.5),Vector3(0,2.6,1.45),trim)
			kit(node,"box",Vector3(3.4,.1,.06),Vector3(0,2.3,1.72),team)
		"hospital":
			kit(node,"box",Vector3(4.0,2.4,3.0),Vector3(0,1.2,0),Color("e8e7e0"))
			kit(node,"box",Vector3(4.2,.2,3.2),Vector3(0,2.5,0),roof)
			kit_windows(node,4.0,3.0,1.5,4,glass)
			kit(node,"box",Vector3(1.4,.12,.4),Vector3(0,2.66,0),Color("c8453c"))
			kit(node,"box",Vector3(.4,.12,1.4),Vector3(0,2.66,0),Color("c8453c"))
			kit(node,"box",Vector3(1.2,.9,.06),Vector3(0,.45,1.52),dark)
			kit(node,"box",Vector3(4.1,.12,.08),Vector3(0,2.2,1.52),team)
		"factory","cyber_factory","workshop":
			kit(node,"box",Vector3(4.6,2.2,3.4),Vector3(0,1.1,0),wall)
			for i in range(3): kit(node,"roof",Vector3(1.13,.8,4.6),Vector3(0,2.6,-1.13+i*1.13),roof,PI/2)
			kit(node,"cyl",Vector3(.28,3.4,.34),Vector3(-1.5,3.1,-1.1),Color("7b746b"))
			kit(node,"cyl",Vector3(.28,3.0,.34),Vector3(-.7,2.9,-1.1),Color("7b746b"))
			kit(node,"box",Vector3(.6,.18,.6),Vector3(-1.5,4.75,-1.1),Color("c9553f"))
			kit_windows(node,4.6,3.4,1.4,4,glass)
			kit(node,"box",Vector3(1.6,1.5,.06),Vector3(1.0,.75,1.72),dark)
			kit(node,"box",Vector3(4.7,.14,.1),Vector3(0,2.12,1.72),team)
			if kind=="cyber_factory": part(node,"epochs/solar",Vector3(2.8,0,1),1.2)
		"granary":
			for x in [-1.1,.3]:
				kit(node,"cyl",Vector3(.85,3.2,.85),Vector3(x,1.6,-.3),Color("b9b8ad") if modern else Color("c3b596"))
				kit(node,"cyl",Vector3(.05,.7,.9),Vector3(x,3.55,-.3),roof)
			kit(node,"box",Vector3(1.8,1.5,1.6),Vector3(1.6,.75,.6),wall)
			kit(node,"roof",Vector3(2.0,.7,1.8),Vector3(1.6,1.85,.6),roof)
			kit(node,"box",Vector3(1.9,.12,.08),Vector3(1.6,1.45,1.42),team)
		"airport":
			kit(node,"box",Vector3(4.6,.12,4.2),Vector3(0,.06,0),Color("596266"))
			var hangar:=kit(node,"cyl",Vector3(1.8,4.0,1.8),Vector3(-.6,0,-.6),Color("a9b1b1") if modern else Color("8f948e"))
			hangar.rotation.z=PI/2
			hangar.scale=Vector3(1,1,.9)
			kit(node,"box",Vector3(.1,1.6,2.6),Vector3(1.42,.8,-.6),dark)
			kit(node,"box",Vector3(.6,2.2,.6),Vector3(1.8,1.1,1.6),trim)
			kit(node,"box",Vector3(.9,.5,.9),Vector3(1.8,2.45,1.6),glass)
			part(node,"vehicles/jet" if era>=11 else "epochs/biplane",Vector3(.4,0,2.3),.6,Vector3(2.6,.6,3.0))
		"fortress":
			kit(node,"box",Vector3(4.8,1.2,4.2),Vector3(0,.6,0),Color("8f9384"))
			kit(node,"box",Vector3(3.6,1.0,3.0),Vector3(0,1.7,0),Color("7c8174"))
			kit(node,"box",Vector3(3.0,.1,.1),Vector3(0,1.4,1.55),team)
			kit(node,"box",Vector3(1.6,.3,.08),Vector3(0,1.75,1.51),dark)
			part(node,"epochs/cannon",Vector3(0,2.2,0),1.3)
		"dock","naval_yard":
			kit(node,"box",Vector3(3.2,1.8,2.4),Vector3(0,.9,.6),wall)
			kit(node,"roof",Vector3(2.6,.8,3.4),Vector3(0,2.2,.6),roof,PI/2)
			kit(node,"box",Vector3(3.3,.12,.08),Vector3(0,1.6,1.82),team)
			dock_platform(node)
		_:
			kit(node,"box",Vector3(3.6,2.2,3.0),Vector3(0,1.1,0),wall)
			kit(node,"box",Vector3(3.8,.2,3.2),Vector3(0,2.3,0),roof)
			kit_windows(node,3.6,3.0,1.4,3,glass)
			kit(node,"box",Vector3(3.7,.12,.08),Vector3(0,2.0,1.52),team)
	flag(node,owner_id,Vector3(-2.4,1.2,1.9))
	return node

func dock_platform(node: Node3D) -> void:
	var platform:=part(node,"survival/floor",Vector3(0,-.1,-3),.2,Vector3(5.5,.2,4))
	tint(platform,Color("78888d"))
	part(node,"boats/boat-fishing-small",Vector3(2.8,0,-3.5),.8)
	part(node,"epochs/radar",Vector3(-2.5,0,-2.5),2.0)

func entity_model(e: Dictionary) -> Node3D:
	var node:=Node3D.new()
	var initial_node:=node
	var era: int=e.visual_era
	if e.building:
		var key: String=""
		var height:=3.6
		match e.kind:
			"town":
				if era<2: node=cabin(true,era,e.owner)
				elif era>=8: node=civil_block("town",era,e.owner)
				else: key="barracks_stone" if era<5 else "barracks_imperial"
				if e.get("city_rank",0)>=2:
					if era<8: part(node,"epochs/tower_stone",Vector3(-2.6,0,-1.3),4.5)
					else: part(node,"epochs/radar",Vector3(-2.6,0,-1.3),4.5)
			"house":
				if era<2: node=cabin(false,era,e.owner)
				elif era>=8: node=civil_block("house",era,e.owner)
				else: key="house_stone" if era<5 else "house_medieval"
				height=2.7
			"settlement","granary":
				if era>=8: node=civil_block(e.kind,era,e.owner)
				else: key="storage_early" if era<3 else "storage_stone"
				height=2.6
				if e.kind=="granary": part(node,"survival/barrel",Vector3(2,0,1),1.0)
			"farm":
				part(node,"epochs/farm_dirt",Vector3.ZERO,.14,Vector3(2.8,.14,2.8))
				part(node,"epochs/crops",Vector3(0,.05,0),.55,Vector3(2.8,.55,2.8))
			"barracks":
				if era>=9: node=civil_block("barracks",era,e.owner)
				else: key="barracks_early" if era<3 else ("barracks_stone" if era<5 else "barracks_medieval")
			"archery": key="archery_early" if era<4 else "archery_medieval"
			"temple":
				key="temple_early" if era<4 else ("temple_stone" if era<6 else "temple_medieval")
				height=4.6
			"tower":
				if era<3: node=super.entity_model(e)
				elif era>=9:
					var column:=part(node,"town/wall",Vector3.ZERO,2.8,Vector3(1.9,2.8,1.9))
					tint(column,Color("789096") if era>=12 else Color("8b9186"))
					part(node,"epochs/cannon",Vector3(0,2.8,0),1.3)
					flag(node,e.owner)
				else: key="tower_stone"
				height=4.3
			"fortress":
				if era>=9: node=civil_block("fortress",era,e.owner)
				else: key="fortress_early" if era<4 else "fortress_medieval"
				height=4.5
			"gate":
				var frame:=part(node,"town/wall-doorway-square-wide",Vector3.ZERO,2.6,Vector3(.55,2.6,2.0))
				tint(frame,Color("8e9186"))
				if not e.get("gate_open",false):
					var door:=part(node,"survival/structure-metal-wall" if era>=8 else "town/wall-wood-door",Vector3.ZERO,1.9,Vector3(.16,1.9,1.35))
					tint(door,Color("6f848b") if era>=8 else Color("a58966"))
			"dock","naval_yard":
				if era<4: node=super.entity_model({"kind":"dock","building":true,"visual_era":era,"owner":e.owner})
				elif era>=8: node=civil_block(e.kind,era,e.owner)
				else: key="dock_medieval"
				height=2.8
			"hospital":
				if era>=8: node=civil_block("hospital",era,e.owner)
				else:
					key="house_stone"
					part(node,"survival/tent",Vector3(2.5,0,1),2.0)
			"academy":
				if era>=8: node=civil_block("academy",era,e.owner)
				else:
					key="house_medieval"
					part(node,"epochs/town_medieval",Vector3(0,0,2.6),1.6)
			"factory","airport","cyber_factory","cyber_lab": node=civil_block(e.kind,era,e.owner)
			"workshop":
				if era>=8: node=civil_block("workshop",era,e.owner)
				else: node=super.entity_model(e)
			"wonder":
				key="temple_medieval"
				height=6.0
				part(node,"epochs/town_medieval",Vector3(0,0,3.5),2.1)
			_: node=super.entity_model(e)
		if key!="":
			part(node,"epochs/"+key,Vector3.ZERO,height)
			flag(node,e.owner)
		if node!=initial_node: initial_node.free()
		return finish_model(node,e)
	var d: Dictionary=sim.units[e.kind]
	var line: String=d.line
	if line in ["mechs","siege_mechs","support_mechs"]:
		var robot:=part(node,"epochs/"+({"mechs":"mech_assault","siege_mechs":"mech_siege","support_mechs":"robot_support"}[line]),Vector3.ZERO,2.7 if line!="support_mechs" else 2.1)
		var animations:=robot.find_children("*","AnimationPlayer",true,false)
		if not animations.is_empty():
			node.set_meta("robot_player",animations[0])
			node.set_meta("support_robot",line=="support_mechs")
			for id in animations[0].get_animation_list(): animations[0].get_animation(id).loop_mode=Animation.LOOP_LINEAR
			animations[0].play("RobotArmature|Robot_Idle" if line=="support_mechs" else "RobotArmature|Idle")
	elif sim.domain(e)=="air":
		var model: String="epochs/helicopter" if line=="helicopters" else ("epochs/biplane" if d.era<11 else "vehicles/jet")
		var aircraft:=part(node,model,Vector3(0,4,0),.95,Vector3(3.6,.95,4.5))
		if d.era<11: tint(aircraft,Color("aaa48e"))
	elif line=="artillery" or line=="anti_air":
		if d.era>=10: army_vehicle(node,1.4,e.owner)
		part(node,"epochs/cannon",Vector3(0,1 if d.era>=10 else 0,0),.75 if d.era>=10 else 1.2,Vector3(1.2,.8,2.1) if d.era>=10 else Vector3.ZERO)
	elif line=="catapults":
		part(node,"epochs/catapult",Vector3.ZERO,1.8 if d.era<5 else 2.5)
	elif line=="submarines":
		var submarine:=part(node,"epochs/submarine",Vector3(0,-.3,0),1.2)
		tint(submarine,Color("586976"))
	elif line=="carriers":
		part(node,"boats/ship-cargo-a",Vector3.ZERO,1.3)
		var deck:=part(node,"survival/floor",Vector3(0,1.1,0),.2,Vector3(2,.2,5))
		tint(deck,Color("697579"))
		part(node,"vehicles/jet",Vector3(0,1.3,.9),.3,Vector3(1.2,.3,1.6))
	elif sim.domain(e)=="sea":
		var model: String="boat-fishing-small" if line=="fishing" else ("ship-cargo-a" if line=="transports" else ("boat-row-large" if d.era<5 else ("boat-sail-a" if d.era<9 else "ship-large")))
		part(node,"boats/"+model,Vector3.ZERO,1.0 if line=="fishing" else 1.8)
	else:
		node=super.entity_model(e)
	if node!=initial_node: initial_node.free()
	return finish_model(node,e)

func sync(delta: float) -> void:
	var old_positions: Dictionary={}
	for id in entity_nodes: old_positions[id]=entity_nodes[id].position
	super.sync(delta)
	for e in sim.entities:
		if not entity_nodes.has(e.id): continue
		var node: Node3D=entity_nodes[e.id]
		if node.has_meta("robot_player"):
			var moved: bool=node.position.distance_to(old_positions.get(e.id,node.position))>.008
			var animation: String="RobotArmature|"+("Robot_Walking" if moved else "Robot_Idle") if node.get_meta("support_robot",false) else "RobotArmature|"+("Walk" if moved else ("Shoot_Small" if e.action=="attack" else "Idle"))
			var player: AnimationPlayer=node.get_meta("robot_player")
			if player.current_animation!=animation: player.play(animation,.15)
