extends RefCounted
## UI skin helpers for the Home Screen and Customize header (Image 1 & Image 2).
const UI := preload("res://scripts/menu_style.gd")
const GARAGE := preload("res://scripts/garage_skin.gd")

const ORANGE := Color("#ea7615")
const ORANGE_HI := Color("#fb9b2a")
const ORANGE_EDGE := Color("#ffd174")
const GLASS := Color(0.032, 0.084, 0.148, 0.86)
const GLASS_EDGE := Color("#346b8e")
const SLATE := Color("#142b42")
const SLATE_EDGE := Color("#3d7294")


static func panel(parent: Control, r: Rect2, radius: int = 10) -> Panel:
	var p := UI.panel(parent, r, GLASS, GLASS_EDGE, radius, 1)
	var st := p.get_theme_stylebox("panel") as StyleBoxFlat
	st.border_width_top = 2
	st.shadow_color = Color(0.0, 0.15, 0.28, 0.45)
	st.shadow_size = 8
	return p


static func orange_style(fill: Color, edge: Color, radius: int = 9) -> StyleBoxFlat:
	var s := UI.style(fill, edge, radius, 2)
	s.border_width_top = 2
	s.border_width_bottom = 3
	s.shadow_color = Color(0.95, 0.48, 0.06, 0.42)
	s.shadow_size = 10
	return s


static func orange_button(parent: Control, node_name: String, txt: String, r: Rect2, cb: Callable, pt: int = 22) -> Button:
	var b := UI.button(parent, node_name, txt, r, cb, true, pt, true)
	b.add_theme_font_override("font", UI.HEADING)
	b.add_theme_stylebox_override("normal", orange_style(ORANGE, ORANGE_EDGE))
	b.add_theme_stylebox_override("hover", orange_style(ORANGE_HI, Color("#fff3c4")))
	b.add_theme_stylebox_override("pressed", orange_style(ORANGE.darkened(0.18), ORANGE_EDGE))
	b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color.WHITE, 9, 2))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color("#ffffff"))
	return b


static func slate_button(parent: Control, node_name: String, txt: String, r: Rect2, cb: Callable, pt: int = 15, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Button:
	var b := UI.button(parent, node_name, txt, r, cb, false, pt, false)
	b.add_theme_font_override("font", GARAGE.BOLD)
	b.alignment = align
	var n := UI.style(SLATE, SLATE_EDGE, 7, 1)
	var h := UI.style(SLATE.lightened(0.16), Color("#5fd3ff"), 7, 2)
	var p := UI.style(SLATE.darkened(0.16), Color("#5fd3ff"), 7, 2)
	for sb in [n, h, p]:
		sb.content_margin_left = 12
		sb.content_margin_right = 12
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#5fd3ff"), 7, 2))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color("#eef7ff"))
	return b


static func apply_button(parent: Control, node_name: String, txt: String, r: Rect2, cb: Callable, pt: int = 23) -> Button:
	var b := UI.button(parent, node_name, txt, r, cb, true, pt, true)
	b.add_theme_font_override("font", UI.HEADING)
	var g := Gradient.new()
	g.set_color(0, Color("#1fe7f3"))
	g.add_point(0.50, Color("#3aa8c8"))
	g.set_color(g.get_point_count() - 1, Color("#f78b22"))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 32
	var st := StyleBoxTexture.new()
	st.texture = tex
	var st_hi := StyleBoxTexture.new()
	st_hi.texture = tex
	st_hi.modulate_color = Color(1.12, 1.12, 1.12)
	var st_pr := StyleBoxTexture.new()
	st_pr.texture = tex
	st_pr.modulate_color = Color(0.84, 0.88, 0.92)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st_hi)
	b.add_theme_stylebox_override("pressed", st_pr)
	b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#7afaff"), 10, 2))
	for c_st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c_st, Color("#061724"))
	return b


static func shield_badge(parent: Control, r: Rect2, level: int) -> ShieldControl:
	var c := ShieldControl.new()
	c.position = r.position
	c.size = r.size
	c.level = level
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


static func coin_icon(parent: Control, r: Rect2) -> CoinControl:
	var c := CoinControl.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


static func glyph(parent: Control, r: Rect2, kind: String, col: Color = Color.WHITE) -> GlyphControl:
	var c := GlyphControl.new()
	c.position = r.position
	c.size = r.size
	c.kind = kind
	c.color = col
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


class ShieldControl extends Control:
	const HEADING := preload("res://assets/ui/MenuHeading.ttf")
	var level := 12

	func _draw() -> void:
		var c := size * 0.5
		var rx := size.x * 0.42
		var ry := size.y * 0.46
		var pts := PackedVector2Array([
			Vector2(c.x, c.y - ry),
			Vector2(c.x + rx, c.y - ry * 0.48),
			Vector2(c.x + rx * 0.86, c.y + ry * 0.45),
			Vector2(c.x, c.y + ry),
			Vector2(c.x - rx * 0.86, c.y + ry * 0.45),
			Vector2(c.x - rx, c.y - ry * 0.48),
		])
		draw_colored_polygon(pts, Color("#12395a"))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#f5b942"), 3.2, true)
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.82)
		draw_colored_polygon(inner, Color("#0a233b"))
		draw_polyline(inner + PackedVector2Array([inner[0]]), Color("#56ccf2"), 1.6, true)
		var lvl_w := HEADING.get_string_size("LVL", HORIZONTAL_ALIGNMENT_LEFT, -1, int(size.y * 0.18)).x
		draw_string(HEADING, Vector2(c.x - lvl_w * 0.5, c.y - size.y * 0.08), "LVL", HORIZONTAL_ALIGNMENT_LEFT, -1, int(size.y * 0.18), Color("#cdeeff"))
		var num := str(level)
		var num_sz := int(size.y * 0.34)
		var num_w := HEADING.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz).x
		draw_string(HEADING, Vector2(c.x - num_w * 0.5, c.y + size.y * 0.25), num, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz, Color("#ffffff"))


class CoinControl extends Control:
	const HEADING := preload("res://assets/ui/MenuHeading.ttf")

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		draw_circle(c, r, Color("#eab308"))
		draw_arc(c, r, 0.0, TAU, 32, Color("#fef08a"), 2.0, true)
		draw_circle(c, r * 0.72, Color("#ca8a04"))
		var sz := int(r * 1.15)
		var w := HEADING.get_string_size("$", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string(HEADING, Vector2(c.x - w * 0.5, c.y + sz * 0.34), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("#fef9c3"))


class GlyphControl extends Control:
	var kind := "play"
	var color := Color.WHITE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.36
		if kind == "play":
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x - r * 0.65, c.y - r * 0.85),
				Vector2(c.x + r * 0.95, c.y),
				Vector2(c.x - r * 0.65, c.y + r * 0.85),
			]), color)
		elif kind == "wrench":
			draw_line(c + Vector2(-r * 0.75, r * 0.75), c + Vector2(r * 0.55, -r * 0.55), color, 4.2, true)
			draw_circle(c + Vector2(r * 0.55, -r * 0.55), r * 0.42, color)
			draw_circle(c + Vector2(r * 0.68, -r * 0.68), r * 0.18, Color("#ea7615"))
		elif kind == "cart":
			draw_line(c + Vector2(-r, -r * 0.5), c + Vector2(-r * 0.55, -r * 0.5), color, 2.5, true)
			draw_line(c + Vector2(-r * 0.55, -r * 0.5), c + Vector2(-r * 0.3, r * 0.4), color, 2.5, true)
			draw_line(c + Vector2(-r * 0.3, r * 0.4), c + Vector2(r * 0.85, r * 0.4), color, 2.5, true)
			draw_line(c + Vector2(r * 0.85, r * 0.4), c + Vector2(r * 0.95, -r * 0.2), color, 2.5, true)
			draw_line(c + Vector2(-r * 0.45, -r * 0.2), c + Vector2(r * 0.95, -r * 0.2), color, 2.5, true)
			draw_circle(c + Vector2(-r * 0.15, r * 0.78), 3.0, color)
			draw_circle(c + Vector2(r * 0.65, r * 0.78), 3.0, color)
		elif kind == "gift":
			draw_rect(Rect2(c.x - r * 0.75, c.y - r * 0.25, r * 1.5, r * 1.1), color, false, 2.4)
			draw_rect(Rect2(c.x - r * 0.9, c.y - r * 0.55, r * 1.8, r * 0.34), color, true)
			draw_line(Vector2(c.x, c.y - r * 0.55), Vector2(c.x, c.y + r * 0.85), Color("#102235"), 2.4)
			draw_arc(c + Vector2(-r * 0.3, -r * 0.78), r * 0.28, 0.0, TAU, 16, color, 2.2)
			draw_arc(c + Vector2(r * 0.3, -r * 0.78), r * 0.28, 0.0, TAU, 16, color, 2.2)
		elif kind == "podium":
			draw_rect(Rect2(c.x - r * 0.95, c.y + r * 0.1, r * 0.55, r * 0.7), color, true)
			draw_rect(Rect2(c.x - r * 0.28, c.y - r * 0.55, r * 0.56, r * 1.35), color, true)
			draw_rect(Rect2(c.x + r * 0.4, c.y + r * 0.3, r * 0.55, r * 0.5), color, true)
			draw_circle(c + Vector2(0.0, -r * 0.9), 2.8, Color("#fbbf24"))
		elif kind == "gear":
			draw_arc(c, r * 0.58, 0.0, TAU, 24, color, 3.6, true)
			draw_circle(c, r * 0.22, color)
			for i in 8:
				var a := float(i) * TAU / 8.0
				var d := Vector2(cos(a), sin(a))
				draw_line(c + d * (r * 0.62), c + d * (r * 0.92), color, 3.6, true)
		elif kind == "discord":
			draw_rect(Rect2(c.x - r * 0.85, c.y - r * 0.55, r * 1.7, r * 1.15), color, false, 2.6)
			draw_circle(c + Vector2(-r * 0.35, -r * 0.02), 2.8, color)
			draw_circle(c + Vector2(r * 0.35, -r * 0.02), 2.8, color)
			draw_line(c + Vector2(-r * 0.45, r * 0.6), c + Vector2(-r * 0.85, r * 0.92), color, 2.4, true)
			draw_line(c + Vector2(r * 0.45, r * 0.6), c + Vector2(r * 0.85, r * 0.92), color, 2.4, true)
		elif kind == "speaker":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.75, -r * 0.28),
				c + Vector2(-r * 0.28, -r * 0.28),
				c + Vector2(r * 0.2, -r * 0.68),
				c + Vector2(r * 0.2, r * 0.68),
				c + Vector2(-r * 0.28, r * 0.28),
				c + Vector2(-r * 0.75, r * 0.28),
			]), color)
			draw_arc(c + Vector2(r * 0.2, 0.0), r * 0.45, -0.7, 0.7, 12, color, 2.0, true)
			draw_arc(c + Vector2(r * 0.2, 0.0), r * 0.78, -0.7, 0.7, 12, color, 2.0, true)
