extends SceneTree
## Vitrine dos modelos como aparecem na partida: prédios e tropas por era, com a câmera do jogo.
## Uso: godot --path . --script res://tests/capture_models.gd -- --prefix=modelos
var game
var prefix := "modelos"
const BUILDINGS := ["town", "house", "barracks", "temple", "tower", "fortress", "granary", "academy", "factory", "dock"]
const UNITS := ["worker", "clubman", "spearman", "archer", "swordsman", "knight", "musketeer", "rifleman", "modern_infantry", "tank", "main_tank", "catapult", "cannon", "medic"]

func _initialize() -> void: call_deferred("run")

func shot(title: String) -> void:
	await create_timer(.4).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/%s-%s.png" % [prefix, title])

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prefix="): prefix = arg.get_slice("=", 1)
	root.size = Vector2i(1440, 900)
	game = load("res://scripts/expansion_interface.gd").new()
	game.silent_test = true
	root.add_child(game)
	await create_timer(.5).timeout
	game.show_solo()
	game.begin_game()
	game.launch_draft()
	await create_timer(.5).timeout
	game.paused = true
	var sim = game.sim
	sim.fog_enabled = false
	var base: Vector2 = sim.entities[0].pos
	# Área limpa ao sul da base.
	sim.deposits = sim.deposits.filter(func(d): return d.pos.distance_to(base) > 1500)
	game.view.reset_world()
	var origin := base + Vector2(-700, 250)
	var groups: Array = [[0, 2], [4, 6], [8, 10], [12, 13]]
	for group in groups:
		for e in sim.entities.duplicate():
			if e.id != sim.entities[0].id and e.owner == 0: sim.entities.erase(e)
		for row in range(group.size()):
			var era: int = group[row]
			sim.players[0].era = era
			for i in range(BUILDINGS.size()):
				var e: Dictionary = sim.spawn(BUILDINGS[i], 0, origin + Vector2(i * 150, row * 230), true)
				e.visual_era = era
				e.construction = 1.0
		game.view.focus = origin + Vector2(680, 170)
		game.view.zoom = 44
		game.view.update_camera()
		game.view.sync(0.0)
		await shot("predios-%d-%d" % group)
	for e in sim.entities.duplicate():
		if e.id != sim.entities[0].id: sim.entities.erase(e)
	sim.players[0].era = 13
	for i in range(UNITS.size()):
		var u: Dictionary = sim.spawn(UNITS[i], 0 if i % 2 == 0 else 1, origin + Vector2((i % 7) * 70, int(i / 7) * 90))
		u.visual_era = 13
	for i in range(4):
		var w: Dictionary = sim.spawn("worker", 0, origin + Vector2(i * 70, 200))
		w.cargo = 10
		w.cargo_resource = ["madeira", "comida", "pedra", "ouro"][i]
	game.view.focus = origin + Vector2(220, 110)
	game.view.zoom = 22
	game.view.update_camera()
	game.view.sync(0.0)
	await shot("tropas")
	game.free()
	quit()
