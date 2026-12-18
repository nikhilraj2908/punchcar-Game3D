extends RefCounted
## Shared menu component library. All positions use a 1280 x 720 design canvas.
const REGULAR := preload("res://assets/ui/MenuRegular.ttf")
const HEADING := preload("res://assets/ui/MenuHeading.ttf")
const BG := Color("#07111e")
const PANEL := Color("#0c1929")
const LINE := Color("#263f54")
const CYAN := Color("#4fe8ff")
const WHITE := Color("#f2f7ff")
const MUTED := Color("#a8b9ce")
const AMBER := Color("#ffb155")

static func style(bg: Color, edge: Color = LINE, radius: int = 7, border: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.anti_aliasing = true
	return s

static func panel(parent: Control, r: Rect2, bg: Color = PANEL, edge: Color = LINE, radius: int = 8, border: int = 1) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style(bg, edge, radius, border))
	parent.add_child(p)
	return p

static func rect(parent: Control, r: Rect2, color: Color) -> ColorRect:
	var item := ColorRect.new()
	item.position = r.position
	item.size = r.size
	item.color = color
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

static func label(parent: Control, txt: String, r: Rect2, pt: int = 16, color: Color = WHITE, heading: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = r.position
	l.size = r.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", HEADING if heading else REGULAR)
	l.add_theme_font_size_override("font_size", pt)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	return l

static func image_rect(parent: Control, tex: Texture2D, r: Rect2, cover: bool = true) -> TextureRect:
	var t := TextureRect.new()
	t.position = r.position
	t.size = r.size
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

static func button(parent: Control, node_name: String, txt: String, r: Rect2, cb: Callable, selected: bool = false, pt: int = 15, primary: bool = false) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = txt
	b.position = r.position
	b.size = r.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", HEADING if primary else REGULAR)
	b.add_theme_font_size_override("font_size", pt)
	var fill := Color("#087e98") if primary else (Color("#123e51") if selected else Color("#152538"))
	var edge := CYAN if primary or selected else LINE
	b.add_theme_stylebox_override("normal", style(fill, edge, 6, 2 if selected or primary else 1))
	b.add_theme_stylebox_override("hover", style(fill.lightened(0.15), CYAN, 6, 2))
	b.add_theme_stylebox_override("pressed", style(fill.darkened(0.20), CYAN, 6, 2))
	b.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, WHITE, 6, 2))
	b.add_theme_stylebox_override("disabled", style(Color("#0d1928"), Color("#1a2c40"), 6, 1))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, WHITE if selected or primary else MUTED)
	b.add_theme_color_override("font_disabled_color", Color("#52677c"))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

static func fit_canvas(canvas: Control, area: Vector2) -> void:
	var s := minf(area.x / 1280.0, area.y / 720.0)
	canvas.scale = Vector2.ONE * s
	canvas.position = (area - Vector2(1280, 720) * s) * 0.5
