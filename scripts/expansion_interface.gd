extends "res://scripts/epoch_interface.gd"
const Catalog=preload("res://scripts/expansion_catalog.gd")
const Geography=preload("res://scripts/geography.gd")
const Guide=preload("res://scripts/progression_guide.gd")
const Extraction=preload("res://scripts/extraction_system.gd")
var energy_label: Label
const ARMOR_NAMES:={"light":"leve","heavy":"pesada","pierce_protected":"contra perfuração","projectile_protected":"contra projéteis","ballistic_protected":"balística","vehicle":"de veículo","naval":"naval","air":"aérea","structural":"estrutural"}
var goal_button: Button
var goal_panel: Panel
var goal_rows: VBoxContainer
var goal_title: Label
var goal_detail: Label
var goal_signature:=""
var draft_panel: Panel
var draft_map: Control
var draft_rows: VBoxContainer
var draft_caption: Label
var draft_start: Button
var draft_ready: Button
var draft_color: OptionButton
var draft_ai: OptionButton
var solo_slots: Array=[]
var selected_ai:=-1
var stock_panel: Panel
var stock_rows: GridContainer
var stock_title: Label
var journey_panel: Panel
var journey_rows: VBoxContainer
var cargo_fields: Dictionary={}
var crew_checks: Dictionary={}
var destination_choice: OptionButton
var journey_reason: Label
var journey_status: Label
var world_selector: OptionButton
var stock_button: Button
var journey_button: Button
var expedition_source:="earth"
var planet_focus: Dictionary={}
var palette_signature:=""
var ai_mover: OptionButton
var resource_icons: Array=[]
var stock_labels: Dictionary={}

func build_ui() -> void:
	super.build_ui()
	progress.add_theme_constant_override("outline_size",0)
	progress.position.y=96
	progress.size=Vector2(246,6)
	add_resource_icons()
	stock_button=button("Estoque",open_stock,null,Vector2(102,32))
	journey_button=button("Expedições",open_journeys,null,Vector2(120,32))
	world_selector=option(Vector2.ZERO,[],hud)
	for id in Catalog.WORLDS: world_selector.add_item(Catalog.WORLDS[id].name)
	world_selector.item_selected.connect(func(index): switch_world(Catalog.WORLDS.keys()[index]))
	build_draft()
	build_stock()
	build_journeys()
	build_goal()
	energy_label=label("",Vector2(596,70),14,INK,hud)
	energy_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	energy_label.hide()
	map_choice.select(4)
	map_choice.disabled=true
	map_choice.tooltip_text="Terra ampliada. O jogo sorteia posições seguras e afastadas ao iniciar."
	size_choice.disabled=true
	for surface in [menu,result_panel,pause_panel,atlas,draft_panel,stock_panel,journey_panel,goal_panel]: hud.move_child(surface,-1)
	refine_menu()
	layout_hud()

func refine_menu() -> void:
	# Na 0.8 o mapa é sempre a Terra e as posições são sorteadas ao começar: semente, terreno e
	# tamanho não mudam nada, então dão lugar a um quadro que explica isso. Os controles continuam existindo.
	for item in map_row: item.hide()
	menu_tip.hide()
	var world_card:=inset(Rect2(28,490,564,108),menu_left)
	label("Terra ampliada",Vector2(16,12),15,INK,world_card).add_theme_font_override("font",UI.font("strong"))
	wrapped(label("Posições sorteadas em terra firme a cada partida, afastadas da água e dos adversários. Cada povo começa com 1 cabana e 1 trabalhador.",Vector2(16,38),13,MUTED,world_card),Vector2(532,60))
	stat_tiles[2][0].text=str(Catalog.WORLDS.size())
	stat_tiles[2][1].text="mundos para explorar"

func add_resource_icons() -> void:
	var symbols: Array=[
		'<path d="M16 11C4 2 1 17 8 28Q16 34 22 28C32 18 27 3 16 11Z" fill="#dc614b"/><path d="M16 11Q13 3 24 2Q24 9 16 11" fill="#9caf64"/>',
		'<path d="M3 22L21 4L31 13L13 31Z" fill="#ab774f"/><path d="M9 24L26 8M14 27L29 13" stroke="#e2ad75" stroke-width="2"/><ellipse cx="8" cy="26" rx="5" ry="6" fill="#dbb887"/>',
		'<path d="M2 24L7 9L20 3L30 16L25 29L11 32Z" fill="#8e91a0"/><path d="M7 9L20 3L17 19L2 24Z" fill="#bac1c7"/>',
		'<path d="M3 17L12 11L21 17L12 23Z M13 7L22 1L31 7L22 13Z" fill="#f8cd64"/><path d="M3 17V27L12 33L21 27V17L12 23Z M13 7V17L22 23L31 17V7L22 13Z" fill="#c39142"/>',
		'<path d="M3 23L8 10L18 3L30 13L27 28L12 32Z" fill="#738695"/><path d="M8 10L18 3L20 18L12 32L3 23Z" fill="#a4b4bd"/>'
	]
	for i in range(symbols.size()):
		var img:=Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="34" height="34" viewBox="0 0 34 34">'+symbols[i]+'</svg>')
		var icon:=TextureRect.new()
		icon.texture=ImageTexture.create_from_image(img)
		icon.position=Vector2(221+i*124,13)
		icon.size=Vector2(26,26)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		header_panel.add_child(icon)
		resource_icons.append(icon)

func go_home() -> void:
	for e in sim.entities:
		if e.owner==0 and e.kind in ["town","habitat"] and e.hp>0:
			view.focus=e.pos+Vector2(35,40)
			selected=[e.id]
			page="main"
			return
	super.go_home()

func price_text(price: Dictionary) -> String:
	var parts: Array[String]=[]
	for key in price: parts.append("%d %s"%[price[key],Catalog.PRODUCTS.get(key,Catalog.MATERIALS.get(key,{}).get("name",key)).to_lower()])
	return " · ".join(parts)

func show_help() -> void:
	super.show_help()
	for index in range(7,HELP_TOPICS.size()):
		prose(HELP_TOPICS[index][0],22)
		prose(HELP_TOPICS[index][1],17,MUTED)

func show_era() -> void:
	super.show_era()
	var recipes: Array=Catalog.RECIPES.keys().filter(func(id): return Catalog.RECIPES[id].era==atlas_era and not Catalog.RECIPES[id].get("colony",false) and not id.begins_with("local_") and not sim.buildings[Catalog.RECIPES[id].at].get("space_only",false))
	if not recipes.is_empty(): prose("Materiais e indústria",23)
	for id in recipes:
		var recipe: Dictionary=Catalog.RECIPES[id]
		prose(recipe.name+" · "+sim.buildings[recipe.at].name,18)
		prose("Insumos: "+price_text(recipe["in"])+(" · Exige: "+Catalog.RECIPES.get(recipe.get("needs",""),{}).get("name",recipe.get("needs","")) if recipe.has("needs") else ""),14,MUTED)
	if atlas_era>=12:
		prose("Continuação espacial: Órbita → Lua → Órbita fase 2 → Marte e seis planetas, cada um com quatro fases locais. Abra Ajuda rápida → Da Terra à Lua para o roteiro.",18)
		for kind in ["habitat","orbital_garden","extractor","shipyard"]: roster_card(kind,true,sim.buildings[kind].description)

func layout_hud() -> void:
	super.layout_hud()
	var extent:=get_viewport().get_visible_rect().size
	if world_selector!=null:
		world_selector.position=Vector2(16,62)
		world_selector.size=Vector2(210,32)
	if stock_button!=null: stock_button.position=Vector2(236,62)
	if journey_button!=null: journey_button.position=Vector2(346,62)
	if goal_button!=null: goal_button.position=Vector2(16,62)
	if world_selector!=null: world_selector.position.y=104
	if stock_button!=null: stock_button.position=Vector2(236,104)
	if journey_button!=null: journey_button.position=Vector2(346,104)
	for surface in [draft_panel,stock_panel,journey_panel,goal_panel]:
		if surface!=null: center_surface(surface,extent)

func build_draft() -> void:
	draft_panel=panel(Rect2(0,0,1440,900),UI.NIGHT)
	UI.add_backdrop(draft_panel)
	label("Prepare sua expedição",Vector2(72,40),34,INK,draft_panel)
	label("Escolha sua cor. Cada povo começa com uma cabana e um trabalhador, em posições sorteadas na Terra.",Vector2(72,92),16,MUTED,draft_panel)
	var map_card:=panel(Rect2(72,216,728,376),UI.GLASS,draft_panel)
	draft_map=preload("res://scripts/world_draft.gd").new()
	# Proporção 4:3 do mundo real do jogo (antes o mapa ficava esticado).
	draft_map.position=Vector2(12,12)
	draft_map.size=Vector2(704,352)
	map_card.add_child(draft_map)
	draft_rows=VBoxContainer.new()
	draft_rows.position=Vector2(832,216)
	draft_rows.size=Vector2(536,516)
	draft_rows.add_theme_constant_override("separation",8)
	draft_panel.add_child(draft_rows)
	draft_caption=wrapped(label("",Vector2(72,608),14,MUTED,draft_panel),Vector2(728,84))
	field("Sua cor",Vector2(72,138),draft_panel)
	draft_color=option(Vector2(72,160),["Azul","Vermelho","Dourado","Verde","Violeta","Turquesa","Laranja","Rosa"],draft_panel)
	for index in range(draft_color.item_count): draft_color.set_item_icon(index,UI.swatch(draft_map.colors[index]))
	draft_color.item_selected.connect(pick_color)
	field("Computadores",Vector2(362,138),draft_panel)
	draft_ai=option(Vector2(362,160),["0 IAs","1 IA","2 IAs","3 IAs","4 IAs","5 IAs","6 IAs","7 IAs"],draft_panel)
	draft_ai.item_selected.connect(change_ai)
	draft_ready=button("Marcar Pronto",func(): network.set_ready(not local_member().get("ready",false)),draft_panel,Vector2(220,50))
	draft_ready.position=Vector2(888,794)
	draft_start=button("Começar partida  →",launch_draft,draft_panel,Vector2(248,50))
	draft_start.position=Vector2(1120,794)
	draft_start.add_theme_font_size_override("font_size",15)
	UI.paint(draft_start,"primary")
	var back:=button("←  Voltar",func(): draft_panel.hide(),draft_panel,Vector2(170,50))
	back.position=Vector2(72,794)
	UI.paint(back,"ghost")
	draft_panel.hide()

func local_member() -> Dictionary:
	var id: int=1 if network.hosting else (network.peer.get_unique_id() if network.peer!=null else -1)
	for member in network.members:
		if member.peer==id: return member
	return {}

func draft_slots() -> Array:
	if not network.active: return solo_slots
	var result: Array=network.members.duplicate(true)
	for slot in network.ai_slots():
		var copy: Dictionary=slot.duplicate()
		copy.name="IA %d"%(result.size()+1-network.members.size())
		copy.type="ai"
		result.append(copy)
	return result

func refresh_draft() -> void:
	if draft_panel==null: return
	for row in draft_rows.get_children(): row.free()
	var slots:=draft_slots()
	draft_map.slots=slots
	draft_map.queue_redraw()
	for index in range(sim.MAX_PLAYERS):
		var assigned: Dictionary=slots[index] if index<slots.size() else {}
		var text: String="%d  %s\nPosição aleatória em terra"%[index+1,assigned.get("name","Vaga livre")]
		if assigned.has("ready"): text+=" · "+("Pronto" if assigned.ready else "Escolhendo")
		if assigned.is_empty(): text="%d  Vaga livre"%(index+1)
		var row:=button(text,func(): pass,draft_rows,Vector2(536,56))
		row.mouse_filter=Control.MOUSE_FILTER_IGNORE
		# Cartão de jogador: faixa lateral na cor escolhida, como num tabuleiro.
		var card:=UI.flat(UI.GLASS if not assigned.is_empty() else Color(1,1,1,.02),draft_map.colors[assigned.color_id] if not assigned.is_empty() else UI.LINE,10,Vector2(16,4))
		if not assigned.is_empty():
			card.border_width_left=6
			card.content_margin_left=22
		row.add_theme_stylebox_override("normal",card)
		row.add_theme_color_override("font_color",INK if not assigned.is_empty() else UI.FAINT)
		row.alignment=HORIZONTAL_ALIGNMENT_LEFT
		row.add_theme_font_size_override("font_size",13)
	var me: Dictionary=local_member() if network.active else solo_slots[0]
	draft_color.select(me.get("color_id",0))
	draft_ai.select(network.ai_count if network.active else solo_slots.size()-1)
	draft_ai.disabled=network.active and not network.hosting
	draft_ready.visible=network.active
	draft_ready.text="Pronto ✓ · desfazer" if me.get("ready",false) else "Marcar Pronto"
	draft_start.disabled=not network.can_start() if network.active else solo_slots.size()<2
	draft_start.visible=not network.active or network.hosting
	draft_caption.text="Sua posição é sorteada em terra firme, afastada da água e dos adversários. Cada povo recebe recursos iniciais equivalentes."
	if network.active: draft_caption.text+=" Todos escolhem e marcam Pronto; o anfitrião inicia. "+network.notice
	if not network.active and solo_slots.size()==1: draft_caption.text="Escolha pelo menos uma IA para iniciar uma disputa."

func pick_continent(region: int) -> void:
	# Starting locations belong to the host's random generation, never to player input.
	pass

func pick_color(color_id: int) -> void:
	if network.active:
		var me:=local_member()
		if not me.is_empty(): network.choose_start(me.continent,color_id)
	else:
		var previous: int=solo_slots[0].color_id
		for i in range(1,solo_slots.size()):
			if solo_slots[i].color_id==color_id: solo_slots[i].color_id=previous
		solo_slots[0].color_id=color_id
	refresh_draft()

func change_ai(count: int) -> void:
	selected_ai=-1
	if network.active: network.set_ai_count(count)
	else:
		while solo_slots.size()>count+1: solo_slots.pop_back()
		while solo_slots.size()<count+1:
			var index:=solo_slots.size()
			var slot: Dictionary={"type":"ai","name":"IA %d"%index,"civilization":sim.ai_civilization(index),"team":0,"continent":0,"color_id":0}
			for region in range(sim.MAX_PLAYERS):
				if not solo_slots.any(func(s): return s.continent==region): slot.continent=region; break
			for color_id in range(sim.MAX_PLAYERS):
				if not solo_slots.any(func(s): return s.color_id==color_id): slot.color_id=color_id; break
			solo_slots.append(slot)
	refresh_draft()

func begin_game() -> void:
	if draft_panel==null: return
	seed_input.value=randi_range(1,999999999)
	network.close()
	sim=sim.universe()
	solo_slots=[{"type":"human","name":name_input.text,"civilization":selected_civilization(),"traditions":custom_traits,"team":team_choice.selected,"continent":0,"color_id":0}]
	change_ai(ai_choice.selected+1)
	draft_panel.show()
	hud.move_child(draft_panel,-1)

func match_settings() -> Dictionary:
	var settings:=super.match_settings()
	settings.map_kind="earth"
	settings.map_scale=1.5
	settings.draft=true
	return settings

func launch_draft() -> void:
	if network.active:
		network.start_match()
		return
	if solo_slots.size()<2: return
	var settings:=match_settings()
	sim.configure(settings)
	sim.start(solo_slots[0].civilization,settings.limit,settings.first,settings.last,settings.mode,solo_slots)
	network.sim=sim
	enter_world()

func host_room() -> void:
	seed_input.value=randi_range(1,999999999)
	sim=sim.universe()
	network.sim=sim
	super.host_room()
	if network.active:
		draft_panel.show()
		refresh_draft()
		hud.move_child(draft_panel,-1)

func join_room() -> void:
	sim=sim.universe()
	network.sim=sim
	super.join_room()

func refresh_lobby() -> void:
	super.refresh_lobby()
	if map_choice!=null: map_choice.disabled=true
	if size_choice!=null: size_choice.disabled=true
	if network.active and draft_panel!=null and not network.in_match:
		draft_panel.show()
		refresh_draft()

func enter_world() -> void:
	sim=network.sim if network.active else sim.universe()
	if draft_panel!=null: draft_panel.hide()
	if stock_panel!=null: stock_panel.hide()
	if journey_panel!=null: journey_panel.hide()
	view.sim=sim
	super.enter_world()
	world_selector.select(Catalog.WORLDS.keys().find(sim.world_id))

func build_stock() -> void:
	stock_panel=panel(Rect2(0,0,1440,900),UI.NIGHT)
	UI.add_backdrop(stock_panel,false)
	label("Estoques e cadeias de produção",Vector2(72,40),34,INK,stock_panel)
	label("O estoque pertence ao território aberto. Novos materiais são descobertos na Universidade e vêm de extratoras.",Vector2(72,92),16,MUTED,stock_panel)
	var close:=button("Voltar  [Esc]",func(): stock_panel.hide(),stock_panel,Vector2(176,40))
	close.position=Vector2(1192,42)
	UI.paint(close,"ghost")
	var card:=panel(Rect2(72,148,1296,696),UI.GLASS,stock_panel)
	stock_title=label("",Vector2(28,20),22,INK,card)
	var scroll:=ScrollContainer.new()
	scroll.position=Vector2(28,66)
	scroll.size=Vector2(1248,608)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	# Três colunas de fichas: cabe o estoque inteiro de um território sem rolar tanto.
	stock_rows=GridContainer.new()
	stock_rows.columns=3
	stock_rows.add_theme_constant_override("h_separation",12)
	stock_rows.add_theme_constant_override("v_separation",10)
	scroll.add_child(stock_rows)
	stock_panel.hide()

func open_stock() -> void:
	stock_labels.clear()
	for row in stock_rows.get_children(): row.free()
	stock_title.text=Catalog.WORLDS[sim.world_id].name
	for resource in sim.players[0].resources:
		var known: bool=sim.knows(resource)
		var name: String=Catalog.PRODUCTS.get(resource,Catalog.MATERIALS.get(resource,{}).get("name",resource.capitalize())) if known else "? Não identificado"
		var text: String=name+"  ·  "+str(int(sim.players[0].resources[resource]))
		if not known: text+=" · descubra na Universidade"
		var tile:=PanelContainer.new()
		tile.custom_minimum_size=Vector2(402,44)
		stock_rows.add_child(tile)
		stock_labels[resource]=label(text,Vector2.ZERO,15,INK if known else MUTED,tile)
		stock_labels[resource].clip_text=true
	stock_panel.show()
	hud.move_child(stock_panel,-1)

func build_journeys() -> void:
	journey_panel=panel(Rect2(0,0,1440,900),UI.NIGHT)
	UI.add_backdrop(journey_panel)
	label("Expedições",Vector2(72,40),34,INK,journey_panel)
	label("Terra, Lua e planetas",Vector2(74,92),16,MUTED,journey_panel)
	var close:=button("Voltar  [Esc]",func(): journey_panel.hide(),journey_panel,Vector2(176,40))
	close.position=Vector2(1192,42)
	UI.paint(close,"ghost")
	field("Destino",Vector2(72,134),journey_panel)
	destination_choice=option(Vector2(72,156),Catalog.WORLDS.values().map(func(w): return w.name),journey_panel)
	destination_choice.size.x=320
	destination_choice.item_selected.connect(func(_i): update_manifest())
	journey_reason=wrapped(label("",Vector2(420,152),14,INK,journey_panel),Vector2(948,50))
	var crew_card:=panel(Rect2(72,220,460,496),UI.GLASS,journey_panel)
	var scroll:=ScrollContainer.new()
	scroll.position=Vector2(22,18)
	scroll.size=Vector2(424,460)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	crew_card.add_child(scroll)
	journey_rows=VBoxContainer.new()
	journey_rows.add_theme_constant_override("separation",4)
	scroll.add_child(journey_rows)
	var cargo_card:=panel(Rect2(556,220,812,496),UI.GLASS,journey_panel)
	caption("CARGA",Vector2(24,20),cargo_card)
	var cargo_scroll:=ScrollContainer.new()
	cargo_scroll.position=Vector2(24,50)
	cargo_scroll.size=Vector2(776,428)
	cargo_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	cargo_card.add_child(cargo_scroll)
	# Duas colunas de material + quantidade: metade da rolagem de antes.
	var rows:=GridContainer.new()
	rows.columns=2
	rows.add_theme_constant_override("h_separation",28)
	rows.add_theme_constant_override("v_separation",6)
	cargo_scroll.add_child(rows)
	for resource in sim.players[0].resources:
		var row:=HBoxContainer.new()
		rows.add_child(row)
		var title:=label(Catalog.PRODUCTS.get(resource,Catalog.MATERIALS.get(resource,{}).get("name",resource.capitalize())),Vector2.ZERO,14,INK,row)
		title.custom_minimum_size.x=196
		title.clip_text=true
		var amount:=SpinBox.new()
		amount.min_value=0
		amount.max_value=1000
		amount.step=5
		amount.custom_minimum_size=Vector2(150,36)
		row.add_child(amount)
		amount.value_changed.connect(func(_v): update_manifest())
		cargo_fields[resource]=amount
	journey_status=label("",Vector2(72,734),14,MUTED,journey_panel)
	var send:=button("Lançar expedição  →",send_expedition,journey_panel,Vector2(280,50))
	send.position=Vector2(1088,794)
	send.add_theme_font_size_override("font_size",15)
	UI.paint(send,"primary")
	var initial:=button("Carga para primeira base",initial_manifest,journey_panel,Vector2(280,50))
	initial.position=Vector2(72,794)
	journey_panel.hide()

func open_journeys() -> void:
	expedition_source=sim.world_id
	if Catalog.WORLDS.keys()[destination_choice.selected]==sim.world_id:
		destination_choice.select(1 if sim.world_id!="orbit" else 2)
	crew_checks.clear()
	for row in journey_rows.get_children(): row.free()
	label("PASSAGEIROS  ·  REÚNA PERTO DA BASE",Vector2.ZERO,12,GOLD,journey_rows).add_theme_font_override("font",UI.tracked("strong",2))
	for e in sim.entities:
		if e.owner!=0 or e.building or e.aboard>=0: continue
		var check:=CheckButton.new()
		check.focus_mode=Control.FOCUS_NONE
		check.text=sim.units[e.kind].name+" #%d"%e.id
		check.button_pressed=e.id in selected
		check.toggled.connect(func(_value): update_manifest())
		journey_rows.add_child(check)
		crew_checks[e.id]=check
	journey_panel.show()
	hud.move_child(journey_panel,-1)
	update_manifest()

func manifest() -> Dictionary:
	var result: Dictionary={}
	for resource in cargo_fields:
		if cargo_fields[resource].value>0: result[resource]=int(cargo_fields[resource].value)
	return result

func initial_manifest() -> void:
	var standard: Dictionary={"aco":120,"aluminio":80,"comida":100,"agua":100,"oxigenio":100,"pecas":80,"computadores":40,"propelente":100,"titanio":40,"compostos":80}
	if sim.world_id=="moon": standard={"regolito":40,"gelo":20}
	for resource in cargo_fields: cargo_fields[resource].value=standard.get(resource,0)
	update_manifest()

func selected_crew() -> Array: return crew_checks.keys().filter(func(id): return crew_checks[id].button_pressed)

func update_manifest() -> void:
	if journey_reason==null or destination_choice==null: return
	var destination: String=Catalog.WORLDS.keys()[destination_choice.selected]
	var reason: String=sim.launch_reason(0,destination,selected_crew(),manifest())
	journey_reason.text=("Pronta para lançamento." if reason=="" else reason)+"\n%d passageiros · até 1000 de carga · combustível: 40 propelente"%selected_crew().size()
	journey_status.text="Em trânsito: "+", ".join(sim.universe().voyages.filter(func(v): return v.owner==0).map(func(v): return Catalog.WORLDS[v.to].name+" (%ds)"%ceili(v.remaining)))

func send_expedition() -> void:
	if sim.launch(0,Catalog.WORLDS.keys()[destination_choice.selected],selected_crew(),manifest()):
		journey_panel.hide()
		selected.clear()
	else: update_manifest()

func switch_world(id: String) -> void:
	var target=sim.territory(id)
	if target==null or (id!="earth" and not target.entities.any(func(e): return e.owner==0)):
		sim.message="Envie uma expedição para acessar "+Catalog.WORLDS[id].name+"."
		world_selector.select(Catalog.WORLDS.keys().find(sim.world_id))
		return
	planet_focus[sim.world_id]=view.focus
	sim=target
	view.sim=sim
	selected.clear()
	build_kind=""
	order_mode=""
	wall_start=Vector2.INF
	page="main"
	view.reset_world()
	layout_hud()
	if planet_focus.has(id): view.focus=planet_focus[id]
	world_selector.select(Catalog.WORLDS.keys().find(id))
	refresh_ui()

func refresh_actions(e: Dictionary) -> void:
	if page=="main" and not e.is_empty() and not e.building and e.owner==0:
		var abilities: Array=sim.definition(e).get("abilities",[])
		if "heal" in abilities or "convert" in abilities:
			for child in actions.get_children(): child.free()
			action_button("Curar aliado" if "heal" in abilities else "Converter inimigo",func(): order_mode="heal" if "heal" in abilities else "convert")
			action_button("Parar",func(): sim.command(selected,"idle"))
			action_button("Mais  →",func(): change_page("more"))
			return
	if page=="main" and not e.is_empty() and e.kind=="town" and e.owner==0 and e.construction>=1 and build_kind=="":
		for child in actions.get_children(): child.free()
		action_button("Criar trabalhador · "+price_text(sim.cost("worker",0)),func(): sim.enqueue(e.id,"worker"); action_signature="",sim.cost("worker",0)).set_meta("population",sim.units.worker.population)
		if sim.players[0].era<sim.end_era:
			var next: Dictionary=sim.eras[sim.players[0].era+1]
			var advance:=action_button("Avançar era  →",open_goal)
			advance.tooltip_text="Próxima: "+next.name+"\nConfira os requisitos e recursos."
		action_button("Pesquisas e ordens  →",func(): change_page("research"))
		return
	if page=="main" and not e.is_empty() and e.building and e.owner==0 and e.construction>=1 and build_kind=="" and (Extraction.is_extractor(sim,e.kind) or Extraction.is_generator(sim,e.kind)):
		for child in actions.get_children(): child.free()
		var price: Dictionary=Extraction.level_cost(sim,e) if Extraction.is_extractor(sim,e.kind) else {}
		if not price.is_empty():
			var upgrade:=action_button("Melhorar · nível %d"%(int(e.get("level",1))+1),func(): sim.level_up(e.id); action_signature="",price)
			upgrade.tooltip_text+="
Rende mais a cada ciclo. Os níveis 2 e 3 pedem energia; sem energia a extratora rende como nível 1."
		action_button("Fila e ordens  →",func(): change_page("more"))
		return
	if page=="production" and not e.is_empty() and e.building:
		for child in actions.get_children(): child.free()
		action_button("← Voltar",func(): change_page("main"))
		var repeat_button:=action_button("Produção contínua: "+("ligada" if e.get("repeat_production",false) else "desligada"),func(): sim.set_repeat(e.id,not e.get("repeat_production",false)); action_signature="")
		repeat_button.tooltip_text="Repete a última receita de material, pagando cada lote. Pausa se faltarem insumos. Não repete unidades nem pesquisas."
		for id in Catalog.RECIPES:
			var r: Dictionary=Catalog.RECIPES[id]
			if r.at!=e.kind or r.era>sim.players[e.owner].era: continue
			if r.has("world") and r.world!=sim.world_id: continue
			if id.begins_with("local_") and sim.world_id=="earth": continue
			if r.get("colony",false) and not sim.is_colony(): continue
			var reason: String=sim.recipe_reason(id,e)
			var b:=action_button(r.name,func(): sim.produce(e.id,id); action_signature="",r["in"])
			b.tooltip_text+="\n"+(reason if reason!="" else "Produção local · 12 s; pesquisas especiais · 30 s")
			b.set_meta("recipe",id)
		return
	super.refresh_actions(e)
	if e.is_empty() or e.owner!=0 or not e.building: return
	if page=="research":
		if not e.tasks.is_empty(): action_button("Fila: %d ordens  →"%e.tasks.size(),func(): change_page("queue"))
		action_button("Ordens e produção  →",func(): change_page("more"))
	if e.kind in Catalog.STRUCTURES and page=="main":
		for child in actions.get_children(): child.free()
		action_button("Produzir materiais  →",func(): change_page("production"))
		if e.kind=="habitat": action_button("Criar trabalhador",func(): sim.enqueue(e.id,"worker"); action_signature="",sim.cost("worker",0))
		if e.kind in ["launch_center","habitat","shipyard"]: action_button("Expedições  →",open_journeys)
		else: action_button("Pesquisas  →",func(): change_page("research"))
		action_button("Fila e ordens  →",func(): change_page("more"))
	elif page=="more":
		action_button("Produzir materiais  →",func(): change_page("production"))
		if e.kind in ["launch_center","habitat","shipyard"]: action_button("Expedições  →",open_journeys)

func refresh_ui() -> void:
	super.refresh_ui()
	if world_selector==null: return
	var displayed: Array=sim.rules.resources if sim.world_id=="earth" else ["comida","agua","oxigenio","aco","compostos"]
	for i in range(resource_captions.size()):
		var key: String=displayed[i]
		resource_captions[i].text=Catalog.PRODUCTS.get(key,key.capitalize())
		resource_labels[sim.rules.resources[i]].text=str(int(sim.players[0].resources[key]))
		resource_icons[i].visible=sim.world_id=="earth" or i==0
	for control in [world_selector,stock_button,journey_button]: control.visible=playing and not local_finished() and (sim.players[0].era>=8 or sim.world_id!="earth")
	if goal_button!=null:
		goal_button.visible=playing and not local_finished()
		var g: Dictionary=Guide.goal(sim)
		goal_button.text="PRÓXIMO PASSO  ·  "+g.title+"  ›"
		goal_button.tooltip_text=g.detail+"\nClique para conferir requisitos e ir até a ação."
		if goal_panel.visible: refresh_goal()
	if sim.world_id!="earth": clock_label.text=Catalog.WORLDS[sim.world_id].name+" · "+("Fase 4" if sim.milestone(0,"colony4") else ("Fase 3" if sim.milestone(0,"colony3") else ("Fase 2" if sim.milestone(0,"colony2") or sim.milestone(0,"orbit2") else "Fase 1")))
	var meter: Dictionary=sim.energy_state.get(0,{})
	energy_label.visible=playing and not local_finished() and meter.get("supply",0)+meter.get("demand",0)>0
	if energy_label.visible:
		var short: bool=meter.supply<meter.demand
		energy_label.text="Energia  %d / %d"%[meter.supply,meter.demand]+("  ·  falta energia" if short else "")
		energy_label.add_theme_color_override("font_color",Color("e8875c") if short else INK)
	var e: Dictionary=sim.find_entity(selected[0]) if not selected.is_empty() else {}
	for child in actions.get_children():
		if child.has_meta("recipe") and not e.is_empty(): child.disabled=sim.recipe_reason(child.get_meta("recipe"),e)!=""
	if not e.is_empty() and e.building and not e.tasks.is_empty():
		var job: Dictionary=e.tasks[0]
		progress.tooltip_text="%d%% · %ds restantes"%[progress.value,ceili(job.remaining)]
		selection_label.text=task_name(job)+"\n%d%% · %ds · fila %d · Vida %d/%d"%[progress.value,ceili(job.remaining),e.tasks.size(),e.hp,e.max_hp]
	# Atributos à vista na barra (antes só apareciam ao passar o mouse, e a armadura vinha em inglês).
	stats_label.text=""
	if not e.is_empty():
		var d: Dictionary=sim.definition(e)
		var armor: String=ARMOR_NAMES.get(d.get("armor",""),"nenhuma")
		selection_panel.tooltip_text=name_for(e)+"\nVida: %d/%d\n"%[e.hp,e.max_hp]+("Ataque base: %.1f · intervalo %.1fs\nAlcance: %.0f · Armadura: %s\nDano efetivo varia conforme armadura, moral e melhorias."%[d.get("damage",0),d.get("cadence",1),d.get("range",0),armor] if not e.building or d.has("damage") else "Pode ser reparado por trabalhadores. Resistência acompanha a era.")
		if selected.size()==1:
			if d.get("damage",0)>0: stats_label.text="Ataque %d  ·  Alcance %d  ·  Armadura %s"%[roundi(d.damage),roundi(d.get("range",0)),armor]
			elif d.has("armor"): stats_label.text="Armadura "+armor
			if e.building and e.owner==0 and e.construction>=1 and Extraction.status(sim,e)!="": stats_label.text=Extraction.status(sim,e)
	progress.size=Vector2(minf(420,selection_panel.size.x-128),8)
	if journey_panel!=null and journey_panel.visible: update_manifest()
	if stock_panel!=null and stock_panel.visible:
		for resource in stock_labels:
			var known: bool=sim.knows(resource)
			stock_labels[resource].text=(Catalog.PRODUCTS.get(resource,Catalog.MATERIALS.get(resource,{}).get("name",resource.capitalize())) if known else "? Não identificado")+" · "+str(int(sim.players[0].resources[resource]))+("" if known else " · descubra na Universidade")

func world_hit(point: Vector2) -> bool:
	for surface in [draft_panel,stock_panel,journey_panel,goal_panel]:
		if surface!=null and surface.visible: return false
	for surface in [world_selector,stock_button,journey_button,goal_button]:
		if surface!=null and surface.visible and surface.get_global_rect().has_point(point): return false
	return super.world_hit(point)

func _input(event: InputEvent) -> void:
	for surface in [draft_panel,stock_panel,journey_panel,goal_panel]:
		if surface!=null and surface.visible:
			if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
				surface.hide()
				get_viewport().set_input_as_handled()
			return
	super._input(event)

func _unhandled_input(event: InputEvent) -> void:
	for surface in [draft_panel,stock_panel,journey_panel,goal_panel]:
		if surface!=null and surface.visible: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F5,KEY_F9]:
			if not network.active:
				if event.keycode==KEY_F5: sim.universe().save_match()
				elif sim.universe().load_match(): switch_world("earth")
			return
	super._unhandled_input(event)

func build_goal() -> void:
	goal_button=button("PRÓXIMO PASSO",open_goal,null,Vector2(560,32))
	goal_button.add_theme_font_size_override("font_size",13)
	UI.paint(goal_button,"accent")
	goal_panel=panel(Rect2(0,0,1440,900),UI.NIGHT)
	UI.add_backdrop(goal_panel)
	caption("PRÓXIMO PASSO",Vector2(74,30),goal_panel)
	goal_title=label("",Vector2(72,52),34,INK,goal_panel)
	goal_detail=wrapped(label("",Vector2(72,108),16,MUTED,goal_panel),Vector2(1090,48))
	var close:=button("Voltar  [Esc]",func(): goal_panel.hide(),goal_panel,Vector2(176,40))
	close.position=Vector2(1192,42)
	UI.paint(close,"ghost")
	var card:=panel(Rect2(72,176,1296,594),UI.GLASS,goal_panel)
	var scroll:=ScrollContainer.new()
	scroll.position=Vector2(28,22)
	scroll.size=Vector2(1248,550)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	goal_rows=VBoxContainer.new()
	goal_rows.add_theme_constant_override("separation",10)
	scroll.add_child(goal_rows)
	var go:=button("Ir ao próximo passo  →",follow_goal,goal_panel,Vector2(300,50))
	go.position=Vector2(72,794)
	go.add_theme_font_size_override("font_size",15)
	UI.paint(go,"primary")
	var tree:=button("Ver eras e desbloqueios  [T]",func(): goal_panel.hide(); open_atlas("eras"),goal_panel,Vector2(300,50))
	tree.position=Vector2(384,794)
	goal_panel.hide()

func open_goal() -> void:
	goal_signature=""
	refresh_goal()
	goal_panel.show()
	hud.move_child(goal_panel,-1)

func refresh_goal() -> void:
	var g: Dictionary=Guide.goal(sim)
	var checks: Array=Guide.checklist(sim)
	var signature: String=str([sim.world_id,g,checks])
	if signature==goal_signature: return
	goal_signature=signature
	goal_title.text=g.title
	goal_detail.text=g.detail
	for row in goal_rows.get_children(): row.free()
	for item in checks: label(("✓  " if item[1] else "○  ")+item[0],Vector2.ZERO,17,UI.GREEN if item[1] else INK,goal_rows)
	label("COMO FUNCIONA",Vector2.ZERO,12,GOLD,goal_rows).add_theme_font_override("font",UI.tracked("strong",2))
	label("A era libera construções e pesquisas. Edifícios e trabalhadores mudam ao avançar; soldados são modernizados na construção que os produz.",Vector2.ZERO,16,MUTED,goal_rows)
	label("Recursos básicos: clique direito para coletar. Materiais novos: descubra na Universidade e construa a extratora perto de uma cidade. Materiais fabricados: selecione a instalação e escolha Produzir materiais.",Vector2.ZERO,16,MUTED,goal_rows)
	label("Bosque cultivado: 12 madeira / 15s. Fazenda: comida com trabalhador. Recicladora recupera metais e cristais; sintetizador futuro mantém a indústria com novas receitas.",Vector2.ZERO,16,MUTED,goal_rows)
	label("INDÚSTRIA  ·  INSUMOS → PRODUTO  ·  INSTALAÇÃO",Vector2.ZERO,12,GOLD,goal_rows).add_theme_font_override("font",UI.tracked("strong",2))
	for id in ["charcoal","bronze","cart","steel","parts","fuel","car","aluminium","silicon","chips","battery","computer","drone","propellant","earth_oxygen","satellite","internet","deep_mine","synthesis","synthesis_electronics","synthesis_rare","synthesis_industry"]:
		var r: Dictionary=Catalog.RECIPES[id]
		if r.era>sim.players[0].era: continue
		label(r.name+" · "+sim.buildings[r.at].name+" · "+price_text(r["in"])+(" → "+price_text(r.out) if not r.out.is_empty() else ""),Vector2.ZERO,15,MUTED,goal_rows)
	for line in goal_rows.get_children():
		if line is Label:
			line.custom_minimum_size.x=1180
			line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func follow_goal() -> void:
	var g: Dictionary=Guide.goal(sim)
	goal_panel.hide()
	var targets: Array=sim.entities.filter(func(e): return e.owner==0 and e.kind==g.kind and e.hp>0)
	if targets.is_empty():
		select_worker()
		page="build"
		sim.message="Construa "+sim.buildings.get(g.kind,{}).get("name",g.kind)+" para este objetivo."
	else:
		selected=[targets[0].id]
		view.focus=targets[0].pos
		page=g.page
		if g.page=="journey": page="main"; open_journeys()
	action_signature=""
	refresh_ui()

func can_place(kind: String,point: Vector2) -> bool:
	return super.can_place(kind,point) and sim.place_reason(kind,point,0)==""
