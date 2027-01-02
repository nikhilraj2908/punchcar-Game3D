extends RefCounted
## Neon industrial skin for the GARAGE page only. All labels and hitboxes remain native Controls.
const UI := preload("res://scripts/menu_style.gd")
const BOLD := preload("res://assets/ui/garage/GarageBold.ttf")
const NEON := Color("#62fbff")
const WHITE := Color("#fff8e8")
const AMBER := Color("#ff9d1d")
const INACTIVE := Color("#102331")
const OUTLINE := Color("#3a5d71")

static func flat(fill: Color, edge: Color, selected: bool = false, radius: int = 9, angled: bool = false) -> StyleBoxFlat:
	var s := UI.style(fill, edge, radius, 2 if selected else 1)
	s.border_blend = true
	if selected:
		s.shadow_color = Color(0.0, 0.9, 1.0, 0.45)
		s.shadow_size = 5
	if angled:
		s.skew = Vector2(0.22, 0.0)
	return s

static func button(parent: Control, name: String, text: String, r: Rect2, cb: Callable, selected: bool = false, pt: int = 17, primary: bool = false) -> Button:
	var b := UI.button(parent, name, text, r, cb, selected, pt, primary)
	b.add_theme_font_override("font", UI.HEADING if primary else BOLD)
	var fill := Color("#08e5ef") if primary else (Color(0.045, 0.125, 0.185, 0.92) if selected else INACTIVE)
	var edge := Color("#2ff4ff") if (selected and not primary) else (NEON if primary else OUTLINE)
	b.add_theme_stylebox_override("normal", flat(fill, edge, selected or primary, 9, primary))
	b.add_theme_stylebox_override("hover", flat(fill.lightened(0.16), NEON, true, 9, primary))
	b.add_theme_stylebox_override("pressed", flat(fill.darkened(0.18), Color.WHITE, true, 9, primary))
	b.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, NEON, false, 9, primary))
	b.add_theme_stylebox_override("disabled", flat(Color("#0b1a23"), Color("#253746"), false, 9, primary))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color("#001a24") if primary else WHITE)
	b.add_theme_color_override("font_disabled_color", Color("#687d8c"))
	return b

static func polygon(parent: Control, points: PackedVector2Array, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = points
	p.color = color
	parent.add_child(p)
	return p

static func section(parent: Control, txt: String, pos: Vector2, width: float, pt: int = 23) -> void:
	polygon(parent, PackedVector2Array([pos + Vector2(7,5),pos+Vector2(13,5),pos+Vector2(4,23),pos+Vector2(-2,23)]), AMBER)
	UI.label(parent, txt, Rect2(pos.x+20,pos.y,width-20,30),pt,WHITE,true)

static func rule(parent: Control, r: Rect2, col: Color = Color("#326173")) -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(col.r,col.g,col.b,0.0))
	grad.add_point(0.16,col)
	grad.add_point(0.84,col)
	grad.set_color(grad.get_point_count()-1,Color(col.r,col.g,col.b,0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 2
	UI.image_rect(parent, tex, r, true)

static func swatch(b: Button, c: Color, selected: bool) -> void:
	var border := NEON if selected else c.lightened(0.35)
	var s := flat(c, border, selected, 24)
	s.set_border_width_all(3 if selected else 1)
	b.add_theme_stylebox_override("normal",s)
	b.add_theme_stylebox_override("hover",flat(c.lightened(0.1),NEON,true,24))
	b.add_theme_stylebox_override("pressed",flat(c.darkened(0.1),Color.WHITE,true,24))
	b.add_theme_stylebox_override("focus",flat(Color.TRANSPARENT,Color.WHITE,false,24))
	# A small glossy highlight, open to dynamic swatch color changes.
	var highlight := Panel.new()
	highlight.position = Vector2(8,5)
	highlight.size = Vector2(15,9)
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highlight.add_theme_stylebox_override("panel", UI.style(Color(1,1,1,0.32),Color.TRANSPARENT,7,0))
	b.add_child(highlight)
