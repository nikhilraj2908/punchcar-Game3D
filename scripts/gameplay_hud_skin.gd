extends RefCounted
## Shared gameplay UI style matching the approved garage and match setup.
const HEADING := preload("res://assets/ui/garage/GarageBold.ttf")
const BODY := preload("res://assets/ui/MenuRegular.ttf")
const MATCH_SKIN := preload("res://scripts/match_skin.gd")
const PUNCH := preload("res://assets/gameplay/hud/icon_punch.png")
const MACHINE_GUN := preload("res://assets/gameplay/hud/icon_machine_gun.png")
const POWER := preload("res://assets/gameplay/hud/icon_power.png")
const REVERSE := preload("res://assets/gameplay/hud/icon_reverse.png")
const CYAN := Color("#61f4ff")
const AMBER := Color("#ffb24a")
const WHITE := Color("#effbff")

static func panel(active: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.015, 0.058, 0.086, 0.94)
	s.border_color = CYAN if active else Color("#326577")
	s.set_border_width_all(1)
	s.border_width_bottom = 3
	s.set_corner_radius_all(9)
	s.shadow_color = Color(0.0, 0.65, 0.85, 0.23 if active else 0.10)
	s.shadow_size = 3
	return s

static func button(b: Button, selected: bool = false) -> void:
	b.add_theme_font_override("font", HEADING)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", MATCH_SKIN.skin(selected))
	b.add_theme_stylebox_override("hover", MATCH_SKIN.skin(true))
	b.add_theme_stylebox_override("pressed", MATCH_SKIN.skin(true, Color(0.74,0.88,0.92)))
	b.add_theme_stylebox_override("focus", panel(true))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state, WHITE)

static func label_style(label: Label, strong: bool = true) -> void:
	label.add_theme_font_override("font", HEADING if strong else BODY)
	label.add_theme_color_override("font_outline_color", Color("#07101b"))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func caption(parent: Control, val: String, rect: Rect2, col: Color, font_size: int) -> Label:
	var l := Label.new()
	l.text = val
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_style(l)
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l

static func action_rim(canvas: Control, c: Vector2, r: float, tone: Color, active: bool = false) -> void:
	canvas.draw_circle(c, r + 5, Color(0.0,0.02,0.045,0.88))
	canvas.draw_circle(c, r, Color("#142a37") if active else Color(0.02,0.065,0.1,0.94))
	for i in 2:
		canvas.draw_arc(c, r + i * 2.0, 0, TAU, 24, Color(tone.r, tone.g, tone.b, 0.16 / (i + 1)), 4.0, false)
	canvas.draw_arc(c, r, 0, TAU, 24, tone, 2.5, false)
	canvas.draw_arc(c, r - 7, 0, TAU, 20, Color(tone.r, tone.g, tone.b, 0.34), 1.3, false)
	canvas.draw_arc(c, r - 4, -PI * 0.82, -PI * 0.18, 12, Color(0.9, 1.0, 1.0, 0.85), 2.0, false)
	canvas.draw_arc(c, r - 4, PI * 0.18, PI * 0.82, 12, Color(tone.r, tone.g, tone.b, 0.7), 2.0, false)

static func centered(canvas: Control, txt: String, c: Vector2, pt: int, col: Color = WHITE) -> void:
	var w := HEADING.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	canvas.draw_string(HEADING,c-Vector2(w*0.5,0),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)

static func icon(canvas: Control, tex: Texture2D, c: Vector2, extent: float, mod: Color = Color.WHITE) -> void:
	var factor := extent / float(maxi(tex.get_width(), tex.get_height()))
	var sz := Vector2(tex.get_size()) * factor
	canvas.draw_texture_rect(tex,Rect2(c-sz*0.5,sz),false,mod)
