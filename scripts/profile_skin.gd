extends RefCounted
## UI visual components and SVG/avatar helpers for the Player Profile Page.
const UI := preload("res://scripts/menu_style.gd")
const GARAGE := preload("res://scripts/garage_skin.gd")
const AVATARS := preload("res://assets/ui/profile/driver_avatars.png")

static var _svg_cache: Dictionary = {}
static var _avatar_cache: Dictionary = {}
static var _paint_cache: Dictionary = {}

const SVG_ICONS := {
	"matches": '<rect x="3" y="9" width="26" height="14" rx="7"/><circle cx="10" cy="16" r="2.2" fill="#091828"/><circle cx="22" cy="14" r="1.5" fill="#091828"/><circle cx="22" cy="18.5" r="1.5" fill="#091828"/><path d="M8.5 16h3M10 14.5v3" stroke="#091828" stroke-width="1.6"/>',
	"wins": '<path d="M9 5h14v7a7 7 0 0 1-14 0V5z"/><path d="M5 7h4v4H6a2 2 0 0 1-1-4zm22 0h-4v4h3a2 2 0 0 0 1-4z"/><rect x="14" y="18" width="4" height="5"/><rect x="10" y="23" width="12" height="3.5" rx="1"/>',
	"kos": '<path d="M5 24L22 7l3 3L8 27zM27 24L10 7l-3 3 17 17z"/><path d="M3 26l4-4M29 26l-4-4" stroke="#5fd3ff" stroke-width="2.5"/>',
	"damage": '<polygon points="16,2 19,10 28,6 22,14 30,18 21,21 24,29 16,24 9,29 11,21 2,18 10,14 5,6 13,10"/>',
	"streak": '<path d="M18 2c2 5-3 8-3 13 0 2 1.2 3.5 2.8 4-.4-1.8.8-3.6 2.6-4.6 2.4 1.8 3.6 4.4 2.6 7.4A9 9 0 0 1 7 19c0-6.2 4.6-10.5 11-17zm-1.5 14a3.5 3.5 0 0 0-3 3.6c0 2.2 1.8 4 4 4s3.8-1.6 3.8-3.8c0-1.8-1.2-3.2-2.8-4.2z"/>',
	"car": '<path d="M4 17l3-6h13l4 5h4v5h-3a3 3 0 0 1-6 0H12a3 3 0 0 1-6 0H3v-4z"/><circle cx="9" cy="21" r="2.2" fill="#091828"/><circle cx="22" cy="21" r="2.2" fill="#091828"/>',
	"edit": '<path d="M5 22l15-15 5 5-15 15H5v-5zm17-17l3-3 5 5-3 3z"/>',
	"rank": '<rect x="3" y="16" width="7" height="12" rx="1"/><rect x="12.5" y="10" width="7" height="18" rx="1"/><rect x="22" y="19" width="7" height="9" rx="1"/><polygon points="16,2 17.8,5.8 22,6.4 19,9.3 19.7,13.5 16,11.5 12.3,13.5 13,9.3 10,6.4 14.2,5.8"/>',
	"lock": '<rect x="7" y="14" width="18" height="13" rx="3"/><path fill="none" stroke="currentColor" stroke-width="3" d="M11 14v-3.5a5 5 0 0 1 10 0V14"/>',
	"check": '<path fill="none" stroke="#ffffff" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round" d="M6 17l7 7L26 9"/>',
	"wheel": '<circle cx="16" cy="16" r="12" fill="none" stroke="currentColor" stroke-width="3.6"/><circle cx="16" cy="16" r="4.5"/><path fill="none" stroke="currentColor" stroke-width="2.2" d="M16 4v7.5M16 20.5V28M4 16h7.5M20.5 16H28M7.5 7.5l5.3 5.3M19.2 19.2l5.3 5.3M24.5 7.5l-5.3 5.3M12.8 19.2l-5.3 5.3"/>',
	"glove": '<path d="M12 5a9 9 0 0 1 12 4c3 3.5 2 10-2 13l-3 5H8l-2-5c-2.5-3-2-8 1-11l2-2c1.2-2.2 2.2-3.5 3-4zm-4 17h12v3H8z"/>',
	"trail": '<polygon points="18,2 7,17 15,17 13,30 25,14 17,14"/>',
	"paint": '<path d="M16 3C8.5 3 3 8.5 3 15.8c0 5.4 3.8 8.4 7.8 8.4 2.2 0 3.2-1.2 2.6-3-.6-1.8.4-3.2 2.8-3.2h4.2c4.4 0 8.6-3 8.6-7.6C29 6.2 23.2 3 16 3zM9.5 14.5a2 2 0 1 1 0-4 2 2 0 0 1 0 4zm5-4a2 2 0 1 1 0-4 2 2 0 0 1 0 4zm6 1a2 2 0 1 1 0-4 2 2 0 0 1 0 4zm4 4.5a2 2 0 1 1 0-4 2 2 0 0 1 0 4z"/>',
}


static func fmt_num(value: int) -> String:
	var sign_prefix := "-" if value < 0 else ""
	var raw := str(absi(value))
	var out := ""
	var count := 0
	for i in range(raw.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = raw[i] + out
		count += 1
	return sign_prefix + out


static func svg_icon(key: String, color_hex: String = "#5fd3ff") -> Texture2D:
	var cache_key := "%s_%s" % [key, color_hex]
	if _svg_cache.has(cache_key):
		return _svg_cache[cache_key]
	var body: String = String(SVG_ICONS.get(key, SVG_ICONS["car"])).replace("currentColor", color_hex)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 32 32"><g fill="%s">%s</g></svg>' % [color_hex, body]
	var img := Image.new()
	if img.load_svg_from_string(svg, 2.0) != OK:
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_svg_cache[cache_key] = tex
	return tex


static func avatar_tex(index: int) -> AtlasTexture:
	var idx := clampi(index, 0, 3)
	if _avatar_cache.has(idx):
		return _avatar_cache[idx]
	var atlas := AtlasTexture.new()
	atlas.atlas = AVATARS
	var col := idx % 2
	var row := int(idx / 2.0)
	atlas.region = Rect2(float(col) * 512.0, float(row) * 512.0, 512.0, 512.0)
	atlas.filter_clip = true
	_avatar_cache[idx] = atlas
	return atlas


static func hex_avatar(parent: Control, r: Rect2, index: int, rim_col: Color = Color("#38bdf8")) -> Control:
	var holder := Control.new()
	holder.position = r.position
	holder.size = r.size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)

	var frame := HexFrameControl.new()
	frame.size = r.size
	frame.rim_color = rim_col
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(frame)

	var img := TextureRect.new()
	img.position = Vector2(2.0, 2.0)
	img.size = r.size - Vector2(4.0, 4.0)
	img.texture = avatar_tex(index)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_SCALE
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(img)

	var overlay := HexFrameControl.new()
	overlay.size = r.size
	overlay.rim_color = rim_col
	overlay.outline_only = true
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(overlay)
	return holder


static func stat_tile(parent: Control, r: Rect2, icon_key: String, title: String, value_txt: String, accent_note: String = "", icon_hex: String = "#67d7ff") -> void:
	UI.panel(parent, r, Color(0.038, 0.092, 0.170, 0.94), Color("#2b587a"), 9, 1)
	var icon := TextureRect.new()
	icon.position = Vector2(r.position.x + 11.0, r.position.y + (r.size.y - 24.0) * 0.5)
	icon.size = Vector2(24.0, 24.0)
	icon.texture = svg_icon(icon_key, icon_hex)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)

	var tx := r.position.x + 42.0
	var tw := r.size.x - 50.0
	UI.label(parent, title, Rect2(tx, r.position.y + 9.0, tw, 15.0), 10, Color("#9bb8ce"), true)
	var full_val := value_txt if accent_note.is_empty() else "%s %s" % [value_txt, accent_note]
	var pt := 16
	while GARAGE.BOLD.get_string_size(full_val, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > tw and pt > 10:
		pt -= 1
	var val_lbl := UI.label(parent, full_val, Rect2(tx, r.position.y + 27.0, tw, 24.0), pt, Color("#ffffff"), false)
	val_lbl.add_theme_font_override("font", GARAGE.BOLD)


static func _make_badge(parent: Control, r: Rect2, unlocked: bool, equipped: bool, lock_label: String) -> void:
	if not unlocked:
		if lock_label.is_empty():
			return
		var lpill_w := minf(90.0, r.size.x - 14.0)
		UI.panel(parent, Rect2(r.size.x - lpill_w - 7.0, 7.0, lpill_w, 18.0), Color(0.06, 0.09, 0.16, 0.94), Color("#fbbf24"), 5, 1)
		var lp := UI.label(parent, lock_label.to_upper(), Rect2(r.size.x - lpill_w - 7.0, 6.0, lpill_w, 19.0), 9, Color("#fbbf24"), true, HORIZONTAL_ALIGNMENT_CENTER)
		lp.add_theme_font_override("font", GARAGE.BOLD)
	elif equipped:
		var badge_w := minf(76.0, r.size.x - 14.0)
		UI.panel(parent, Rect2(r.size.x - badge_w - 7.0, 7.0, badge_w, 18.0), Color("#20e4f7"), Color("#7afaff"), 5, 1)
		var eq := UI.label(parent, "EQUIPPED", Rect2(r.size.x - badge_w - 7.0, 6.0, badge_w, 19.0), 9, Color("#041c2b"), true, HORIZONTAL_ALIGNMENT_CENTER)
		eq.add_theme_font_override("font", GARAGE.BOLD)
	else:
		var badge_w := minf(78.0, r.size.x - 14.0)
		UI.panel(parent, Rect2(r.size.x - badge_w - 7.0, 7.0, badge_w, 18.0), Color("#179e46"), Color("#4ade80"), 5, 1)
		var ul := UI.label(parent, "UNLOCKED", Rect2(r.size.x - badge_w - 7.0, 6.0, badge_w, 19.0), 9, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
		ul.add_theme_font_override("font", GARAGE.BOLD)


static func paint_emblem(parent: Control, r: Rect2, p_item: Dictionary) -> TextureRect:
	var c1: Color = p_item.get("primary", Color("#ef4444"))
	var c2: Color = p_item.get("secondary", Color("#991b1b"))
	var c3: Color = p_item.get("stripe", Color("#fef08a"))
	var c4: Color = p_item.get("visor", Color("#38bdf8"))
	var key := "%s_%s_%s_%s" % [c1.to_html(false), c2.to_html(false), c3.to_html(false), c4.to_html(false)]
	if not _paint_cache.has(key):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
		svg += '<defs>'
		svg += '<linearGradient id="coat" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#' + c1.lightened(0.26).to_html(false) + '"/><stop offset="55%" stop-color="#' + c1.to_html(false) + '"/><stop offset="100%" stop-color="#' + c2.to_html(false) + '"/></linearGradient>'
		svg += '<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#a5f3fc"/><stop offset="100%" stop-color="#1d4466"/></linearGradient>'
		svg += '<clipPath id="orb"><circle cx="64" cy="64" r="47"/></clipPath>'
		svg += '</defs>'
		svg += '<circle cx="64" cy="64" r="53" fill="url(#rim)"/>'
		svg += '<circle cx="64" cy="64" r="48" fill="#091a2d"/>'
		svg += '<g clip-path="url(#orb)"><rect x="14" y="14" width="100" height="100" fill="url(#coat)"/>'
		svg += '<polygon points="10,95 95,10 116,10 10,116" fill="#' + c3.to_html(false) + '" opacity="0.92"/>'
		svg += '<polygon points="50,118 118,50 118,64 64,118" fill="#' + c4.to_html(false) + '" opacity="0.52"/>'
		svg += '<ellipse cx="46" cy="40" rx="26" ry="13" transform="rotate(-34 46 40)" fill="#ffffff" opacity="0.34"/>'
		svg += '</g>'
		svg += '<circle cx="64" cy="64" r="47" fill="none" stroke="#ffffff" stroke-opacity="0.26" stroke-width="2"/>'
		svg += '</svg>'
		var img := Image.new()
		if img.load_svg_from_string(svg, 2.0) == OK:
			img.generate_mipmaps()
			_paint_cache[key] = ImageTexture.create_from_image(img)
		else:
			_paint_cache[key] = null
	var tr := TextureRect.new()
	tr.position = r.position
	tr.size = r.size
	tr.texture = _paint_cache[key]
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr)
	return tr


static func showcase_card(parent: Control, node_name: String, title: String, tex: Texture2D, r: Rect2, unlocked: bool, equipped: bool, cb: Callable, lock_label: String = "Locked", cover_art: bool = false, rim_pad: float = 8.0, paint_item: Dictionary = {}) -> Button:
	var b := Button.new()
	b.name = node_name
	b.position = r.position
	b.size = r.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.clip_contents = true
	var bg := Color(0.052, 0.138, 0.212, 0.96) if equipped else (Color(0.036, 0.088, 0.156, 0.94) if unlocked else Color(0.026, 0.052, 0.098, 0.92))
	var edge := Color("#22f3ff") if equipped else (Color("#2c5f84") if unlocked else Color("#203448"))
	var bw := 2 if equipped else 1
	b.add_theme_stylebox_override("normal", UI.style(bg, edge, 11, bw))
	b.add_theme_stylebox_override("hover", UI.style(bg.lightened(0.14), Color("#67e8f9") if unlocked else Color("#fbbf24"), 11, 2))
	b.add_theme_stylebox_override("pressed", UI.style(bg.darkened(0.15), Color.WHITE, 11, 2))
	b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#67e8f9"), 11, 2))
	b.pressed.connect(cb)
	parent.add_child(b)

	# Subtle top inner sheen inside showcase card matching dark studio lighting
	UI.panel(b, Rect2(6.0, 28.0, r.size.x - 12.0, r.size.y - 68.0), Color(0.058, 0.136, 0.228, 0.42), Color.TRANSPARENT, 9, 0)
	var art_r := Rect2(rim_pad, 32.0, r.size.x - rim_pad * 2.0, r.size.y - 78.0)
	if not paint_item.is_empty():
		var side := minf(art_r.size.x - 8.0, art_r.size.y - 12.0)
		var pr := Rect2(art_r.position.x + (art_r.size.x - side) * 0.5, art_r.position.y + (art_r.size.y - side) * 0.5, side, side)
		var emb := paint_emblem(b, pr, paint_item)
		if not unlocked:
			emb.modulate = Color(0.45, 0.50, 0.62, 0.55)
	elif tex != null:
		var art := UI.image_rect(b, tex, art_r, cover_art)
		if not unlocked:
			art.modulate = Color(0.45, 0.50, 0.62, 0.55)

	if not unlocked:
		UI.rect(b, Rect2(2.0, 2.0, r.size.x - 4.0, r.size.y - 4.0), Color(0.03, 0.06, 0.11, 0.34))
		var lock_tex := TextureRect.new()
		lock_tex.position = Vector2((r.size.x - 28.0) * 0.5, art_r.position.y + (art_r.size.y - 28.0) * 0.5)
		lock_tex.size = Vector2(28.0, 28.0)
		lock_tex.texture = svg_icon("lock", "#cbd5e1")
		lock_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock_tex)

	_make_badge(b, r, unlocked, equipped, lock_label)

	var cap_txt := title.to_upper()
	var pt := 13
	while GARAGE.BOLD.get_string_size(cap_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > r.size.x - 14.0 and pt > 8:
		pt -= 1
	var cap_lbl := UI.label(b, cap_txt, Rect2(6.0, r.size.y - 36.0, r.size.x - 12.0, 28.0), pt, Color.WHITE if unlocked else Color("#94a3b8"), false, HORIZONTAL_ALIGNMENT_CENTER)
	cap_lbl.add_theme_font_override("font", GARAGE.BOLD)
	cap_lbl.clip_text = true
	return b


static func loadout_slot(parent: Control, node_name: String, slot_label: String, item_name: String, tex: Texture2D, r: Rect2, cb: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.position = r.position
	b.size = r.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", UI.style(Color(0.044, 0.112, 0.188, 0.94), Color("#2d6488"), 10, 1))
	b.add_theme_stylebox_override("hover", UI.style(Color(0.068, 0.158, 0.254, 0.98), Color("#38bdf8"), 10, 2))
	b.add_theme_stylebox_override("pressed", UI.style(Color(0.032, 0.088, 0.150, 0.98), Color("#7afaff"), 10, 2))
	b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#67e8f9"), 10, 2))
	b.pressed.connect(cb)
	parent.add_child(b)

	var thumb_s := r.size.y - 16.0
	UI.panel(b, Rect2(8.0, 8.0, thumb_s, thumb_s), Color(0.024, 0.062, 0.112, 0.95), Color("#245274"), 8, 1)
	if tex != null:
		UI.image_rect(b, tex, Rect2(12.0, 12.0, thumb_s - 8.0, thumb_s - 8.0), false)

	var pill_w := 68.0
	UI.panel(b, Rect2(r.size.x - pill_w - 8.0, 7.0, pill_w, 16.0), Color(0.11, 0.44, 0.62, 0.92), Color("#38bdf8"), 4, 1)
	var eq := UI.label(b, "EQUIPPED", Rect2(r.size.x - pill_w - 8.0, 6.0, pill_w, 17.0), 8, Color("#e0f7ff"), true, HORIZONTAL_ALIGNMENT_CENTER)
	eq.add_theme_font_override("font", GARAGE.BOLD)

	var tx := thumb_s + 16.0
	var tw := r.size.x - tx - 10.0
	UI.label(b, slot_label.to_upper(), Rect2(tx, 14.0, tw, 15.0), 10, Color("#7dd3fc"), true)
	var val_txt := item_name.to_upper()
	var pt := 14
	while GARAGE.BOLD.get_string_size(val_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > tw and pt > 9:
		pt -= 1
	var nl := UI.label(b, val_txt, Rect2(tx, 32.0, tw, 24.0), pt, Color("#ffffff"), false)
	nl.add_theme_font_override("font", GARAGE.BOLD)
	nl.clip_text = true
	return b


static func collection_card(parent: Control, node_name: String, title: String, tex: Texture2D, r: Rect2, unlocked: bool, equipped: bool, cb: Callable, lock_label: String = "Locked", cover_art: bool = false, rim_pad: float = 4.0) -> Button:
	var b := Button.new()
	b.name = node_name
	b.position = r.position
	b.size = r.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.clip_contents = true
	var bg := Color(0.045, 0.125, 0.185, 0.92) if equipped else (Color("#0d2236") if unlocked else Color("#09131f"))
	var edge := Color("#22f3ff") if equipped else (Color("#346583") if unlocked else Color("#24374a"))
	var bw := 2 if equipped else 1
	b.add_theme_stylebox_override("normal", UI.style(bg, edge, 8, bw))
	b.add_theme_stylebox_override("hover", UI.style(bg.lightened(0.14), Color("#67e8f9") if unlocked else Color("#fbbf24"), 8, 2))
	b.add_theme_stylebox_override("pressed", UI.style(bg.darkened(0.15), Color.WHITE, 8, 2))
	b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#67e8f9"), 8, 2))
	b.pressed.connect(cb)
	parent.add_child(b)

	var label_h := 20.0
	var art_r := Rect2(rim_pad, 21.0, r.size.x - rim_pad * 2.0, r.size.y - label_h - 23.0)
	var art := UI.image_rect(b, tex, art_r, cover_art)
	if not unlocked:
		art.modulate = Color(0.45, 0.50, 0.62, 0.55)
		UI.rect(b, Rect2(2.0, 2.0, r.size.x - 4.0, r.size.y - 4.0), Color(0.03, 0.06, 0.11, 0.38))
		var lock_tex := TextureRect.new()
		lock_tex.position = Vector2((r.size.x - 24.0) * 0.5, (art_r.size.y - 20.0) * 0.5)
		lock_tex.size = Vector2(24.0, 24.0)
		lock_tex.texture = svg_icon("lock", "#cbd5e1")
		lock_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock_tex)
		if not lock_label.is_empty():
			var lpill_w := minf(88.0, r.size.x - 10.0)
			UI.panel(b, Rect2(r.size.x - lpill_w - 5.0, 5.0, lpill_w, 15.0), Color(0.06, 0.09, 0.16, 0.94), Color("#fbbf24"), 4, 1)
			var lp := UI.label(b, lock_label.to_upper(), Rect2(r.size.x - lpill_w - 5.0, 4.0, lpill_w, 16.0), 8, Color("#fbbf24"), true, HORIZONTAL_ALIGNMENT_CENTER)
			lp.add_theme_font_override("font", GARAGE.BOLD)
	elif equipped:
		UI.panel(b, Rect2(5.0, 5.0, minf(66.0, r.size.x - 10.0), 15.0), Color("#20e4f7"), Color.TRANSPARENT, 4, 0)
		var eq := UI.label(b, "EQUIPPED", Rect2(5.0, 4.0, minf(66.0, r.size.x - 10.0), 16.0), 9, Color("#051f2e"), true, HORIZONTAL_ALIGNMENT_CENTER)
		eq.add_theme_font_override("font", GARAGE.BOLD)
	else:
		var badge_w := minf(74.0, r.size.x - 10.0)
		UI.panel(b, Rect2(r.size.x - badge_w - 5.0, 5.0, badge_w, 15.0), Color("#189c46"), Color("#4ade80"), 4, 1)
		var ul := UI.label(b, "UNLOCKED", Rect2(r.size.x - badge_w - 5.0, 4.0, badge_w, 16.0), 8, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
		ul.add_theme_font_override("font", GARAGE.BOLD)

	UI.rect(b, Rect2(1.0, r.size.y - label_h, r.size.x - 2.0, label_h - 1.0), Color("#0b2c3d") if equipped else (Color("#0a192a") if unlocked else Color("#09111d")))
	var cap_txt := title
	var pt := 11
	while UI.REGULAR.get_string_size(cap_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > r.size.x - 10.0 and pt > 7:
		pt -= 1
	var cap_lbl := UI.label(b, cap_txt, Rect2(5.0, r.size.y - label_h - 1.0, r.size.x - 10.0, label_h), pt, Color.WHITE if unlocked else Color("#94a3b8"), false, HORIZONTAL_ALIGNMENT_CENTER)
	cap_lbl.clip_text = true
	return b


class HexFrameControl extends Control:
	var rim_color := Color("#38bdf8")
	var outline_only := false

	func _draw() -> void:
		var c := size * 0.5
		var rx := size.x * 0.457
		var ry := size.y * 0.477
		var pts := PackedVector2Array([
			Vector2(c.x, c.y - ry),
			Vector2(c.x + rx, c.y - ry * 0.48),
			Vector2(c.x + rx, c.y + ry * 0.48),
			Vector2(c.x, c.y + ry),
			Vector2(c.x - rx, c.y + ry * 0.48),
			Vector2(c.x - rx, c.y - ry * 0.48),
		])
		if not outline_only:
			draw_colored_polygon(pts, Color("#0a1c2e"))
			return
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#071523"), 4.2, true)
		draw_polyline(pts + PackedVector2Array([pts[0]]), rim_color, 2.2, true)
