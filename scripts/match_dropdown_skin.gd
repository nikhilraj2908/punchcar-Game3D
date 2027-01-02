extends RefCounted
## Sleek neon-glass dropdown controls, SVG icons, and framing helpers for Match Setup.
const UI := preload("res://scripts/menu_style.gd")
const GARAGE := preload("res://scripts/garage_skin.gd")

const GIFT_TEXTURES := {
	GameConfig.PowerType.TRAP_CIRCLE: preload("res://assets/gameplay/gifts/gift_trap_circle.png"),
	GameConfig.PowerType.TYRE_JAM: preload("res://assets/gameplay/gifts/gift_tyre_jam.png"),
	GameConfig.PowerType.MACHINE_GUN: preload("res://assets/gameplay/gifts/gift_machine_gun.png"),
	GameConfig.PowerType.PUNCH_LOCK: preload("res://assets/gameplay/gifts/gift_punch_lock.png"),
	GameConfig.PowerType.GIANT_GLOVE: preload("res://assets/gameplay/gifts/gift_giant_glove.png"),
	GameConfig.PowerType.SPIN_360: preload("res://assets/gameplay/gifts/gift_spin_360.png"),
	GameConfig.PowerType.IRON_SHIELD: preload("res://assets/gameplay/gifts/gift_iron_shield.png"),
	GameConfig.PowerType.BULLDOZER: preload("res://assets/gameplay/gifts/gift_bulldozer.png"),
	GameConfig.PowerType.DRONE_PUNCH: preload("res://assets/gameplay/gifts/gift_drone_punch.png"),
}

const BORDER_IDLE := Color("#275676")
const BORDER_GLOW := Color("#22e6f5")
const FILL_ROW := Color("#0a1c2e")
const FILL_ACTIVE := Color("#0e324a")
const FILL_DRAWER := Color("#061321")
const SUBTEXT := Color("#96b2ca")
const ACCENT_ORANGE := Color("#ff9e2c")

static var _svg_cache := {}
static var _cta_cache := {}

const ICONS := {
	"clock": '<circle cx="16" cy="17.5" r="10.5" fill="none" stroke="currentColor" stroke-width="2.4"/><path fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" d="M16 11.5V18l4.5 2.8M12 4.5h8M23.5 7.5l2.5 2.5"/>',
	"bot": '<rect x="6" y="9" width="20" height="16" rx="4" fill="none" stroke="currentColor" stroke-width="2.2"/><path stroke="currentColor" stroke-width="2.2" stroke-linecap="round" d="M16 9V4.5M12 20h8M3 16h3M26 16h3"/><circle cx="12" cy="15.2" r="2.1" fill="currentColor"/><circle cx="20" cy="15.2" r="2.1" fill="currentColor"/><circle cx="16" cy="4" r="1.8" fill="currentColor"/>',
	"difficulty": '<rect x="5" y="19" width="5" height="8" rx="1.2" fill="currentColor"/><rect x="13.5" y="13" width="5" height="14" rx="1.2" fill="currentColor"/><rect x="22" y="6" width="5" height="21" rx="1.2" fill="currentColor"/>',
	"camera": '<path fill="none" stroke="currentColor" stroke-width="2.2" stroke-linejoin="round" d="M4 10h15a2.5 2.5 0 0 1 2.5 2.5v9A2.5 2.5 0 0 1 19 24H4a2.5 2.5 0 0 1-2.5-2.5v-9A2.5 2.5 0 0 1 4 10z"/><path fill="currentColor" d="M22.5 14l7-4v14l-7-4z"/>',
	"wheel": '<circle cx="16" cy="16" r="11" fill="none" stroke="currentColor" stroke-width="2.6"/><circle cx="16" cy="16" r="3" fill="currentColor"/><path stroke="currentColor" stroke-width="2.4" stroke-linecap="round" d="M6 14.5h20M16 19v7.5"/>',
	"bolt": '<circle cx="16" cy="16" r="11.5" fill="none" stroke="currentColor" stroke-width="2.0" opacity="0.88"/><path fill="currentColor" d="M17.5 7.5L10.5 17h5l-1 7.5 7-9.5h-5z"/>',
	"chevron_down": '<path fill="currentColor" d="M8 12l8 9 8-9z"/>',
	"chevron_up": '<path fill="currentColor" d="M8 20l8-9 8 9z"/>',
	"arrow_right": '<path fill="none" stroke="currentColor" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round" d="M9 16h13M16.5 9.5L23 16l-6.5 6.5"/>',
	"check": '<path fill="none" stroke="currentColor" stroke-width="3.0" stroke-linecap="round" stroke-linejoin="round" d="M6.5 16.5l6.2 6.2L25.5 9.5"/>',
}

static var _stage_cache := {}


static func svg_icon(key: String, color_hex: String = "#5ce6ff") -> Texture2D:
	var cache_key := "%s_%s" % [key, color_hex]
	if _svg_cache.has(cache_key):
		return _svg_cache[cache_key]
	var body := String(ICONS.get(key, ICONS["bolt"])).replace("currentColor", color_hex)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 32 32">%s</svg>' % body
	var img := Image.new()
	if img.load_svg_from_string(svg, 2.0) != OK:
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_svg_cache[cache_key] = tex
	return tex


static func _icon_rect(parent: Control, tex: Texture2D, r: Rect2) -> void:
	var t := TextureRect.new()
	t.position = r.position
	t.size = r.size
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)


static func field_label(parent: Control, text: String, x: float, y: float, w: float) -> void:
	UI.label(parent, text, Rect2(x, y, w, 18.0), 12, Color("#99b3ca"), true)


static func dropdown_row(parent: Control, node_name: String, icon_key: String, main_txt: String, tag_txt: String, sub_txt: String, is_open: bool, featured: bool, r: Rect2, cb: Callable, nav_arrow: bool = false) -> Button:
	var b := Button.new()
	b.name = node_name
	b.position = r.position
	b.size = r.size
	b.text = ""
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var highlight := is_open or featured
	var fill := Color("#0d2c42") if is_open else (Color("#0b2438") if featured else FILL_ROW)
	var edge := BORDER_GLOW if highlight else (Color("#2c688c") if nav_arrow else BORDER_IDLE)
	var bw := 2 if highlight else 1
	b.add_theme_stylebox_override("normal", UI.style(fill, edge, 8, bw))
	b.add_theme_stylebox_override("hover", UI.style(fill.lightened(0.08), BORDER_GLOW, 8, 2))
	b.add_theme_stylebox_override("pressed", UI.style(fill.darkened(0.12), BORDER_GLOW, 8, 2))
	b.add_theme_stylebox_override("focus", UI.style(fill, BORDER_GLOW, 8, 2))
	b.add_theme_stylebox_override("disabled", UI.style(Color("#081421"), Color("#193044"), 8, 1))
	b.pressed.connect(cb)
	parent.add_child(b)

	var icon_sz := 24.0 if sub_txt.is_empty() else 26.0
	_icon_rect(b, svg_icon(icon_key, "#5ce6ff" if highlight else "#64d8f2"), Rect2(12.0, (r.size.y - icon_sz) * 0.5, icon_sz, icon_sz))

	var tx := 46.0
	var tw := r.size.x - 84.0
	if sub_txt.is_empty():
		if tag_txt.is_empty():
			UI.label(b, main_txt, Rect2(tx, 0.0, tw, r.size.y), 16, UI.WHITE, true)
		else:
			var main_w := UI.HEADING.get_string_size(main_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			UI.label(b, main_txt, Rect2(tx, 0.0, main_w + 8.0, r.size.y), 16, UI.WHITE, true)
			UI.label(b, tag_txt, Rect2(tx + main_w + 10.0, 1.0, maxf(40.0, tw - main_w - 10.0), r.size.y), 15, SUBTEXT, false)
	else:
		UI.label(b, main_txt, Rect2(tx, 5.0, tw, 24.0), 17, UI.WHITE, true)
		UI.label(b, sub_txt, Rect2(tx, 29.0, tw, 20.0), 12, SUBTEXT, false)

	var right_key := "arrow_right" if nav_arrow else ("chevron_up" if is_open else "chevron_down")
	var chev := svg_icon(right_key, "#4fe8ff" if (highlight or nav_arrow) else "#9db8cf")
	var right_sz := 18.0 if nav_arrow else 16.0
	_icon_rect(b, chev, Rect2(r.size.x - 32.0, (r.size.y - right_sz) * 0.5, right_sz, right_sz))
	return b


static func drawer_panel(parent: Control, r: Rect2) -> Panel:
	UI.panel(parent, Rect2(r.position + Vector2(0.0, 6.0), r.size), Color(0.0, 0.02, 0.05, 0.68), Color.TRANSPARENT, 12, 0)
	var p := UI.panel(parent, r, FILL_DRAWER, BORDER_GLOW, 10, 2)
	GARAGE.rule(parent, Rect2(r.position.x + 18.0, r.position.y, r.size.x - 36.0, 2.0), BORDER_GLOW)
	return p


static func drawer_option(parent: Control, node_name: String, title: String, sub_txt: String, selected: bool, r: Rect2, cb: Callable, accent: Color = BORDER_GLOW) -> Button:
	var b := Button.new()
	b.name = node_name
	b.position = r.position
	b.size = r.size
	b.text = ""
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var fill := FILL_ACTIVE if selected else Color("#0b1d2f")
	var edge := BORDER_GLOW if selected else Color("#1c415c")
	b.add_theme_stylebox_override("normal", UI.style(fill, edge, 7, 2 if selected else 1))
	b.add_theme_stylebox_override("hover", UI.style(fill.lightened(0.10), BORDER_GLOW, 7, 2))
	b.add_theme_stylebox_override("pressed", UI.style(fill.darkened(0.12), BORDER_GLOW, 7, 2))
	b.add_theme_stylebox_override("focus", UI.style(fill, BORDER_GLOW, 7, 2))
	b.pressed.connect(cb)
	parent.add_child(b)

	UI.rect(b, Rect2(3.0, 6.0, 4.0, r.size.y - 12.0), accent if selected else Color(accent.r, accent.g, accent.b, 0.35))
	if sub_txt.is_empty():
		UI.label(b, title, Rect2(16.0, 0.0, r.size.x - 48.0, r.size.y), 15, UI.WHITE, true)
	else:
		UI.label(b, title, Rect2(16.0, 3.0, r.size.x - 48.0, 22.0), 15, UI.WHITE, true)
		UI.label(b, sub_txt, Rect2(16.0, 24.0, r.size.x - 48.0, 20.0), 11, SUBTEXT, false)
	if selected:
		_icon_rect(b, svg_icon("check", "#4fe8ff"), Rect2(r.size.x - 30.0, (r.size.y - 16.0) * 0.5, 16.0, 16.0))
	return b


static func selected_arena_frame(parent: Control, arena_tex: Texture2D, arena_name: String, r: Rect2) -> TextureRect:
	var head_h := 34.0
	UI.panel(parent, r, Color("#05111c"), Color("#296385"), 12, 2)
	UI.panel(parent, Rect2(r.position.x + 1.0, r.position.y + 1.0, r.size.x - 2.0, head_h), Color("#081d2f"), Color("#1e4e6e"), 10, 1)
	GARAGE.rule(parent, Rect2(r.position.x + 28.0, r.position.y, minf(210.0, r.size.x * 0.32), 2.0), BORDER_GLOW)
	UI.label(parent, "/", Rect2(r.position.x + 14.0, r.position.y + 3.0, 16.0, head_h - 4.0), 17, ACCENT_ORANGE, true)
	UI.label(parent, "SELECTED ARENA", Rect2(r.position.x + 28.0, r.position.y + 3.0, 240.0, head_h - 4.0), 17, UI.WHITE, true)
	UI.label(parent, arena_name.to_upper(), Rect2(r.position.x + r.size.x - 280.0, r.position.y + 4.0, 264.0, head_h - 6.0), 14, BORDER_GLOW, true, HORIZONTAL_ALIGNMENT_RIGHT)

	var hero := UI.image_rect(parent, arena_tex, Rect2(r.position.x + 4.0, r.position.y + head_h + 2.0, r.size.x - 8.0, r.size.y - head_h - 6.0), true)
	hero.name = "ArenaHero"
	UI.panel(parent, Rect2(r.position.x + 4.0, r.position.y + head_h + 2.0, r.size.x - 8.0, r.size.y - head_h - 6.0), Color.TRANSPARENT, Color("#245a7a"), 9, 1)
	return hero


static func _cta_skin(w: int, h: int) -> Texture2D:
	var key := "%d_%d" % [w, h]
	if _cta_cache.has(key):
		return _cta_cache[key]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">' % [w, h]
	svg += '<defs>'
	svg += '<linearGradient id="bg" x1="0" y1="0.2" x2="1" y2="0.8">'
	svg += '<stop offset="0%" stop-color="#1fe6f7"/><stop offset="52%" stop-color="#5ce1cf"/><stop offset="100%" stop-color="#ffc04d"/>'
	svg += '</linearGradient>'
	svg += '<linearGradient id="rim" x1="0" y1="0" x2="1" y2="0">'
	svg += '<stop offset="0%" stop-color="#a5f9ff"/><stop offset="100%" stop-color="#ffe6a8"/>'
	svg += '</linearGradient>'
	svg += '</defs>'
	svg += '<rect x="1" y="1" width="%d" height="%d" rx="11" fill="url(#rim)"/>' % [w - 2, h - 2]
	svg += '<rect x="3" y="3" width="%d" height="%d" rx="9" fill="url(#bg)"/>' % [w - 6, h - 6]
	svg += '<path d="M24 3H%d" stroke="#ffffff" stroke-width="1.5" opacity="0.55"/>' % [w - 24]
	svg += '<path d="M%d 3l24 %dH%dl-24 -%dZ" fill="#ffffff" opacity="0.16"/>' % [w - 110, h - 6, w - 134, h - 6]
	svg += '</svg>'
	var img := Image.new()
	if img.load_svg_from_string(svg, 2.0) != OK:
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cta_cache[key] = tex
	return tex


static func cta_button(parent: Control, node_name: String, label_txt: String, r: Rect2, cb: Callable, pt: int = 27) -> Button:
	var b := Button.new()
	b.name = node_name
	b.position = r.position
	b.size = r.size
	b.text = ""
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var art := _cta_skin(roundi(r.size.x), roundi(r.size.y))
	var mods := {"normal": Color.WHITE, "hover": Color(1.08, 1.08, 1.08), "pressed": Color(0.84, 0.88, 0.92), "disabled": Color(0.55, 0.55, 0.55, 0.55)}
	for state in mods:
		var st := StyleBoxTexture.new()
		st.texture = art
		st.modulate_color = mods[state]
		b.add_theme_stylebox_override(state, st)
	b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, BORDER_GLOW, 11, 2))
	b.pressed.connect(cb)
	parent.add_child(b)
	UI.label(b, label_txt, Rect2(14.0, 2.0, r.size.x - 28.0, r.size.y - 4.0), pt, Color("#041621"), true, HORIZONTAL_ALIGNMENT_CENTER)
	return b


static func start_cta(parent: Control, node_name: String, r: Rect2, cb: Callable) -> Button:
	return cta_button(parent, node_name, "START MATCH  »", r, cb, 27)


static func power_stage_bg(accent: Color) -> Texture2D:
	var hex := accent.to_html(false)
	if _stage_cache.has(hex):
		return _stage_cache[hex]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="180" height="168" viewBox="0 0 180 168">'
	svg += '<defs><radialGradient id="g" cx="0.5" cy="0.52" r="0.55">'
	svg += '<stop offset="0%%" stop-color="#%s" stop-opacity="0.46"/>' % hex
	svg += '<stop offset="55%%" stop-color="#%s" stop-opacity="0.16"/>' % hex
	svg += '<stop offset="100%" stop-color="#05111c" stop-opacity="0.96"/>'
	svg += '</radialGradient></defs>'
	svg += '<rect width="180" height="168" rx="9" fill="#061422"/>'
	svg += '<rect width="180" height="168" rx="9" fill="url(#g)"/>'
	svg += '<ellipse cx="90" cy="140" rx="64" ry="11" fill="#%s" opacity="0.22"/>' % hex
	svg += '<path d="M10 148h160" stroke="#%s" stroke-width="1.2" opacity="0.35"/>' % hex
	svg += '</svg>'
	var img := Image.new()
	if img.load_svg_from_string(svg, 1.5) != OK:
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_stage_cache[hex] = tex
	return tex


static func power_card(parent: Control, node_name: String, p_type: int, info: Dictionary, r: Rect2) -> void:
	var accent: Color = info.get("color", BORDER_GLOW)
	var rim := Color(lerpf(0.22, accent.r, 0.55), lerpf(0.45, accent.g, 0.55), lerpf(0.62, accent.b, 0.55))
	var card := UI.panel(parent, r, Color(0.025, 0.068, 0.125, 0.94), rim, 10, 2)
	card.name = node_name
	GARAGE.rule(card, Rect2(18.0, 0.0, r.size.x * 0.34, 2.0), accent)

	var bay_w := 158.0
	var bay_h := r.size.y - 16.0
	UI.panel(card, Rect2(8.0, 8.0, bay_w, bay_h), Color("#061321"), Color(accent.r, accent.g, accent.b, 0.42), 8, 1)
	UI.image_rect(card, power_stage_bg(accent), Rect2(9.0, 9.0, bay_w - 2.0, bay_h - 2.0), true)
	var gift_tex: Texture2D = GIFT_TEXTURES.get(p_type, GIFT_TEXTURES[GameConfig.PowerType.TRAP_CIRCLE])
	UI.image_rect(card, gift_tex, Rect2(20.0, 14.0, bay_w - 24.0, bay_h - 12.0), false)

	var tx := 8.0 + bay_w + 14.0
	var tw := r.size.x - tx - 12.0
	UI.rect(card, Rect2(tx, 14.0, 4.0, 22.0), accent)
	var title := UI.label(card, String(info["name"]).to_upper(), Rect2(tx + 10.0, 10.0, tw - 10.0, 28.0), 16, UI.WHITE, true)
	title.clip_text = true
	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	desc.position = Vector2(tx, 44.0)
	desc.size = Vector2(tw, 78.0)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc.add_theme_font_override("font", UI.REGULAR)
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", Color("#bad3e7"))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.text = String(info["desc"])
	card.add_child(desc)

	var pill_w := 124.0
	var pill_h := 25.0
	var pill := UI.panel(card, Rect2(r.size.x - pill_w - 12.0, r.size.y - pill_h - 10.0, pill_w, pill_h), Color("#0a1f32"), Color("#366c8e"), 6, 1)
	UI.panel(pill, Rect2(10.0, 9.0, 7.0, 7.0), accent, Color.TRANSPARENT, 4, 0)
	UI.label(pill, "EQUIPPED • 5s", Rect2(22.0, 1.0, pill_w - 26.0, pill_h - 2.0), 11, UI.WHITE, true)
