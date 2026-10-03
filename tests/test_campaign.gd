extends SceneTree

const Simulation = preload("res://scripts/world_simulation.gd")
var checks := 0
var failures := 0

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var s = Simulation.new()
	s.start()
	# Economic soak: both starting cities exist, raids delayed to isolate progression.
	# The AI receives no additional stock or accelerated income.
	s.raid_clock = 100000
	for i in range(15000):
		s.tick(0.1)
	check(s.players[1].era > 0, "AI saves resources and advances without free stock")
	check(s.entities.any(func(e): return e.owner == 1 and e.kind == "workshop"), "AI builds workshop")
	check(s.entities.any(func(e): return e.owner == 1 and e.kind == "dock"), "AI builds port")
	check(s.entities.any(func(e): return e.owner == 1 and e.kind == "town" and e.id > 20), "AI expands to another city")
	for resource in s.rules.resources:
		check(s.players[1].resources[resource] >= 0, "AI pays within its stock: " + resource)
	print("AI at 25 minutes: era=", s.players[1].era, " population=", s.population(1), " stock=", s.players[1].resources)
	if failures:
		for e in s.entities:
			if e.owner == 1 and (e.building or e.kind == "worker"):
				print(e.kind, " ", e.pos, " action=", e.action, " construction=", e.construction)
	s = Simulation.new()
	s.start()
	for i in range(12000):
		s.tick(0.1)
		if s.winner >= 0:
			break
	check(s.winner == 1, "Normal AI raids can defeat an undefended player")
	print("Undefended-player match: winner=", s.winner, " seconds=", s.elapsed)
	s = Simulation.new()
	s.start()
	s.ai_clock = 100000
	s.fog_enabled = true
	s.update_visibility()
	var enemy: Dictionary = s.entities.filter(func(e): return e.owner == 1 and e.kind == "town")[0]
	check(not s.is_visible(enemy), "Fog conceals enemy base initially")
	var scout: Dictionary = s.spawn("rider", 0, enemy.pos + Vector2(-100, 100))
	s.update_visibility()
	check(s.is_visible(enemy), "Scout reveals enemy")
	var explored_cell := Vector2i(enemy.pos / 64.0)
	scout.pos = s.entities[0].pos + Vector2(150, 150)
	s.update_visibility()
	check(not s.is_visible(enemy) and s.seen[0].has(explored_cell), "Explored terrain stays known while enemy becomes hidden")
	var other: Dictionary = s.spawn("spearman", 0, scout.pos)
	var before: float = scout.pos.distance_to(other.pos)
	s.rebuild_spatial()
	s.separate_units(0.1)
	check(scout.pos.distance_to(other.pos) > before, "Coincident units separate")
	var path := "user://invalid-test.hzn"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var({"version": -1})
	file.close()
	check(not s.load_match(path), "Incompatible save rejected")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("%d campaign checks; %d failures" % [checks, failures])
	quit(1 if failures else 0)
