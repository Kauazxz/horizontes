extends RefCounted
## Identidade visual dos menus e dos comandos. Não altera o mundo 3D, as regras nem a rede.
## Tudo é gerado em código (fontes do Windows, estilos e arte em SVG): não há arquivos novos para importar.

const INK := Color("f3eddc")
const MUTED := Color("a7afa3")
const FAINT := Color("6d766e")
const GOLD := Color("e8b964")
const GOLD_LIT := Color("f6cf88")
const GOLD_DEEP := Color("c4944b")
const ON_GOLD := Color("1c1608")
const GREEN := Color("a2d28c")
const NIGHT := Color("070d11")
const GLASS := Color(0.043, 0.074, 0.084, 0.82)
const GLASS_HUD := Color(0.039, 0.066, 0.076, 0.9)
const GLASS_SOLID := Color(0.055, 0.09, 0.1, 0.98)
const SCRIM := Color(0.012, 0.024, 0.031, 0.66)
const RAISED := Color(0.108, 0.152, 0.16, 0.96)
const WELL := Color(0.012, 0.027, 0.035, 0.6)
const WELL_LIT := Color(0.03, 0.055, 0.065, 0.78)
const LINE := Color(1, 1, 1, 0.1)
const FIELD := Color(1, 1, 1, 0.055)
const CLEAR := Color(0, 0, 0, 0)
const DESIGN := Vector2(1440, 900)

static var cached_theme: Theme
static var fonts: Dictionary = {}
static var textures: Dictionary = {}
static var looks_cache: Dictionary = {}

## "text" e "strong" para leitura; "display" e "light" para títulos e números.
static func font(kind: String = "text") -> Font:
	if fonts.has(kind): return fonts[kind]
	var face := SystemFont.new()
	if kind in ["display", "light"]: face.font_names = PackedStringArray(["Bahnschrift", "Segoe UI Variable Display", "Segoe UI", "sans-serif"])
	else: face.font_names = PackedStringArray(["Segoe UI Variable Text", "Segoe UI Variable", "Segoe UI", "sans-serif"])
	face.font_weight = {"text": 400, "strong": 600, "display": 600, "light": 300}.get(kind, 400)
	face.allow_system_fallback = true
	face.hinting = TextServer.HINTING_LIGHT
	fonts[kind] = face
	return face

## Mesma fonte com espaçamento entre letras, para títulos e legendas em maiúsculas.
static func tracked(kind: String, spacing: int) -> Font:
	var key := "%s+%d" % [kind, spacing]
	if fonts.has(key): return fonts[key]
	var variation := FontVariation.new()
	variation.base_font = font(kind)
	variation.spacing_glyph = spacing
	fonts[key] = variation
	return variation

static func flat(bg: Color, border: Color = CLEAR, radius: int = 10, pad: Vector2 = Vector2(14, 8)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0 else 0)
	style.set_corner_radius_all(radius)
	style.content_margin_left = pad.x
	style.content_margin_right = pad.x
	style.content_margin_top = pad.y
	style.content_margin_bottom = pad.y
	return style

static func card(bg: Color = GLASS, radius: int = 16) -> StyleBoxFlat:
	var style := flat(bg, LINE, radius, Vector2(16, 12))
	style.shadow_color = Color(0, 0, 0, 0.3)
	style.shadow_size = 16
	style.shadow_offset = Vector2(0, 6)
	return style

## Barras da partida: encostam nas bordas da janela, com uma única linha do lado do mapa.
static func bar(bottom_bar: bool = false) -> StyleBoxFlat:
	var style := flat(Color(0.047, 0.078, 0.088, 0.95) if bottom_bar else GLASS_HUD, LINE, 0, Vector2(12, 8))
	style.set_border_width_all(0)
	if bottom_bar: style.border_width_top = 1
	else: style.border_width_bottom = 1
	style.shadow_color = Color(0, 0, 0, 0.28)
	style.shadow_size = 10
	return style

## Seção rebaixada dentro da barra de comandos. É quase opaca porque a lista de
## construções cresce para cima da barra, por cima do mapa.
static func section() -> StyleBoxFlat:
	return flat(Color(0.02, 0.037, 0.045, 0.97), LINE, 12)

## Barra de vida da seleção: verde, âmbar abaixo da metade, vermelha abaixo de um quarto.
static func health_fill(ratio: float) -> StyleBoxFlat:
	var level := 2 if ratio > 0.5 else (1 if ratio > 0.25 else 0)
	var key := "health:%d" % level
	if not looks_cache.has(key): looks_cache[key] = flat([Color("e2705c"), GOLD, GREEN][level], CLEAR, 2, Vector2.ZERO)
	return looks_cache[key]

static func outline(color: Color, radius: int = 10) -> StyleBoxFlat:
	var style := flat(CLEAR, color, radius)
	style.draw_center = false
	return style

static func looks(variant: String) -> Dictionary:
	if looks_cache.has(variant): return looks_cache[variant]
	var look: Dictionary = {"ink": INK, "ink_hover": Color.WHITE, "ink_off": FAINT}
	match variant:
		"primary":
			look.normal = flat(GOLD, CLEAR, 12)
			look.hover = flat(GOLD_LIT, CLEAR, 12)
			look.pressed = flat(GOLD_DEEP, CLEAR, 12)
			look.disabled = flat(Color(GOLD, 0.12), Color(GOLD, 0.18), 12)
			look.ink = ON_GOLD
			look.ink_hover = ON_GOLD
			look.ink_off = Color(GOLD, 0.45)
		"ghost":
			look.normal = flat(CLEAR, LINE)
			look.hover = flat(Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.26))
			look.pressed = flat(Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.2))
			look.disabled = flat(CLEAR, Color(1, 1, 1, 0.05))
			look.ink = MUTED
			look.ink_hover = INK
		"icon":
			look.normal = flat(CLEAR, CLEAR, 9, Vector2(6, 6))
			look.hover = flat(Color(1, 1, 1, 0.1), CLEAR, 9, Vector2(6, 6))
			look.pressed = flat(Color(1, 1, 1, 0.06), CLEAR, 9, Vector2(6, 6))
			look.disabled = look.normal
		"tab":
			look.normal = flat(CLEAR, CLEAR, 9)
			look.hover = flat(Color(1, 1, 1, 0.07), CLEAR, 9)
			look.pressed = flat(Color(1, 1, 1, 0.04), CLEAR, 9)
			look.disabled = flat(CLEAR, CLEAR, 9)
			look.ink = MUTED
			look.ink_hover = INK
		"tab_active":
			look.normal = flat(Color(GOLD, 0.17), Color(GOLD, 0.5), 9)
			look.hover = flat(Color(GOLD, 0.22), Color(GOLD, 0.65), 9)
			look.pressed = look.hover
			look.disabled = look.normal
			look.ink = GOLD_LIT
			look.ink_hover = GOLD_LIT
		"list":
			look.normal = flat(CLEAR, CLEAR, 9)
			look.hover = flat(Color(1, 1, 1, 0.07), CLEAR, 9)
			look.pressed = flat(Color(1, 1, 1, 0.04), CLEAR, 9)
			look.disabled = flat(CLEAR, CLEAR, 9)
			look.ink = MUTED
			look.ink_hover = INK
		"list_active":
			look.normal = flat(Color(GOLD, 0.15), Color(GOLD, 0.38), 9)
			look.hover = flat(Color(GOLD, 0.2), Color(GOLD, 0.5), 9)
			look.pressed = look.hover
			look.disabled = look.normal
			look.ink = GOLD_LIT
			look.ink_hover = GOLD_LIT
		"accent":
			look.normal = flat(GLASS_HUD, Color(GOLD, 0.42), 16)
			look.hover = flat(Color(0.11, 0.13, 0.11, 0.95), Color(GOLD, 0.85), 16)
			look.pressed = flat(Color(0.14, 0.15, 0.11, 0.96), GOLD, 16)
			look.disabled = flat(GLASS_HUD, LINE, 16)
			look.ink = GOLD_LIT
			look.ink_hover = Color("fff0cf")
		_:
			look.normal = flat(RAISED, LINE)
			look.hover = flat(Color(0.17, 0.2, 0.18, 0.98), Color(GOLD, 0.6))
			look.pressed = flat(Color(0.2, 0.21, 0.16, 0.98), Color(GOLD, 0.9))
			look.disabled = flat(Color(0.075, 0.105, 0.112, 0.86), Color(1, 1, 1, 0.045))
	looks_cache[variant] = look
	return look

## Troca a aparência de um botão: "tonal" (padrão), "primary", "ghost", "icon", "tab", "list", "accent".
static func paint(item: Button, variant: String = "tonal") -> void:
	var look := looks(variant)
	for state in ["normal", "hover", "pressed", "disabled"]: item.add_theme_stylebox_override(state, look[state])
	item.add_theme_stylebox_override("hover_pressed", look.pressed)
	item.add_theme_color_override("font_color", look.ink)
	item.add_theme_color_override("font_focus_color", look.ink)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: item.add_theme_color_override(state, look.ink_hover)
	item.add_theme_color_override("font_disabled_color", look.ink_off)

static func vector(body: String, extent: Vector2i = Vector2i(16, 16)) -> Texture2D:
	return DPITexture.create_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>' % [extent.x, extent.y, extent.x, extent.y, body])

static func icon(key: String) -> Texture2D:
	if textures.has(key): return textures[key]
	var art: Texture2D
	match key:
		"chevron": art = vector('<path d="M4 6.2l4 4 4-4" fill="none" stroke="#a7afa3" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>')
		"switch_on": art = vector('<rect x="1" y="1" width="36" height="20" rx="10" fill="#e8b964"/><circle cx="27" cy="11" r="7" fill="#1c1608"/>', Vector2i(38, 22))
		"switch_off": art = vector('<rect x="1.5" y="1.5" width="35" height="19" rx="9.5" fill="#ffffff" fill-opacity="0.06" stroke="#ffffff" stroke-opacity="0.24"/><circle cx="11" cy="11" r="6" fill="#a7afa3"/>', Vector2i(38, 22))
		"switch_on_dim": art = vector('<rect x="1" y="1" width="36" height="20" rx="10" fill="#e8b964" fill-opacity="0.3"/><circle cx="27" cy="11" r="7" fill="#1c1608" fill-opacity="0.7"/>', Vector2i(38, 22))
		"switch_off_dim": art = vector('<rect x="1.5" y="1.5" width="35" height="19" rx="9.5" fill="#ffffff" fill-opacity="0.03" stroke="#ffffff" stroke-opacity="0.1"/><circle cx="11" cy="11" r="6" fill="#6d766e"/>', Vector2i(38, 22))
		"dot": art = vector('<circle cx="8" cy="8" r="3.5" fill="#e8b964"/>')
		"blank": art = vector('<rect width="16" height="16" fill="none"/>')
		"check": art = vector('<path d="M3.5 8.4l3 3 6-6.4" fill="none" stroke="#e8b964" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>')
		"grabber": art = vector('<circle cx="9" cy="9" r="7.5" fill="#f3eddc"/><circle cx="9" cy="9" r="3.2" fill="#c4944b"/>', Vector2i(18, 18))
		"grabber_lit": art = vector('<circle cx="9" cy="9" r="8" fill="#ffffff"/><circle cx="9" cy="9" r="3.6" fill="#e8b964"/>', Vector2i(18, 18))
		"close": art = vector('<path d="M4 4l8 8M12 4l-8 8" stroke="#a7afa3" stroke-width="1.6" stroke-linecap="round"/>')
	textures[key] = art
	return art

## Ícones de comando do HUD clássico (0.9.2): traço único, 24 × 24, desenhados para o Horizontes.
const GLYPHS := {
	"back": '<path d="M14 6l-6 6 6 6"/>',
	"cancel": '<path d="M6 6l12 12M18 6L6 18"/>',
	"stop": '<rect x="6" y="6" width="12" height="12" rx="2"/>',
	"attack": '<path d="M19 5L9 15M19 5h-4.5M19 5v4.5M6 14l4 4M5 19l3-3"/>',
	"patrol": '<path d="M5 9h12l-3-3M19 15H7l3 3"/>',
	"escort": '<path d="M12 4l7 3v5c0 4-3 7-7 8-4-1-7-4-7-8V7z"/>',
	"explore": '<circle cx="12" cy="12" r="8"/><path d="M15 9l-2 4-4 2 2-4z"/>',
	"upgrade": '<path d="M12 19V6M7 11l5-5 5 5"/>',
	"unload": '<path d="M12 5v10M7 11l5 5 5-5M5 19h14"/>',
	"repair": '<path d="M15 5a4 4 0 0 0-4 5l-6 6 3 3 6-6a4 4 0 0 0 5-4l-3 2-2-2z"/>',
	"staff": '<circle cx="12" cy="8" r="3"/><path d="M6 20c0-4 3-6 6-6s6 2 6 6"/>',
	"home": '<path d="M4 12l8-7 8 7M7 11v8h10v-8"/>',
	"help": '<circle cx="12" cy="12" r="8"/><path d="M10 10a2 2 0 1 1 3 2c-1 .6-1 1-1 2M12 17v.4"/>',
	"queue": '<path d="M5 7h14M5 12h14M5 17h9"/>',
	"rally": '<path d="M7 20V5M7 5h10l-3 4 3 4H7"/>',
	"gate": '<path d="M5 20V10a7 7 0 0 1 14 0v10M12 9v11"/>',
	"era": '<path d="M5 17l-1-9 5 4 3-6 3 6 5-4-1 9z"/>',
	"stats": '<path d="M5 19v-8M12 19V5M19 19v-6"/>',
	"levelup": '<path d="M7 13l5-5 5 5M7 19l5-5 5 5"/>',
	"repeat": '<path d="M5 11a7 7 0 0 1 12-4l2 2M19 13a7 7 0 0 1-12 4l-2-2M19 5v4h-4M5 19v-4h4"/>',
	"rocket": '<path d="M12 3c3 3 4 7 4 11H8c0-4 1-8 4-11zM8 14l-3 4h3M16 14l3 4h-3M10 18l2 3 2-3"/>',
	"heal": '<circle cx="12" cy="12" r="8"/><path d="M12 8v8M8 12h8"/>',
	"convert": '<path d="M12 4v16M8 8h8M9 20h6"/>',
	"storm": '<path d="M7 15a4 4 0 0 1 1-8 5 5 0 0 1 9 2 3 3 0 0 1 0 6M12 13l-2 4h3l-2 4"/>',
	"stance": '<circle cx="12" cy="12" r="4"/><path d="M12 4v4M12 16v4M4 12h4M16 12h4"/>',
	"formation": '<circle cx="6" cy="8" r="1.6"/><circle cx="12" cy="8" r="1.6"/><circle cx="18" cy="8" r="1.6"/><circle cx="9" cy="15" r="1.6"/><circle cx="15" cy="15" r="1.6"/>',
	"research": '<path d="M10 4h4M11 4v6l-5 8a1.5 1.5 0 0 0 1.3 2.2h9.4A1.5 1.5 0 0 0 18 18l-5-8V4"/>',
	"recipe": '<circle cx="12" cy="12" r="3.2"/><path d="M12 4v3M12 17v3M4 12h3M17 12h3M6.3 6.3l2.1 2.1M15.6 15.6l2.1 2.1M17.7 6.3l-2.1 2.1M8.4 15.6l-2.1 2.1"/>',
	"diplomacy": '<circle cx="8" cy="9" r="3"/><circle cx="16" cy="9" r="3"/><path d="M3 19c0-3 2-5 5-5s5 2 5 5M11 19c0-3 2-5 5-5s5 2 5 5"/>',
	"tree": '<path d="M12 4v16M12 8H6v4M12 8h6v4M12 14H8v4M12 14h4v4"/>',
	"stock": '<path d="M4 8l8-4 8 4v8l-8 4-8-4zM4 8l8 4 8-4M12 12v8"/>',
	"unknown": '<path d="M9 9a3 3 0 1 1 4.5 2.6c-1 .7-1.5 1.2-1.5 2.4M12 18v.4"/>',
}

static func glyph(key: String) -> Texture2D:
	var name := "glyph:" + key
	if not textures.has(name):
		textures[name] = vector('<g fill="none" stroke="#f3eddc" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">%s</g>' % GLYPHS.get(key, GLYPHS.unknown), Vector2i(24, 24))
	return textures[name]

## Bolinha na cor do jogador, usada na escolha de cor.
static func swatch(color: Color) -> Texture2D:
	var key := "swatch:" + color.to_html(false)
	if not textures.has(key): textures[key] = vector('<circle cx="8" cy="8" r="6" fill="#%s"/><circle cx="8" cy="8" r="6" fill="none" stroke="#ffffff" stroke-opacity="0.35"/>' % color.to_html(false))
	return textures[key]

static func raster(svg: String) -> Texture2D:
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK: return null
	return ImageTexture.create_from_image(image)

static func sky_texture() -> Texture2D:
	if textures.has("sky"): return textures.sky
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color("04080d"), Color("0a151a"), Color("16231f")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 256
	texture.fill_from = Vector2(0.5, 0)
	texture.fill_to = Vector2(0.5, 1)
	textures.sky = texture
	return texture

static func stars_texture() -> Texture2D:
	if textures.has("stars"): return textures.stars
	var rng := RandomNumberGenerator.new()
	rng.seed = 7319
	var body := ""
	for i in range(190):
		var y := rng.randf_range(0, 460)
		# Mais estrelas no alto; elas somem perto do clarão do horizonte.
		var fade := pow(1.0 - y / 460.0, 1.6)
		body += '<circle cx="%.1f" cy="%.1f" r="%.2f" fill="#fff3d6" fill-opacity="%.2f"/>' % [rng.randf_range(0, 2400), y, rng.randf_range(0.5, 1.35), rng.randf_range(0.2, 0.8) * fade]
	textures.stars = raster('<svg xmlns="http://www.w3.org/2000/svg" width="2400" height="460" viewBox="0 0 2400 460">%s</svg>' % body)
	return textures.stars

## Amanhecer atrás de três fileiras de colinas. A arte tem 2400 px para cobrir telas largas sem esticar.
static func horizon_texture(sun: bool = true) -> Texture2D:
	var key := "horizon" if sun else "horizon_plain"
	if textures.has(key): return textures[key]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="2400" height="380" viewBox="0 0 2400 380"><defs>'
	svg += '<radialGradient id="glow" cx="0.5" cy="0.87" r="0.62"><stop offset="0" stop-color="#f3bd66" stop-opacity="0.5"/><stop offset="0.22" stop-color="#d98c4c" stop-opacity="0.26"/><stop offset="0.55" stop-color="#8a5f52" stop-opacity="0.09"/><stop offset="1" stop-color="#8a5f52" stop-opacity="0"/></radialGradient>'
	svg += '<radialGradient id="halo" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#ffe0a3" stop-opacity="0.7"/><stop offset="0.35" stop-color="#f5b860" stop-opacity="0.22"/><stop offset="1" stop-color="#f5b860" stop-opacity="0"/></radialGradient>'
	svg += '<linearGradient id="rim" x1="0" y1="0" x2="1" y2="0"><stop offset="0.2" stop-color="#f2c476" stop-opacity="0"/><stop offset="0.5" stop-color="#ffe2a8" stop-opacity="0.75"/><stop offset="0.8" stop-color="#f2c476" stop-opacity="0"/></linearGradient>'
	svg += '</defs><rect width="2400" height="380" fill="url(#glow)"/>'
	# O disco do sol só entra onde o rodapé fica livre; atrás de um cartão ele viraria uma mancha.
	if sun: svg += '<circle cx="1200" cy="330" r="150" fill="url(#halo)"/><circle cx="1200" cy="330" r="27" fill="#ffe9bd"/>'
	svg += '<path d="M0 338C150 318 300 314 450 326S750 346 900 332S1100 320 1200 328S1450 344 1600 328S1900 308 2100 324S2300 334 2400 326L2400 380L0 380Z" fill="#1b2b2a"/>'
	svg += '<path d="M0 338C150 318 300 314 450 326S750 346 900 332S1100 320 1200 328S1450 344 1600 328S1900 308 2100 324S2300 334 2400 326" fill="none" stroke="url(#rim)" stroke-width="1.6"/>'
	svg += '<path d="M0 358C200 342 380 354 560 346S900 334 1100 350S1400 364 1650 348S2050 342 2400 356L2400 380L0 380Z" fill="#121e1f"/>'
	svg += '<path d="M0 374C260 362 520 378 800 368S1300 360 1600 372S2150 368 2400 364L2400 380L0 380Z" fill="#0a1316"/></svg>'
	textures[key] = raster(svg)
	return textures[key]

## Fundo das telas inteiras. As camadas levam a marca "bleed" para ocupar a janela toda.
static func add_backdrop(surface: Control, sun: bool = true) -> void:
	var layers: Array = [[sky_texture(), "full", 0.0], [stars_texture(), "top", 460.0], [horizon_texture(sun), "bottom", 380.0]]
	for index in range(layers.size()):
		if layers[index][0] == null: continue
		var art := TextureRect.new()
		art.texture = layers[index][0]
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE if layers[index][1] == "full" else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_meta("bleed", true)
		art.anchor_right = 1
		match layers[index][1]:
			"full": art.anchor_bottom = 1
			"top": art.offset_bottom = layers[index][2]
			"bottom":
				art.anchor_top = 1
				art.anchor_bottom = 1
				art.offset_top = -layers[index][2]
		surface.add_child(art)
		surface.move_child(art, index)

static func theme() -> Theme:
	if cached_theme != null: return cached_theme
	var t := Theme.new()
	t.default_font = font("text")
	t.default_font_size = 15
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "Panel", card())
	t.set_stylebox("panel", "PanelContainer", flat(FIELD, LINE, 10, Vector2(14, 10)))
	var tonal := looks("tonal")
	for type in ["Button", "MenuButton"]:
		for state in ["normal", "hover", "pressed", "disabled"]: t.set_stylebox(state, type, tonal[state])
		t.set_stylebox("hover_pressed", type, tonal.pressed)
		t.set_stylebox("focus", type, outline(Color(GOLD, 0.7)))
		t.set_font("font", type, font("strong"))
		t.set_font_size("font_size", type, 14)
	var well := {"normal": flat(WELL, LINE), "hover": flat(WELL_LIT, Color(1, 1, 1, 0.24)), "pressed": flat(WELL_LIT, Color(GOLD, 0.7)), "disabled": flat(Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.05))}
	for state in well: t.set_stylebox(state, "OptionButton", well[state])
	t.set_stylebox("hover_pressed", "OptionButton", well.pressed)
	t.set_stylebox("focus", "OptionButton", outline(Color(GOLD, 0.7)))
	t.set_icon("arrow", "OptionButton", icon("chevron"))
	t.set_constant("arrow_margin", "OptionButton", 12)
	t.set_constant("modulate_arrow", "OptionButton", 0)
	t.set_font_size("font_size", "OptionButton", 14)
	for type in ["Button", "MenuButton", "OptionButton", "CheckButton"]:
		t.set_color("font_color", type, INK)
		t.set_color("font_focus_color", type, INK)
		for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: t.set_color(state, type, Color.WHITE)
		t.set_color("font_disabled_color", type, FAINT)
	t.set_stylebox("normal", "LineEdit", well.normal)
	t.set_stylebox("focus", "LineEdit", outline(Color(GOLD, 0.75)))
	t.set_stylebox("read_only", "LineEdit", well.disabled)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_selected_color", "LineEdit", Color.WHITE)
	t.set_color("font_uneditable_color", "LineEdit", FAINT)
	t.set_color("font_placeholder_color", "LineEdit", FAINT)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(GOLD, 0.35))
	var bare := StyleBoxEmpty.new()
	bare.content_margin_left = 4
	bare.content_margin_right = 4
	bare.content_margin_top = 4
	bare.content_margin_bottom = 4
	for state in ["normal", "pressed", "disabled", "hover", "hover_pressed", "focus"]: t.set_stylebox(state, "CheckButton", bare)
	for state in ["checked", "checked_mirrored"]: t.set_icon(state, "CheckButton", icon("switch_on"))
	for state in ["unchecked", "unchecked_mirrored"]: t.set_icon(state, "CheckButton", icon("switch_off"))
	for state in ["checked_disabled", "checked_disabled_mirrored"]: t.set_icon(state, "CheckButton", icon("switch_on_dim"))
	for state in ["unchecked_disabled", "unchecked_disabled_mirrored"]: t.set_icon(state, "CheckButton", icon("switch_off_dim"))
	t.set_constant("h_separation", "CheckButton", 10)
	t.set_font_size("font_size", "CheckButton", 14)
	t.set_stylebox("panel", "PopupMenu", flat(Color(0.05, 0.085, 0.095, 0.99), Color(1, 1, 1, 0.14), 12, Vector2(6, 6)))
	t.set_stylebox("hover", "PopupMenu", flat(Color(GOLD, 0.17), CLEAR, 8))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", GOLD_LIT)
	t.set_color("font_disabled_color", "PopupMenu", FAINT)
	t.set_constant("v_separation", "PopupMenu", 10)
	t.set_constant("h_separation", "PopupMenu", 8)
	t.set_constant("item_start_padding", "PopupMenu", 10)
	t.set_constant("item_end_padding", "PopupMenu", 16)
	t.set_font_size("font_size", "PopupMenu", 14)
	for state in ["radio_checked", "radio_checked_disabled"]: t.set_icon(state, "PopupMenu", icon("dot"))
	for state in ["radio_unchecked", "radio_unchecked_disabled", "unchecked", "unchecked_disabled"]: t.set_icon(state, "PopupMenu", icon("blank"))
	for state in ["checked", "checked_disabled"]: t.set_icon(state, "PopupMenu", icon("check"))
	for type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, flat(Color(1, 1, 1, 0.04), CLEAR, 4, Vector2(4, 4)))
		t.set_stylebox("scroll_focus", type, flat(Color(1, 1, 1, 0.04), CLEAR, 4, Vector2(4, 4)))
		t.set_stylebox("grabber", type, flat(Color(1, 1, 1, 0.22), CLEAR, 4, Vector2(4, 4)))
		t.set_stylebox("grabber_highlight", type, flat(Color(GOLD, 0.7), CLEAR, 4, Vector2(4, 4)))
		t.set_stylebox("grabber_pressed", type, flat(GOLD, CLEAR, 4, Vector2(4, 4)))
	t.set_stylebox("slider", "HSlider", flat(Color(1, 1, 1, 0.12), CLEAR, 3, Vector2(0, 3)))
	t.set_stylebox("grabber_area", "HSlider", flat(GOLD, CLEAR, 3, Vector2(0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(GOLD_LIT, CLEAR, 3, Vector2(0, 3)))
	t.set_icon("grabber", "HSlider", icon("grabber"))
	t.set_icon("grabber_highlight", "HSlider", icon("grabber_lit"))
	t.set_icon("grabber_disabled", "HSlider", icon("grabber"))
	t.set_stylebox("background", "ProgressBar", flat(Color(1, 1, 1, 0.09), CLEAR, 4, Vector2.ZERO))
	t.set_stylebox("fill", "ProgressBar", flat(GOLD, CLEAR, 4, Vector2.ZERO))
	t.set_stylebox("panel", "TooltipPanel", flat(Color(0.04, 0.07, 0.08, 0.97), Color(GOLD, 0.34), 9, Vector2(12, 8)))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 13)
	var frame := flat(Color(0.055, 0.09, 0.1, 1), Color(1, 1, 1, 0.16), 12)
	frame.expand_margin_left = 10
	frame.expand_margin_right = 10
	frame.expand_margin_bottom = 10
	frame.expand_margin_top = 40
	t.set_stylebox("embedded_border", "Window", frame)
	t.set_stylebox("embedded_unfocused_border", "Window", frame)
	t.set_color("title_color", "Window", INK)
	t.set_constant("title_height", "Window", 36)
	t.set_icon("close", "Window", icon("close"))
	t.set_icon("close_pressed", "Window", icon("close"))
	t.set_stylebox("panel", "AcceptDialog", flat(Color(0.055, 0.09, 0.1, 1), CLEAR, 0, Vector2(12, 10)))
	cached_theme = t
	return t
