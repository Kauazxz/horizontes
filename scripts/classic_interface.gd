extends "res://scripts/expansion_interface.gd"
## HUD clássico (0.9.2). Topo fino com ícones e a era no centro; embaixo, seleção à esquerda,
## grade de ícones de comando no centro e minimapa grande com placar à direita; na base, a
## faixa de recursos. Tudo a um clique: as únicas páginas que restam são a fila e os atributos.
const TOP:=38.0
const BAR:=136.0
const PANEL:=124.0
const ROW:=26.0
const CELL:=52.0
const TAB_WIDTH:=92.0
const SELECTION_WIDTH:=340.0
## A oficina fica com as armas de cerco; assim a aba Indústria cabe em duas fileiras na última era.
const MILITARY: Array=["barracks","archery","stable","workshop","tower","wall","gate","fortress","airport","naval_yard","factory","cyber_factory"]
const TABS: Array=[["civil","Civil"],["military","Militar"],["industry","Indústria"]]
## Palavra inicial do rótulo → ícone. Quem não casa recebe o ícone de pesquisa e uma legenda curta.
const COMMAND_GLYPHS: Array=[["← voltar","back"],["cancelar","cancel"],["selecionar trabalhador","staff"],["sua cidade","home"],["ajuda","help"],
	["atacar","attack"],["patrulhar","patrol"],["parar","stop"],["escoltar","escort"],["explorar","explore"],["modernizar","upgrade"],
	["desembarcar","unload"],["retirar guarnição","unload"],["reparar","repair"],["fixar","staff"],["receber trabalhador","staff"],
	["fila","queue"],["ponto de reunião","rally"],["fechar portão","gate"],["abrir portão","gate"],["avançar","era"],
	["melhorar ·","levelup"],["produção contínua","repeat"],["expedições","rocket"],["curar","heal"],["converter","convert"],
	["provocar calamidade","storm"],["projetar escudo","escort"]]
const CAPTIONED_GLYPHS: Array=[["melhorar atributos","stats"],["postura","stance"],["formação","formation"],["descobrir","research"]]
var era_label: Label
var top_icons: Dictionary={}
var strip: Panel
var basics_row: HBoxContainer
var materials_row: HBoxContainer
var strip_values: Dictionary={}
var strip_signature:="-"
var tab_box: VBoxContainer
var tab_buttons: Dictionary={}
var build_tab:="civil"
var score_box: VBoxContainer
var score_rows: Array=[]
## 0.9.4: escolhas de partida no padrão clássico.
const MAP_KINDS: Array=["earth","continental","mediterranean","highlands","plains","large_islands","small_islands","tournament_islands"]
const MAP_SIZES: Array=["tiny","small","medium","large","huge","gigantic"]
const SIZE_HINTS:={"tiny":"2 jogadores","small":"até 4","medium":"6 a 8","large":"8","huge":"8, com folga","gigantic":"partida longa"}
const KIND_HINTS:={"earth":"O planeta de verdade, com posições sorteadas em terra firme.","continental":"Quase tudo terra, com mar em volta.","mediterranean":"Muita terra em torno de um mar interno.","highlands":"Só terra e muito recurso espalhado.","plains":"Só terra e pouco recurso: é preciso explorar.","large_islands":"Ilhas grandes divididas por duplas; expansão por mar ou ar.","small_islands":"Uma ilha pequena para cada um e várias desabitadas.","tournament_islands":"Uma ilha igual para cada um, cercada de água."}
var kind_choice: OptionButton
var extent_choice: OptionButton
const CivBuilder=preload("res://scripts/civ_builder.gd")
var stance_key:=""
var stance_shown:=""
var builder_boxes: Dictionary={}
var builder_points: Label

func build_ui() -> void:
	super.build_ui()
	# O cabeçalho antigo (marca, cartões de recurso, população) dá lugar à barra fina.
	for child in header_panel.get_children():
		if child not in [menu_button,idle_button,shortcut_button]: child.hide()
	era_label=label("",Vector2.ZERO,15,INK,header_panel)
	era_label.add_theme_font_override("font",UI.font("display"))
	era_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var entries: Array=[["diplomacy","Diplomacia  [D]",func(): open_atlas("diplomacy")],["tree","Eras e evoluções  [T]",func(): open_atlas("eras")],
		["stock","Estoque e cadeias de produção",open_stock],["rocket","Expedições",open_journeys],["home","Sua cidade  [H]",go_home],["help","Ajuda rápida  [F1]",toggle_help]]
	for index in range(entries.size()):
		var item:=button("",entries[index][2],header_panel,Vector2(30,28))
		item.icon=UI.glyph(entries[index][0])
		item.expand_icon=true
		item.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		item.tooltip_text=entries[index][1]
		item.position=Vector2(8+index*34,5)
		compact(item)
		top_icons[entries[index][0]]=item
	world_selector.reparent(header_panel)
	world_selector.add_theme_font_size_override("font_size",13)
	for item in [menu_button,idle_button,shortcut_button]: item.add_theme_font_size_override("font_size",13)
	strip=panel(Rect2(0,0,1440,ROW),UI.GLASS_HUD)
	strip.add_theme_stylebox_override("panel",UI.flat(Color(0.016,0.031,0.039,0.97),UI.CLEAR,0,Vector2.ZERO))
	basics_row=HBoxContainer.new()
	materials_row=HBoxContainer.new()
	for row in [basics_row,materials_row]:
		row.add_theme_constant_override("separation",20)
		strip.add_child(row)
	basics_row.position=Vector2(14,3)
	materials_row.position=Vector2(14,ROW+1)
	energy_label.add_theme_font_size_override("font_size",13)
	tab_box=VBoxContainer.new()
	tab_box.add_theme_constant_override("separation",4)
	action_panel.add_child(tab_box)
	for entry in TABS:
		var id: String=entry[0]
		var tab:=Button.new()
		tab.text=entry[1]
		tab.custom_minimum_size=Vector2(TAB_WIDTH-8,32)
		tab.focus_mode=Control.FOCUS_NONE
		tab.add_theme_font_size_override("font_size",11)
		tab.clip_text=true
		tab.pressed.connect(func(): build_tab=id; action_signature="")
		tab_box.add_child(tab)
		tab_buttons[id]=tab
	tab_box.hide()
	actions.add_theme_constant_override("h_separation",4)
	actions.add_theme_constant_override("v_separation",4)
	action_caption.hide()
	action_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	score_box=VBoxContainer.new()
	score_box.add_theme_constant_override("separation",1)
	score_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(score_box)
	goal_button.add_theme_font_size_override("font_size",12)
	goal_button.custom_minimum_size=Vector2(420,26)
	for state in ["normal","hover","pressed"]:
		var slim: StyleBox=goal_button.get_theme_stylebox(state).duplicate()
		slim.content_margin_top=3
		slim.content_margin_bottom=3
		goal_button.add_theme_stylebox_override(state,slim)
	progress.custom_minimum_size=Vector2(60,5)
	build_match_choices()
	for surface in [menu,result_panel,pause_panel,atlas,draft_panel,stock_panel,journey_panel,goal_panel]: hud.move_child(surface,-1)
	layout_hud()

## Mapa, tamanho e limite de unidades no menu, no lugar do quadro fixo "Terra ampliada".
func build_match_choices() -> void:
	for child in menu_left.get_children():
		if child is Panel and child.position.is_equal_approx(Vector2(28,490)):
			var texts: Array=child.get_children().filter(func(item): return item is Label)
			if texts.size()>=2:
				texts[0].text="Mapa da partida"
				texts[1].text="Posições sorteadas a cada partida. Cada povo começa com 1 cabana e 1 trabalhador."
				texts[1].size.y=20
			kind_choice=option(Vector2(16,62),MAP_KINDS.map(func(id): return Geography.KIND_NAMES[id]),child)
			kind_choice.size=Vector2(300,36)
			extent_choice=option(Vector2(326,62),MAP_SIZES.map(func(id): return "%s  ·  %s"%[Geography.SIZE_NAMES[id],SIZE_HINTS[id]]),child)
			extent_choice.size=Vector2(222,36)
			extent_choice.select(2)
			kind_choice.item_selected.connect(func(_index): refresh_match_choices())
	for child in menu_left.get_children():
		if child is Label and child.text.to_lower()=="população": child.text="Unidades na partida"
	if stat_tiles.size()>1: stat_tiles[1][0].text=str(sim.MAX_PLAYERS)
	population_choice.clear()
	for total in sim.UNIT_LIMITS: population_choice.add_item("%d no total"%total)
	population_choice.select(1)
	population_choice.tooltip_text="Limite total de unidades da partida, dividido igualmente entre os participantes.\nCom 1200 e 8 participantes, cada um pode ter 150."
	refresh_match_choices()

func refresh_match_choices() -> void:
	if kind_choice==null: return
	var kind: String=MAP_KINDS[maxi(0,kind_choice.selected)]
	kind_choice.tooltip_text=KIND_HINTS[kind]
	# A Terra tem tamanho próprio.
	extent_choice.disabled=kind=="earth" or network.active
	extent_choice.tooltip_text="A Terra tem tamanho fixo." if kind=="earth" else "Mapas maiores dão mais tempo antes do primeiro encontro."

func match_settings() -> Dictionary:
	var settings:=super.match_settings()
	if kind_choice==null: return settings
	settings.map_kind=MAP_KINDS[maxi(0,kind_choice.selected)]
	settings.map_size=MAP_SIZES[maxi(0,extent_choice.selected)]
	settings.unit_limit=sim.UNIT_LIMITS[clampi(population_choice.selected,0,sim.UNIT_LIMITS.size()-1)]
	# Em ilhas é preciso barco: a era final mínima é a Idade da Pedra.
	if settings.map_kind in Geography.SEA_KINDS and settings.last<1:
		settings.last=1
		last_choice.select(1)
	return settings

func refresh_lobby() -> void:
	super.refresh_lobby()
	if kind_choice==null: return
	if network.active:
		kind_choice.select(maxi(0,MAP_KINDS.find(network.settings.get("map_kind","earth"))))
		extent_choice.select(maxi(0,MAP_SIZES.find(network.settings.get("map_size","medium"))))
		population_choice.select(maxi(0,sim.UNIT_LIMITS.find(int(network.settings.get("unit_limit",1200)))))
	kind_choice.disabled=network.active
	refresh_match_choices()

## Prévia do mapa escolhido na tela de preparação, com as posições sorteadas pela semente atual.
func refresh_draft() -> void:
	super.refresh_draft()
	if draft_map==null or kind_choice==null: return
	var settings: Dictionary=network.settings if network.active else match_settings()
	var kind: String=settings.get("map_kind","earth")
	var size_key: String=settings.get("map_size","medium")
	var count: int=maxi(2,draft_slots().size())
	draft_map.custom={}
	if kind in Geography.CLASSIC_KINDS:
		var bases: Array=[]
		var data: Dictionary=Geography.generate(kind,Geography.SIZES[size_key],count,int(settings.get("seed",seed_input.value)),bases)
		data.size=Geography.SIZES[size_key]
		data.bases=bases
		draft_map.custom=data
	draft_map.queue_redraw()
	var per_player: int=int(settings.get("unit_limit",1200))/count
	draft_caption.text="%s%s  ·  %d unidades para cada um dos %d participantes.\n"%[Geography.KIND_NAMES.get(kind,kind),"" if kind=="earth" else "  ·  "+Geography.SIZE_NAMES.get(size_key,size_key),per_player,count]+draft_caption.text

## O "Próximo passo" seleciona o alvo; na grade nova tudo está na página principal,
## então só falta abrir a aba certa quando o passo é construir.
func follow_goal() -> void:
	var g: Dictionary=Guide.goal(sim)
	super.follow_goal()
	if page not in ["queue","attributes"]: page="main"
	if g.kind in sim.buildings: build_tab=category(g.kind)
	action_signature=""
	refresh_ui()

## Criador de civilização: um interruptor por bônus, agrupados por classe, com o saldo à vista.
func show_civilization(id: String) -> void:
	if id!="custom":
		super.show_civilization(id)
		if id!="neutral": prose("Na tabela do criador de civilização, estes bônus valeriam cerca de %d dos %d pontos."%[CivBuilder.estimate(sim.civilizations[id].bonuses),CivBuilder.BUDGET],15,MUTED)
		return
	for child in atlas_body.get_children(): child.free()
	builder_boxes.clear()
	mark_nav(sim.civilizations.keys().find(id))
	custom_traits=sim.valid_traditions(custom_traits)
	var spent: int=CivBuilder.points(sim,custom_traits)
	var locked: bool=playing or network.active
	prose("Civilização personalizada",30)
	prose("Você tem %d pontos para comprar bônus. Eles valem a partida inteira e somam com as pesquisas. Todas as civilizações compartilham unidades e construções."%CivBuilder.BUDGET,16,MUTED)
	builder_points=prose("Pontos usados: %d de %d  ·  restam %d"%[spent,CivBuilder.BUDGET,CivBuilder.BUDGET-spent],19,Color("bdc891"))
	if locked: prose("Não é possível mudar a civilização durante uma partida ou dentro de uma sala.",15,MUTED)
	for entry in CivBuilder.groups(sim):
		prose(entry[0],16,GOLD)
		var grid:=GridContainer.new()
		grid.columns=3
		grid.add_theme_constant_override("h_separation",10)
		grid.add_theme_constant_override("v_separation",2)
		atlas_body.add_child(grid)
		for bonus_id in entry[1]:
			var info: Dictionary=sim.traditions[bonus_id]
			var text: String=info.name
			if text.begins_with(entry[0]+": "): text=text.trim_prefix(entry[0]+": ")
			var box:=CheckBox.new()
			box.text="%s  (%d)"%[text,int(info.points)]
			box.set_pressed_no_signal(bonus_id in custom_traits)
			box.disabled=locked or (not box.button_pressed and int(info.points)>CivBuilder.BUDGET-spent)
			box.custom_minimum_size=Vector2(284,30)
			box.add_theme_font_size_override("font_size",14)
			box.tooltip_text=effect_text(info.effects)+"\nCusta %d pontos."%int(info.points)
			box.toggled.connect(func(on: bool):
				if on and bonus_id not in custom_traits: custom_traits.append(bonus_id)
				elif not on: custom_traits.erase(bonus_id)
				custom_traits=sim.valid_traditions(custom_traits)
				show_civilization.call_deferred("custom"))
			grid.add_child(box)
			builder_boxes[bonus_id]=box
	if not playing:
		var choose:=button("Jogar com esta civilização",func(): civ_choice.select(sim.civilizations.keys().find(id)); close_atlas(),atlas_body,Vector2(340,46))
		choose.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		UI.paint(choose,"primary")
		choose.disabled=network.active

## Botão quadrado de pouca margem: o tema padrão come 28 px de uma casa de 52.
func compact(item: Button) -> void:
	item.add_theme_stylebox_override("normal",UI.flat(UI.FIELD,UI.LINE,6,Vector2(3,3)))
	item.add_theme_stylebox_override("hover",UI.flat(Color(1,1,1,.13),UI.GOLD,6,Vector2(3,3)))
	item.add_theme_stylebox_override("pressed",UI.flat(Color(1,1,1,.2),UI.GOLD_LIT,6,Vector2(3,3)))
	item.add_theme_stylebox_override("disabled",UI.flat(Color(1,1,1,.02),Color(1,1,1,.05),6,Vector2(3,3)))
	item.add_theme_stylebox_override("focus",UI.flat(UI.CLEAR,UI.CLEAR,6,Vector2(3,3)))

func layout_hud() -> void:
	super.layout_hud()
	if strip==null: return
	var extent:=get_viewport().get_visible_rect().size
	var strip_height: float=ROW*(2 if materials_row.get_child_count()>0 else 1)
	MAP=Rect2(0,TOP,extent.x,extent.y-TOP)
	header_panel.size=Vector2(extent.x,TOP)
	for entry in [[menu_button,104.0,112.0],[shortcut_button,140.0,260.0],[idle_button,124.0,392.0]]:
		entry[0].custom_minimum_size=Vector2(entry[1],28)
		entry[0].size=Vector2(entry[1],28)
		entry[0].position=Vector2(extent.x-entry[2],5)
	era_label.position=Vector2(extent.x/2-220,8)
	era_label.size=Vector2(440,22)
	world_selector.position=Vector2(8+top_icons.size()*34+8,5)
	world_selector.size=Vector2(170,28)
	var top: float=extent.y-strip_height-BAR
	command_bar.position=Vector2(0,top)
	command_bar.size=Vector2(extent.x,BAR+strip_height)
	strip.position=Vector2(0,extent.y-strip_height)
	strip.size=Vector2(extent.x,strip_height)
	# Minimapa grande à direita, na proporção real do mundo.
	var world_size:=Vector2(sim.rules.world.width,sim.rules.world.height)
	var mini:=Vector2(236,112)
	if world_size.x/world_size.y>mini.x/mini.y: mini.y=roundf(mini.x*world_size.y/world_size.x)
	else: mini.x=roundf(mini.y*world_size.x/world_size.y)
	minimap_panel.size=mini+Vector2(12,12)
	minimap_panel.position=Vector2(extent.x-mini.x-20,top+6+roundf((PANEL-12-mini.y)/2))
	MINI=Rect2(minimap_panel.position+Vector2(6,6),mini)
	selection_panel.position=Vector2(8,top+6)
	selection_panel.size=Vector2(SELECTION_WIDTH,PANEL)
	for item in [title_label,selection_label,stats_label]: item.size.x=SELECTION_WIDTH-128
	# Grade de ícones: duas fileiras; só cresce para cima se a seleção tiver mais ações que casas.
	var left: float=8+SELECTION_WIDTH+8
	var width: float=extent.x-left-(mini.x+12+8+8)
	var tabs_width: float=TAB_WIDTH if tab_box.visible else 0.0
	var columns: int=clampi(int((width-16-tabs_width+4)/(CELL+4)),6,13)
	actions.columns=columns
	var lines: int=maxi(2,ceili(actions.get_child_count()/float(columns)))
	var height: float=lines*(CELL+4)+12
	action_panel.size=Vector2(width,height)
	action_panel.position=Vector2(left,top+6+PANEL-height)
	tab_box.position=Vector2(8,8)
	action_scroll.position=Vector2(8+tabs_width,8)
	action_scroll.size=Vector2(width-16-tabs_width,height-12)
	status_label.position=Vector2(left+4,action_panel.position.y-26)
	status_label.size.x=width-8
	goal_button.position=Vector2(10,TOP+6)
	goal_button.size=Vector2(420,26)
	score_box.position=Vector2(extent.x-mini.x-20,top-6-score_rows.size()*18)
	score_box.size.x=mini.x+12

func world_hit(point: Vector2) -> bool:
	if strip!=null and strip.visible and strip.get_global_rect().has_point(point): return false
	return super.world_hit(point)

func refresh_ui() -> void:
	super.refresh_ui()
	if strip==null: return
	var live: bool=playing and not local_finished()
	guide_panel.visible=false
	stock_button.hide()
	journey_button.hide()
	for art in resource_icons: art.hide()
	for key in top_icons: top_icons[key].visible=live
	top_icons.rocket.visible=live and (sim.players[0].era>=8 or sim.world_id!="earth")
	era_label.visible=playing
	era_label.text=clock_label.text
	stats_label.text=stats_label.text.replace("  ·  "," · ")
	strip.visible=playing
	score_box.visible=live
	if playing:
		refresh_strip()
		refresh_scores()
	for id in tab_buttons: UI.paint(tab_buttons[id],"accent" if id==build_tab else "ghost")
	layout_hud()

## Uma ficha da faixa de recursos: ícone, legenda opcional e valor.
func chip(row: HBoxContainer,key: String,art: Texture2D,title: String,hint: String) -> void:
	var box:=HBoxContainer.new()
	box.add_theme_constant_override("separation",5)
	box.tooltip_text=hint
	box.mouse_filter=Control.MOUSE_FILTER_PASS
	if art!=null:
		var image:=TextureRect.new()
		image.texture=art
		image.custom_minimum_size=Vector2(18,18)
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		box.add_child(image)
	if title!="":
		var name_label:=Label.new()
		name_label.text=title
		name_label.add_theme_font_size_override("font_size",12)
		name_label.add_theme_color_override("font_color",MUTED)
		box.add_child(name_label)
	var value:=Label.new()
	value.add_theme_font_size_override("font_size",14)
	value.add_theme_font_override("font",UI.font("strong"))
	value.add_theme_color_override("font_color",INK)
	box.add_child(value)
	row.add_child(box)
	strip_values[key]=value

func material_name(key: String) -> String:
	return Catalog.PRODUCTS.get(key,Catalog.MATERIALS.get(key,{}).get("name",key.capitalize()))

## Fileira de cima: os cinco básicos, o povo e a energia. Fileira de baixo, da era 2 em diante:
## as matérias-primas das eras já alcançadas, com "?" até serem descobertas na Universidade.
func refresh_strip() -> void:
	var era: int=sim.players[0].era
	var earth: bool=sim.world_id=="earth"
	var raw: Array=[]
	if earth: raw=Catalog.WORLDS.earth.resources.filter(func(id): return Catalog.MATERIALS[id].era<=era)
	else:
		for id in Catalog.WORLDS[sim.world_id].resources+["gelo","regolito","silicato","ferro","titanio"]:
			if id not in raw: raw.append(id)
	var known: Array=raw.filter(func(id): return sim.knows(id))
	var signature:=str([sim.world_id,raw,known])
	if signature!=strip_signature:
		strip_signature=signature
		if energy_label.get_parent()!=null: energy_label.get_parent().remove_child(energy_label)
		for row in [basics_row,materials_row]:
			for child in row.get_children(): child.free()
		strip_values.clear()
		var basics: Array=sim.rules.resources if earth else ["comida","agua","oxigenio","aco","compostos"]
		for index in range(basics.size()):
			var key: String=basics[index]
			var art: Texture2D=resource_icons[sim.rules.resources.find(key)].texture if key in sim.rules.resources else null
			chip(basics_row,key,art,"" if art!=null else material_name(key),material_name(key))
		chip(basics_row,"_population",UI.glyph("staff"),"","Povo: pessoas e unidades / limite da partida")
		basics_row.add_child(energy_label)
		for key in raw:
			if key in strip_values: continue
			if key in known: chip(materials_row,key,UI.swatch(Color(Catalog.MATERIALS.get(key,{}).get("color","8e97a0"))),material_name(key),material_name(key)+(": extraído por extratora." if earth else ": jazida deste mundo."))
			else: chip(materials_row,key,UI.swatch(Color("5b635f")),"","Material desta era ainda não descoberto. Descubra na Universidade.")
	for key in strip_values:
		if key=="_population": strip_values[key].text="%d / %d"%[sim.population(0),sim.population_limit]
		elif not sim.knows(key): strip_values[key].text="?"
		else: strip_values[key].text=str(int(sim.players[0].resources.get(key,0)))

func score_of(p: Dictionary) -> int:
	var stats: Dictionary=p.get("stats",{})
	return int(stats.get("gathered",0)/10.0)+int(stats.get("created",0))*10+int(stats.get("built",0))*20+int(stats.get("kills",0))*15+int(p.get("era",0))*100

## Placar acima do minimapa: cor, nome e pontos de cada participante.
func refresh_scores() -> void:
	var root=sim.universe()
	if score_rows.size()!=root.players.size():
		for child in score_box.get_children(): child.free()
		score_rows.clear()
		for side in range(root.players.size()):
			var row:=HBoxContainer.new()
			row.add_theme_constant_override("separation",6)
			row.mouse_filter=Control.MOUSE_FILTER_IGNORE
			var color:=ColorRect.new()
			color.custom_minimum_size=Vector2(10,10)
			color.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			row.add_child(color)
			var texts: Array=[]
			for align in [HORIZONTAL_ALIGNMENT_LEFT,HORIZONTAL_ALIGNMENT_RIGHT]:
				var item:=Label.new()
				item.add_theme_font_size_override("font_size",12)
				item.add_theme_color_override("font_outline_color",Color(0,0,0,.85))
				item.add_theme_constant_override("outline_size",4)
				item.horizontal_alignment=align
				item.clip_text=true
				if align==HORIZONTAL_ALIGNMENT_LEFT: item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				else: item.custom_minimum_size.x=64
				row.add_child(item)
				texts.append(item)
			score_box.add_child(row)
			score_rows.append([color,texts[0],texts[1]])
	for side in range(score_rows.size()):
		var p: Dictionary=root.players[side]
		score_rows[side][0].color=root.player_color(side)
		score_rows[side][1].text=str(p.get("name","Jogador %d"%(side+1)))
		score_rows[side][2].text="fora" if p.get("eliminated",false) else str(score_of(p))
		for item in [score_rows[side][1],score_rows[side][2]]: item.add_theme_color_override("font_color",MUTED if p.get("eliminated",false) else INK)

## Legenda curta para a casa da grade: até nove letras.
func short(text: String) -> String:
	var line: String=text.get_slice("\n",0)
	if "\n" in text and (line.begins_with("Modernizar") or line.begins_with("Melhorar atributos") or line.begins_with("Avançar para")): line=text.get_slice("\n",1)
	for prefix in ["Descobrir ","Postura: ","Formação: ","Produzir ","Fundir ","Refinar ","Purificar ","Sintetizar ","Recuperar ","Cultivar ","Tratar ","Analisar ","Lançar "]: line=line.trim_prefix(prefix)
	line=line.get_slice("  ",0).strip_edges()
	return line if line.length()<=9 else line.left(8)+"…"

func action_button(text: String,callback: Callable,price: Dictionary={}) -> Button:
	var item:=super.action_button(text,callback,price)
	item.set_meta("label",text)
	item.custom_minimum_size=Vector2(CELL,CELL)
	item.size=Vector2(CELL,CELL)
	item.tooltip_text=text.replace("\n"," · ").replace("  →","")+("" if price.is_empty() else "\nCusto: "+price_text(price))
	compact(item)
	var lower:=text.to_lower()
	var key:=""
	var caption:=""
	for entry in COMMAND_GLYPHS:
		if lower.begins_with(entry[0]): key=entry[1]; break
	if key=="":
		key="research"
		caption=short(text)
		for entry in CAPTIONED_GLYPHS:
			if lower.begins_with(entry[0]): key=entry[1]; break
	item.text=caption
	item.icon=UI.glyph(key)
	item.expand_icon=true
	item.clip_text=true
	item.alignment=HORIZONTAL_ALIGNMENT_CENTER
	item.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP if caption!="" else VERTICAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size",10)
	item.add_theme_constant_override("icon_max_width",22 if caption!="" else 28)
	item.add_theme_constant_override("h_separation",0)
	return item

func set_action_image(item: Button,kind: String,is_building: bool) -> void:
	var label_text: String=item.get_meta("label",item.text)
	super.set_action_image(item,kind,is_building)
	item.text=""
	item.custom_minimum_size=Vector2(CELL,CELL)
	item.alignment=HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_icon_alignment=VERTICAL_ALIGNMENT_CENTER
	item.add_theme_constant_override("icon_max_width",int(CELL)-8)
	item.set_meta("label",label_text)

func set_glyph(item: Button,key: String) -> void:
	item.icon=UI.glyph(key)

func category(kind: String) -> String:
	if kind in MILITARY: return "military"
	if kind in Catalog.STRUCTURES or sim.buildings[kind].has("extracts") or sim.buildings[kind].has("generates"): return "industry"
	return "civil"

func refresh_actions(e: Dictionary) -> void:
	# Durante a montagem a camada de baixo já pede as ações; a grade ainda não existe.
	if tab_box==null:
		super.refresh_actions(e)
		return
	for child in actions.get_children(): child.free()
	tab_box.hide()
	if local_finished(): return
	if e.is_empty():
		action_button("Selecionar trabalhador",select_worker)
		action_button("Sua cidade  [H]",go_home)
		action_button("Ajuda rápida  [F1]",toggle_help)
		return
	if e.owner!=0: return
	if build_kind!="":
		action_button("Cancelar colocação  [Esc]",func(): build_kind=""; wall_start=Vector2.INF; change_page("main"))
		return
	if e.building: building_actions(e)
	elif e.kind=="worker": worker_actions(e)
	else: unit_actions(e)

## Trabalhador: as construções da aba ativa e as três ordens, direto na grade.
func worker_actions(_e: Dictionary) -> void:
	tab_box.show()
	var available: Array=sim.available_buildings(0)
	for entry in TABS:
		var count: int=available.filter(func(kind): return category(kind)==entry[0]).size()
		tab_buttons[entry[0]].text=entry[1]
		tab_buttons[entry[0]].tooltip_text="%d construções disponíveis nesta era"%count
		tab_buttons[entry[0]].disabled=count==0
	for kind in available:
		if category(kind)!=build_tab: continue
		var item:=action_button(sim.buildings[kind].name+"\n"+price_text(sim.cost(kind,0)),func(): build_kind=kind; wall_start=Vector2.INF,sim.cost(kind,0))
		set_action_image(item,kind,true)
		item.tooltip_text+="\n"+sim.buildings[kind].description
	action_button("Parar",func(): sim.command(selected,"idle"))
	action_button("Reparar",func(): order_mode="repair")
	var staff:=action_button("Fixar na cidade",func(): order_mode="staff")
	staff.tooltip_text+="\nA pessoa passa a trabalhar dentro da cidade e aumenta a entrega de recursos."

## Construção: tudo que ela oferece numa página só — criar, evoluir, pesquisar, produzir e ordens.
func building_actions(e: Dictionary) -> void:
	if e.construction<1: return
	if page=="queue":
		action_button("← Voltar",func(): change_page("main"))
		for i in range(e.tasks.size()):
			var job: Dictionary=e.tasks[i]
			var cancel:=action_button("Cancelar %d: %s"%[i+1,task_name(job)],func(): sim.cancel_task(e.id,i); action_signature="")
			cancel.tooltip_text+="\nDevolve os recursos correspondentes à parte não concluída."
		return
	if page=="attributes":
		action_button("← Voltar",func(): change_page("main"))
		for stat in sim.rules.improvements:
			var unit: String=sim.current_unit(0,improvement_line)
			if unit=="": continue
			if stat=="mission" and sim.units[unit].domain!="air": continue
			if stat=="range" and sim.units[unit].range<50: continue
			var level: int=sim.players[0].improvements.get(improvement_line,{}).get(stat,0)
			var price: Dictionary=sim.scaled_cost(sim.cost(unit,0),(1.6+level*1.3)*(1+sim.players[0].era*.06)*sim.modes[sim.mode].research_cost)
			var improve:=action_button(sim.rules.improvements[stat].name+"  %d / 3"%level,func(): sim.improve_line(e.id,improvement_line,stat); action_signature="",price)
			set_glyph(improve,"stats")
			improve.set_meta("locked",level>=3 or sim.improvement_used(0,improvement_line)+sim.rules.improvements[stat].step>8)
			improve.tooltip_text+="\n%d de 8 pontos usados nesta linha. Cada melhoria usa %d pontos e permanece após modernizar."%[sim.improvement_used(0,improvement_line),sim.rules.improvements[stat].step]
		return
	var level_price: Dictionary=Extraction.level_cost(sim,e) if Extraction.is_extractor(sim,e.kind) else {}
	if not level_price.is_empty():
		var upgrade:=action_button("Melhorar · nível %d"%(Extraction.level_of(e)+1),func(): sim.level_up(e.id); action_signature="",level_price)
		upgrade.tooltip_text+="\nRende mais a cada ciclo. Os níveis 2 e 3 pedem energia; sem energia a extratora rende como nível 1."
	for kind in sim.available_units(e):
		var recruit:=action_button(("Criar trabalhador" if kind=="worker" else sim.units[kind].name)+"\n"+price_text(sim.cost(kind,0)),func(): sim.enqueue(e.id,kind); action_signature="",sim.cost(kind,0))
		recruit.set_meta("population",sim.units[kind].population)
		set_action_image(recruit,kind,false)
	if e.kind=="town" and sim.players[0].era<sim.end_era:
		# Com os requisitos cumpridos, um clique avança; sem eles, abre a lista do que falta.
		var next_era: Dictionary=sim.eras[sim.players[0].era+1]
		var advance:=action_button("Avançar para "+next_era.name,func():
			if sim.advance_reason(0)=="": sim.advance_era(0)
			else: open_goal()
			action_signature="")
		var missing: String=sim.advance_reason(0)
		advance.tooltip_text="Avançar para "+next_era.name+"\nCusto: "+price_text(sim.scaled_cost(next_era.cost,sim.modes[sim.mode].advance_cost))+"\n"+("Requisitos cumpridos: clique para avançar." if missing=="" else missing+"\nClique para ver o que falta.")
		if missing=="": advance.add_theme_stylebox_override("normal",UI.flat(Color(0.91,0.73,0.39,.18),UI.GOLD,6,Vector2(3,3)))
	for option in sim.upgrade_options(e):
		var modernize:=action_button("Modernizar linha\n"+sim.units[option.target].name,func(): sim.research_upgrade(e.id,option.line); action_signature="",sim.line_upgrade_cost(0,option.line,option.target))
		modernize.tooltip_text+="\nAtualiza todas as unidades da linha, preservando suas melhorias."
		# Mostra a unidade de destino; a moldura dourada distingue "modernizar" de "criar".
		modernize.icon=view.thumbnail(option.target,sim.players[0].era,false)
		modernize.add_theme_constant_override("icon_max_width",int(CELL)-8)
		modernize.add_theme_stylebox_override("normal",UI.flat(UI.FIELD,UI.GOLD_DEEP,6,Vector2(3,3)))
	for id in sim.available_techs(e):
		var tech: Dictionary=sim.technologies[id]
		var research:=action_button(tech.name,func(): sim.research(e.id,id); action_signature="",sim.scaled_cost(tech.cost,sim.modes[sim.mode].research_cost))
		research.tooltip_text+="\n"+technology_text(id)
		if id.begins_with("identify_"):
			research.icon=UI.swatch(Color(Catalog.MATERIALS[id.trim_prefix("identify_")].color))
			research.add_theme_constant_override("icon_max_width",18)
	for line in sim.unit_lines:
		if sim.unit_lines[line].building==e.kind and sim.current_unit(0,line)!="" and sim.players[0].era<sim.unit_lines[line].retire_era:
			action_button("Melhorar atributos\n"+sim.unit_lines[line].name,func(): improvement_line=line; change_page("attributes"))
	var recipes:=0
	for id in Catalog.RECIPES:
		var r: Dictionary=Catalog.RECIPES[id]
		if r.at!=e.kind or r.era>sim.players[e.owner].era: continue
		if r.has("world") and r.world!=sim.world_id: continue
		if id.begins_with("local_") and sim.world_id=="earth": continue
		if r.get("colony",false) and not sim.is_colony(): continue
		var reason: String=sim.recipe_reason(id,e)
		var recipe:=action_button(r.name,func(): sim.produce(e.id,id); action_signature="",r["in"])
		set_glyph(recipe,"era" if r.has("milestone") else "recipe")
		recipe.tooltip_text+="\n"+(reason if reason!="" else "Produção local · 12 s; pesquisas especiais · 30 s")
		recipe.set_meta("recipe",id)
		recipes+=1
	if recipes>0:
		var repeat:=action_button("Produção contínua: "+("ligada" if e.get("repeat_production",false) else "desligada"),func(): sim.set_repeat(e.id,not e.get("repeat_production",false)); action_signature="")
		repeat.tooltip_text+="\nRepete a última receita de material, pagando cada lote. Pausa se faltarem insumos."
		if e.get("repeat_production",false): repeat.add_theme_stylebox_override("normal",UI.flat(Color(0.91,0.73,0.39,.18),UI.GOLD,6,Vector2(3,3)))
	if not e.tasks.is_empty(): action_button("Fila: %d ordens  →"%e.tasks.size(),func(): change_page("queue"))
	if not sim.buildings[e.kind].production.is_empty(): action_button("Ponto de reunião",func(): order_mode="rally")
	if e.kind in ["town","settlement"] and e.city_rank<2:
		var grow:=action_button("Receber trabalhador\nAmpliar cidade",func(): staff_city=e.id; order_mode="assign_staff")
		grow.tooltip_text+="\nEscolha uma pessoa para permanecer na cidade. Ela sai da população e aumenta a entrega de recursos."
	if e.kind=="gate": action_button("Fechar portão" if e.gate_open else "Abrir portão",func(): sim.toggle_gate(e.id); action_signature="")
	if sim.definition(e).has("transport_capacity"): action_button("Retirar guarnição",func(): sim.unload(e.id))
	if e.kind in ["launch_center","habitat","shipyard"]: action_button("Expedições  →",open_journeys)

## Tropas: todas as ordens na grade; postura e formação trocam a cada clique.
func unit_actions(e: Dictionary) -> void:
	var abilities: Array=sim.definition(e).get("abilities",[])
	action_button("Atacar ao mover  [A]",func(): order_mode="attack_move")
	action_button("Patrulhar  [P]",func(): order_mode="patrol")
	action_button("Parar",func(): sim.command(selected,"idle"))
	action_button("Escoltar  [E]",func(): order_mode="escort")
	action_button("Explorar  [X]",func(): sim.command(selected,"explore",-1,e.pos))
	for ability in abilities:
		var text: String={"heal":"Curar aliado","convert":"Converter inimigo","calamity":"Provocar calamidade","shield":"Projetar escudo"}.get(ability,ability)
		action_button(text,func():
			if ability=="shield": sim.command(selected,"shield",-1,e.pos)
			else: order_mode=ability)
	if sim.upgrade_target(e)!="":
		action_button("Modernizar",func():
			for id in selected: sim.modernize(id))
	if sim.definition(e).has("transport_capacity"): action_button("Desembarcar",func(): sim.unload(e.id))
	var stances: Array=sim.rules.stance_names.keys()
	# O que foi pedido por último vale para o rótulo e para o próximo clique: num convidado
	# de rede a postura da entidade só muda quando o anfitrião responde.
	if stance_key!=str(selected):
		stance_key=str(selected)
		stance_shown=e.stance
	var stance:=action_button("Postura: "+sim.rules.stance_names.get(stance_shown,str(stance_shown)),func():
		stance_shown=stances[(stances.find(stance_shown)+1)%stances.size()]
		sim.set_stance(selected,stance_shown)
		action_signature="")
	stance.tooltip_text+="\nClique para trocar a postura da seleção."
	var formations: Array=sim.rules.formation_names.keys()
	var formation:=action_button("Formação: "+sim.rules.formation_names.get(sim.formation,str(sim.formation)),func():
		sim.formation=formations[(formations.find(sim.formation)+1)%formations.size()]; action_signature="")
	formation.tooltip_text+="\nClique para trocar a formação dos grupos."
