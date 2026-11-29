extends SceneTree
## Onde vai o tempo com 400 unidades em combate: simulação (por função) ou sincronização da tela.
var game

func _initialize() -> void: call_deferred("run")

func clock(callable: Callable) -> float:
	var start:=Time.get_ticks_usec()
	callable.call()
	return (Time.get_ticks_usec()-start)/1000.0

func run() -> void:
	root.size=Vector2i(1440,900)
	game=load("res://scripts/classic_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await create_timer(.5).timeout
	game.show_solo()
	game.ai_choice.select(0)
	game.begin_game()
	game.launch_draft()
	await create_timer(.5).timeout
	game.set_process(false)
	var sim=game.sim
	sim.ai_clock=100000
	sim.fog_enabled=false
	sim.population_limit=1000
	for side in range(2): sim.players[side].era=5
	var center: Vector2=sim.entities[0].pos+Vector2(900,0)
	var lines: Array=["melee","bows","cavalry","spears"]
	for side in range(2):
		var ids: Array=[]
		for index in range(200):
			var kind: String=sim.current_unit(side,lines[index%lines.size()])
			if kind=="": kind="clubman"
			ids.append(sim.spawn(kind,side,center+Vector2((index%20)*24-240,(index/20)*24-120)+Vector2(0,-190 if side==0 else 190)).id)
		sim.command(ids,"attack_move",-1,center)
	game.view.focus=center
	game.view.zoom=40
	var totals: Dictionary={"tick":0.0,"sync":0.0,"ui":0.0,"overlay":0.0}
	var parts: Dictionary={"units":0.0,"separate":0.0,"visibility":0.0,"spatial":0.0,"auras":0.0}
	var steps:=120
	for step in range(steps):
		totals.tick+=clock(func(): sim.tick(1.0/30.0))
		totals.sync+=clock(func(): game.view.sync(1.0/30.0))
		totals.ui+=clock(func(): game.refresh_ui())
		totals.overlay+=clock(func(): game.overlay.queue_redraw())
		if step%30==0: await process_frame
	# Partes da simulação, medidas em separado sobre o mesmo estado.
	var units: Array=sim.entities.filter(func(e): return not e.building and e.hp>0)
	for round in range(20):
		parts.spatial+=clock(func(): sim.rebuild_spatial())
		parts.units+=clock(func():
			for e in units: sim.unit_tick(e,1.0/30.0))
		parts.separate+=clock(func(): sim.separate_units(.2))
		parts.visibility+=clock(func(): sim.update_visibility())
		parts.auras+=clock(func(): sim.refresh_auras())
	# Pedaços do laço por quadro, com a partida pausada.
	game.paused=true
	var loop: Dictionary={"process":0.0,"sync":0.0,"sound":0.0,"placement":0.0,"ui":0.0,"fog":0.0,"clearings":0.0}
	for round in range(40):
		loop.process+=clock(func(): game._process(1.0/60.0))
		loop.sync+=clock(func(): game.view.sync(1.0/60.0))
		if game.sound!=null: loop.sound+=clock(func(): game.sound.listen(sim,game.view.focus,1.0/60.0))
		loop.placement+=clock(func(): game.view.show_placement("",center,false))
		loop.ui+=clock(func(): game.refresh_ui())
		loop.fog+=clock(func(): game.view.update_fog())
		loop.clearings+=clock(func(): game.view.update_clearings())
	print("PROFILE laço pausado (ms): _process=%.2f  sync=%.2f  som=%.2f  previa=%.2f  ui=%.2f  neblina=%.2f  clareiras=%.2f"%[loop.process/40,loop.sync/40,loop.sound/40,loop.placement/40,loop.ui/40,loop.fog/40,loop.clearings/40])
	print("PROFILE alive=%d  por quadro: tick=%.2f ms  sync=%.2f ms  ui=%.2f ms"%[units.size(),totals.tick/steps,totals.sync/steps,totals.ui/steps])
	print("PROFILE partes (ms por chamada): unit_tick de todos=%.2f  separate=%.2f  visibility=%.2f  spatial=%.2f  auras=%.2f"%[parts.units/20,parts.separate/20,parts.visibility/20,parts.spatial/20,parts.auras/20])
	game.free()
	quit()
