extends Node
## ENet transport. The host owns the simulation; guests send validated orders.
signal lobby_changed
signal match_started
signal connection_closed(reason: String)
signal notice_changed
const PORT := 24860
const VERSION := 10
## Participantes por sala, pessoas e IAs somadas (0.9.4: de 6 para 8).
const MAX_PLAYERS := 8
var sim
var peer: ENetMultiplayerPeer
var active := false
var hosting := false
var in_match := false
var notice := ""
var members: Array = []
var ai_count := 0
var settings := {"limit":200, "first":0, "last":13, "mode":"standard"}
var local_name := "Jogador"
var local_civ := "british"
var local_traditions: Array=["wood","research"]
var local_team:=0
var local_continent:=0
var local_color:=0

func free_choice(key: String) -> int:
	for value in range(MAX_PLAYERS):
		if not members.any(func(m): return m.get(key,-1)==value): return value
	return -1

func choose_start(continent: int, color_id: int) -> void:
	if not active or in_match: return
	if hosting: apply_start_choice(1,continent,color_id)
	else: send(1,{"type":"start_choice","continent":continent,"color_id":color_id})

func apply_start_choice(id: int, continent: int, color_id: int) -> bool:
	if color_id<0 or color_id>=MAX_PLAYERS: return false
	if members.any(func(m): return m.peer!=id and m.get("color_id",-1)==color_id):
		if id!=1: send(id,{"type":"lobby_notice","text":"Cor já escolhida por outro participante."})
		else: say("Cor já escolhida por outro participante.")
		return false
	for member in members:
		if member.peer==id:
			member.color_id=color_id
			member.ready=false
	# AI slots follow the free continents unless the host assigned them explicitly.
	settings.erase("ai_slots")
	for member in members: member.ready=false
	broadcast_lobby()
	return true

func ai_slots() -> Array:
	var result: Array=[]
	var used_regions: Array=members.map(func(m): return m.get("continent",0))
	var used_colors: Array=members.map(func(m): return m.get("color_id",0))
	for slot in settings.get("ai_slots",[]):
		if result.size()>=ai_count: break
		if slot.continent in used_regions or slot.color_id in used_colors: continue
		result.append(slot.duplicate())
		used_regions.append(slot.continent)
		used_colors.append(slot.color_id)
	for region in range(MAX_PLAYERS):
		if result.size()>=ai_count: break
		if region in used_regions: continue
		for color_id in range(MAX_PLAYERS):
			if color_id not in used_colors:
				result.append({"continent":region,"color_id":color_id})
				used_colors.append(color_id)
				break
	return result

func set_ai_region(index: int, continent: int) -> void:
	if not hosting or in_match or continent<0 or continent>=MAX_PLAYERS: return
	var slots:=ai_slots()
	if index<0 or index>=slots.size() or members.any(func(m): return m.continent==continent): return
	var previous: int=slots[index].continent
	for i in range(slots.size()):
		if i!=index and slots[i].continent==continent: slots[i].continent=previous
	slots[index].continent=continent
	settings.ai_slots=slots
	for member in members: member.ready=false
	broadcast_lobby()
var peer_owners: Dictionary = {}
var packet_clock := 0.0
var connect_clock := 0.0
var last_snapshot := -1.0
var received_orders := 0
var rejected_orders := 0
var rate_windows: Dictionary = {}
var snapshot_pending: Dictionary = {}
var pending_disconnects: Array[int] = []
var snapshot_cursor:=0

func say(text: String) -> void:
	notice = text
	notice_changed.emit()

func host(player_name: String, civilization: String, count: int, config: Dictionary, port: int = PORT) -> bool:
	close()
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PLAYERS - 1, 2)
	if error != OK:
		say("Não foi possível abrir a sala. A porta %d pode estar em uso." % port)
		return false
	active = true
	hosting = true
	ai_count = clampi(count, 0, MAX_PLAYERS - 2)
	settings = config.duplicate(true)
	members = [{"peer":1, "name":clean_name(player_name), "civilization":civilization, "ready":true,"traditions":sim.valid_traditions(local_traditions),"team":clampi(local_team,0,3)}]
	members[0].continent=local_continent
	members[0].color_id=local_color
	if settings.get("draft",false): members[0].ready=false
	peer.peer_disconnected.connect(func(id): pending_disconnects.append(id))
	say("Sala aberta. Envie seu endereço aos amigos. Porta: %d (UDP)." % port)
	lobby_changed.emit()
	return true

func join(address: String, player_name: String, civilization: String, port: int = PORT) -> bool:
	close()
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(address.strip_edges(), port, 2)
	if error != OK:
		say("Endereço inválido ou conexão indisponível.")
		return false
	active = true
	local_name = clean_name(player_name)
	local_civ = civilization
	connect_clock = 12.0
	peer.peer_connected.connect(connected, CONNECT_DEFERRED)
	peer.peer_disconnected.connect(func(id): pending_disconnects.append(id))
	say("Conectando à sala…")
	return true

func clean_name(value: String) -> String:
	var result := value.strip_edges().replace("\n", " ").replace("\r", " ").left(22)
	return result if result != "" else "Jogador"

func connected(id: int) -> void:
	if not hosting and id == 1:
		send(1, {"type":"hello", "version":VERSION, "name":local_name, "civilization":local_civ,"traditions":local_traditions,"team":local_team})

func disconnected(id: int) -> void:
	if not active: return
	if not hosting:
		fail("A conexão com quem criou a sala foi encerrada.")
		return
	if in_match and peer_owners.has(id):
		var owner_id: int = peer_owners[id]
		if owner_id not in sim.ai_players: sim.ai_players.append(owner_id)
		sim.players[owner_id].type = "ai"
		sim.players[owner_id].name += " (IA)"
		sim.message = "Um jogador saiu. Uma IA assumiu sua civilização."
		peer_owners.erase(id)
	members = members.filter(func(member): return member.peer != id)
	broadcast_lobby()

func close() -> void:
	active = false
	if peer != null:
		peer.close()
		peer = null
	hosting = false
	in_match = false
	members = []
	peer_owners.clear()
	pending_disconnects.clear()
	rate_windows.clear()
	snapshot_pending.clear()
	last_snapshot = -1.0
	connect_clock = 0
	if sim != null:
		sim.remote_order = Callable()
		if sim.has_method("worlds"):
			for world in sim.worlds(): world.remote_order=Callable()

func fail(reason: String) -> void:
	close()
	say(reason)
	connection_closed.emit(reason)

func send(id: int, packet: Dictionary, control: bool = true) -> void:
	if not active or peer == null or id in pending_disconnects or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
	peer.set_target_peer(id)
	# Separate channels keep commands responsive while complete states are fragmented.
	# One outstanding snapshot per guest prevents queues growing on slower links.
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	peer.transfer_channel = 0 if control else 1
	peer.put_packet(var_to_bytes(packet).compress(FileAccess.COMPRESSION_GZIP))

func broadcast_lobby() -> void:
	if not hosting: return
	for member in members:
		if member.peer != 1:
			send(member.peer, {"type":"lobby", "members":members, "ai":ai_count, "settings":settings})
	lobby_changed.emit()

func set_ai_count(count: int) -> void:
	if not hosting or in_match: return
	ai_count = clampi(count, 0, MAX_PLAYERS - members.size())
	if settings.get("draft",false):
		for member in members: member.ready=false
	broadcast_lobby()

func set_ready(value: bool) -> void:
	if not active or in_match: return
	if hosting:
		members[0].ready=value
		broadcast_lobby()
	else: send(1, {"type":"ready", "ready":value})

func can_start() -> bool:
	return hosting and not in_match and members.size() + ai_count >= 2 and members.size() + ai_count <= MAX_PLAYERS and members.all(func(member): return member.ready)

func start_match() -> bool:
	if not can_start():
		say("São necessários pelo menos 2 participantes e todos devem estar prontos.")
		return false
	var slots: Array = []
	for member in members:
		peer_owners[member.peer] = slots.size()
		slots.append({"type":"human", "name":member.name, "civilization":member.civilization,"traditions":member.traditions,"team":member.team,"continent":member.continent,"color_id":member.color_id})
	var ai_positions:=ai_slots()
	for i in range(ai_count):
		slots.append({"type":"ai", "name":"IA %d" % (i+1), "civilization":sim.ai_civilization(i,int(settings.get("seed",7319))),"team":2 if settings.get("cooperative",false) else 0})
		slots[-1].merge(ai_positions[i])
	sim.configure(settings)
	sim.start(slots[0].civilization, settings.limit, settings.first, settings.last, settings.mode, slots)
	in_match = true
	for member in members:
		if member.peer != 1: send(member.peer, {"type":"start", "state":sim.snapshot_for(peer_owners[member.peer])})
	match_started.emit()
	return true

func queue_order(operation: String, args: Array) -> bool:
	if not active or hosting or not in_match: return false
	send(1, {"type":"order", "operation":operation, "args":args})
	return true

func owns(owner_id: int, id: Variant) -> bool:
	if not id is int: return false
	var e: Dictionary = sim.find_entity(id)
	return not e.is_empty() and e.owner == owner_id

func valid_point(value: Variant) -> bool:
	return value is Vector2 and value.is_finite() and value.x >= 0 and value.y >= 0 and value.x <= sim.rules.world.width and value.y <= sim.rules.world.height

func execute_order(owner_id: int, operation: String, args: Array) -> bool:
	if sim.winner != -1 or sim.players[owner_id].get("eliminated", false): return false
	match operation:
		"territory":
			if args.size()!=3 or not args[0] is String or not args[1] is String or args[1]=="territory" or not args[2] is Array: return false
			var target=sim.territory(args[0])
			if target==null: return false
			var original=sim
			sim=target
			var accepted:=execute_order(owner_id,args[1],args[2])
			sim=original
			return accepted
		"produce":
			if args.size()!=2 or not owns(owner_id,args[0]) or not args[1] is String: return false
			return sim.produce(args[0],args[1])
		"level":
			if args.size()!=1 or not owns(owner_id,args[0]): return false
			return sim.level_up(args[0])
		"repeat":
			if args.size()!=2 or not owns(owner_id,args[0]) or not args[1] is bool: return false
			return sim.set_repeat(args[0],args[1])
		"launch":
			if args.size()!=3 or not args[0] is String or not args[1] is Array or not args[2] is Dictionary: return false
			return sim.launch(owner_id,args[0],args[1],args[2])
		"advance":
			if not args.is_empty(): return false
			return sim.advance_era(owner_id)
		"enqueue", "research":
			if args.size() != 2 or not owns(owner_id, args[0]) or not args[1] is String: return false
			if operation == "enqueue": return sim.enqueue(args[0], args[1])
			if args[1] not in sim.technologies: return false
			return sim.research(args[0], args[1])
		"modernize", "unload":
			if args.size() != 1 or not owns(owner_id, args[0]): return false
			return sim.modernize(args[0]) if operation == "modernize" else sim.unload(args[0])
		"build":
			if args.size() != 3 or not args[0] is String or args[0] not in sim.buildings or not valid_point(args[1]) or not owns(owner_id, args[2]): return false
			if sim.find_entity(args[2]).kind != "worker": return false
			return sim.build(args[0], args[1], args[2])
		"embark":
			if args.size() != 2 or not owns(owner_id, args[0]) or not owns(owner_id, args[1]): return false
			return sim.embark(args[0], args[1])
		"line_upgrade":
			if args.size()!=2 or not owns(owner_id,args[0]) or not args[1] is String or args[1] not in sim.unit_lines: return false
			return sim.research_upgrade(args[0],args[1])
		"improve":
			if args.size()!=3 or not owns(owner_id,args[0]) or not args[1] is String or not args[2] is String: return false
			return sim.improve_line(args[0],args[1],args[2])
		"cancel_task":
			if args.size()!=2 or not owns(owner_id,args[0]) or not args[1] is int: return false
			return sim.cancel_task(args[0],args[1])
		"gate":
			if args.size()!=1 or not owns(owner_id,args[0]): return false
			return sim.toggle_gate(args[0])
		"rally":
			if args.size()!=3 or not owns(owner_id,args[0]) or not valid_point(args[1]) or not args[2] is int: return false
			return sim.set_rally(args[0],args[1],args[2])
		"wall":
			if args.size()!=3 or not owns(owner_id,args[2]) or not valid_point(args[0]) or not valid_point(args[1]): return false
			return sim.build_wall(args[0],args[1],args[2])>0
		"dismiss":
			if args.size()!=1 or not args[0] is Array or args[0].is_empty() or args[0].size()>200 or not args[0].all(func(id): return owns(owner_id,id)): return false
			return sim.dismiss(args[0])
		"relation":
			if args.size()!=2 or not args[0] is int or not args[1] is String: return false
			var target: int=owner_id if args[0]==0 else (0 if args[0]==owner_id else args[0])
			return sim.set_relation(owner_id,target,args[1])
		"tribute":
			if args.size()!=3 or not args[0] is int or not args[1] is String or not (args[2] is float or args[2] is int): return false
			var target: int=owner_id if args[0]==0 else (0 if args[0]==owner_id else args[0])
			return sim.tribute(owner_id,target,args[1],args[2])
		"command", "stance":
			if args.size() != (5 if operation == "command" else 2) or not args[0] is Array or args[0].is_empty() or args[0].size() > 200: return false
			if not args[0].all(func(id): return owns(owner_id, id)): return false
			if not args[1] is String: return false
			if operation == "stance":
				if args[1] not in sim.rules.stance_names: return false
				sim.set_stance(args[0], args[1])
				return true
			if args[1] not in ["idle","move","gather","build","attack","attack_move","patrol","escort","explore","repair","staff","heal","convert","calamity","shield"] or not args[2] is int or not valid_point(args[3]) or not args[4] is String or args[4] not in sim.rules.formation_names: return false
			if args[1] in ["attack","build","escort","repair","staff","heal","convert"]:
				var target: Dictionary = sim.find_entity(args[2])
				if target.is_empty(): return false
				if args[1] == "attack" and (target.owner == owner_id or not sim.is_visible(target, owner_id)): return false
				if args[1] in ["build","escort","staff"] and target.owner != owner_id: return false
				if args[1] in ["repair","heal"] and not sim.is_allied(owner_id,target.owner): return false
				if args[1]=="convert" and (sim.is_allied(owner_id,target.owner) or not sim.is_visible(target,owner_id)): return false
			if args[1]=="calamity" and sim.fog_enabled and not sim.visible_cells[owner_id].has(Vector2i(args[3]/64.0)): return false
			if args[1]=="gather":
				var field: Dictionary=sim.find_entity(args[2])
				var deposit_id: int=200000+field.id if not field.is_empty() and field.kind=="farm" and field.owner==owner_id else args[2]
				if not sim.deposits.any(func(d): return d.id==deposit_id and sim.seen[owner_id].has(Vector2i(d.pos/64.0)) and (d.get("source","")!="farm" or d.get("owner",-1)==owner_id)): return false
			var previous: String = sim.formation
			sim.formation = args[4]
			sim.command(args[0], args[1], args[2], args[3])
			sim.formation = previous
			return true
	return false

func receive(sender: int, packet: Dictionary) -> void:
	if hosting:
		if packet.get("type") == "hello":
			if members.any(func(member): return member.peer == sender): return
			if packet.get("version") != VERSION or in_match or members.size() + ai_count >= MAX_PLAYERS:
				send(sender, {"type":"reject", "reason":"Sala cheia, partida iniciada ou versão diferente. Todos precisam da mesma versão do Horizontes."})
				return
			if not packet.get("name") is String or packet.get("civilization") not in sim.civilizations or not packet.get("team",0) is int: return
			members.append({"peer":sender, "name":clean_name(packet.name), "civilization":packet.civilization, "ready":false,"traditions":sim.valid_traditions(packet.get("traditions",[])),"team":clampi(packet.get("team",0),0,3),"continent":free_choice("continent"),"color_id":free_choice("color_id")})
			broadcast_lobby()
		elif packet.get("type")=="start_choice" and not in_match:
			if packet.get("continent") is int and packet.get("color_id") is int: apply_start_choice(sender,packet.continent,packet.color_id)
		elif packet.get("type") == "ready" and not in_match and packet.get("ready") is bool:
			for member in members:
				if member.peer == sender: member.ready = packet.ready
			broadcast_lobby()
		elif packet.get("type") == "ack" and peer_owners.has(sender):
			snapshot_pending.erase(sender)
		elif packet.get("type") == "order" and in_match and peer_owners.has(sender):
			var now := Time.get_ticks_msec()
			var rate: Dictionary = rate_windows.get(sender, {"time":now,"count":0})
			if now - rate.time > 1000: rate = {"time":now,"count":0}
			rate.count += 1
			rate_windows[sender] = rate
			if rate.count > 40 or not packet.get("operation") is String or not packet.get("args") is Array:
				rejected_orders += 1
				return
			var previous_message: String = sim.message
			var accepted := execute_order(peer_owners[sender], packet.operation, packet.args)
			if accepted: received_orders += 1
			else: rejected_orders += 1
			send(sender, {"type":"notice", "text":sim.message if sim.message != previous_message else ("Ordem enviada." if accepted else "Esta ação não está disponível.")})
			sim.message = previous_message
	elif sender == 1:
		match packet.get("type", ""):
			"lobby_notice": say(str(packet.get("text","")))
			"reject": fail(str(packet.get("reason", "Não foi possível entrar.")))
			"lobby":
				members = packet.members
				ai_count = packet.ai
				settings = packet.settings
				connect_clock = 0
				say("Conectado. Marque Pronto quando quiser começar.")
				lobby_changed.emit()
			"start":
				if in_match: return
				sim.apply_snapshot(packet.state, true)
				sim.remote_order = queue_order
				connect_territory_orders()
				in_match = true
				last_snapshot = sim.elapsed
				match_started.emit()
			"snapshot":
				if in_match and packet.state.elapsed >= last_snapshot:
					sim.apply_snapshot(packet.state)
					connect_territory_orders()
					last_snapshot = sim.elapsed
				send(1, {"type":"ack"})
			"notice": sim.message = str(packet.get("text", "")).left(180)

func _process(delta: float) -> void:
	if not active or peer == null: return
	peer.poll()
	# Apply ENet departures after polling and before sending the next snapshot.
	# Deferring until the end of the frame left stale recipients in the lobby.
	for id in pending_disconnects.duplicate(): disconnected(id)
	pending_disconnects.clear()
	if not active or peer == null: return
	if connect_clock > 0:
		connect_clock -= delta
		if connect_clock <= 0:
			fail("A sala não respondeu. Confira o endereço, a porta UDP 24860 e a conexão de quem criou a sala.")
			return
	var count := 0
	while active and peer != null and peer.get_available_packet_count() > 0 and count < 128:
		count += 1
		var sender := peer.get_packet_peer()
		var data := peer.get_packet()
		if data.size() > 2097152: continue
		var unpacked := data.decompress_dynamic(8388608, FileAccess.COMPRESSION_GZIP)
		if unpacked.is_empty(): continue
		var packet = bytes_to_var(unpacked)
		if packet is Dictionary: receive(sender, packet)
	if active and hosting and in_match:
		packet_clock -= delta
		if packet_clock <= 0:
			var recipients: Array=members.filter(func(m): return m.peer!=1)
			var world_count: int=sim.worlds().size() if sim.has_method("worlds") else 1
			# Spread serialization across frames. Large universes update each guest less
			# frequently instead of piling five expensive snapshots into one frame.
			packet_clock=maxf(.15/maxi(1,recipients.size()),minf(.10,world_count*.012))
			for _i in range(recipients.size()):
				snapshot_cursor=(snapshot_cursor+1)%recipients.size()
				var member: Dictionary=recipients[snapshot_cursor]
				if snapshot_pending.has(member.peer): continue
				snapshot_pending[member.peer]=true
				send(member.peer,{"type":"snapshot","state":sim.snapshot_for(peer_owners[member.peer])},false)
				break

func _exit_tree() -> void:
	close()

func connect_territory_orders() -> void:
	if not sim.has_method("worlds"): return
	for world in sim.worlds():
		var id: String=world.world_id
		world.remote_order=func(operation: String,args: Array): return queue_order("territory",[id,operation,args])
