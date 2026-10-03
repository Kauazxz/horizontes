extends SceneTree
const Sim=preload("res://scripts/expansion_simulation.gd")
const Network=preload("res://scripts/match_network.gd")
var server
var guests: Array=[]
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(value: bool,description: String) -> void:
	checks+=1
	if not value: failures+=1; printerr("FAIL: "+description)
func peer_node():
	var net=Network.new()
	net.sim=Sim.new()
	net.sim.start()
	root.add_child(net)
	return net
func pump(seconds: float) -> void:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<until:
		if server.in_match: server.sim.tick(.05)
		await create_timer(.05).timeout
func run() -> void:
	server=peer_node()
	check(server.host("Host","british",0,{"limit":200,"first":12,"last":13,"mode":"standard","map_kind":"earth","draft":true},24967),"Host UDP room")
	for i in range(5):
		var guest=peer_node()
		guests.append(guest)
		check(guest.join("127.0.0.1","Amigo %d"%i,"british",24967),"Guest connects")
	await pump(1)
	check(server.members.size()==6,"Six real network participants")
	check(not server.can_start(),"Readiness required")
	var regions: Dictionary={}
	var colors: Dictionary={}
	for m in server.members: regions[m.continent]=true; colors[m.color_id]=true
	check(regions.size()==6 and colors.size()==6,"Exclusive regions and colors")
	check(server.apply_start_choice(server.members[1].peer,server.members[0].continent,server.members[1].color_id),"Continents are not player-selected")
	server.set_ready(true)
	for guest in guests: guest.set_ready(true)
	await pump(.5)
	check(server.can_start() and server.start_match(),"All ready starts match")
	var deadline: int=Time.get_ticks_msec()+30000
	while guests.any(func(client): return not client.in_match) and Time.get_ticks_msec()<deadline: await pump(.2)
	for guest in guests:
		print("Guest state: ",guest.local_name," / ",guest.sim.players[0].name," match=",guest.in_match," notice=",guest.notice)
		check(guest.in_match and guest.sim.players[0].name==guest.local_name,"Local ownership remapped")
	var guest=guests[0]
	var side: int=server.peer_owners[guest.peer.get_unique_id()]
	var mars=server.sim.create_territory("mars")
	var pos:=Vector2(mars.rules.opening.bases[side][0],mars.rules.opening.bases[side][1])
	var habitat: Dictionary=mars.spawn("habitat",side,pos,true)
	var worker: Dictionary=mars.spawn("worker",side,pos+Vector2(80,70))
	var foreign: Dictionary=mars.spawn("habitat",0,pos+Vector2(350,0),true)
	mars.players[side].resources.gelo=100
	mars.update_visibility()
	deadline=Time.get_ticks_msec()+30000
	while guests.any(func(client): return client.sim.territory("mars")==null) and Time.get_ticks_msec()<deadline: await pump(.2)
	var remote=guest.sim.territory("mars")
	check(remote!=null and remote.find_entity(worker.id).owner==0,"Colony synchronized for guest")
	if remote==null:
		for client in guests: client.close(); client.free()
		server.close(); server.free(); quit(1); return
	remote.produce(habitat.id,"melt")
	await pump(.5)
	check(habitat.tasks.size()==1 and mars.players[side].resources.gelo==80,"Colony recipe charged exactly once on host")
	remote.set_repeat(habitat.id,true)
	remote.command([worker.id],"move",-1,pos+Vector2(180,180))
	await pump(.5)
	check(habitat.get("repeat_production",false) and worker.order_point==pos+Vector2(180,180),"Repeat and movement reach correct territory")
	check(not server.execute_order(side,"territory",["mars","produce",[foreign.id,"melt"]]),"Foreign colony orders rejected")
	check(not server.execute_order(side,"territory",["missing","produce",[habitat.id,"melt"]]),"Unknown world rejected")
	check(not server.execute_order(side,"territory",["mars","territory",[]]),"Nested dispatch rejected")
	for world in server.sim.worlds():
		for e in world.entities:
			if e.owner==side and e.kind=="town": e.hp=0
	await pump(.5)
	check(not guest.sim.players[0].eliminated,"Colony survival replicated after Earth loss")
	guest.close()
	await pump(.5)
	check(side in server.sim.ai_players,"AI takes disconnected player")
	for client in guests: client.close(); client.free()
	server.close()
	server.free()
	print("Expansion network: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
