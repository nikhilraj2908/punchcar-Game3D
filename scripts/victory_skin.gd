extends RefCounted
## Custom vector skins, metallic trapezoids, corner brackets, and stat icons for VictoryUI.
const UI := preload("res://scripts/menu_style.gd")

static var _tex_cache := {}

const ICONS := {
	"fist": '<circle cx="16" cy="16" r="13.5" fill="#182a3c" stroke="#ff9e44" stroke-width="2"/><path fill="#fff3e0" d="M10.5 14c0-2 1.4-3.2 2.8-3.2 1 0 1.8.5 2.1 1.1.4-.9 1.3-1.4 2.4-1.4 1.2 0 2.1.6 2.4 1.4.5-.6 1.3-.9 2.2-.9 1.5 0 2.6 1.1 2.6 2.8v4.2c0 3.2-2.6 5.5-6.2 5.5h-2.5c-3.3 0-5.8-2.2-5.8-5.4V14z"/><path fill="#ff9e44" d="M9 17.5h4.2l1.6 2.5H9.5z"/>',
	"coin": '<circle cx="16" cy="16" r="13" fill="#b45309" stroke="#fde047" stroke-width="2.2"/><circle cx="16" cy="16" r="9.5" fill="#facc15"/><path fill="none" stroke="#92400e" stroke-width="2.2" stroke-linecap="round" d="M16 10.5v11M18.6 13c0-1.2-1.2-2-2.6-2s-2.6.8-2.6 2c0 2.6 5.2 1.2 5.2 4 0 1.3-1.2 2.1-2.6 2.1s-2.7-.8-2.7-2.1"/>',
	"xp": '<circle cx="16" cy="16" r="13.2" fill="#0d2a42" stroke="#38bdf8" stroke-width="2.2"/><circle cx="16" cy="16" r="10.2" fill="#133d5c"/><path stroke="#e8f8ff" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" fill="none" d="M9.5 12l5.2 8M14.7 12l-5.2 8M18 20v-8h3.1a2.2 2.2 0 0 1 0 4.4H18"/>',
	"crown": '<path fill="#facc15" stroke="#fde68a" stroke-width="1.2" stroke-linejoin="round" d="M5 24L3.5 10l6.5 5.2L16 6.5l6 8.7L28.5 10 27 24z"/><rect x="5" y="24.5" width="22" height="3" rx="1" fill="#f59e0b"/>',
	"shield_sm": '<path fill="#9a5b32" stroke="#fdba74" stroke-width="1.6" d="M16 4l10 4v7.5c0 6.4-4.2 11.2-10 13.5-5.8-2.3-10-7.1-10-13.5V8z"/>',
	"close_x": '<path stroke="#a6c4db" stroke-width="2.6" stroke-linecap="round" d="M9 9l14 14M23 9L9 23"/>',
}


static func svg_icon(key: String) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var body := String(ICONS.get(key, ICONS["xp"]))
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 32 32">%s</svg>' % body
	var img := Image.new()
	if img.load_svg_from_string(svg, 2.0) != OK:
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func rank_crest_texture(rank: int) -> Texture2D:
	var key := "crest_%d" % rank
	if _tex_cache.has(key):
		return _tex_cache[key]
	var fill_top := "#facc15" if rank == 1 else ("#e2e8f0" if rank == 2 else ("#d97742" if rank == 3 else "#3b82f6"))
	var fill_bot := "#a16207" if rank == 1 else ("#64748b" if rank == 2 else ("#7c2d12" if rank == 3 else "#1e3a8a"))
	var rim := "#fef08a" if rank == 1 else ("#f8fafc" if rank == 2 else ("#fed7aa" if rank == 3 else "#7dd3fc"))
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 48 48">'
	svg += '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0%%" stop-color="%s"/><stop offset="100%%" stop-color="%s"/></linearGradient></defs>' % [fill_top, fill_bot]
	svg += '<path d="M5 13h7v22H5l4-11z" fill="%s" opacity="0.72"/>' % rim
	svg += '<path d="M43 13h-7v22h7l-4-11z" fill="%s" opacity="0.72"/>' % rim
	svg += '<path d="M24 4L38 10v14c0 9.6-6 16.5-14 20C16 40.5 10 33.6 10 24V10z" fill="url(#g)" stroke="%s" stroke-width="2.4" stroke-linejoin="round"/>' % rim
	svg += '<path d="M24 8.5L34.2 13v10.5c0 7.2-4.4 12.6-10.2 15.6C18.2 36.1 13.8 30.7 13.8 23.5V13z" fill="none" stroke="#ffffff" stroke-opacity="0.35" stroke-width="1.2"/>'
	svg += '</svg>'
	var img := Image.new()
	if img.load_svg_from_string(svg, 1.5) != OK:
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func xp_gradient_tex() -> Texture2D:
	if _tex_cache.has("xp_grad"):
		return _tex_cache["xp_grad"]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="16"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="0"><stop offset="0%" stop-color="#22e6f5"/><stop offset="62%" stop-color="#58e1c1"/><stop offset="100%" stop-color="#ffbf47"/></linearGradient></defs><rect width="256" height="16" rx="6" fill="url(#g)"/></svg>'
	var img := Image.new()
	if img.load_svg_from_string(svg, 1.0) != OK:
		return null
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["xp_grad"] = tex
	return tex


static func icon_rect(parent: Control, tex: Texture2D, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.position = r.position
	t.size = r.size
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


class BannerTrapezoid extends Control:
	var rim_color := Color("#22e6f5")
	var accent_color := Color("#ff9e2c")

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 20.0 or h < 20.0:
			return
		var wing := minf(68.0, w * 0.14)
		var inset := 28.0
		var poly := PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(w, 0.0),
			Vector2(w - inset, h),
			Vector2(inset, h),
		])
		draw_colored_polygon(poly, Color(0.032, 0.088, 0.165, 0.90))
		# Outer luminous cyan border + bottom edge bevel
		draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color("#2e6f94"), 2.0, true)
		draw_line(Vector2(18.0, 1.5), Vector2(w - 18.0, 1.5), rim_color, 3.0, true)
		draw_line(Vector2(inset + 8.0, h - 1.5), Vector2(w - inset - 8.0, h - 1.5), Color(rim_color.r, rim_color.g, rim_color.b, 0.55), 2.0, true)
		# Left & right angled inner metallic wings with warm amber chevron borders
		var lw := PackedVector2Array([
			Vector2(8.0, 8.0),
			Vector2(wing + 34.0, 8.0),
			Vector2(wing + 48.0, h - 8.0),
			Vector2(inset + 6.0, h - 8.0),
		])
		draw_colored_polygon(lw, Color(0.065, 0.155, 0.255, 0.85))
		draw_line(Vector2(wing + 34.0, 8.0), Vector2(wing + 48.0, h - 8.0), accent_color, 2.5, true)
		var rw := PackedVector2Array([
			Vector2(w - wing - 34.0, 8.0),
			Vector2(w - 8.0, 8.0),
			Vector2(w - inset - 6.0, h - 8.0),
			Vector2(w - wing - 48.0, h - 8.0),
		])
		draw_colored_polygon(rw, Color(0.065, 0.155, 0.255, 0.85))
		draw_line(Vector2(w - wing - 34.0, 8.0), Vector2(w - wing - 48.0, h - 8.0), accent_color, 2.5, true)


class CardChrome extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40.0 or h < 40.0:
			return
		# Subtle metallic header band + diagonal speed slashes + cyan/orange corner brackets
		draw_rect(Rect2(2.0, 2.0, w - 4.0, 44.0), Color(0.065, 0.145, 0.235, 0.92))
		draw_line(Vector2(2.0, 46.0), Vector2(w - 2.0, 46.0), Color("#2a5f80"), 1.5)
		var cx := w * 0.5
		for s in [-1, 1]:
			for k in 3:
				var bx := cx + float(s) * (102.0 + float(k) * 11.0)
				draw_line(Vector2(bx, 13.0), Vector2(bx + float(s) * 9.0, 34.0), Color("#22e6f5", 0.72), 2.5, true)
		# Glowing orange/amber corner accents like tactical mech HUD panels
		var c := 26.0
		var amber := Color("#ff9e2c")
		var cyan := Color("#22e6f5")
		draw_polyline(PackedVector2Array([Vector2(1.0, c), Vector2(1.0, 1.0), Vector2(c, 1.0)]), amber, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(w - c, 1.0), Vector2(w - 1.0, 1.0), Vector2(w - 1.0, c)]), amber, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(1.0, h - c), Vector2(1.0, h - 1.0), Vector2(c, h - 1.0)]), cyan, 2.5, true)
		draw_polyline(PackedVector2Array([Vector2(w - c, h - 1.0), Vector2(w - 1.0, h - 1.0), Vector2(w - 1.0, h - c)]), cyan, 2.5, true)
