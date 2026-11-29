extends "res://scripts/frontier.gd"

var atlas: Panel
var atlas_title: Label
var atlas_body: VBoxContainer
var atlas_nav: VBoxContainer
var atlas_page:="eras"
var atlas_era:=0
var difficulty_choice: OptionButton
var team_choice: OptionButton
var wonder_choice: CheckButton
var seed_input: SpinBox
var custom_traits: Array=["wood","research"]
var improvement_line:=""
var groups: Dictionary={}
var last_group:=-1
var last_group_time:=0
var wall_start:=Vector2.INF
var staff_city:=-1
var previous_pause:=false
var delete_dialog: ConfirmationDialog
var sound
var silent_test:=false
var closing:=false
var preferences:={"effects":.6,"music":.3,"shadows":true,"fullscreen":true,"hints":false}
var idle_button: Button
var last_idle := -1
var help_panel: Panel
var help_text: Label
var help_topic: OptionButton
var map_choice: OptionButton
var size_choice: OptionButton
var wall_preview_clock := 0.0
var current_wall_plan: Dictionary = {}
var shortcut_button: MenuButton
var notification_text := ""
var notification_until := 0
var map_row: Array = []
var atlas_tabs: Dictionary = {}
var atlas_nav_card: Panel
var atlas_body_card: Panel
var atlas_scroll: ScrollContainer
var version_button: Button
const VERSION_API:="https://api.github.com/repos/Kauazxz/horizontes/releases/latest"
const DOWNLOAD_PAGE:="https://horizontes-nine.vercel.app"
const HELP_TOPICS := [
	["A tela da partida", "No topo: ícones de diplomacia, eras, estoque, expedições, cidade e ajuda; no centro, a era e o tempo.

Embaixo à esquerda fica a seleção. No centro, a grade de ícones: cada ícone é uma ação, a um clique. Passe o mouse para ver nome e custo.

À direita, o minimapa e o placar. Na base, os recursos; da Idade do Cobre em diante aparece a fileira de materiais, com ? até você descobri-los na Universidade."],
	["Começar e coletar", "Selecione uma pessoa e clique com o botão direito nas frutas, árvores ou pedras. Ela coleta e entrega na cidade.\n\nCom 45 de comida, selecione sua cabana e use Criar trabalhador.\n\nO botão Ociosos localiza pessoas sem tarefa. I seleciona a próxima; Shift + I seleciona todas."],
	["Construir e fechar muros", "Selecione um trabalhador e clique no ícone do edifício. As abas Civil, Militar e Indústria trocam a lista. A prévia verde indica um local válido.\n\nMuralha: arraste entre as extremidades. Confira o traçado e o custo total. Vermelho indica bloqueio ou falta de recursos.\n\nSolte para confirmar. Continue arrastando para prolongar: o trabalhador recebe uma fila. Esc ou botão direito sai. Deixe um espaço para o portão."],
	["Evoluir e pesquisar", "Selecione a cidade: avanço de era, pesquisas e criação de pessoas ficam na mesma grade. Passe o mouse para ver custo e requisitos.\n\nT abre a árvore com unidades, construções e pesquisas de cada era.\n\nNos edifícios militares, a moldura dourada moderniza a linha e o ícone de barras melhora atributos."],
	["Navegar e comandar", "Setas: mover câmera. Botão do meio + arraste: deslocar. Roda: zoom. Clique no minimapa para ir ao local; H volta à cidade.\n\nArraste no terreno para selecionar várias unidades. Botão direito dá a ordem.\n\nA: atacar ao mover. Ctrl + número: guardar grupo. Número: selecionar grupo."],
	["Ilhas e transporte", "Construa um porto na costa e forme um transporte quando disponível na era.\n\nAproxime o navio da margem. Selecione as tropas e clique com o botão direito no transporte para embarcar.\n\nMova o navio até a outra costa e use Desembarcar. Navios precisam de água contínua; tropas terrestres precisam de transporte entre ilhas."],
	["Economia e pessoas paradas", "Distribua pessoas entre comida, madeira e mineração. Fazenda precisa de trabalhador. O bosque cultivado produz 12 madeira a cada 15 segundos e pode ser destruído.\n\nRecicladora recupera metais e cristais; sintetizador futuro transforma insumos em novos materiais.\n\nI localiza trabalhadores sem tarefa. Se uma pessoa não anda, confira água, muros, portões e acesso ao destino."],
	["Salvar e jogar com amigos", "F5 salva; F9 carrega uma partida individual. Esc abre o menu.\n\nEm rede, menus e ajuda não pausam os outros jogadores. Todos precisam usar a mesma versão do jogo.\n\nSombras podem ser desligadas em Opções. Partidas maiores exigem mais do computador."],
	["Minerais e indústria", "Só os cinco recursos básicos são jazidas. Os outros materiais são descobertos na Universidade, na era indicada, e vêm de extratoras: uma por cidade, três níveis, comida por ciclo e energia para os níveis 2 e 3.\n\nFundição produz ligas; refinaria processa petróleo de plataformas costeiras; eletrônica produz computadores. Selecione o edifício → Produzir materiais.\n\nProdução contínua repete a última receita enquanto houver insumos. Estoque mostra os materiais deste território."],
	["Da Terra à Lua", "Na Era Nanotecnológica, tenha centro de lançamento, satélite e internet. Pesquise robótica espacial na eletrônica e drones de navegação no centro.\n\nExpedições leva até 10 trabalhadores e 1000 de carga. Reúna a equipe e leve insumos da primeira base e combustível.\n\nTerra → Órbita → Lua. Analise amostras no habitat lunar. Retorne com 40 regolito e 20 gelo para melhorar a estação na órbita."],
	["Marte e seis novos planetas", "Após melhorar a estação, envie cinco pessoas para Marte, Aurora, Brasa, Boreal, Cobalto, Véspera ou Verídia. Cada mundo tem estoque próprio.\n\nFase 1: base. Fase 2: indústria e liga local. Fase 3: eletrônica local. Fase 4: frota, no estaleiro.\n\nUse o seletor superior para alternar os mapas. A Terra continua ativa. Perder a Terra não elimina quem mantém uma colônia."]
]

func _ready() -> void:
	get_tree().auto_accept_quit=false
	var file:=ConfigFile.new()
	if file.load("user://preferences.cfg")==OK:
		for key in preferences: preferences[key]=file.get_value("options",key,preferences[key])
	sound=preload("res://scripts/game_audio.gd").new()
	sound.effects_volume=0 if silent_test else float(preferences.effects)
	sound.music_volume=0 if silent_test else float(preferences.music)
	add_child(sound)
	super._ready()
	apply_preferences(false)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST: request_quit()

func request_quit() -> void:
	if closing: return
	closing=true
	set_process(false)
	if network!=null: network.close()
	if sound!=null: sound.shutdown()
	# Let the audio thread release pending playback before the engine exits.
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func button(text: String,callback: Callable,parent: Node=null,dimensions: Vector2=Vector2(194,54)) -> Button:
	var b:=super.button(text,callback,parent,dimensions)
	b.pressed.connect(func():
		if sound!=null: sound.play("click"))
	return b

func build_ui() -> void:
	super.build_ui()
	build_atlas()
	delete_dialog=ConfirmationDialog.new()
	delete_dialog.title="Dispensar seleção"
	delete_dialog.dialog_text="Remover as unidades e construções selecionadas?\nOs recursos não são devolvidos."
	delete_dialog.ok_button_text="Dispensar"
	delete_dialog.cancel_button_text="Manter"
	delete_dialog.confirmed.connect(func(): sim.dismiss(selected); selected.clear())
	hud.add_child(delete_dialog)
	idle_button=button("Ociosos: 0  [I]",func(): select_idle(Input.is_key_pressed(KEY_SHIFT)),header_panel,Vector2(152,34))
	idle_button.tooltip_text="Selecionar e localizar a próxima pessoa sem tarefa. Shift + clique ou Shift + I: todas."
	shortcut_button=MenuButton.new()
	shortcut_button.text="Guia e opções ▾"
	shortcut_button.size=Vector2(156,34)
	shortcut_button.focus_mode=Control.FOCUS_NONE
	shortcut_button.add_theme_font_size_override("font_size",14)
	header_panel.add_child(shortcut_button)
	var popup:=shortcut_button.get_popup()
	for caption in ["Ajuda rápida  [F1]", "Evoluções  [T]", "Diplomacia  [D]", "Sua cidade  [H]", "Som e vídeo", "Tela cheia  [F11]"]:
		popup.add_item(caption)
	popup.id_pressed.connect(open_shortcut)
	build_quick_help()
	# Bring modal layers above persistent HUD shortcuts.
	hud.move_child(menu,-1)
	hud.move_child(result_panel,-1)
	hud.move_child(pause_panel,-1)
	hud.move_child(atlas,-1)
	layout_hud()

func open_shortcut(id: int) -> void:
	match id:
		0: toggle_help()
		1: open_atlas("eras")
		2: open_atlas("diplomacy")
		3: go_home()
		4: open_atlas("options")
		5: toggle_fullscreen()

func layout_hud() -> void:
	super.layout_hud()
	var extent:=get_viewport().get_visible_rect().size
	if idle_button!=null: idle_button.position=Vector2(extent.x-464,9)
	if shortcut_button!=null: shortcut_button.position=Vector2(extent.x-308,9)
	if help_panel!=null: help_panel.position=Vector2(extent.x-480,64)
	if atlas!=null: center_surface(atlas,extent)

func world_hit(point: Vector2) -> bool:
	if not super.world_hit(point): return false
	if help_panel!=null and help_panel.visible and help_panel.get_global_rect().has_point(point): return false
	if shortcut_button!=null and shortcut_button.get_popup().visible: return false
	return true

func toggle_fullscreen() -> void:
	preferences.fullscreen=not preferences.fullscreen
	apply_preferences()

func build_quick_help() -> void:
	help_panel=panel(Rect2(956,120,464,410),UI.GLASS_SOLID)
	label("Guia da partida",Vector2(20,14),22,INK,help_panel)
	var close:=button("",func(): help_panel.hide(),help_panel,Vector2(32,32))
	close.position=Vector2(412,12)
	close.icon=UI.icon("close")
	close.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	close.tooltip_text="Fechar  [Esc]"
	UI.paint(close,"icon")
	help_topic=option(Vector2(20,56),HELP_TOPICS.map(func(t): return t[0]),help_panel)
	help_topic.size.x=424
	help_text=wrapped(label("",Vector2(20,110),14,INK,help_panel),Vector2(424,240))
	help_topic.item_selected.connect(func(index): help_text.text=HELP_TOPICS[index][1])
	help_text.text=HELP_TOPICS[0][1]
	var more:=button("Manual completo e opções",func(): help_panel.hide(); open_atlas("help"),help_panel,Vector2(424,34))
	more.position=Vector2(20,362)
	help_panel.hide()

func toggle_help() -> void:
	help_panel.visible=not help_panel.visible
	if help_panel.visible:
		var topic:=1 if build_kind!="" or page=="build" else (2 if page=="research" else 0)
		help_topic.select(topic)
		help_text.text=HELP_TOPICS[topic][1]

func select_idle(all_workers: bool=false) -> void:
	var workers: Array=sim.idle_workers()
	if workers.is_empty():
		sim.message="Todos os trabalhadores estão ocupados."
		return
	if all_workers: selected=workers.map(func(e): return e.id)
	else:
		var ids: Array=workers.map(func(e): return e.id)
		selected=[ids[(ids.find(last_idle)+1)%ids.size()]]
	last_idle=selected[0]
	view.focus=sim.find_entity(last_idle).pos
	change_page("main")
	refresh_ui()

func build_menu() -> void:
	super.build_menu()
	solo_note_caption.hide()
	solo_note.hide()
	field("Dificuldade das IAs",Vector2(0,196),solo_panel)
	difficulty_choice=option(Vector2(0,218),["IA tranquila","IA normal","IA desafiadora"],solo_panel)
	difficulty_choice.size.x=290
	difficulty_choice.select(1)
	wonder_choice=CheckButton.new()
	wonder_choice.text="Vitória por monumento"
	wonder_choice.position=Vector2(298,218)
	wonder_choice.size=Vector2(290,42)
	wonder_choice.focus_mode=Control.FOCUS_NONE
	solo_panel.add_child(wonder_choice)
	wrapped(label("O monumento precisa resistir por 6 minutos. A conquista das cidades continua valendo.",Vector2(0,272),13,MUTED,solo_panel),Vector2(588,40))
	field("Equipe",Vector2(318,376),menu_left)
	team_choice=option(Vector2(318,398),["Sem equipe · todos contra todos","Equipe 1","Equipe 2","Equipe 3"],menu_left)
	var details:=button("Civilizações e bônus  →",func(): open_atlas("civilizations"),menu_left,Vector2(564,36))
	details.position=Vector2(28,208)
	UI.paint(details,"ghost")
	caption("MAPA",Vector2(28,462),menu_left)
	map_row.append(field("Semente",Vector2(28,490),menu_left))
	seed_input=SpinBox.new()
	seed_input.min_value=1
	seed_input.max_value=999999999
	seed_input.value=7319
	seed_input.position=Vector2(28,512)
	seed_input.size=Vector2(150,40)
	menu_left.add_child(seed_input)
	var random_map:=button("Sortear",func(): seed_input.value=randi_range(1,999999999),menu_left,Vector2(96,40))
	random_map.position=Vector2(186,512)
	map_row.append(field("Terreno",Vector2(292,490),menu_left))
	map_choice=option(Vector2(292,512),["Costa clássica","Continente com lagos","Arquipélago","Continentes","Mundo · geografia simplificada"],menu_left)
	map_choice.select(1)
	map_choice.size=Vector2(180,40)
	map_row.append(field("Tamanho",Vector2(482,490),menu_left))
	size_choice=option(Vector2(482,512),["Normal","Grande · 1,5×","Enorme · 2×"],menu_left)
	size_choice.size=Vector2(110,40)
	size_choice.select(1)
	map_row.append_array([seed_input,random_map,map_choice,size_choice])
	map_choice.tooltip_text="Ilhas e continentes exigem navegação. A era final mínima será a Idade da Pedra, que libera transportes."
	# Atalhos discretos no canto: antes só havia Manual, e nenhuma forma de sair em tela cheia.
	var corner:=1368.0
	for entry in [["Sair",request_quit],["Opções",func(): open_atlas("options")],["Manual",func(): open_atlas("help")]]:
		var shortcut:=button(entry[0],entry[1],menu,Vector2(112,38))
		corner-=112
		shortcut.position=Vector2(corner,62)
		corner-=8
		UI.paint(shortcut,"ghost")
	# Rodapé: versão instalada e, se houver, a versão mais nova publicada. O clique abre a página de download.
	version_label.hide()
	version_button=button("Versão "+current_version(),func(): OS.shell_open(DOWNLOAD_PAGE),menu,Vector2(380,34))
	version_button.position=Vector2(66,856)
	version_button.alignment=HORIZONTAL_ALIGNMENT_LEFT
	version_button.add_theme_font_size_override("font_size",13)
	version_button.tooltip_text="Abre a página de download do Horizontes no navegador."
	UI.paint(version_button,"tab")
	check_latest_version()
	for choice in [civ_choice,first_choice,last_choice]:
		choice.clip_text=true
		choice.item_selected.connect(func(_index): choice.tooltip_text=choice.get_item_text(choice.selected))

func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version","0.8"))

static func version_newer(candidate: String,installed: String) -> bool:
	var a:=candidate.split(".")
	var b:=installed.split(".")
	for i in range(maxi(a.size(),b.size())):
		var x:=int(a[i]) if i<a.size() else 0
		var y:=int(b[i]) if i<b.size() else 0
		if x!=y: return x>y
	return false

## Pergunta ao GitHub qual foi a última versão publicada. Sem internet o jogo segue normal:
## o rodapé só deixa de dizer se há novidade. Testes e servidores sem tela não consultam nada.
func check_latest_version(force: bool=false) -> void:
	if not force and (silent_test or DisplayServer.get_name()=="headless"): return
	version_button.text="Versão %s  ·  conferindo atualizações…"%current_version()
	var request:=HTTPRequest.new()
	request.timeout=8
	add_child(request)
	request.request_completed.connect(func(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray):
		request.queue_free()
		var data=JSON.parse_string(body.get_string_from_utf8()) if result==HTTPRequest.RESULT_SUCCESS and code==200 else null
		show_latest_version(str(data.get("tag_name","")) if data is Dictionary else ""))
	if request.request(VERSION_API,["User-Agent: Horizontes","Accept: application/vnd.github+json"])!=OK:
		request.queue_free()
		show_latest_version("")

func show_latest_version(tag: String) -> void:
	var latest:=tag.trim_prefix("v")
	if latest=="":
		version_button.text="Versão %s  ·  ver página de download"%current_version()
		UI.paint(version_button,"tab")
	elif version_newer(latest,current_version()):
		version_button.text="Nova versão %s disponível  ·  baixar  →"%latest
		UI.paint(version_button,"accent")
	else:
		version_button.text="Versão %s  ·  é a mais recente"%current_version()
		UI.paint(version_button,"tab")

func selected_traditions() -> Array:
	return custom_traits

func match_settings() -> Dictionary:
	var settings:=super.match_settings()
	settings.merge({"difficulty":["easy","normal","hard"][difficulty_choice.selected] if difficulty_choice!=null else "normal","seed":int(seed_input.value) if seed_input!=null else 7319,"wonder_victory":wonder_choice.button_pressed if wonder_choice!=null else false})
	settings.map_kind=["coast","lakes","islands","continents","earth"][map_choice.selected] if map_choice!=null else "coast"
	settings.map_scale=[1.0,1.5,2.0][size_choice.selected] if size_choice!=null else 1.0
	if settings.map_kind in ["islands","continents","earth"] and settings.last<1:
		settings.last=1
		last_choice.select(1)
	return settings

func host_room() -> void:
	network.local_traditions=custom_traits
	network.local_team=team_choice.selected
	super.host_room()

func join_room() -> void:
	network.local_traditions=custom_traits
	network.local_team=team_choice.selected
	super.join_room()

func refresh_lobby() -> void:
	super.refresh_lobby()
	if network.active and map_choice!=null and size_choice!=null:
		map_choice.select(["coast","lakes","islands","continents","earth"].find(network.settings.get("map_kind","coast")))
		size_choice.select([1.0,1.5,2.0].find(float(network.settings.get("map_scale",1.0))))
	for choice in [team_choice,difficulty_choice,seed_input,wonder_choice,map_choice,size_choice]:
		if choice==null: continue
		if choice is SpinBox: choice.editable=not network.active
		else: choice.disabled=network.active

func begin_game() -> void:
	network.close()
	var civ:=selected_civilization()
	var slots: Array=[{"type":"human","civilization":civ,"name":name_input.text,"traditions":custom_traits,"team":team_choice.selected}]
	var settings:=match_settings()
	for i in range(ai_choice.selected+1):
		var team:=0 if team_choice.selected==0 else (2 if team_choice.selected==1 else 1)
		slots.append({"type":"ai","civilization":sim.ai_civilization(i,int(settings.seed)),"name":"IA %d"%(i+1),"team":team})
	sim.configure(settings)
	sim.start(civ,settings.limit,settings.first,settings.last,settings.mode,slots)
	enter_world()

func enter_world() -> void:
	simulation_clock=0
	groups.clear()
	wall_start=Vector2.INF
	if help_panel!=null: help_panel.hide()
	if atlas!=null: atlas.hide()
	super.enter_world()
	view.smooth_local=true

func name_for(e: Dictionary) -> String:
	if e.kind=="town" and e.get("city_rank",0)>=2: return "Capital"
	return super.name_for(e)

func build_atlas() -> void:
	atlas=panel(Rect2(0,0,1440,900),UI.NIGHT)
	UI.add_backdrop(atlas,false)
	atlas_title=label("Evoluções",Vector2(72,38),34,INK,atlas)
	var close_button:=button("Voltar  [Esc]",close_atlas,atlas,Vector2(176,40))
	close_button.position=Vector2(1192,42)
	UI.paint(close_button,"ghost")
	var tabs: Array=[["Eras","eras"],["Civilizações","civilizations"],["Diplomacia","diplomacy"],["Como jogar","help"],["Opções","options"]]
	inset(Rect2(72,100,764,48),atlas)
	for i in range(tabs.size()):
		var id: String=tabs[i][1]
		var tab:=button(tabs[i][0],func(): open_atlas(id),atlas,Vector2(148,40))
		tab.position=Vector2(76+i*152,104)
		atlas_tabs[id]=tab
	# A lista lateral só existe em Eras e Civilizações; nas outras abas o texto usa a largura toda.
	var frame:=Control.new()
	frame.position=Vector2(72,168)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	atlas.add_child(frame)
	atlas_nav_card=panel(Rect2(0,0,300,686),UI.GLASS,frame)
	var navigation:=ScrollContainer.new()
	navigation.position=Vector2(12,12)
	navigation.size=Vector2(276,662)
	navigation.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	atlas_nav_card.add_child(navigation)
	atlas_nav=VBoxContainer.new()
	atlas_nav.add_theme_constant_override("separation",4)
	navigation.add_child(atlas_nav)
	atlas_body_card=panel(Rect2(320,0,976,686),UI.GLASS,frame)
	atlas_scroll=ScrollContainer.new()
	atlas_scroll.position=Vector2(28,22)
	atlas_scroll.size=Vector2(936,642)
	atlas_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	atlas_body_card.add_child(atlas_scroll)
	atlas_body=VBoxContainer.new()
	atlas_body.custom_minimum_size.x=900
	atlas_body.add_theme_constant_override("separation",14)
	atlas_scroll.add_child(atlas_body)
	atlas.hide()

func prose(text: String,font_size: int=17,color: Color=INK,parent: Node=null) -> Label:
	var item:=Label.new()
	item.text=text
	item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	item.custom_minimum_size.x=890
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",color)
	if font_size>=20: item.add_theme_font_override("font",UI.font("display"))
	(parent if parent!=null else atlas_body).add_child(item)
	return item

## Destaca na lista lateral o item que está aberto.
func mark_nav(active: int) -> void:
	for index in range(atlas_nav.get_child_count()):
		var item=atlas_nav.get_child(index)
		if item is Button: UI.paint(item,"list_active" if index==active else "list")

func open_atlas(section: String) -> void:
	if atlas==null: return
	if not atlas.visible:
		previous_pause=paused
		if playing and not network.active: paused=true
		atlas_era=sim.players[0].era
	build_kind=""
	order_mode=""
	dragging=false
	middle_drag=false
	atlas_page=section
	atlas.show()
	for child in atlas_nav.get_children(): child.free()
	for child in atlas_body.get_children(): child.free()
	atlas_title.text={"eras":"Árvore de evolução","civilizations":"Escolha o jeito de desenvolver seu povo","diplomacy":"Diplomacia e tributos","help":"Manual do Horizontes","options":"Opções do jogo"}[section]
	for id in atlas_tabs: UI.paint(atlas_tabs[id],"tab_active" if id==section else "tab")
	var listed: bool=section in ["eras","civilizations"]
	atlas_nav_card.visible=listed
	atlas_body_card.position.x=320 if listed else 0
	atlas_body_card.size.x=976 if listed else 1296
	atlas_scroll.size.x=atlas_body_card.size.x-40
	match section:
		"eras":
			for era in range(sim.eras.size()):
				var b:=button("%02d  %s"%[era+1,sim.eras[era].name],func(): atlas_era=era; show_era(),atlas_nav,Vector2(264,40))
				b.add_theme_font_size_override("font_size",13)
				b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			show_era()
		"civilizations":
			for id in sim.civilizations:
				var b:=button(sim.civilizations[id].name,func(): show_civilization(id),atlas_nav,Vector2(264,40))
				b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			show_civilization(selected_civilization())
		"diplomacy": show_diplomacy()
		"help": show_help()
		"options": show_options()

func close_atlas() -> void:
	atlas.hide()
	paused=previous_pause

func roster_card(kind: String,is_building: bool,subtitle: String="") -> void:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	atlas_body.add_child(row)
	var portrait:=TextureRect.new()
	portrait.custom_minimum_size=Vector2(96,80)
	portrait.texture=view.thumbnail(kind,atlas_era,is_building)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var d: Dictionary=sim.buildings[kind] if is_building else sim.units[kind]
	var description:=VBoxContainer.new()
	row.add_child(description)
	var title:=prose(d.name,19,INK,description)
	title.add_theme_font_override("font",UI.font("strong"))
	title.custom_minimum_size.x=760
	var detail:=prose(subtitle+"\n"+price_text(sim.cost(kind,0))+" · "+str(int(d.get("build_time",d.get("production_time",0))))+" s",14,MUTED,description)
	detail.custom_minimum_size.x=760

func show_era() -> void:
	for child in atlas_body.get_children(): child.free()
	mark_nav(atlas_era)
	var epoch: Dictionary=sim.eras[atlas_era]
	prose(epoch.name,30)
	prose(epoch.theme,20,Color("bdc891"))
	var status: String="Era atual" if atlas_era==sim.players[0].era else ("Era já alcançada" if atlas_era<sim.players[0].era else "Era futura")
	prose(status+" · Resistência base dos edifícios: ×%.2f"%epoch.building_strength,15,MUTED)
	if atlas_era>0: prose("Avanço: "+price_text(sim.scaled_cost(epoch.cost,sim.modes[sim.mode].advance_cost))+" · "+str(int(epoch.time))+" s de base. Requer uma cidade e dois tipos de edifícios relevantes.",16)
	prose("Ao avançar, suas construções e trabalhadores mudam de aparência. Modernizar soldados exige uma pesquisa na construção que produz sua linha; ela atualiza todas as unidades existentes e futuras e conserva as melhorias de atributos.",16,MUTED)
	var new_buildings: Array=sim.buildings.keys().filter(func(kind): return sim.buildings[kind].era==atlas_era and not sim.buildings[kind].get("space_only",false))
	if not new_buildings.is_empty():
		prose("Novas construções",23)
		for kind in new_buildings: roster_card(kind,true,sim.buildings[kind].get("description",""))
	prose("Unidades e modernizações",23)
	for line in sim.unit_lines:
		for kind in sim.unit_lines[line].units:
			if sim.units[kind].era!=atlas_era: continue
			var index: int=sim.unit_lines[line].units.find(kind)
			var subtitle: String="Produzido em: "+sim.buildings[sim.unit_lines[line].building].name
			if index>0: subtitle+=" · Pesquisa substitui: "+sim.units[sim.unit_lines[line].units[index-1]].name
			else: subtitle+=" · Nova linha"
			roster_card(kind,false,subtitle)
	var techs: Array=sim.technologies.keys().filter(func(id): return sim.technologies[id].era==atlas_era)
	if not techs.is_empty():
		prose("Pesquisas disponíveis",23)
		for id in techs:
			var tech: Dictionary=sim.technologies[id]
			prose(tech.name+" · "+sim.buildings[tech.building].name+"\n"+technology_text(id)+"\n"+price_text(tech.cost),16)
	var retired: Array=sim.unit_lines.keys().filter(func(id): return sim.unit_lines[id].retire_era==atlas_era)
	if not retired.is_empty(): prose("Deixam de ser recrutadas: "+", ".join(retired.map(func(id): return sim.unit_lines[id].name))+". As unidades que você já tem continuam em campo.",16,Color("d8b987"))

func effect_text(effects: Array) -> String:
	var names: Dictionary={"gather":"coleta","carry":"carga","hp":"vida","damage":"ataque","received_damage":"dano recebido","production_speed":"velocidade de produção","research_speed":"velocidade de pesquisa","build_speed":"velocidade de construção","speed":"velocidade","vision":"visão","healing":"cura","range":"alcance","mission":"autonomia","cost":"custo","conversion_resistance":"resistência a conversão","sonar":"sonar"}
	var parts: Array[String]=[]
	var tags: Dictionary={"worker":"trabalhadores","infantry":"infantaria","ranged_infantry":"infantaria de tiro","melee":"infantaria de choque","spear":"infantaria de haste","cavalry":"cavalaria","ship":"navios","tank":"blindados","machine":"máquinas","aircraft":"aeronaves","siege":"unidades de cerco","artillery":"artilharia","fortification":"fortificações","building":"construções","support":"especialistas","light_vehicle":"veículos leves","line_mounted_ranged":"cavalaria de tiro"}
	for effect in effects:
		parts.append(("%+.0f%% "%((effect.multiplier-1)*100))+names.get(effect.stat,effect.stat)+(": "+{"farm":"fazendas","fish":"pesca"}.get(effect.resource,effect.resource) if effect.has("resource") else "")+(" · "+tags.get(effect.tag,effect.tag) if effect.has("tag") else ""))
	return "; ".join(parts)

func technology_text(id: String) -> String:
	if id=="energy_shields": return "Libera o escudo de área dos robôs de apoio. Ele consome energia e reduz o dano recebido pelos aliados próximos durante 12 segundos."
	if id=="conversion_buildings": return "Permite converter edifícios militares e econômicos. Cidades, assentamentos e monumentos não podem ser convertidos."
	return effect_text(sim.technologies[id].effects)

func show_civilization(id: String) -> void:
	for child in atlas_body.get_children(): child.free()
	mark_nav(sim.civilizations.keys().find(id))
	var civ: Dictionary=sim.civilizations[id]
	prose(civ.name,30)
	prose(civ.get("description","Uma civilização com características próprias."),18)
	prose("Todos compartilham a árvore de unidades e construções. Os bônus mudam prioridades, custos e desempenho. Sua economia, composição de tropas e decisões continuam determinantes.",17,MUTED)
	prose(effect_text(civ.bonuses) if not civ.bonuses.is_empty() else "Sem modificadores fixos.",19,Color("bdc891"))
	if id=="custom":
		prose("Escolha duas tradições diferentes. Os bônus valem durante toda a partida.",17)
		for index in range(2):
			var choice:=OptionButton.new()
			for key in sim.traditions: choice.add_item(sim.traditions[key].name)
			choice.select(sim.traditions.keys().find(custom_traits[index]))
			choice.disabled=playing or network.active
			choice.custom_minimum_size=Vector2(340,42)
			choice.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
			choice.item_selected.connect(func(value):
				custom_traits[index]=sim.traditions.keys()[value]
				custom_traits=sim.valid_traditions(custom_traits)
				show_civilization("custom"))
			atlas_body.add_child(choice)
		for tradition_id in custom_traits: prose(effect_text(sim.traditions[tradition_id].effects),17)
	if not playing:
		var choose:=button("Jogar com esta civilização",func(): civ_choice.select(sim.civilizations.keys().find(id)); close_atlas(),atlas_body,Vector2(340,46))
		choose.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		UI.paint(choose,"primary")
		choose.disabled=network.active

func show_diplomacy() -> void:
	prose("Ofereça uma aliança ou envie recursos",27)
	prose("Uma aliança entra em vigor quando os dois lados concordam e compartilha a visão. Equipes escolhidas no início são fixas. A partida continua em tempo real quando você está conectado.",17,MUTED)
	if not playing:
		prose("Comece uma partida para negociar com os participantes.",19)
		return
	for side in range(1,sim.players.size()):
		var p: Dictionary=sim.players[side]
		prose(p.name+" · "+sim.civilizations[p.civilization].name+" · "+("Eliminado" if p.eliminated else ("Aliado" if sim.is_allied(0,side) else "Adversário")),22)
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		atlas_body.add_child(row)
		var alliance:=button("Declarar hostilidade" if sim.is_allied(0,side) else "Oferecer aliança",func(): sim.set_relation(0,side,"enemy" if sim.is_allied(0,side) else "ally"); open_atlas("diplomacy"),row,Vector2(220,40))
		alliance.disabled=p.eliminated or sim.players[0].team>0 or local_finished()
		var resource:=OptionButton.new()
		for key in sim.rules.resources: resource.add_item(key.capitalize())
		row.add_child(resource)
		var amount:=SpinBox.new()
		amount.min_value=10
		amount.max_value=10000
		amount.step=10
		amount.value=100
		row.add_child(amount)
		var send:=button("Enviar tributo",func(): sim.tribute(0,side,sim.rules.resources[resource.selected],amount.value),row,Vector2(180,40))
		send.disabled=p.eliminated or local_finished()

func show_help() -> void:
	prose("Da primeira cabana à nanotecnologia",28)
	for section in [
		["1. Comece pela comida","Selecione seu trabalhador e clique com o botão direito nas frutas. Ele coleta, enche a carga e entrega na cabana. Com 45 comida, selecione a cabana e crie outro trabalhador. Reparta as pessoas entre comida, madeira, pedra, ouro e ferro."],
		["2. Construa e se defenda","Selecione um trabalhador e abra Construir. Quartéis, campos de tiro e templos abrem novas funções. Casas aumentam a moral perto de cidades; não ampliam o limite de população. Arraste com o botão esquerdo para selecionar um grupo. Botão direito ordena coleta, movimento ou ataque conforme o alvo."],
		["3. Evolua e modernize","Na cidade, abra Pesquisas e evolução. São necessários dois tipos de edifícios relevantes. O avanço atualiza construções e desbloqueia conteúdo. No edifício militar, pesquise a modernização de cada linha. As melhorias de atributos também valem para tropas existentes e continuam nos sucessores."],
		["4. Expanda sua economia","Construa fazendas e celeiros a partir do Cobre. Um trabalhador por fazenda produz comida renovável. Assentamentos recebem qualquer recurso; quatro trabalhadores permanentes os promovem a cidades. Mais sete promovem a capital. A cabana inicial precisa de sete. Trabalhadores permanentes saem da população e aumentam a entrega de recursos."],
		["5. Apoio e fortalezas","Médicos curam; sacerdotes convertem; oráculos criam calamidades; robôs de apoio projetam escudos. As habilidades usam energia que se recupera. Templos protegem seu entorno de calamidades. Hospitais curam unidades; portos reparam navios; aeroportos recebem aeronaves. Portões abertos deixam qualquer lado passar."],
		["6. Comande seu exército","A: atacar ao mover. P: patrulhar. E: escoltar. X: explorar. Ctrl + 1 a 9: salvar grupo; número: selecionar; pressione de novo para centralizar. Em edifícios, botão direito define o ponto de reunião. Filas podem ser canceladas, devolvendo a parte não concluída. Delete abre a confirmação para dispensar a seleção."],
		["7. Partidas e salvamentos","T abre as eras; D abre a diplomacia; H volta à cidade. Setas ou arraste com o botão do meio movem a câmera; a roda aproxima. O mouse sobre o painel não movimenta a visão. F5 salva e F9 carrega partidas individuais. Espaço pausa; Esc abre o menu. Em partidas com amigos o mundo continua em tempo real."],
		["8. Conquiste a vitória","Elimine as cidades e assentamentos adversários ou mantenha um monumento por seis minutos, se essa regra foi ativada. Aliados sobreviventes podem vencer juntos. Perder todas as cidades e assentamentos elimina sua civilização e abre a tela de resultado."]]:
		prose(section[0],22)
		prose(section[1],17,MUTED)

func change_page(value: String) -> void:
	page=value
	action_signature=""

func action_button(text: String,callback: Callable,price: Dictionary={}) -> Button:
	var b:=button(text,callback,actions,Vector2(214,44))
	if not price.is_empty():
		b.set_meta("price",price)
		b.tooltip_text=text+"\nCusto: "+price_text(price)
	return b

func refresh_actions(e: Dictionary) -> void:
	for child in actions.get_children(): child.free()
	if local_finished(): return
	if e.is_empty():
		action_button("Selecionar trabalhador",select_worker)
		action_button("Sua cidade  [H]",go_home)
		action_button("Ajuda rápida  [F1]",toggle_help)
		return
	if e.owner!=0: return
	if build_kind!="":
		action_button("Cancelar colocação  [Esc]",func(): build_kind=""; wall_start=Vector2.INF; change_page("main"))
		action_button("Trocar construção  →",func(): build_kind=""; wall_start=Vector2.INF; change_page("build"))
		return
	if page!="main": action_button("← Voltar",func(): change_page("main"))
	if e.building:
		if page=="queue":
			for i in range(e.tasks.size()):
				var job: Dictionary=e.tasks[i]
				var b:=action_button("Cancelar %d: %s"%[i+1,task_name(job)],func(): sim.cancel_task(e.id,i); action_signature="")
				b.tooltip_text="Devolve os recursos correspondentes à parte não concluída."
			return
		if page=="attributes":
			for stat in sim.rules.improvements:
				var unit: String=sim.current_unit(0,improvement_line)
				if unit=="": continue
				if stat=="mission" and sim.units[unit].domain!="air": continue
				if stat=="range" and sim.units[unit].range<50: continue
				var level: int=sim.players[0].improvements.get(improvement_line,{}).get(stat,0)
				var price: Dictionary=sim.scaled_cost(sim.cost(unit,0),(1.6+level*1.3)*(1+sim.players[0].era*.06)*sim.modes[sim.mode].research_cost)
				var b:=action_button(sim.rules.improvements[stat].name+"  %d / 3\n%d / 8 pontos usados"%[level,sim.improvement_used(0,improvement_line)],func(): sim.improve_line(e.id,improvement_line,stat); action_signature="",price)
				b.set_meta("locked",level>=3 or sim.improvement_used(0,improvement_line)+sim.rules.improvements[stat].step>8)
				b.tooltip_text+="\nCada melhoria usa %d pontos e permanece após modernizar a linha."%sim.rules.improvements[stat].step
			return
		if page=="research":
			if e.kind=="town" and sim.players[0].era<sim.end_era:
				var epoch: Dictionary=sim.eras[sim.players[0].era+1]
				var b:=action_button("Avançar para\n"+epoch.name,func(): sim.advance_era(0); action_signature="",sim.scaled_cost(epoch.cost,sim.modes[sim.mode].advance_cost))
				b.set_meta("locked",sim.advance_reason(0)!="")
				b.tooltip_text+="\n"+sim.advance_reason(0)
			for upgrade in sim.upgrade_options(e):
				var b:=action_button("Modernizar linha\n"+sim.units[upgrade.target].name,func(): sim.research_upgrade(e.id,upgrade.line); action_signature="",sim.line_upgrade_cost(0,upgrade.line,upgrade.target))
				b.icon=view.thumbnail(upgrade.target,sim.players[0].era,false)
				b.expand_icon=true
				b.add_theme_constant_override("icon_max_width",36)
				b.tooltip_text+="\nAtualiza todas as unidades da linha, preservando suas melhorias."
			for id in sim.available_techs(e):
				var tech: Dictionary=sim.technologies[id]
				var b:=action_button(tech.name,func(): sim.research(e.id,id); action_signature="",sim.scaled_cost(tech.cost,sim.modes[sim.mode].research_cost))
				b.tooltip_text+="\n"+technology_text(id)
			for line in sim.unit_lines:
				if sim.unit_lines[line].building==e.kind and sim.current_unit(0,line)!="" and sim.players[0].era<sim.unit_lines[line].retire_era:
					action_button("Melhorar atributos\n"+sim.unit_lines[line].name,func(): improvement_line=line; change_page("attributes"))
			return
		if page=="main" and e.kind!="town":
			if not sim.available_units(e).is_empty(): action_button("Criar unidades  →",func(): change_page("recruit"))
			action_button("Pesquisas e evolução  →",func(): change_page("research"))
			action_button("Mais  →",func(): change_page("more"))
			return
		if page in ["main","recruit"]:
			for kind in sim.available_units(e):
				var b:=action_button(("Criar trabalhador" if kind=="worker" else sim.units[kind].name)+"\n"+price_text(sim.cost(kind,0)),func(): sim.enqueue(e.id,kind); action_signature="",sim.cost(kind,0))
				b.set_meta("population",sim.units[kind].population)
				set_action_image(b,kind,false)
			if page=="main":
				action_button("Pesquisas e evolução  →",func(): change_page("research"))
				action_button("Mais  →",func(): change_page("more"))
			return
		if not e.tasks.is_empty(): action_button("Fila: %d ordens  →"%e.tasks.size(),func(): change_page("queue"))
		if not sim.buildings[e.kind].production.is_empty(): action_button("Ponto de reunião",func(): order_mode="rally")
		if e.kind in ["town","settlement"] and e.city_rank<2:
			var b:=action_button("Receber trabalhador\nAmpliar cidade",func(): staff_city=e.id; order_mode="assign_staff")
			b.tooltip_text="Escolha uma pessoa para permanecer na cidade. Ela sai da população e aumenta a entrega de recursos."
		if e.kind=="gate": action_button("Fechar portão" if e.gate_open else "Abrir portão",func(): sim.toggle_gate(e.id); action_signature="")
		if sim.definition(e).has("transport_capacity"): action_button("Retirar guarnição",func(): sim.unload(e.id))
	elif e.kind=="worker":
		if page=="build":
			for kind in sim.available_buildings(0):
				var b:=action_button(sim.buildings[kind].name+"\n"+price_text(sim.cost(kind,0)),func(): build_kind=kind; wall_start=Vector2.INF,sim.cost(kind,0))
				set_action_image(b,kind,true)
				b.tooltip_text+="\n"+sim.buildings[kind].description
		elif page=="more":
			action_button("Reparar",func(): order_mode="repair"; change_page("main"))
			action_button("Fixar na cidade",func(): order_mode="staff"; change_page("main"))
			action_button("Selecionar cidade  [H]",go_home)
		else:
			action_button("Construir  →",func(): change_page("build"))
			action_button("Parar",func(): sim.command(selected,"idle"))
			action_button("Mais  →",func(): change_page("more"))
	else:
		if page=="main":
			action_button("Atacar ao mover  [A]",func(): order_mode="attack_move")
			action_button("Parar",func(): sim.command(selected,"idle"))
			action_button("Mais  →",func(): change_page("more"))
			return
		super.refresh_actions(e)
		for ability in sim.definition(e).get("abilities",[]):
			var text: String={"heal":"Curar aliado","convert":"Converter inimigo","calamity":"Provocar calamidade","shield":"Projetar escudo"}.get(ability,ability)
			action_button(text,func():
				if ability=="shield": sim.command(selected,"shield",-1,e.pos)
				else: order_mode=ability)

func task_name(job: Dictionary) -> String:
	match job.type:
		"recipe": return sim.Catalog.RECIPES[job.id].name
		"unit": return sim.units[job.id].name
		"tech": return sim.technologies[job.id].name
		"upgrade": return sim.units[job.target].name
		"improve": return sim.rules.improvements[job.stat].name+" · "+sim.unit_lines[job.id].name
		"advance": return sim.eras[int(job.id)].name
	return ""

func refresh_ui() -> void:
	var e: Dictionary=sim.find_entity(selected[0]) if not selected.is_empty() else {}
	# Pending and completed research both change which commands remain valid.
	var extra: String=str([sim.players[0].get("line_levels",{}),sim.players[0].get("improvements",{}),sim.entities.filter(func(b): return b.owner==0 and b.building).map(func(b): return [b.id,b.kind,b.tasks.map(func(job): return [job.type,job.id]),b.gate_open]),improvement_line])
	if get_meta("epoch_actions","")!=extra:
		set_meta("epoch_actions",extra)
		action_signature=""
	super.refresh_ui()
	guide_panel.visible=playing and not local_finished() and preferences.hints
	if not e.is_empty() and e.kind=="worker" and e.action!="idle" and e.get("blocked","")!="":
		selection_label.text="Vida: %d / %d\nCaminho bloqueado · consulte Ajuda"%[e.hp,e.max_hp]
		selection_label.tooltip_text=e.blocked
	if idle_button!=null:
		idle_button.visible=playing and not local_finished()
		var count: int=sim.idle_workers().size()
		idle_button.text="Ociosos: %d  [I]"%count
		idle_button.disabled=count==0
	if playing and local_finished():
		result_title.text="Vitória!" if sim.players[0].get("victorious",false) else ("Empate" if sim.winner==-2 else "Sua civilização caiu")
		var stats: Dictionary=sim.players[0].stats
		result_text.text=("Seu lado venceu a partida." if sim.players[0].get("victorious",false) else "Seu povo perdeu suas cidades e assentamentos.")+"\nTempo: %02d:%02d · Era %d\nRecursos coletados: %d\nCriados: %d · Perdidos: %d · Abates: %d"%[int(sim.elapsed)/60,int(sim.elapsed)%60,sim.players[0].era+1,stats.gathered,stats.created,stats.lost,stats.kills]
	if not e.is_empty() and e.building and e.construction>=1:
		selection_label.text="Vida: %d / %d"%[e.hp,e.max_hp]
		if not e.tasks.is_empty():
			var job: Dictionary=e.tasks[0]
			selection_label.text+="\n"+task_name(job).left(31)+"\n%ds · %d ordens na fila"%[ceili(job.remaining),e.tasks.size()]
			progress.value=100*(1-job.remaining/job.total)
		elif e.kind in ["town","settlement"]:
			selection_label.text+="\nPermanentes: %d · Entregas +%.0f%%"%[e.staff,e.staff*sim.rules.city.staff_bonus*100]
		elif e.kind=="gate": selection_label.text+="\nAberto: todos podem passar" if e.gate_open else "\nFechado: passagem bloqueada"
	elif not e.is_empty() and sim.definition(e).get("power_max",0)>0:
		selection_label.text="Vida: %d / %d\nEnergia: %d / %d\n%s"%[e.hp,e.max_hp,e.power,sim.definition(e).power_max,{"heal":"Curando","convert":"Convertendo: %.0f%%"%(e.conversion/sim.rules.special.convert_seconds*100),"calamity":"Preparando calamidade","idle":"Aguardando sua ordem"}.get(e.action,"Em missão")]
	for child in actions.get_children():
		if child is Button and child.get_meta("locked",false): child.disabled=true
	if order_mode!="": status_label.text={"repair":"Clique em uma construção ou máquina aliada para reparar.","staff":"Escolha a cidade que receberá trabalhadores permanentes.","assign_staff":"Clique em um trabalhador para fixá-lo nesta cidade.","rally":"Clique no destino dos novos recrutas ou em um recurso.","heal":"Clique em uma unidade aliada ferida.","convert":"Clique em uma unidade inimiga para convertê-la.","calamity":"Escolha uma área visível para provocar a calamidade."}.get(order_mode,"Escolha o alvo ou destino. Esc cancela.")
	if build_kind=="wall": status_label.text="Muralha: clique e arraste entre as duas extremidades. Botão direito cancela."
	# Keep the selection readable; full details remain available on hover.
	selection_panel.tooltip_text=title_label.text+"\n"+selection_label.text
	if not e.is_empty() and not e.building and e.kind=="worker":
		selection_label.text=("Caminho bloqueado · Ajuda [F1]" if e.get("blocked","")!="" and e.action!="idle" else {"idle":"Sem tarefa · clique em um recurso", "gather":"Coletando recursos", "deposit":"Entregando recursos", "build":"Construindo", "move":"Caminhando"}.get(e.action,"Em missão"))+"\nVida %d/%d · Carga %d"%[e.hp,e.max_hp,e.cargo]
	elif not e.is_empty() and e.building and not e.tasks.is_empty():
		selection_label.text=task_name(e.tasks[0])+"\n%ds · %d na fila · Vida %d/%d"%[ceili(e.tasks[0].remaining),e.tasks.size(),e.hp,e.max_hp]
	else: selection_label.text="\n".join(selection_label.text.split("\n").slice(0,2))
	var portrait_key: String="" if e.is_empty() else "%s/%d"%[e.kind,e.get("visual_era",sim.players[0].era)]
	if portrait_key!=portrait_signature:
		portrait_signature=portrait_key
		selection_portrait.texture=null if e.is_empty() else view.thumbnail(e.kind,e.get("visual_era",sim.players[0].era),e.building)
	progress.visible=progress.value>0
	if status_label.text!=notification_text:
		notification_text=status_label.text
		notification_until=Time.get_ticks_msec()+8000
	status_label.visible=playing and (build_kind!="" or order_mode!="" or paused or Time.get_ticks_msec()<notification_until)
	layout_hud()

func right_order(screen: Vector2) -> void:
	if build_kind!="" or order_mode!="":
		wall_start=Vector2.INF
		super.right_order(screen)
		return
	var target:=entity_at(screen)
	var point: Vector2=view.screen_to_world(screen)
	var deposit:=deposit_at(screen)
	var first: Dictionary=sim.find_entity(selected[0]) if not selected.is_empty() else {}
	if first.is_empty(): return
	if first.building:
		sim.set_rally(first.id,point,deposit.get("id",-1))
		view.show_marker(point)
		return
	if not target.is_empty() and target.owner==0 and target.kind=="farm" and target.construction>=1:
		sim.command(selected,"gather",target.id)
		return
	if not target.is_empty() and sim.is_allied(0,target.owner):
		if target.kind=="settlement" and first.kind=="worker" and target.construction>=1:
			sim.command(selected,"staff",target.id)
			return
		if target.hp<target.max_hp and target.construction>=1:
			if first.kind=="worker" and target.building:
				sim.command(selected,"repair",target.id)
				return
			if "heal" in sim.definition(first).get("abilities",[]):
				sim.command(selected,"heal",target.id)
				return
		if target.owner!=0:
			sim.command(selected,"move",-1,point)
			return
	elif not target.is_empty() and "convert" in sim.definition(first).get("abilities",[]):
		sim.command(selected,"convert",target.id)
		return
	super.right_order(screen)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion: mouse=event.position
	if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT and wall_start.is_finite() and (not world_hit(event.position) or get_viewport().gui_get_hovered_control()!=null):
		wall_start=Vector2.INF
		current_wall_plan={}
	if atlas!=null and atlas.visible:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			close_atlas()
			get_viewport().set_input_as_handled()
		return
	if delete_dialog!=null and delete_dialog.visible: return
	super._input(event)

func _unhandled_input(event: InputEvent) -> void:
	if atlas!=null and atlas.visible: return
	if playing and not local_finished() and not pause_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_I:
				select_idle(event.shift_pressed)
				return
			if event.keycode==KEY_F1:
				toggle_help()
				return
			if event.keycode==KEY_ESCAPE:
				wall_start=Vector2.INF
				if help_panel.visible:
					help_panel.hide()
					return
			if event.keycode==KEY_T:
				open_atlas("eras")
				return
			if event.keycode==KEY_D:
				open_atlas("diplomacy")
				return
			if event.keycode==KEY_DELETE and not selected.is_empty():
				delete_dialog.popup_centered(Vector2i(480,160))
				return
			if event.keycode>=KEY_1 and event.keycode<=KEY_9:
				var index: int=event.keycode-KEY_1
				if event.ctrl_pressed: groups[index]=selected.duplicate()
				elif groups.has(index):
					var alive: Array=groups[index].filter(func(id): return not sim.find_entity(id).is_empty() and sim.find_entity(id).owner==0)
					selected=alive
					if last_group==index and Time.get_ticks_msec()-last_group_time<500 and not selected.is_empty(): view.focus=sim.find_entity(selected[0]).pos
					last_group=index
					last_group_time=Time.get_ticks_msec()
					change_page("main")
				return
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if build_kind=="wall":
				if event.pressed and world_hit(event.position): wall_start=view.screen_to_world(event.position)
				elif not event.pressed and wall_start.is_finite():
					if world_hit(event.position) and not selected.is_empty(): sim.build_wall(wall_start,view.screen_to_world(event.position),selected[0])
					wall_start=Vector2.INF
				return
			if event.pressed and world_hit(event.position) and order_mode in ["repair","staff","heal","convert","calamity","rally","assign_staff"]:
				var target:=entity_at(event.position)
				var point: Vector2=view.screen_to_world(event.position)
				if order_mode=="assign_staff":
					if not target.is_empty() and target.owner==0 and target.kind=="worker": sim.command([target.id],"staff",staff_city)
				elif order_mode=="rally" and not selected.is_empty():
					sim.set_rally(selected[0],point,deposit_at(event.position).get("id",-1))
				else: sim.command(selected,order_mode,target.get("id",-1),point)
				order_mode=""
				return
	super._unhandled_input(event)

func _process(delta: float) -> void:
	if atlas!=null and atlas.visible:
		# World and networking continue behind menus only in an online match.
		if network.active and network.hosting and playing: advance_simulation(delta)
		view.sync(delta)
		if sound!=null and playing: sound.listen(sim,view.focus,delta)
		return
	super._process(delta)
	wall_preview_clock-=delta
	if wall_preview_clock<=0:
		wall_preview_clock=.08
		current_wall_plan={}
		if playing and not paused and not pause_panel.visible and not local_finished() and build_kind=="wall" and wall_start.is_finite() and world_hit(mouse) and get_viewport().gui_get_hovered_control()==null:
			current_wall_plan=sim.wall_plan(wall_start,view.screen_to_world(mouse))
		view.show_wall_plan(current_wall_plan)
	if not current_wall_plan.is_empty():
		if view.preview!=null: view.preview.hide()
		status_label.text="%d segmentos · %s · %s"%[current_wall_plan.points.size(),price_text(current_wall_plan.cost),current_wall_plan.reason]
	if sound!=null and playing and not paused: sound.listen(sim,view.focus,delta)
	if not preferences.hints: guide_panel.hide()

func apply_preferences(save: bool=true) -> void:
	if sound!=null: sound.set_volumes(0 if silent_test else preferences.effects,0 if silent_test else preferences.music)
	if view!=null:
		for child in view.get_children():
			if child is DirectionalLight3D: child.shadow_enabled=preferences.shadows
	if not silent_test: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if preferences.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	if save:
		var file:=ConfigFile.new()
		for key in preferences: file.set_value("options",key,preferences[key])
		file.save("user://preferences.cfg")

func show_options() -> void:
	prose("Som e apresentação",28)
	for setting in [["effects","Volume dos efeitos"],["music","Volume da música"]]:
		prose(setting[1],19)
		var slider:=HSlider.new()
		slider.min_value=0
		slider.max_value=1
		slider.step=.05
		slider.value=preferences[setting[0]]
		slider.custom_minimum_size=Vector2(500,30)
		slider.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		slider.value_changed.connect(func(value): preferences[setting[0]]=value; apply_preferences())
		atlas_body.add_child(slider)
	for setting in [["shadows","Sombras · desligue para melhorar o desempenho"],["fullscreen","Tela cheia"],["hints","Mostrar dicas de início de partida"]]:
		var toggle:=CheckButton.new()
		toggle.text=setting[1]
		toggle.custom_minimum_size=Vector2(500,36)
		toggle.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		toggle.focus_mode=Control.FOCUS_NONE
		toggle.button_pressed=preferences[setting[0]]
		toggle.toggled.connect(func(value): preferences[setting[0]]=value; apply_preferences())
		atlas_body.add_child(toggle)
	prose("Seus ajustes são salvos neste computador.",15,MUTED)
	prose("Partida individual",24)
	var save:=button("Salvar partida  [F5]",func(): sim.save_match(); prose(sim.message,16),atlas_body,Vector2(340,42))
	save.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	save.disabled=not playing or network.active or local_finished()
	var load_button:=button("Carregar última partida  [F9]",func():
		if sim.load_match():
			close_atlas()
			enter_world(),atlas_body,Vector2(340,42))
	load_button.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	load_button.disabled=network.active or not FileAccess.file_exists("user://partida.hzn")
