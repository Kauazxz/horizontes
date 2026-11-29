extends SceneTree
const Sim = preload("res://scripts/epoch_simulation.gd")
const Network = preload("res://scripts/match_network.gd")
var checks := 0
var failures := 0
var server
var guests: Array = []
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)
func _initialize() -> void: call_deferred("run")
func make_peer():
	var net = Network.new()
	net.sim = Sim.new()
	net.sim.start()
	root.add_child(net)
	return net
func pump(seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds*1000)
	while Time.get_ticks_msec() < deadline:
		if server.in_match: server.sim.tick(.025)
		await create_timer(.025).timeout
func run() -> void:
	server = make_peer()
	check(server.host("Anfitrião","british",0,{"limit":100,"first":0,"last":3,"mode":"standard"},24962), "Open real UDP server")
	for i in range(5):
		var guest = make_peer()
		guests.append(guest)
		check(guest.join("127.0.0.1","Amigo %d" % (i+1),"japanese",24962), "Connect guest " + str(i+1))
	await pump(1.5)
	check(server.members.size() == 6, "Six human peers join actual ENet lobby")
	if server.members.size() != 6:
		printerr("Network setup incomplete: ", server.members)
		finish()
		return
	for guest in guests:
		check(guest.members.size() == 6, "Lobby replicated to guest")
		guest.set_ready(true)
	await pump(.4)
	check(server.can_start(), "Ready players can start")
	server.set_ai_count(5)
	check(server.ai_count == 2, "Six friends leave room for two AIs: the room holds eight")
	server.set_ai_count(0)
	check(server.start_match(), "Host starts authoritative match")
	await pump(.5)
	for guest in guests:
		check(guest.in_match and guest.sim.players.size() == 6, "Match starts on guest")
		check(guest.sim.players[0].name == guest.local_name, "Guest owns local civilization zero")
		check(guest.sim.entities.any(func(e): return e.owner == 0 and e.kind == "worker"), "Guest receives own worker")
		check(not guest.sim.entities.any(func(e): return e.owner != 0), "Hidden enemy entities are not transmitted")
	var guest = guests[0]
	var worker: Dictionary = guest.sim.entities.filter(func(e): return e.owner == 0 and e.kind == "worker")[0]
	var destination: Vector2 = worker.pos + Vector2(110,90)
	guest.sim.command([worker.id], "move", -1, destination)
	await pump(.6)
	check(server.received_orders > 0 and server.sim.find_entity(worker.id).order_point == destination, "Guest order executes on host")
	check(guest.sim.find_entity(worker.id).pos.distance_to(server.sim.find_entity(worker.id).pos) < 30, "Guest sees authoritative movement")
	var enemy_worker: Dictionary = server.sim.entities.filter(func(e): return e.owner == 0 and e.kind == "worker")[0]
	var before: String = enemy_worker.action
	guest.queue_order("command", [[enemy_worker.id], "move", -1, destination, "box"])
	guest.queue_order("build", ["wall",Vector2(INF,0),worker.id])
	guest.queue_order("command", [[worker.id],"arbitrary_method",-1,destination,"box"])
	await pump(.3)
	check(server.rejected_orders >= 3 and enemy_worker.action == before, "Host rejects foreign ownership, nonfinite positions and unknown operations")
	var owner_id: int = server.peer_owners[guest.peer.get_unique_id()]
	var town: Dictionary = server.sim.entities.filter(func(e): return e.owner == owner_id and e.kind == "town")[0]
	server.sim.players[owner_id].resources.comida = 45
	guest.queue_order("enqueue",[town.id,"worker"])
	await pump(.4)
	check(town.queue == ["worker"] and server.sim.players[owner_id].resources.comida == 0, "Remote recruitment charges real resources exactly once")
	for resource in server.sim.rules.resources: server.sim.players[owner_id].resources[resource]=100000.0
	server.sim.players[owner_id].era=1
	var barracks: Dictionary=server.sim.spawn("barracks",owner_id,town.pos+Vector2(220,180),true)
	var gate: Dictionary=server.sim.spawn("gate",owner_id,town.pos+Vector2(-170,230),true)
	var soldier: Dictionary=server.sim.spawn("clubman",owner_id,barracks.pos+Vector2(0,80))
	guest.queue_order("line_upgrade",[barracks.id,"melee"])
	await pump(.35)
	check(barracks.tasks.size()==1 and barracks.tasks[0].type=="upgrade","remote line research queued")
	server.sim.building_tick(barracks,1000)
	await pump(.35)
	check(soldier.kind=="stone_warrior" and guest.sim.players[0].line_levels.melee=="stone_warrior","upgrade replicated to client")
	guest.queue_order("improve",[barracks.id,"melee","hp"])
	await pump(.35)
	check(barracks.tasks.size()==1 and barracks.tasks[0].type=="improve","remote attributes queued")
	guest.queue_order("cancel_task",[barracks.id,0])
	guest.queue_order("gate",[gate.id])
	guest.queue_order("rally",[town.id,town.pos+Vector2(100,130),-1])
	await pump(.35)
	check(barracks.tasks.is_empty() and gate.gate_open,"remote cancel and gate work")
	check(town.rally==town.pos+Vector2(100,130),"remote rally point persists")
	var gold: float=server.sim.players[0].resources.ouro
	# Viewer index owner_id represents host zero after the own-player swap.
	guest.queue_order("tribute",[owner_id,"ouro",100.0])
	await pump(.35)
	check(server.sim.players[0].resources.ouro==gold+100,"tribute maps guest player indices correctly")
	var rejected: int=server.rejected_orders
	guest.queue_order("improve",[enemy_worker.id,"melee","hp"])
	guest.queue_order("tribute",[owner_id,"ouro",-200.0])
	guest.queue_order("rally",[town.id,Vector2(NAN,100),-1])
	await pump(.3)
	check(server.rejected_orders>=rejected+3,"invalid new orders rejected")
	guest.close()
	await pump(.6)
	check(owner_id in server.sim.ai_players and server.members.size() == 5, "Disconnected guest is replaced by AI")
	server.close()
	await pump(.6)
	for other in guests.slice(1): check(not other.active and "encerrada" in other.notice, "Host exit returns guests with explanation")
	check(server.host("Anfitrião","british",6,{"limit":200,"first":0,"last":3,"mode":"standard"},24962), "Reopen mixed lobby")
	guests[0].join("127.0.0.1","Amigo 1","japanese",24962)
	await pump(.4)
	check(server.members.size() == 2 and server.ai_count == 6, "Two friends plus six AIs fill eight slots")
	check(not server.can_start(), "Unready friend prevents start")
	guests[1].join("127.0.0.1","Amigo extra","british",24962)
	await pump(.4)
	check(not guests[1].active and "cheia" in guests[1].notice and server.members.size() == 2, "Full mixed lobby explains rejection")
	server.set_ai_count(5)
	guests[1].join("127.0.0.1","Amigo 2","british",24962)
	await pump(.4)
	check(server.members.size() == 3, "Removing an AI opens a human slot")
	guests[0].set_ready(true)
	guests[1].set_ready(true)
	await pump(.3)
	check(server.start_match(), "Three friends plus five AIs start together")
	await pump(.4)
	check(server.sim.ai_players == [3,4,5,6,7], "Only selected AI slots receive automatic orders")
	for side in [3,4,5]:
		check(server.sim.entities.any(func(e): return e.owner == side and e.kind == "worker" and e.action == "gather"), "Mixed match AI is active in slot " + str(side))
	var fallen_owner: int = server.peer_owners[guests[0].peer.get_unique_id()]
	for e in server.sim.entities:
		if e.owner == fallen_owner and e.kind == "town": e.hp = 0
	await pump(.4)
	check(guests[0].sim.players[0].eliminated and server.sim.winner == -1, "Individual guest defeat replicates while other players continue")
	server.close()
	await pump(.3)
	finish()
func finish() -> void:
	for guest in guests: guest.free()
	server.free()
	print("%d real-network checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)
