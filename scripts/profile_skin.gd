extends RefCounted
## UI visual components and SVG/avatar helpers for the Player Profile Page.
const UI := preload("res://scripts/menu_style.gd")
const GARAGE := preload("res://scripts/garage_skin.gd")
const AVATARS := preload("res://assets/ui/profile/driver_avatars.png")

static var _svg_cache: Dictionary = {}
static var _avatar_cache: Dictionary = {}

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


static func stat_tile(parent: Control, r: Rect2, icon_key: String, title: String, value_txt: String, accent_note: String = "") -> void:
	UI.panel(parent, r, Color(0.035, 0.088, 0.165, 0.92), Color("#2d5a7b"), 8, 1)
	var icon := TextureRect.new()
	icon.position = Vector2(r.position.x + 10.0, r.position.y + (r.size.y - 24.0) * 0.5)
	icon.size = Vector2(24.0, 24.0)
	icon.texture = svg_icon(icon_key, "#67d7ff")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)

	var tx := r.position.x + 40.0
	var tw := r.size.x - 48.0
	UI.label(parent, title, Rect2(tx, r.position.y + 8.0, tw, 15.0), 10, Color("#9bb8ce"), true)
	var full_val := value_txt if accent_note.is_empty() else "%s  %s" % [value_txt, accent_note]
	var pt := 15
	while GARAGE.BOLD.get_string_size(full_val, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > tw and pt > 10:
		pt -= 1
	var val_lbl := UI.label(parent, full_val, Rect2(tx, r.position.y + 26.0, tw, 24.0), pt, Color("#ffffff"), false)
	val_lbl.add_theme_font_override("font", GARAGE.BOLD)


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
