extends SceneTree
## Desempenho com exército grande: 400 unidades visíveis em combate, simulação rodando.
## Rode com --rendering-method gl_compatibility | mobile | forward_plus para comparar.
## Opcional: -- --shot=nome salva uma captura em captures/perf-nome.png.
var game

func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.size=Vector2i(1440,900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	game=load("res://scripts/classic_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await create_timer(.5).timeout
	game.show_solo()
	game.ai_choice.select(0)
	game.begin_game()
	game.launch_draft()
	await create_timer(.5).timeout
	var sim=game.sim
	sim.ai_clock=100000
	sim.fog_enabled=false
	sim.population_limit=1000
	for side in range(2): sim.players[side].era=5
	var center: Vector2=sim.entities[0].pos+Vector2(900,0)
	var lines: Array=["melee","bows","cavalry","spears"]
	var count:=0
	for side in range(2):
		var ids: Array=[]
		for index in range(200):
			var kind: String=sim.current_unit(side,lines[index%lines.size()])
			if kind=="": kind="clubman"
			var offset:=Vector2((index%20)*24-240,(index/20)*24-120)
			var unit: Dictionary=sim.spawn(kind,side,center+offset+Vector2(0,-190 if side==0 else 190))
			ids.append(unit.id)
			count+=1
		sim.command(ids,"attack_move",-1,center)
	sim.rebuild_spatial()
	game.view.focus=center
	game.view.zoom=40
	game.selected.clear()
	# Os modelos nascem aos poucos (8 por quadro): só mede depois que todos estão na tela.
	game.paused=true
	var settled:=0
	var seen:=-1
	while settled<20:
		await process_frame
		settled=settled+1 if game.view.entity_nodes.size()==seen else 0
		seen=game.view.entity_nodes.size()
	print("NODES=",seen)
	game.paused="--paused" in OS.get_cmdline_user_args()
	var flags: Array=OS.get_cmdline_user_args()
	if "--noshadow" in flags:
		for child in game.view.get_children():
			if child is DirectionalLight3D: child.shadow_enabled=false
	if "--noanim" in flags:
		for node in game.view.entity_nodes.values():
			if node.has_meta("animation_player"): node.get_meta("animation_player").active=false
			if node.has_meta("horse_player"): node.get_meta("horse_player").active=false
	if "--nooverlay" in flags: game.overlay.hide()
	if "--nohud" in flags: game.hud.hide()
	if "--noprocess" in flags: game.set_process(false)
	if "--noveg" in flags and game.view.scenery!=null: game.view.scenery.hide()
	if "--count" in flags:
		var meshes:=0
		var skeletons:=0
		var stack: Array=game.view.entity_nodes.values().duplicate()
		while not stack.is_empty():
			var item=stack.pop_back()
			if item is MeshInstance3D and item.is_visible_in_tree(): meshes+=1
			if item is Skeleton3D: skeletons+=1
			stack.append_array(item.get_children())
		print("COUNT meshes=%d skeletons=%d nodes=%d draw_calls=%d objects=%d"%[meshes,skeletons,game.view.entity_nodes.size(),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	var frames:=0
	var slowest:=0.0
	var start:=Time.get_ticks_usec()
	var last:=start
	while frames<300:
		await process_frame
		var now:=Time.get_ticks_usec()
		slowest=maxf(slowest,(now-last)/1000.0)
		last=now
		frames+=1
	var frame_ms:=(Time.get_ticks_usec()-start)/1000.0/frames
	var alive: int=sim.entities.filter(func(e): return not e.building and e.hp>0).size()
	print("PERF_ARMY renderer=%s units=%d alive=%d frame_ms=%.2f fps=%.0f slowest_ms=%.1f"%[RenderingServer.get_current_rendering_method(),count,alive,frame_ms,1000.0/frame_ms,slowest])
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://captures/perf-"+argument.trim_prefix("--shot=")+".png")
	game.free()
	quit()
