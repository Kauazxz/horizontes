extends Node2D

const Simulation = preload("res://scripts/world_simulation.gd")
const MAP_ORIGIN := Vector2(264, 112)
const MAP_RECT := Rect2(MAP_ORIGIN, Vector2(1152, 672))
const INK := Color("dfe9e4")
const MUTED := Color("8ca29e")
const TEAL := Color("6ad6c3")
const ORANGE := Color("eb9562")
const RESOURCE_COLORS := {"comida": Color("9bbf70"), "madeira": Color("b69a71"), "pedra": Color("9eafb4"), "ouro": Color("e4c568"), "ferro": Color("829ca9")}

var sim = Simulation.new()
var selected: Array = []
var font := ThemeDB.fallback_font
var hud: CanvasLayer
var resource_label: Label
var selection_label: Label
var status_label: Label
var clock_label: Label
var actions: VBoxContainer
var menu: Panel
var civ_choice: OptionButton
var population_choice: OptionButton
var first_choice: OptionButton
var last_choice: OptionButton
var mode_choice: OptionButton
var fog_choice: CheckBox
var order_mode := ""
var action_signature := ""
var playing := false
var paused := false
var build_kind := ""
var dragging := false
var drag_start := Vector2.ZERO
var hover := Vector2.ZERO
var ui_clock := 0.0
var screenshot_clock := 0.0

func _ready() -> void:
	build_ui()
	sim.start()
	if "--capture" in OS.get_cmdline_user_args():
		if "--modern" in OS.get_cmdline_user_args():
			first_choice.select(3)
		begin_game()
		if "--modern" in OS.get_cmdline_user_args():
			for fixture in [["dock", Vector2(420, 156), true], ["airport", Vector2(280, 420), true], ["factory", Vector2(400, 420), true], ["main_tank", Vector2(470, 370), false], ["modern_infantry", Vector2(440, 320), false], ["howitzer", Vector2(480, 435), false], ["destroyer", Vector2(420, 60), false], ["carrier", Vector2(540, 80), false], ["jet", Vector2(330, 420), false], ["modern_bomber", Vector2(340, 450), false]]:
				sim.spawn(fixture[0], 0, fixture[1], fixture[2])
			sim.rebuild_navigation()
			sim.message = "Cenário de demonstração moderna: tanques, artilharia, navios e aeronaves."
		selected = [sim.entities[0].id]
		refresh_actions()
	queue_redraw()

func label_at(text: String, pos: Vector2, size: int = 16, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	hud.add_child(label)
	return label

func style(color: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(7)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func button(text: String, callback: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(212, 38)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", style(Color("203a3d"), Color("345054")))
	b.add_theme_stylebox_override("hover", style(Color("315658"), TEAL))
	b.add_theme_stylebox_override("pressed", style(Color("32635f"), TEAL))
	b.pressed.connect(callback)
	(parent if parent != null else hud).add_child(b)
	return b

func build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	label_at("HORIZONTES", Vector2(24, 20), 27)
	label_at("LABORATÓRIO DE ESTRATÉGIA", Vector2(26, 55), 10, TEAL)
	resource_label = label_at("", Vector2(282, 24), 20)
	clock_label = label_at("", Vector2(282, 63), 13, MUTED)
	label_at("01  /  SUA CIVILIZAÇÃO", Vector2(24, 115), 12, TEAL)
	selection_label = label_at("", Vector2(24, 146), 16)
	selection_label.custom_minimum_size = Vector2(215, 130)
	selection_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selection_label.size.x = 215
	label_at("ORDENS E PRODUÇÃO", Vector2(24, 300), 12, MUTED)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 320)
	scroll.size = Vector2(230, 350)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hud.add_child(scroll)
	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	scroll.add_child(actions)
	label_at("COMO JOGAR", Vector2(24, 682), 12, TEAL)
	label_at("Clique / arraste: selecionar\nBotão direito: dar ordem\nA: atacar ao mover · P: patrulha\nE: escoltar · X: explorar\nF5: salvar · F9: carregar\nEspaço: pausar · Esc: cancelar", Vector2(24, 710), 12, MUTED)
	status_label = label_at("", Vector2(282, 806), 15)
	label_at("HORIZONTES 0.2  /  QUATRO ERAS", Vector2(24, 867), 11, MUTED)
	label_at("Objetivo: destruir o centro urbano inimigo. Casas fortalecem a moral; não ampliam a população.", Vector2(282, 865), 12, MUTED)
	var pause_button := button("Pausar / continuar", toggle_pause)
	pause_button.position = Vector2(1180, 48)
	pause_button.custom_minimum_size = Vector2(212, 32)
	menu = Panel.new()
	menu.position = Vector2(428, 170)
	menu.size = Vector2(600, 560)
	menu.add_theme_stylebox_override("panel", style(Color("13292e"), Color("538179")))
	hud.add_child(menu)
	var title := Label.new()
	title.text = "Uma civilização começa aqui."
	title.position = Vector2(32, 26)
	title.add_theme_font_size_override("font_size", 28)
	menu.add_child(title)
	var intro := Label.new()
	intro.text = "Da primeira cidade às operações terrestres, navais e aéreas.\nEscolha o período histórico e enfrente uma IA com economia própria.\n\nAs três modalidades usam o mesmo catálogo de regras."
	intro.position = Vector2(32, 78)
	intro.add_theme_font_size_override("font_size", 15)
	menu.add_child(intro)
	civ_choice = OptionButton.new()
	civ_choice.position = Vector2(32, 190)
	civ_choice.size = Vector2(260, 44)
	civ_choice.add_item("Civilização Britânica")
	civ_choice.add_item("Civilização Japonesa")
	menu.add_child(civ_choice)
	population_choice = OptionButton.new()
	population_choice.position = Vector2(312, 190)
	population_choice.size = Vector2(256, 44)
	for limit in sim.rules.population_limits:
		population_choice.add_item("População: %d pontos" % limit)
	population_choice.select(2)
	menu.add_child(population_choice)
	first_choice = OptionButton.new()
	last_choice = OptionButton.new()
	first_choice.position = Vector2(32, 246)
	last_choice.position = Vector2(312, 246)
	first_choice.size = Vector2(260, 44)
	last_choice.size = Vector2(256, 44)
	for era in sim.eras:
		first_choice.add_item("Início: " + era.name)
		last_choice.add_item("Fim: " + era.name)
	last_choice.select(3)
	first_choice.item_selected.connect(func(index):
		if last_choice.selected < index:
			last_choice.select(index))
	last_choice.item_selected.connect(func(index):
		if first_choice.selected > index:
			first_choice.select(index))
	menu.add_child(first_choice)
	menu.add_child(last_choice)
	mode_choice = OptionButton.new()
	mode_choice.position = Vector2(32, 302)
	mode_choice.size = Vector2(315, 44)
	for profile in sim.modes.values():
		mode_choice.add_item("Modalidade: " + profile.name)
	menu.add_child(mode_choice)
	fog_choice = CheckBox.new()
	fog_choice.position = Vector2(366, 308)
	fog_choice.text = "Névoa de guerra"
	menu.add_child(fog_choice)
	var note := Label.new()
	note.text = "Avance com dois tipos de edifícios relevantes além da cidade.\nModernizações são pagas; unidades antigas sobrevivem à evolução.\nPortos na costa norte. Aeroportos a partir da Era Industrial.\nPadrão recomendado. Tempos de partida ainda em balanceamento."
	note.position = Vector2(32, 364)
	note.add_theme_font_size_override("font_size", 14)
	menu.add_child(note)
	var start_button := button("Fundar civilização  →", begin_game, menu)
	start_button.position = Vector2(32, 476)
	start_button.custom_minimum_size = Vector2(536, 48)

func begin_game() -> void:
	sim.start("british" if civ_choice.selected == 0 else "japanese", int(sim.rules.population_limits[population_choice.selected]), first_choice.selected, last_choice.selected, sim.modes.keys()[mode_choice.selected])
	sim.fog_enabled = fog_choice.button_pressed
	sim.update_visibility()
	build_kind = ""
	order_mode = ""
	dragging = false
	selected.clear()
	playing = true
	paused = false
	menu.hide()
	refresh_actions()
	update_ui()

func toggle_pause() -> void:
	if playing:
		paused = not paused

func _process(delta: float) -> void:
	if playing and not paused:
		sim.tick(minf(delta, 0.05))
	hover = get_global_mouse_position() - MAP_ORIGIN
	ui_clock -= delta
	if ui_clock <= 0:
		ui_clock = 0.2
		selected = selected.filter(func(id): return not sim.find_entity(id).is_empty())
		update_ui()
		var signature := str([selected, sim.players[0].era, sim.players[0].techs, selected.map(func(id): return sim.find_entity(id).get("kind", ""))])
		if signature != action_signature:
			action_signature = signature
			refresh_actions()
	queue_redraw()
	if "--capture" in OS.get_cmdline_user_args() or "--capture-menu" in OS.get_cmdline_user_args():
		screenshot_clock += delta
		if screenshot_clock > 2:
			set_process(false)
			await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute("res://captures")
			var filename := "modern.png" if "--modern" in OS.get_cmdline_user_args() else ("menu.png" if "--capture-menu" in OS.get_cmdline_user_args() else "prototype.png")
			get_viewport().get_texture().get_image().save_png("res://captures/" + filename)
			get_tree().quit()

func update_ui() -> void:
	var texts: Array[String] = []
	for resource in sim.rules.resources:
		texts.append("%s  %d" % [resource.capitalize(), sim.players[0].resources[resource]])
	resource_label.text = "     ".join(texts) + "     Pop. %d / %d" % [sim.population(0), sim.population_limit]
	clock_label.text = "%s · %s · %s   /   %02d:%02d%s" % [sim.civilizations[sim.players[0].civilization].name, sim.eras[sim.players[0].era].name, sim.modes[sim.mode].name, int(sim.elapsed) / 60, int(sim.elapsed) % 60, " · PAUSADO" if paused else ""]
	if not sim.players[0].advance.is_empty():
		clock_label.text += "   Evolução: %ds" % ceili(sim.players[0].advance.remaining)
	if not sim.players[0].research.is_empty():
		clock_label.text += "   Pesquisa: %ds" % ceili(sim.players[0].research.remaining)
	status_label.text = sim.message if build_kind == "" else "Posicione %s em terreno livre. Clique para construir; Esc cancela." % sim.buildings[build_kind].name
	if order_mode != "":
		status_label.text = "Clique no mapa para confirmar: " + {"attack_move": "atacar ao mover", "patrol": "patrulhar", "escort": "escoltar uma unidade aliada"}.get(order_mode, order_mode)
	if selected.is_empty():
		selection_label.text = "Sua cidade aguarda.\n\nSelecione uma unidade\nou construção no mapa."
	elif selected.size() == 1:
		var e: Dictionary = sim.find_entity(selected[0])
		var info := "%s\nVida: %d / %d\nMoral local: %d%%" % [sim.definition(e).name, e.hp, e.max_hp, roundi(sim.moral(e) * 100)]
		if e.building:
			info += "\nConstrução: %d%%" % roundi(e.construction * 100) if e.construction < 1 else "\nFila: %d unidade(s)" % e.queue.size()
		elif e.kind == "worker":
			info += "\nCarga: %d %s" % [e.cargo, e.cargo_resource]
		elif sim.domain(e) == "air":
			info += "\nAutonomia: %ds\nEstado: %s" % [maxi(0, int(sim.units[e.kind].mission_seconds - e.mission)), {"return":"retornando", "service":"em manutenção"}.get(e.action, "em operação")]
		elif not e.passengers.is_empty():
			info += "\nEmbarcados: %d" % e.passengers.size()
		if not e.upgrade.is_empty():
			info += "\nModernizando: %ds" % ceili(e.upgrade.remaining)
		selection_label.text = info
	else:
		selection_label.text = "%d unidades selecionadas\n\nBotão direito para mover\nou atacar um adversário." % selected.size()
	if sim.winner >= 0:
		status_label.text = sim.message + "   Pressione Enter para uma nova partida."

func price_text(kind: String) -> String:
	var parts: Array[String] = []
	for resource in sim.cost(kind, 0):
		parts.append("%d %s" % [sim.cost(kind, 0)[resource], resource.left(3)])
	return " · ".join(parts)

func refresh_actions() -> void:
	for child in actions.get_children():
		child.queue_free()
	if selected.is_empty():
		return
	var e: Dictionary = sim.find_entity(selected[0])
	if e.is_empty():
		return
	if e.building:
		for kind in sim.available_units(e):
			button("%s  +\n%s" % [sim.units[kind].name, price_text(kind)], func(): sim.enqueue(e.id, kind), actions)
		if e.kind == "town" and sim.players[0].era < sim.end_era:
			var next: Dictionary = sim.eras[sim.players[0].era + 1]
			var advance_button := button("Avançar: %s\n%s" % [next.name.replace("Era ", ""), dictionary_price(sim.scaled_cost(next.cost, sim.modes[sim.mode].advance_cost))], func(): sim.advance_era(0), actions)
			advance_button.tooltip_text = sim.advance_reason(0)
		for tech in sim.available_techs(e):
			button("%s\n%s" % [sim.technologies[tech].name, dictionary_price(sim.scaled_cost(sim.technologies[tech].cost, sim.modes[sim.mode].research_cost))], func(): sim.research(e.id, tech), actions)
		return
	if e.kind == "worker":
		for kind in ["house", "barracks", "stable", "workshop", "town", "dock", "tower", "wall", "academy", "factory", "airport"]:
			if sim.buildings[kind].era > sim.players[0].era:
				continue
			button("%s\n%s" % [sim.buildings[kind].name, price_text(kind)], func(): build_kind = kind, actions)
	else:
		var stances := OptionButton.new()
		for stance in sim.rules.stance_names:
			stances.add_item(sim.rules.stance_names[stance])
		stances.select(sim.rules.stance_names.keys().find(e.stance))
		stances.item_selected.connect(func(index): set_stance(sim.rules.stance_names.keys()[index]))
		actions.add_child(stances)
		var formations := OptionButton.new()
		for shape in sim.rules.formation_names:
			formations.add_item("Formação: " + sim.rules.formation_names[shape])
		formations.select(sim.rules.formation_names.keys().find(sim.formation))
		formations.item_selected.connect(func(index): sim.formation = sim.rules.formation_names.keys()[index])
		actions.add_child(formations)
		button("Atacar ao mover [A]", func(): order_mode = "attack_move", actions)
		button("Patrulhar [P]", func(): order_mode = "patrol", actions)
		button("Escoltar [E]", func(): order_mode = "escort", actions)
		button("Explorar [X]", func(): sim.command(selected, "explore", -1, e.pos), actions)
		if sim.upgrade_target(e) != "":
			button("Modernizar\n%s" % dictionary_price(sim.scaled_cost(sim.cost(sim.upgrade_target(e), 0), sim.rules.modernization.cost_fraction)), func():
				for id in selected:
					sim.modernize(id), actions)
		if sim.definition(e).has("transport_capacity"):
			button("Desembarcar na costa", func(): sim.unload(e.id), actions)
		button("Parar", func(): sim.command(selected, "idle"), actions)

func dictionary_price(price: Dictionary) -> String:
	var pieces: Array[String] = []
	for resource in price:
		pieces.append("%d %s" % [price[resource], resource.left(3)])
	return " · ".join(pieces)

func set_stance(stance: String) -> void:
	for id in selected:
		var e: Dictionary = sim.find_entity(id)
		if not e.is_empty() and not e.building:
			e.stance = stance
			e.action = "idle"
			e.order = "idle"
			e.anchor = e.pos
	sim.message = "Comportamento do grupo atualizado."

func entity_at(pos: Vector2, own_only: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var distance := INF
	for e in sim.entities:
		if e.aboard >= 0:
			continue
		if not sim.is_visible(e):
			continue
		if own_only and e.owner != 0:
			continue
		var d: float = e.pos.distance_to(pos)
		var radius: float = sim.buildings[e.kind].radius if e.building else 16
		if d <= radius + 5 and d < distance:
			best = e
			distance = d
	return best

func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			toggle_pause()
		elif event.keycode == KEY_ESCAPE:
			build_kind = ""
			order_mode = ""
			selected.clear()
			refresh_actions()
		elif event.keycode == KEY_ENTER and sim.winner >= 0:
			playing = false
			menu.show()
		elif event.keycode == KEY_A:
			order_mode = "attack_move"
		elif event.keycode == KEY_P:
			order_mode = "patrol"
		elif event.keycode == KEY_E:
			order_mode = "escort"
		elif event.keycode == KEY_X:
			for id in selected:
				var e: Dictionary = sim.find_entity(id)
				if not e.is_empty():
					sim.command([id], "explore", -1, e.pos)
		elif event.keycode == KEY_F5:
			sim.save_match()
		elif event.keycode == KEY_F9:
			if sim.load_match():
				selected.clear()
				build_kind = ""
				order_mode = ""
				refresh_actions()
	if event is not InputEventMouseButton:
		return
	var pos: Vector2 = event.position - MAP_ORIGIN
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and dragging:
		dragging = false
		if not event.shift_pressed:
			selected.clear()
		if drag_start.distance_to(pos) > 8:
			var rect := Rect2(drag_start, pos - drag_start).abs()
			for e in sim.entities:
				if e.owner == 0 and not e.building and e.aboard < 0 and rect.has_point(e.pos) and e.id not in selected:
					selected.append(e.id)
		else:
			var e := entity_at(pos, true)
			if not e.is_empty() and e.id not in selected:
				selected.append(e.id)
		refresh_actions()
		return
	if not MAP_RECT.has_point(event.position):
		return
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if order_mode != "":
			var ally := entity_at(pos, true)
			if order_mode != "escort" or not ally.is_empty():
				sim.command(selected, order_mode, ally.get("id", -1), pos)
				order_mode = ""
			return
		if build_kind != "" and not selected.is_empty():
			if sim.build(build_kind, pos, selected[0]):
				build_kind = ""
		else:
			drag_start = pos
			dragging = true
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		build_kind = ""
		var target := entity_at(pos)
		if not target.is_empty() and target.owner == 1:
			sim.command(selected, "attack", target.id)
		elif not target.is_empty() and sim.definition(target).has("transport_capacity"):
			for id in selected:
				sim.embark(id, target.id)
		elif not target.is_empty() and target.owner == 0 and target.building and target.construction < 1:
			sim.command(selected, "build", target.id)
		else:
			for d in sim.deposits:
				if pos.distance_to(d.pos) < 28:
					sim.command(selected, "gather", d.id)
					return
			sim.command(selected, "move", -1, pos)

func text_at(text: String, pos: Vector2, size: int, color: Color) -> void:
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1440, 900), Color("0e1c23"))
	draw_rect(Rect2(0, 96, 248, 750), Color("13262c"))
	draw_line(Vector2(0, 94), Vector2(1440, 94), Color("31504d"))
	draw_rect(MAP_RECT.grow(2), Color("3b534e"))
	draw_rect(MAP_RECT, Color("33483e"))
	for y in range(28):
		for x in range(48):
			var shade := 0.015 * sin(float(x * 7 + y * 13))
			var ground := Color(0.20 + shade, 0.28 + shade, 0.24 + shade)
			if y * 24 < sim.rules.navigation.water_y:
				ground = Color(0.10 + shade, 0.24 + shade, 0.29 + shade)
			draw_rect(Rect2(MAP_ORIGIN + Vector2(x * 24, y * 24), Vector2(24, 24)), ground)
	draw_line(MAP_ORIGIN + Vector2(0, sim.rules.navigation.water_y), MAP_ORIGIN + Vector2(1152, sim.rules.navigation.water_y), Color("a9b693"), 3)
	for i in range(35):
		var wave := MAP_ORIGIN + Vector2(18 + i * 32, 28 + (i % 3) * 25)
		draw_line(wave, wave + Vector2(16, 0), Color("3b6771"), 1)
	# Decorative ground marks use a deterministic formula, never imported artwork.
	for i in range(190):
		var point := MAP_ORIGIN + Vector2(12 + (i * 137) % 1120, 12 + (i * 79) % 640)
		if point.y - MAP_ORIGIN.y > sim.rules.navigation.water_y:
			draw_line(point, point + Vector2(3, -4), Color("42564a"), 1)
	text_at("COSTA DO ENCONTRO", MAP_ORIGIN + Vector2(460, 24), 12, Color("879eaa"))
	if sim.fog_enabled:
		for y in range(11):
			for x in range(18):
				var cell := Vector2i(x, y)
				if not sim.visible_cells[0].has(cell):
					var fog_rect := Rect2(MAP_ORIGIN + Vector2(x, y) * 64, Vector2(64, minf(64, 672 - y * 64)))
					draw_rect(fog_rect, Color(0.03, 0.06, 0.08, 0.5 if sim.seen[0].has(cell) else 0.92))
	for e in sim.entities:
		if e.kind == "town" and sim.is_visible(e):
			var color := TEAL if e.owner == 0 else ORANGE
			color.a = 0.12
			draw_circle(MAP_ORIGIN + e.pos, sim.rules.moral.radius, color, false, 1.5)
	for d in sim.deposits:
		if sim.fog_enabled and not sim.seen[0].has(Vector2i(d.pos / 64.0)):
			continue
		var pos: Vector2 = MAP_ORIGIN + d.pos
		var color: Color = RESOURCE_COLORS[d.resource]
		if d.remaining <= 0:
			color = Color("57605a")
		draw_circle(pos + Vector2(2, 5), 21, Color(0, 0, 0, 0.18))
		if d.get("source", "") == "fish":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(-15, 0), pos + Vector2(0, -7), pos + Vector2(12, 0), pos + Vector2(0, 7)]), Color("a8ced2"))
			draw_colored_polygon(PackedVector2Array([pos + Vector2(10, 0), pos + Vector2(20, -8), pos + Vector2(20, 8)]), Color("a8ced2"))
		elif d.resource == "madeira":
			for offset in [Vector2(-9, 3), Vector2(9, 3), Vector2(0, -10)]:
				draw_rect(Rect2(pos + offset + Vector2(-2, 0), Vector2(4, 17)), color)
				draw_colored_polygon(PackedVector2Array([pos + offset + Vector2(0, -17), pos + offset + Vector2(-11, 5), pos + offset + Vector2(11, 5)]), Color("7c9d73"))
		else:
			draw_colored_polygon(PackedVector2Array([pos + Vector2(-20, 9), pos + Vector2(-12, -13), pos + Vector2(5, -19), pos + Vector2(21, 0), pos + Vector2(13, 16)]), color.darkened(0.18))
			draw_circle(pos + Vector2(-4, -5), 5, color)
		text_at("Pesca" if d.get("source", "") == "fish" else d.resource.capitalize(), pos + Vector2(-24, 35), 11, INK)
	for e in sim.entities:
		if e.aboard >= 0:
			continue
		if not sim.is_visible(e):
			continue
		var pos: Vector2 = MAP_ORIGIN + e.pos
		var color := TEAL if e.owner == 0 else ORANGE
		var d: Dictionary = sim.definition(e)
		var radius: float = d.radius if e.building else 11.0
		if e.id in selected:
			draw_circle(pos, radius + 7, TEAL, false, 2)
		if e.building:
			draw_rect(Rect2(pos + Vector2(-radius + 4, -radius + 8), Vector2.ONE * radius * 2), Color(0, 0, 0, 0.22))
			draw_rect(Rect2(pos - Vector2.ONE * radius, Vector2.ONE * radius * 2), Color("1c3031"))
			draw_rect(Rect2(pos - Vector2.ONE * radius, Vector2.ONE * radius * 2), color.darkened(0.25), false, 2)
			if e.visual_era < 2:
				var roof_height := 14 if sim.players[e.owner].civilization == "british" else 9
				draw_colored_polygon(PackedVector2Array([pos + Vector2(-radius - 3, -radius), pos + Vector2(0, -radius - roof_height), pos + Vector2(radius + 3, -radius)]), color.darkened(0.3))
				if sim.players[e.owner].civilization == "japanese":
					draw_line(pos + Vector2(-radius - 7, -radius - 3), pos + Vector2(radius + 7, -radius - 3), color, 2)
				if e.visual_era == 1:
					for x in [-1, 0, 1]:
						draw_rect(Rect2(pos + Vector2(x * 16 - 4, radius - 8), Vector2(8, 8)), color.darkened(0.1))
			else:
				draw_line(pos + Vector2(-radius, -radius - 4), pos + Vector2(radius, -radius - 4), color, 3)
				for x in [-1, 0, 1]:
					draw_rect(Rect2(pos + Vector2(x * 15 - 3, 12), Vector2(6, 6)), color)
				if e.visual_era == 2:
					draw_rect(Rect2(pos + Vector2(radius - 8, -radius - 19), Vector2(7, 19)), color.darkened(0.2))
				else:
					draw_line(pos + Vector2(0, -radius), pos + Vector2(0, -radius - 18), color, 1)
			text_at(d.glyph, pos + Vector2(-11, 5), 14, color)
			if e.construction < 1:
				draw_arc(pos, radius + 10, -PI / 2, -PI / 2 + TAU * e.construction, 24, TEAL, 3)
			if not e.queue.is_empty():
				var progress: float = e.progress / sim.units[e.queue[0]].production_time
				draw_rect(Rect2(pos + Vector2(-radius, radius + 13), Vector2(radius * 2 * progress, 4)), Color("e4c568"))
		else:
			draw_circle(pos + Vector2(2, 4), radius + 1, Color(0, 0, 0, 0.25))
			if sim.domain(e) == "sea":
				draw_colored_polygon(PackedVector2Array([pos + Vector2(-22, 0), pos + Vector2(-10, -10), pos + Vector2(20, -8), pos + Vector2(20, 8), pos + Vector2(-10, 10)]), color.darkened(0.4))
				draw_line(pos + Vector2(-17, 0), pos + Vector2(17, 0), color, 2)
			elif sim.domain(e) == "air":
				draw_colored_polygon(PackedVector2Array([pos + Vector2(-19, 0), pos + Vector2(11, -16), pos + Vector2(4, -3), pos + Vector2(18, 0), pos + Vector2(4, 3), pos + Vector2(11, 16)]), color)
			elif "tank" in d.tags or "light_vehicle" in d.tags:
				draw_rect(Rect2(pos - Vector2(15, 10), Vector2(30, 20)), color.darkened(0.35))
				draw_line(pos, pos + Vector2(24, 0), color, 3)
			else:
				draw_circle(pos, radius, color.darkened(0.38))
				draw_circle(pos, radius, color, false, 1.5)
			text_at(d.glyph, pos + Vector2(-7, 4), 10, INK)
			if e.kind == "worker":
				var hats := [Color("b6a17e"), Color("899e9a"), Color("c6b567"), Color("e1e5de")]
				draw_line(pos + Vector2(-5, -9), pos + Vector2(5, -9), hats[e.visual_era], 2 + e.visual_era)
			if e.cargo > 0:
				draw_circle(pos + Vector2(10, -8), 3, RESOURCE_COLORS[e.cargo_resource])
		if e.hp < e.max_hp or e.id in selected:
			draw_rect(Rect2(pos + Vector2(-radius, -radius - 7), Vector2(radius * 2, 3)), Color("172526"))
			draw_rect(Rect2(pos + Vector2(-radius, -radius - 7), Vector2(radius * 2 * maxf(0, e.hp / e.max_hp), 3)), color)
	for effect in sim.effects:
		if sim.fog_enabled and not sim.visible_cells[0].has(Vector2i(effect.from / 64.0)) and not sim.visible_cells[0].has(Vector2i(effect.to / 64.0)):
			continue
		draw_line(MAP_ORIGIN + effect.from, MAP_ORIGIN + effect.to, TEAL if effect.owner == 0 else ORANGE, 1.6)
	if dragging:
		var rect := Rect2(MAP_ORIGIN + drag_start, hover - drag_start).abs()
		draw_rect(rect, Color(0.4, 0.85, 0.75, 0.1))
		draw_rect(rect, TEAL, false, 1)
	if build_kind != "" and MAP_RECT.has_point(hover + MAP_ORIGIN):
		var radius: float = sim.buildings[build_kind].radius
		draw_rect(Rect2(MAP_ORIGIN + hover - Vector2.ONE * radius, Vector2.ONE * radius * 2), Color(0.4, 0.9, 0.7, 0.5) if sim.can_build(build_kind, hover) else Color(0.9, 0.3, 0.2, 0.5))
	if not playing:
		draw_rect(Rect2(0, 96, 1440, 750), Color(0, 0, 0, 0.4))
