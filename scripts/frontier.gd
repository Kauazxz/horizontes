extends Node3D

const Simulation = preload("res://scripts/expansion_simulation.gd")
const WorldView = preload("res://scripts/expansion_view.gd")
const Overlay = preload("res://scripts/game_overlay.gd")
const Network = preload("res://scripts/match_network.gd")
var MAP := Rect2(0, 52, 1440, 848)
var MINI := Rect2(16, 804, 150, 80)
const INK := Color("eee5cc")
const MUTED := Color("b3b5a0")
var sim = Simulation.new()
var view
var overlay
var hud: CanvasLayer
var selected: Array = []
var playing := false
var paused := false
var build_kind := ""
var order_mode := ""
var page := "main"
var dragging := false
var drag_start := Vector2.ZERO
var mouse := Vector2.ZERO
var middle_drag := false
var minimap_drag := false
var resource_labels: Dictionary = {}
var title_label: Label
var selection_label: Label
var status_label: Label
var guide_title: Label
var guide_label: Label
var clock_label: Label
var population_label: Label
var progress: ProgressBar
var actions: GridContainer
var action_signature := ""
var menu: Panel
var civ_choice: OptionButton
var population_choice: OptionButton
var first_choice: OptionButton
var last_choice: OptionButton
var mode_choice: OptionButton
var ui_clock := 0.0
var capture_clock := 0.0
var capture_done := false
var network
var ai_choice: OptionButton
var room_ai: OptionButton
var name_input: LineEdit
var address_input: LineEdit
var connection_choice: OptionButton
var solo_panel: Control
var friends_panel: Control
var lobby_label: Label
var network_label: Label
var room_start: Button
var host_button: Button
var join_button: Button
var ready_button: CheckButton
var result_panel: Panel
var result_title: Label
var result_text: Label
var result_footer: Label
var pause_hint: Label
var replay_button: Button
var guide_panel: Panel
var pause_panel: Panel
var simulation_clock := 0.0
var header_panel: Panel
var minimap_panel: Panel
var selection_panel: Panel
var action_panel: Panel
var action_scroll: ScrollContainer
var action_caption: Label
var menu_button: Button
var selection_portrait: TextureRect
var portrait_signature := ""

func advance_simulation(delta: float) -> void:
	# Fixed simulation cadence avoids running AI/economy at monitor refresh rate.
	# Preserve the accumulator: a slow frame does not silently discard game time.
	simulation_clock+=delta
	var steps:=0
	while simulation_clock>=.05 and steps<5:
		sim.universe().tick(.05)
		simulation_clock-=.05
		steps+=1

func _ready() -> void:
	sim.start()
	view = WorldView.new()
	add_child(view)
	view.initialize(sim)
	network = Network.new()
	network.sim = sim
	add_child(network)
	network.match_started.connect(enter_world)
	network.lobby_changed.connect(refresh_lobby)
	network.notice_changed.connect(func():
		if network_label != null: network_label.text = network.notice)
	network.connection_closed.connect(func(reason):
		playing = false
		paused = false
		menu.show()
		result_panel.hide()
		pause_panel.hide()
		show_friends()
		network_label.text = reason
		refresh_lobby())
	build_ui()
	if "--modern" in OS.get_cmdline_user_args():
		first_choice.select(11)
	if "--capture" in OS.get_cmdline_user_args() or "--play" in OS.get_cmdline_user_args():
		begin_game()
	if "--modern" in OS.get_cmdline_user_args():
		for fixture in [["main_tank", Vector2(850, 1800)], ["jet", Vector2(950, 1850)], ["modern_infantry", Vector2(800, 1930)]]:
			sim.spawn(fixture[0], 0, fixture[1])
		sim.spawn("airport", 0, Vector2(1030, 2070), true)
		sim.rebuild_navigation()
	if "--recruit" in OS.get_cmdline_user_args():
		var food: Dictionary = sim.deposits[0]
		sim.command(selected, "gather", food.id)
		for i in range(1400):
			sim.tick(0.05)
			if sim.players[0].resources.comida >= 45:
				break
		sim.enqueue(sim.entities[0].id, "worker")
		for i in range(220):
			sim.tick(0.05)
		selected = [sim.entities[0].id]
		refresh_ui()

func box(color: Color, border: Color = Color("655f47")) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.border_color = border
	result.set_border_width_all(1)
	result.set_corner_radius_all(7)
	result.content_margin_left = 12
	result.content_margin_right = 12
	result.content_margin_top = 8
	result.content_margin_bottom = 8
	return result

func panel(rect: Rect2, color: Color, parent: Node = null) -> Panel:
	var item := Panel.new()
	item.position = rect.position
	item.size = rect.size
	item.add_theme_stylebox_override("panel", box(color))
	(parent if parent != null else hud).add_child(item)
	return item

func label(text: String, pos: Vector2, size: int = 16, color: Color = INK, parent: Node = null) -> Label:
	var item := Label.new()
	item.text = text
	item.position = pos
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_color_override("font_color", color)
	item.add_theme_font_size_override("font_size", size)
	(parent if parent != null else hud).add_child(item)
	return item

func button(text: String, callback: Callable, parent: Node = null, dimensions: Vector2 = Vector2(194, 54)) -> Button:
	var item := Button.new()
	item.text = text
	item.custom_minimum_size = dimensions
	item.clip_text = true
	item.tooltip_text = text
	item.add_theme_font_size_override("font_size", 14)
	item.add_theme_color_override("font_color", INK)
	item.add_theme_color_override("font_disabled_color", Color("898979"))
	item.add_theme_stylebox_override("normal", box(Color("3d493d"), Color("7e8062")))
	item.add_theme_stylebox_override("hover", box(Color("56634c"), Color("c4c298")))
	item.add_theme_stylebox_override("pressed", box(Color("293c30")))
	item.add_theme_stylebox_override("disabled", box(Color("2d352d"), Color("4a5143")))
	item.focus_mode = Control.FOCUS_NONE
	item.pressed.connect(callback)
	(parent if parent != null else hud).add_child(item)
	return item

func build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	header_panel = panel(Rect2(0, 0, 1440, 52), Color("17221df2"))
	label("H O R I Z O N T E S", Vector2(16, 5), 16, INK, header_panel)
	clock_label = label("", Vector2(16, 29), 11, MUTED, header_panel)
	var i := 0
	for resource in sim.rules.resources:
		label(resource.capitalize(), Vector2(255 + i * 124, 6), 11, MUTED, header_panel)
		resource_labels[resource] = label("0", Vector2(255 + i * 124, 22), 21, INK, header_panel)
		i += 1
	population_label = label("", Vector2(850, 16), 15, INK, header_panel)
	menu_button = button("Menu  [Esc]", open_pause_menu, header_panel, Vector2(128, 34))
	minimap_panel = panel(Rect2(8, 796, 166, 96), Color("17221df2"))
	selection_panel = panel(Rect2(184, 812, 330, 80), Color("17221df2"))
	selection_portrait = TextureRect.new()
	selection_portrait.position = Vector2(8, 12)
	selection_portrait.size = Vector2(48, 48)
	selection_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	selection_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	selection_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selection_panel.add_child(selection_portrait)
	title_label = label("", Vector2(66, 7), 17, INK, selection_panel)
	title_label.size.x = 250
	title_label.clip_text = true
	selection_label = label("", Vector2(66, 32), 12, MUTED, selection_panel)
	selection_label.size = Vector2(250, 34)
	selection_label.clip_text = true
	progress = ProgressBar.new()
	progress.position = Vector2(66, 70)
	progress.custom_minimum_size = Vector2(250, 5)
	progress.size = Vector2(250, 5)
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.show_percentage = false
	progress.add_theme_font_size_override("font_size",1)
	for style_name in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("a2b77b") if style_name == "fill" else Color("141d17")
		progress.add_theme_stylebox_override(style_name, style)
	selection_panel.add_child(progress)
	selection_panel.clip_contents = true
	action_panel = panel(Rect2(742, 812, 690, 80), Color("17221df2"))
	action_scroll = ScrollContainer.new()
	action_scroll.position = Vector2(8, 25)
	action_scroll.size = Vector2(674, 48)
	action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	action_panel.add_child(action_scroll)
	action_caption = label("AÇÕES · passe o mouse para ver detalhes", Vector2(10, 5), 11, MUTED, action_panel)
	actions = GridContainer.new()
	actions.columns = 3
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 8)
	action_scroll.add_child(actions)
	var guide := panel(Rect2(22, 86, 342, 116), Color(0.12, 0.17, 0.13, 0.94))
	guide_panel = guide
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_title = label("", Vector2(18, 14), 19, INK, guide)
	guide_label = label("", Vector2(18, 44), 14, Color("c7cfb6"), guide)
	status_label = label("", Vector2(25, 743), 14)
	status_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	status_label.add_theme_constant_override("shadow_outline_size", 4)
	overlay = Overlay.new()
	overlay.game = self
	hud.add_child(overlay)
	build_menu()
	build_result_screen()
	refresh_ui()
	get_viewport().size_changed.connect(layout_hud)
	layout_hud()

func layout_hud() -> void:
	if header_panel == null: return
	var extent := get_viewport().get_visible_rect().size
	MAP = Rect2(0, 52, extent.x, extent.y - 52)
	header_panel.size.x = extent.x
	menu_button.position = Vector2(extent.x - 140, 9)
	# Minimapa na proporção real do mundo (antes 150×80 achatava o mapa 4:3).
	var world_size := Vector2(sim.rules.world.width, sim.rules.world.height)
	var mini_size := Vector2(150, 112)
	if world_size.x / world_size.y > mini_size.x / mini_size.y: mini_size.y = roundf(mini_size.x * world_size.y / world_size.x)
	else: mini_size.x = roundf(mini_size.y * world_size.x / world_size.y)
	minimap_panel.size = mini_size + Vector2(16, 16)
	minimap_panel.position = Vector2(8, extent.y - minimap_panel.size.y - 8)
	MINI = Rect2(minimap_panel.position + Vector2(8, 8), mini_size)
	selection_panel.position = Vector2(184, extent.y - 88)
	var expanded := page != "main" and build_kind == ""
	var panel_height := 232.0 if expanded else 80.0
	action_panel.size = Vector2(690, panel_height)
	action_panel.position = Vector2(extent.x - 698, extent.y - panel_height - 8)
	action_scroll.size = Vector2(674, panel_height - 32)
	action_caption.text = {"build":"CONSTRUIR", "research":"PESQUISAS E EVOLUÇÃO", "more":"MAIS AÇÕES", "queue":"FILA DE PRODUÇÃO", "attributes":"MELHORIAS", "recruit":"CRIAR UNIDADES"}.get(page, "AÇÕES") + " · passe o mouse para ver detalhes"
	status_label.position = Vector2(184, extent.y - 116)
	status_label.size.x = extent.x - 200
	status_label.clip_text = true
	for surface in [menu, result_panel, pause_panel]:
		if surface != null: surface.size = extent

func world_hit(point: Vector2) -> bool:
	if not MAP.has_point(point): return false
	for surface in [minimap_panel, selection_panel, action_panel, guide_panel]:
		if surface != null and surface.visible and surface.get_global_rect().has_point(point): return false
	return true

func open_pause_menu() -> void:
	if not playing or local_finished(): return
	pause_panel.show()
	paused = not network.active
	pause_hint.text = "Partida pausada." if not network.active else "A partida com amigos continua em tempo real."
	build_kind = ""
	order_mode = ""
	page = "main"

func option(pos: Vector2, choices: Array, parent: Node) -> OptionButton:
	var item := OptionButton.new()
	item.position = pos
	item.size = Vector2(256, 38)
	item.add_theme_font_size_override("font_size", 14)
	for choice in choices:
		item.add_item(str(choice))
	parent.add_child(item)
	return item

func build_menu() -> void:
	menu = panel(Rect2(0, 0, 1440, 900), Color(0.065, 0.095, 0.08, 1))
	label("H O R I Z O N T E S", Vector2(80, 70), 46, INK, menu)
	label("Uma cabana. Uma pessoa. Um mundo para conquistar.", Vector2(84, 138), 20, MUTED, menu)
	label("SUA CIVILIZAÇÃO", Vector2(84, 226), 14, Color("b6a579"), menu)
	label("Nome do jogador", Vector2(84, 265), 14, MUTED, menu)
	name_input = LineEdit.new()
	name_input.text = "Jogador"
	name_input.max_length = 22
	name_input.position = Vector2(84, 293)
	name_input.size = Vector2(536, 42)
	menu.add_child(name_input)
	civ_choice = option(Vector2(84, 362), sim.civilizations.values().map(func(c): return c.name), menu)
	population_choice = option(Vector2(364, 362), ["População: 100 pontos", "População: 150 pontos", "População: 200 pontos"], menu)
	population_choice.select(2)
	label("ERAS E REGRAS", Vector2(84, 441), 14, Color("b6a579"), menu)
	first_choice = option(Vector2(84, 478), sim.eras.map(func(e): return "Início: "+e.name), menu)
	last_choice = option(Vector2(364, 478), sim.eras.map(func(e): return "Fim: "+e.name), menu)
	last_choice.select(13)
	mode_choice = option(Vector2(84, 536), ["Padrão", "Torneio", "Épico"], menu)
	label("Cada povo começa com 1 cabana e 1 trabalhador.\nColete recursos, crie pessoas e prepare suas defesas.\nCasas melhoram a moral do território.", Vector2(84, 625), 16, MUTED, menu)
	var solo_tab := button("Contra IAs", show_solo, menu, Vector2(278, 44))
	solo_tab.position = Vector2(720, 222)
	var friend_tab := button("Com amigos", show_friends, menu, Vector2(278, 44))
	friend_tab.position = Vector2(1010, 222)
	solo_panel = Control.new()
	solo_panel.position = Vector2(720, 288)
	menu.add_child(solo_panel)
	label("Construa seu império", Vector2(0, 22), 30, INK, solo_panel)
	label("Escolha quantos adversários vão disputar o mapa.\nCada IA constrói sua aldeia e administra seus recursos.", Vector2(0, 76), 16, MUTED, solo_panel)
	ai_choice = option(Vector2(0, 150), ["Você + 1 IA  ·  2 jogadores", "Você + 2 IAs  ·  3 jogadores", "Você + 3 IAs  ·  4 jogadores", "Você + 4 IAs  ·  5 jogadores", "Você + 5 IAs  ·  6 jogadores"], solo_panel)
	ai_choice.size.x = 566
	label("ATÉ 6 JOGADORES", Vector2(0, 232), 13, Color("b6a579"), solo_panel)
	label("Bases separadas e território desconhecido.\nA partida termina quando resta uma civilização\ncom uma cidade de pé.", Vector2(0, 266), 18, MUTED, solo_panel)
	var start_button := button("Começar partida  →", begin_game, solo_panel, Vector2(566, 58))
	start_button.position = Vector2(0, 380)
	friends_panel = Control.new()
	friends_panel.position = Vector2(720, 288)
	menu.add_child(friends_panel)
	connection_choice = option(Vector2(0, 0), ["Mesma rede / Wi-Fi", "Internet · conexão por endereço"], friends_panel)
	connection_choice.size.x = 566
	connection_choice.item_selected.connect(func(_index): refresh_network_help())
	address_input = LineEdit.new()
	address_input.position = Vector2(0, 52)
	address_input.size = Vector2(566, 40)
	address_input.placeholder_text = "Endereço de quem criou a sala"
	friends_panel.add_child(address_input)
	host_button = button("Criar sala", host_room, friends_panel, Vector2(278, 44))
	host_button.position = Vector2(0, 107)
	join_button = button("Entrar na sala", join_room, friends_panel, Vector2(278, 44))
	join_button.position = Vector2(288, 107)
	room_ai = option(Vector2(0, 165), ["Sem IAs", "+ 1 IA", "+ 2 IAs", "+ 3 IAs", "+ 4 IAs"], friends_panel)
	room_ai.item_selected.connect(func(index): network.set_ai_count(index))
	ready_button = CheckButton.new()
	ready_button.text = "Estou pronto"
	ready_button.position = Vector2(310, 164)
	ready_button.toggled.connect(func(value): network.set_ready(value))
	friends_panel.add_child(ready_button)
	lobby_label = label("", Vector2(0, 213), 14, INK, friends_panel)
	network_label = label("", Vector2(0, 375), 13, MUTED, friends_panel)
	network_label.size = Vector2(566, 82)
	network_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_start = button("Iniciar partida", func(): network.start_match(), friends_panel, Vector2(278, 46))
	room_start.position = Vector2(0, 478)
	var leave := button("Sair da sala", func(): network.close(); refresh_lobby(); refresh_network_help(), friends_panel, Vector2(278, 46))
	leave.position = Vector2(288, 478)
	label("HORIZONTES 0.7  ·  Base jogável · Até 6 jogadores", Vector2(84, 829), 12, MUTED, menu)
	friends_panel.hide()
	refresh_lobby()

func match_settings() -> Dictionary:
	return {"limit":[100,150,200][population_choice.selected], "first":first_choice.selected, "last":maxi(first_choice.selected,last_choice.selected), "mode":["standard","tournament","epic"][mode_choice.selected]}

func show_solo() -> void:
	if network.active: network.close()
	solo_panel.show()
	friends_panel.hide()
	refresh_lobby()

func show_friends() -> void:
	solo_panel.hide()
	friends_panel.show()
	refresh_lobby()
	refresh_network_help()

func refresh_network_help() -> void:
	if network.active:
		network_label.text = network.notice
	elif connection_choice.selected == 0:
		network_label.text = "Na mesma rede: um jogador cria a sala e os outros entram usando o endereço mostrado por ele. Todos precisam desta versão do jogo."
	else:
		network_label.text = "Pela internet: use o IP público de quem criou a sala e libere UDP 24860 no roteador. Em redes com CGNAT, use uma rede virtual entre os amigos. Não há busca automática de salas."

func host_room() -> void:
	if network.host(name_input.text, selected_civilization(), room_ai.selected, match_settings()):
		var addresses: Array[String] = []
		for address in IP.get_local_addresses():
			if ":" not in address and address != "127.0.0.1" and not address.begins_with("169.254."): addresses.append(address)
		network.say("Endereço na rede: " + ", ".join(addresses) + ". Porta UDP 24860. Pela internet, envie seu IP público e libere essa porta no roteador.")
	refresh_lobby()

func join_room() -> void:
	if address_input.text.strip_edges() == "":
		network_label.text = "Digite o endereço enviado por quem criou a sala."
		return
	network.join(address_input.text, name_input.text, selected_civilization())
	refresh_lobby()

func refresh_lobby() -> void:
	if lobby_label == null: return
	host_button.disabled = network.active
	join_button.disabled = network.active
	room_start.disabled = not network.can_start()
	ready_button.visible = network.active and not network.hosting
	room_ai.disabled = network.active and not network.hosting
	for choice in [civ_choice,population_choice,first_choice,last_choice,mode_choice]: choice.disabled = network.active
	if network.active:
		if not network.hosting:
			population_choice.select([100,150,200].find(network.settings.limit))
			first_choice.select(network.settings.first)
			last_choice.select(network.settings.last)
			mode_choice.select(["standard","tournament","epic"].find(network.settings.mode))
		var total: int = network.members.size() + network.ai_count
		lobby_label.text = "SALA  ·  %d / 6 participantes\n" % total
		for member in network.members:
			lobby_label.text += "\n%s  ·  %s" % [member.name, "Pronto" if member.ready else "Aguardando"]
		if network.ai_count > 0: lobby_label.text += "\n%d adversários controlados pelo computador" % network.ai_count
		for i in range(room_ai.item_count): room_ai.set_item_disabled(i, i > 6 - network.members.size())
		room_ai.select(network.ai_count)
	else:
		lobby_label.text = "Uma sala para até 6 participantes.\n\nCrie uma sala ou entre na sala de um amigo.\nQuem cria escolhe as regras e inicia a partida."
		ready_button.set_pressed_no_signal(false)
		for i in range(room_ai.item_count): room_ai.set_item_disabled(i, false)

func build_result_screen() -> void:
	result_panel = panel(Rect2(0,0,1440,900), Color(0.04,0.06,0.05,0.83))
	var card := panel(Rect2(390,250,660,386), Color("263028"), result_panel)
	result_title = label("Fim da partida", Vector2(38,30), 38, INK, card)
	result_text = label("", Vector2(38,99), 18, MUTED, card)
	replay_button = button("Jogar novamente", begin_game, card, Vector2(280,54))
	replay_button.position = Vector2(38,252)
	var back := button("Menu principal", return_to_menu, card, Vector2(280,54))
	back.position = Vector2(338,252)
	result_footer = label("", Vector2(38,330), 13, MUTED, card)
	result_panel.hide()
	pause_panel = panel(Rect2(0,0,1440,900), Color(0.04,0.06,0.05,0.8))
	var pause_card := panel(Rect2(460,300,520,288), Color("263028"), pause_panel)
	label("Menu da partida", Vector2(36,28), 32, INK, pause_card)
	var resume := button("Continuar", func(): pause_panel.hide(); paused = false, pause_card, Vector2(448,52))
	resume.position = Vector2(36,94)
	var exit_button := button("Sair para o menu principal", return_to_menu, pause_card, Vector2(448,52))
	exit_button.position = Vector2(36,164)
	pause_hint = label("", Vector2(22,241), 12, MUTED, pause_card)
	pause_panel.hide()

func local_finished() -> bool:
	return sim.winner != -1 or sim.players[0].get("eliminated", false)

func return_to_menu() -> void:
	network.close()
	playing = false
	paused = false
	selected.clear()
	build_kind = ""
	order_mode = ""
	dragging = false
	middle_drag = false
	minimap_drag = false
	result_panel.hide()
	pause_panel.hide()
	menu.show()
	refresh_lobby()
	refresh_network_help()

func begin_game() -> void:
	network.close()
	var civ := selected_civilization()
	var slots: Array = [{"type":"human", "civilization":civ, "name":name_input.text,"traditions":selected_traditions()}]
	for i in range(ai_choice.selected + 1):
		slots.append({"type":"ai", "civilization":sim.ai_civilization(i), "name":"IA %d" % (i+1)})
	var config := match_settings()
	sim.configure(config)
	sim.start(civ, config.limit, config.first, config.last, config.mode, slots)
	enter_world()

func selected_civilization() -> String:
	return sim.civilizations.keys()[civ_choice.selected]

func selected_traditions() -> Array:
	return ["wood","research"]

func enter_world() -> void:
	selected.clear()
	for e in sim.entities:
		if e.owner == 0 and e.kind == "worker":
			selected = [e.id]
			break
	paused = false
	playing = true
	page = "main"
	build_kind = ""
	order_mode = ""
	menu.hide()
	result_panel.hide()
	pause_panel.hide()
	dragging = false
	middle_drag = false
	minimap_drag = false
	view.interpolate_remote = network.active and not network.hosting
	view.reset_world()
	layout_hud()
	action_signature = ""
	refresh_ui()

func name_for(e: Dictionary) -> String:
	return "Cabana inicial" if e.kind == "town" and e.visual_era == 0 else sim.definition(e).name

func price_text(price: Dictionary) -> String:
	var parts: Array[String] = []
	for resource in price:
		parts.append("%d %s" % [price[resource], resource])
	return " · ".join(parts)

func affordable(price: Dictionary) -> bool:
	return price.keys().all(func(key): return sim.players[0].resources[key] >= price[key])

func refresh_actions(e: Dictionary) -> void:
	for child in actions.get_children():
		child.free()
	if local_finished(): return
	if e.is_empty():
		button("Selecionar trabalhador", select_worker, actions)
		button("Voltar à cabana  [H]", go_home, actions)
		return
	if page != "main":
		button("← Voltar", func(): page = "main"; action_signature = "", actions)
	if e.building:
		if page == "main":
			for kind in sim.available_units(e):
				var b := button(("Criar trabalhador" if kind == "worker" else sim.units[kind].name) + "\n" + price_text(sim.cost(kind, 0)), func(): sim.enqueue(e.id, kind), actions)
				b.set_meta("price", sim.cost(kind, 0))
				b.set_meta("population", sim.units[kind].population)
				set_action_image(b, kind, false)
				b.tooltip_text += "\nColeta recursos e constrói sua aldeia." if kind == "worker" else ""
			button("Pesquisas e evolução  →", func(): page = "research"; action_signature = "", actions)
		else:
			if e.kind == "town" and sim.players[0].era < sim.end_era:
				var next: Dictionary = sim.eras[sim.players[0].era + 1]
				var b := button("Avançar: " + next.name.replace("Era ", ""), func(): sim.advance_era(0), actions)
				b.tooltip_text = sim.advance_reason(0) + "\n" + price_text(sim.scaled_cost(next.cost, sim.modes[sim.mode].advance_cost))
			for tech in sim.available_techs(e):
				var b := button(sim.technologies[tech].name, func(): sim.research(e.id, tech), actions)
				b.tooltip_text = price_text(sim.scaled_cost(sim.technologies[tech].cost, sim.modes[sim.mode].research_cost))
	elif e.kind == "worker":
		if page == "build":
			for kind in ["house", "barracks", "workshop", "town", "stable", "dock", "tower", "wall", "academy", "factory", "airport"]:
				if sim.buildings[kind].era <= sim.players[0].era:
					var b := button(sim.buildings[kind].name + "\n" + price_text(sim.cost(kind, 0)), func(): build_kind = kind, actions)
					b.set_meta("price", sim.cost(kind, 0))
					set_action_image(b, kind, true)
					b.tooltip_text += "\nCasas aumentam a moral perto da cidade." if kind == "house" else "\nEscolha um terreno livre no mapa."
		else:
			button("Construir  →", func(): page = "build"; action_signature = "", actions)
			button("Parar", func(): sim.command(selected, "idle"), actions)
			button("Selecionar cabana  [H]", go_home, actions)
	else:
		button("Atacar ao mover  [A]", func(): order_mode = "attack_move", actions)
		button("Patrulhar  [P]", func(): order_mode = "patrol", actions)
		button("Parar", func(): sim.command(selected, "idle"), actions)
		button("Escoltar  [E]", func(): order_mode = "escort", actions)
		button("Explorar  [X]", func(): sim.command(selected, "explore", -1, e.pos), actions)
		if sim.upgrade_target(e) != "":
			button("Modernizar", func():
				for id in selected:
					sim.modernize(id), actions)
		if sim.definition(e).has("transport_capacity"):
			button("Desembarcar", func(): sim.unload(e.id), actions)
		var stances := OptionButton.new()
		for key in sim.rules.stance_names:
			stances.add_item(sim.rules.stance_names[key])
		stances.select(sim.rules.stance_names.keys().find(e.stance))
		stances.item_selected.connect(func(index): sim.set_stance(selected, sim.rules.stance_names.keys()[index]))
		actions.add_child(stances)
		var formations := OptionButton.new()
		for key in sim.rules.formation_names:
			formations.add_item(sim.rules.formation_names[key])
		formations.select(sim.rules.formation_names.keys().find(sim.formation))
		formations.item_selected.connect(func(index): sim.formation = sim.rules.formation_names.keys()[index])
		actions.add_child(formations)

func set_action_image(item: Button, kind: String, is_building: bool) -> void:
	item.icon = view.thumbnail(kind, sim.players[0].era, is_building)
	item.expand_icon = true
	item.add_theme_constant_override("icon_max_width", 42)
	item.add_theme_font_size_override("font_size", 13)
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.set_meta("model_kind", kind)
	var price: Dictionary = sim.cost(kind, 0)
	var lines: Array[String] = [item.text.get_slice("\n",0)]
	var cost_line := ""
	for resource in price:
		var piece := "%d %s" % [price[resource], {"madeira":"mad.","pedra":"ped.","comida":"com."}.get(resource,resource)]
		if cost_line.length() + piece.length() > 30:
			lines.append(cost_line)
			cost_line = ""
		cost_line += (" · " if cost_line != "" else "") + piece
	lines.append(cost_line)
	item.text = "\n".join(lines)
	item.custom_minimum_size.y = maxf(44, lines.size()*14+12)
	item.tooltip_text = sim.definition({"kind":kind,"building":is_building}).name + "\n" + price_text(price)

func refresh_ui() -> void:
	selected = selected.filter(func(id): return not sim.find_entity(id).is_empty())
	for resource in resource_labels:
		resource_labels[resource].text = str(int(sim.players[0].resources[resource]))
	clock_label.text = sim.eras[sim.players[0].era].name + "  ·  %02d:%02d" % [int(sim.elapsed) / 60, int(sim.elapsed) % 60]
	population_label.text = "Povo  %d / %d" % [sim.population(0), sim.population_limit]
	status_label.text = "PAUSADO — Espaço para continuar" if paused else sim.message
	guide_panel.visible = playing and not local_finished()
	if playing and local_finished():
		result_panel.show()
		pause_panel.hide()
		build_kind = ""
		order_mode = ""
		selected.clear()
		dragging = false
		middle_drag = false
		minimap_drag = false
		result_title.text = "Vitória!" if sim.winner == 0 else ("Empate" if sim.winner == -2 else "Sua civilização caiu")
		result_text.text = ("Você conquistou o território. As cidades adversárias caíram." if sim.winner == 0 else "Suas cidades foram destruídas e sua participação terminou.") + "\n\nTempo de partida: %02d:%02d" % [int(sim.elapsed)/60, int(sim.elapsed)%60]
		if sim.winner == -2: result_text.text = "Todas as cidades foram destruídas. A partida terminou empatada."
		result_footer.text = "Escolha Jogar novamente ou volte ao menu para configurar outra partida."
		if network.active: result_footer.text = "Ao voltar ao menu, você encerra a sala para todos." if network.hosting else "Os demais continuam jogando. Voltar ao menu sai desta sala."
		replay_button.visible = not network.active
	if build_kind != "":
		status_label.text = "Construir " + sim.buildings[build_kind].name + ": clique no terreno. Botão direito cancela."
	elif order_mode != "":
		status_label.text = "Escolha o destino no mapa. Esc cancela a ordem."
	if sim.winner >= 0:
		status_label.text = sim.message + "   Enter: nova partida."
	var e: Dictionary = sim.find_entity(selected[0]) if not selected.is_empty() else {}
	title_label.text = "Seu território" if e.is_empty() else (name_for(e) if selected.size() == 1 else "%d unidades" % selected.size())
	selection_label.text = "Selecione uma pessoa\nou uma construção no mapa."
	progress.value = 0
	if not e.is_empty():
		selection_label.text = "Vida: %d / %d" % [e.hp, e.max_hp]
		if e.building:
			if e.construction < 1:
				selection_label.text += "\nEm construção: %d%%" % int(e.construction * 100)
				progress.value = e.construction * 100
			elif not e.queue.is_empty():
				selection_label.text += "\nCriando: " + sim.units[e.queue[0]].name + "\nNa fila: %d" % e.queue.size()
				progress.value = e.progress / sim.units[e.queue[0]].production_time * 100
			else:
				selection_label.text += "\n" + ("Crie pessoas com a comida coletada." if e.kind == "town" else "Escolha uma ação ao lado.")
		else:
			selection_label.text += "\n" + {"idle":"Aguardando sua ordem", "move":"Caminhando", "gather":"Coletando recursos", "deposit":"Entregando na cabana", "build":"Construindo", "attack":"Em combate", "return":"Voltando à base", "service":"Em manutenção"}.get(e.action, "Em missão")
			if e.kind == "worker":
				selection_label.text += "\nCarregando: %d %s" % [e.cargo, e.cargo_resource if e.cargo > 0 else ""]
		if not sim.players[0].advance.is_empty():
			selection_label.text += "\nEvolução: %ds" % ceili(sim.players[0].advance.remaining)
		elif not sim.players[0].research.is_empty():
			selection_label.text += "\nPesquisa: %ds" % ceili(sim.players[0].research.remaining)
	var signature := str([selected, page, build_kind, sim.players[0].era, sim.players[0].techs, local_finished()])
	if signature != action_signature:
		action_signature = signature
		refresh_actions(e)
	for child in actions.get_children():
		if child.has_meta("price"):
			child.disabled = not affordable(child.get_meta("price")) or (not e.is_empty() and e.building and e.construction < 1) or sim.population(0) + child.get_meta("population", 0) > sim.population_limit
	var workers: int = sim.entities.filter(func(unit): return unit.owner == 0 and unit.kind == "worker").size()
	if local_finished(): return
	var own_towns: Array = sim.entities.filter(func(unit): return unit.owner == 0 and unit.kind == "town")
	var recruiting: bool = own_towns.any(func(town): return not town.queue.is_empty())
	if workers < 2 and not recruiting:
		if sim.players[0].resources.comida >= 45:
			guide_title.text = "02  Faça seu povo crescer"
			guide_label.text = "Selecione a cabana e clique\nem Criar trabalhador. Custa 45 comida."
		else:
			guide_title.text = "01  Primeiro, comida"
			guide_label.text = "Selecione o trabalhador. Clique com o\nbotão direito nas frutas para coletar.\nEle entrega na cabana. Junte 45 comida."
	elif workers < 2:
		guide_title.text = "Seu segundo trabalhador vem aí"
		guide_label.text = "A cabana está criando mais uma pessoa.\nVocê pode continuar coletando."
	elif not sim.entities.any(func(unit): return unit.owner == 0 and unit.kind == "barracks" and unit.construction == 1):
		guide_title.text = "03  Construa sua aldeia"
		guide_label.text = "Mande uma pessoa cortar árvores.\nQuartel: 120 madeira + 30 pedra.\nSelecione um trabalhador → Construir."
	elif not sim.entities.any(func(unit): return unit.owner == 0 and not unit.building and unit.kind != "worker"):
		guide_title.text = "04  Proteja seu povo"
		guide_label.text = "Selecione o quartel para criar soldados.\nContinue coletando: cada unidade custa\nrecursos e leva tempo para ficar pronta."
	else:
		guide_title.text = "05  Além da sua aldeia"
		guide_label.text = "Explore com seus soldados e procure\no adversário. Use o minimapa e as setas.\nH traz você de volta à cabana."

func select_worker() -> void:
	for e in sim.entities:
		if e.owner == 0 and e.kind == "worker":
			selected = [e.id]
			view.focus = e.pos
			page = "main"
			return

func go_home() -> void:
	for e in sim.entities:
		if e.owner == 0 and e.kind == "town":
			view.focus = e.pos + Vector2(35, 40)
			selected = [e.id]
			page = "main"
			return

func toggle_pause() -> void:
	if playing and not local_finished() and not network.active:
		paused = not paused
	elif network.active:
		sim.message = "A partida com amigos continua em tempo real. Esc abre o menu."

func entity_at(screen: Vector2, own_only: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var distance := INF
	for e in sim.entities:
		if e.aboard >= 0 or not sim.is_visible(e) or (own_only and e.owner != 0):
			continue
		var center: Vector2 = view.screen_position(e.pos, 4.4 if sim.domain(e) == "air" else (1.0 if e.building else 0.7))
		var d: float = screen.distance_to(center)
		var radius: float = (70 if e.building else 26) * 39.0 / view.zoom
		if d <= radius and d < distance:
			best = e
			distance = d
	return best

func deposit_at(screen: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var distance := INF
	var world_pos: Vector2 = view.screen_to_world(screen)
	for d in sim.deposits:
		if d.remaining <= 0 or (sim.fog_enabled and not sim.seen[0].has(Vector2i(d.pos / 64.0))):
			continue
		var dist: float = d.pos.distance_to(world_pos)
		if dist < (115 if d.resource == "madeira" else 67) and dist < distance:
			best = d
			distance = dist
	return best

func right_order(screen: Vector2) -> void:
	if build_kind != "" or order_mode != "":
		build_kind = ""
		order_mode = ""
		return
	var pos: Vector2 = view.screen_to_world(screen)
	var target := entity_at(screen)
	var deposit := deposit_at(screen)
	if not target.is_empty() and target.owner != 0:
		sim.command(selected, "attack", target.id)
	elif not target.is_empty() and sim.definition(target).has("transport_capacity"):
		for id in selected:
			sim.embark(id, target.id)
	elif not target.is_empty() and target.owner == 0 and target.building and target.construction < 1:
		sim.command(selected, "build", target.id)
	elif not deposit.is_empty():
		sim.command(selected, "gather", deposit.id)
		sim.message = "Coletando " + sim.deposit_name(deposit) + ". O trabalhador leva a carga até a base." if sim.knows(deposit.resource) else "Material desconhecido. Pesquise prospecção na cidade."
	else:
		sim.command(selected, "move", -1, pos)
	view.show_marker(deposit.pos if not deposit.is_empty() else pos)

func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	if local_finished():
		if event is InputEventKey and event.pressed and event.keycode == KEY_ENTER: return_to_menu()
		return
	if pause_panel.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			pause_panel.hide()
			paused = false
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: toggle_pause()
			KEY_H, KEY_HOME: go_home()
			KEY_ESCAPE:
				if build_kind == "" and order_mode == "" and page == "main":
					pause_panel.show()
					paused = not network.active
					pause_hint.text = "Partida pausada." if not network.active else ("A partida continua. Sair encerra a sala para todos." if network.hosting else "A partida continua. Se você sair, uma IA assume seu povo.")
				build_kind = ""
				order_mode = ""
				page = "main"
			KEY_A: order_mode = "attack_move"
			KEY_P: order_mode = "patrol"
			KEY_E: order_mode = "escort"
			KEY_X: sim.command(selected, "explore", -1, view.focus)
			KEY_F5:
				if not network.active: sim.save_match()
			KEY_F9:
				if not network.active and sim.load_match():
					selected.clear()
					build_kind = ""
					order_mode = ""
					page = "main"
					view.reset_world()
			KEY_ENTER:
				if sim.winner >= 0:
					playing = false
					menu.show()
	if event is InputEventMouseMotion:
		mouse = event.position
		if middle_drag:
			view.pan_screen(-event.relative, 1.0 / 500.0)
	if event is not InputEventMouseButton:
		return
	mouse = event.position
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		minimap_drag = false
		if dragging:
			dragging = false
			if not event.shift_pressed:
				selected.clear()
			if drag_start.distance_to(mouse) > 8:
				var rect := Rect2(drag_start, mouse - drag_start).abs()
				for e in sim.entities:
					if e.owner == 0 and not e.building and e.aboard < 0 and rect.has_point(view.screen_position(e.pos)) and e.id not in selected:
						selected.append(e.id)
			else:
				var e := entity_at(mouse, true)
				if not e.is_empty() and e.id not in selected:
					selected.append(e.id)
			page = "main"
		return
	if event.button_index == MOUSE_BUTTON_MIDDLE:
		middle_drag = event.pressed and world_hit(mouse)
	if not world_hit(mouse):
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		view.zoom = maxf(18, view.zoom - 4)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		view.zoom = minf(130, view.zoom + 4)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		right_order(mouse)
	elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var pos: Vector2 = view.screen_to_world(mouse)
		if order_mode != "":
			var ally := entity_at(mouse, true)
			if order_mode != "escort" or not ally.is_empty():
				sim.command(selected, order_mode, ally.get("id", -1), pos)
				order_mode = ""
		elif build_kind != "" and not selected.is_empty():
			if sim.build(build_kind, pos, selected[0]):
				build_kind = ""
		else:
			dragging = true
			drag_start = mouse

func _input(event: InputEvent) -> void:
	# The minimap lives inside the HUD panel and must receive clicks before it.
	if not playing or local_finished() or pause_panel.visible:
		return
	if event is InputEventMouseMotion and minimap_drag:
		view.focus = ((event.position - MINI.position) / MINI.size).clamp(Vector2.ZERO, Vector2.ONE) * Vector2(sim.rules.world.width, sim.rules.world.height)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and MINI.has_point(event.position):
			minimap_drag = true
			view.focus = ((event.position - MINI.position) / MINI.size) * Vector2(sim.rules.world.width, sim.rules.world.height)
			get_viewport().set_input_as_handled()
		elif not event.pressed:
			minimap_drag = false
			# A release over a HUD control must not leave a world drag stuck.
			if not world_hit(event.position) or get_viewport().gui_get_hovered_control()!=null:
				dragging = false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and not event.pressed:
		middle_drag = false

func _process(delta: float) -> void:
	if playing and not paused and (not network.active or network.hosting) and (not local_finished() or network.active):
		advance_simulation(delta)
	if playing and not local_finished() and not pause_panel.visible:
		var direction := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
		# Camera movement is intentional: merely approaching a HUD button never pans.
		if direction != Vector2.ZERO:
			view.pan_screen(direction.normalized(), delta)
	view.selected = selected
	view.sync(delta)
	var point: Vector2 = view.screen_to_world(mouse)
	view.show_placement(build_kind if playing and not paused and not pause_panel.visible and not local_finished() and world_hit(mouse) else "", point, build_kind != "" and sim.can_build(build_kind, point) and affordable(sim.cost(build_kind, 0)))
	ui_clock -= delta
	if ui_clock <= 0:
		ui_clock = 0.12
		refresh_ui()
	overlay.queue_redraw()
	if "--capture" in OS.get_cmdline_user_args() and not capture_done:
		capture_clock += delta
		if capture_clock > 3:
			capture_done = true
			capture.call_deferred()

func capture() -> void:
	await RenderingServer.frame_post_draw
	var path := "res://captures/frontier-recruited.png" if "--recruit" in OS.get_cmdline_user_args() else "res://captures/frontier-opening.png"
	if "--modern" in OS.get_cmdline_user_args():
		path = "res://captures/frontier-modern.png"
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
