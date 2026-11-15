extends SceneTree
var game
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, description: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+description)
func action(prefix: String) -> Button:
	for child in game.actions.get_children():
		if child is Button and child.text.begins_with(prefix): return child
	return null
func click(pos: Vector2, which: int=MOUSE_BUTTON_LEFT) -> void:
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=pos
		event.button_index=which
		event.pressed=pressed
		root.push_input(event,true)
		await process_frame
func settle() -> void:
	game.refresh_ui()
	await process_frame
	await process_frame
func shot(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run() -> void:
	game=load("res://scripts/epoch_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await process_frame
	game.begin_game()
	game.set_process(false)
	game.sim.ai_clock=100000
	for resolution in [Vector2i(1440,900),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=resolution
		await settle()
		var extent:=root.get_visible_rect().size
		check(absf(extent.x-extent.y*float(resolution.x)/resolution.y)<=1,"Viewport fills aspect ratio within one rounding pixel: "+str(resolution))
		check(game.MAP.end.is_equal_approx(extent),"World reaches window edges")
		check(game.action_panel.get_global_rect().end.x<=extent.x and game.action_panel.get_global_rect().end.y<=extent.y,"Actions stay inside window")
		check(game.MINI.end.y<extent.y,"Minimap stays visible")
		check(not game.selection_panel.get_global_rect().intersects(game.action_panel.get_global_rect()),"Floating panels do not overlap")
		# Barra de comandos única (15/11/2026): o rodapé inteiro pertence à interface; o mapa começa logo acima.
		check(not game.world_hit(Vector2(600,extent.y-25)),"Command bar blocks world clicks along its whole width")
		check(game.world_hit(Vector2(600,extent.y-150)),"World stays playable right above the command bar")
		var worker: Dictionary=game.sim.entities[1]
		game.selected=[worker.id]
		game.change_page("main")
		await settle()
		check(game.actions.get_child_count()==3,"Three worker primary actions")
		check(game.action_panel.size.y==80,"Compact primary commands")
		await shot("ui-"+str(resolution.x))
		var focus: Vector2=game.view.focus
		await click(game.action_panel.get_global_rect().get_center(),MOUSE_BUTTON_RIGHT)
		check(worker.action=="idle" and game.view.focus==focus,"HUD does not command worker or pan")
		await click(action("Mais").get_global_rect().get_center())
		await settle()
		check(action("Reparar")!=null and action("Fixar")!=null,"Secondary worker actions remain accessible")
		await click(action("Reparar").get_global_rect().get_center())
		await settle()
		check(game.order_mode=="repair" and game.page=="main","Repair returns to map with pending order")
		game.order_mode=""
		await click(action("Construir").get_global_rect().get_center())
		await settle()
		check(game.action_panel.size.y>80 and action("Muralha")!=null,"Construction palette expands on demand")
		for resource in game.sim.rules.resources: game.sim.players[0].resources[resource]=5000
		await settle()
		await shot("ui-build-"+str(resolution.x))
		# Select a wall from the actual scrollable palette.
		game.action_scroll.ensure_control_visible(action("Muralha"))
		await process_frame
		await click(action("Muralha").get_global_rect().get_center())
		await settle()
		check(game.build_kind=="wall" and game.action_panel.size.y==80,"Wall selection retracts palette")
		check(action("Cancelar")!=null,"Cancel remains accessible during placement")
		var units: int=game.sim.entities.size()
		game.wall_start=game.sim.entities[0].pos+Vector2(300,300)
		var release:=InputEventMouseButton.new()
		release.button_index=MOUSE_BUTTON_LEFT
		release.pressed=false
		release.position=game.selection_panel.get_global_rect().get_center()
		root.push_input(release,true)
		await process_frame
		check(not game.wall_start.is_finite() and game.sim.entities.size()==units,"Releasing wall over HUD cancels without building")
		await click(action("Cancelar").get_global_rect().get_center())
		await settle()
		check(game.build_kind=="" and game.page=="main","Placement cancellation restores primary actions")
		game.toggle_help()
		check(game.help_panel.get_global_rect().end.x<extent.x and not game.world_hit(game.help_panel.get_global_rect().get_center()),"Help fits and blocks world clicks")
		game.toggle_help()
		game.open_pause_menu()
		check(game.pause_panel.visible and game.paused,"Menu pauses solo")
		game.pause_panel.hide()
		game.paused=false
	# Verify production and its cancellation through the reorganized menus.
	game.go_home()
	await settle()
	await click(action("Criar trabalhador").get_global_rect().get_center())
	await settle()
	check(game.sim.entities[0].tasks.size()==1,"Compact city command trains worker")
	await click(action("Mais").get_global_rect().get_center())
	await settle()
	await click(action("Fila:").get_global_rect().get_center())
	await settle()
	check(action("Cancelar 1:")!=null,"Queue cancellation remains accessible")
	await click(action("Cancelar 1:").get_global_rect().get_center())
	check(game.sim.entities[0].tasks.is_empty(),"Cancel removes production task")
	var barracks: Dictionary=game.sim.spawn("barracks",0,game.sim.entities[0].pos+Vector2(300,0),true)
	game.selected=[barracks.id]
	game.change_page("main")
	await settle()
	await click(action("Criar unidades").get_global_rect().get_center())
	await settle()
	check(game.page=="recruit" and game.actions.get_child_count()>1,"Barracks roster accessible through production menu")
	game.free()
	print("Compact HUD checks: %d; failures: %d"%[checks,failures])
	quit(1 if failures else 0)
