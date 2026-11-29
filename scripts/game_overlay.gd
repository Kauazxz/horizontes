extends Node2D
var game
var font := ThemeDB.fallback_font
## Etiqueta que acompanha o mouse: mesmo vidro escuro dos outros painéis.
var hint_box := preload("res://scripts/ui_style.gd").flat(Color(0.04, 0.07, 0.08, 0.94), Color(1, 1, 1, 0.14), 8)

func text_line(text: String, pos: Vector2, color: Color = Color("eee7d1"), size: int = 14) -> void:
	draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("151e18"))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func unknown_badges(sim, map_size: Vector2) -> void:
	# Jazidas ainda não pesquisadas recebem um "?" discreto: diferencia de pedra comum.
	if not sim.has_method("knows") or game.view.zoom > 75: return
	var reach: float = game.view.zoom * 20.0 * 1.3
	for d in sim.deposits:
		if d.remaining <= 0 or d.pos.distance_to(game.view.focus) > reach: continue
		if d.resource != "desconhecido" and sim.knows(d.resource): continue
		if sim.fog_enabled and not sim.seen[0].has(Vector2i(d.pos / 64.0)): continue
		var p: Vector2 = game.view.screen_position(d.pos, 2.4)
		if not game.world_hit(p): continue
		draw_circle(p, 10, Color(0.07, 0.09, 0.08, 0.78))
		draw_arc(p, 10, 0, TAU, 20, Color("c9b27a"), 1.5, true)
		draw_string(font, p + Vector2(-4, 5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f0e3bb"))

## Extratora parada por falta de comida: um "!" sobre o prédio, sem precisar selecioná-lo.
func starved_badges(sim) -> void:
	var reach: float = game.view.zoom * 20.0 * 1.3
	for e in sim.entities:
		if e.owner != 0 or not e.get("starved", false) or e.hp <= 0 or e.pos.distance_to(game.view.focus) > reach: continue
		var p: Vector2 = game.view.screen_position(e.pos, 4.2)
		if not game.world_hit(p): continue
		draw_circle(p, 11, Color(0.16, 0.05, 0.04, 0.86))
		draw_arc(p, 11, 0, TAU, 20, Color("e8875c"), 1.5, true)
		draw_string(font, p + Vector2(-3, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffd9c7"))

func _draw() -> void:
	if game == null:
		return
	var sim = game.sim
	var rect: Rect2 = game.MINI
	var map_size := Vector2(sim.rules.world.width, sim.rules.world.height)
	draw_rect(rect, Color("0a1316"))
	if game.view.minimap_texture!=null: draw_texture_rect(game.view.minimap_texture,rect,false)
	for d in sim.deposits:
		if not sim.fog_enabled or sim.seen[0].has(Vector2i(d.pos / 64.0)):
			draw_circle(rect.position + d.pos / map_size * rect.size, 1.5, Color("99a67e"))
	for e in sim.entities:
		if not sim.is_visible(e) or e.aboard >= 0:
			continue
		var point: Vector2 = rect.position + e.pos / map_size * rect.size
		draw_rect(Rect2(point - Vector2.ONE * 2, Vector2.ONE * (5 if e.building else 3)), sim.player_color(e.owner).lightened(.22))
	var corners := PackedVector2Array()
	for p in [game.MAP.position,Vector2(game.MAP.end.x,game.MAP.position.y),game.MAP.end,Vector2(game.MAP.position.x,game.MAP.end.y),game.MAP.position]:
		var world: Vector2 = game.view.screen_to_world(p)
		corners.append((rect.position + world / map_size * rect.size).clamp(rect.position, rect.end))
	draw_polyline(corners, Color("f6cf88"), 1.0, true)
	draw_rect(rect.grow(1), Color(1, 1, 1, 0.16), false, 1)
	if not game.playing:
		return
	unknown_badges(sim, map_size)
	starved_badges(sim)
	for effect in sim.effects:
		var origin: Vector2=game.view.screen_position(effect.from,effect.get("from_height",1))
		var target: Vector2=game.view.screen_position(effect.to,effect.get("to_height",1))
		if not game.world_hit(origin) or not game.world_hit(target): continue
		var color:=Color("e2cfa0") if effect.get("attack","")!="high_explosive" else Color("efbc72")
		color.a=clampf(effect.life/.22,0,1)
		draw_line(origin,target,color,1.2 if effect.get("damage",0)<40 else 2.4,true)
	for effect in sim.special_effects:
		var circle:=PackedVector2Array()
		for i in range(49):
			var world: Vector2=effect.pos+Vector2.from_angle(i*TAU/48)*effect.radius
			circle.append(game.view.screen_position(world,.1))
		if Array(circle).all(func(p): return game.MAP.has_point(p)):
			draw_colored_polygon(circle,Color(.3,.8,.85,.09) if effect.type=="shield" else Color(.9,.45,.15,.16))
			draw_polyline(circle,Color("72c4ca") if effect.type=="shield" else Color("df9b59"),1.5,true)
	if game.dragging:
		var selection := Rect2(game.drag_start, game.mouse - game.drag_start).abs()
		draw_rect(selection, Color(0.6, 0.85, 0.65, 0.1))
		draw_rect(selection, Color("b1ddb4"), false, 1)
	for id in game.selected:
		var e: Dictionary = sim.find_entity(id)
		if e.is_empty(): continue
		var p: Vector2 = game.view.screen_position(e.pos, 3.5 if e.building else 2.1)
		if not game.world_hit(p): continue
		draw_rect(Rect2(p - Vector2(20, 0), Vector2(40, 4)), Color("263a29"))
		draw_rect(Rect2(p - Vector2(20, 0), Vector2(40 * e.hp / e.max_hp, 4)), Color("a3cf87"))
	# Early labels identify resources without replacing their actual 3D appearance.
	if sim.population(0, false) < 3:
		var base := Vector2(sim.rules.opening.bases[0][0], sim.rules.opening.bases[0][1])
		for d in sim.deposits.filter(func(deposit): return deposit.pos.distance_to(base) < 420):
			if sim.fog_enabled and not sim.seen[0].has(Vector2i(d.pos / 64.0)): continue
			var p: Vector2 = game.view.screen_position(d.pos, 0) + Vector2(-25, 33)
			if game.world_hit(p):
					text_line(("Fazenda" if d.get("source","")=="farm" else "Frutas · comida") if d.resource == "comida" else sim.deposit_name(d), p, Color("e6dec1"), 13)
	if game.world_hit(game.mouse) and not game.dragging:
		var e: Dictionary = game.entity_at(game.mouse)
		var d: Dictionary = game.deposit_at(game.mouse)
		var text := ""
		if not e.is_empty():
			text = game.name_for(e) + (" · inimigo" if e.owner != 0 else "")
		elif not d.is_empty():
			text = ("Frutas" if d.resource == "comida" and d.get("source", "") != "fish" else game.sim.deposit_name(d)) + (" · %d restantes" % int(d.remaining) if game.sim.knows(d.resource) else "")
		if text != "":
			var p: Vector2 = game.mouse + Vector2(18, 24)
			p.x = minf(p.x, game.MAP.end.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x - 24)
			draw_style_box(hint_box, Rect2(p - Vector2(10, 20), font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14) + Vector2(20, 12)))
			text_line(text, p)
