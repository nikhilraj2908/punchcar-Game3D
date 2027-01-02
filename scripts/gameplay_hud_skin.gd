extends RefCounted
## Shared gameplay UI style matching the approved garage and match setup.
const HEADING := preload("res://assets/ui/garage/GarageBold.ttf")
const BODY := preload("res://assets/ui/MenuRegular.ttf")
const MATCH_SKIN := preload("res://scripts/match_skin.gd")
const PUNCH := preload("res://assets/gameplay/hud/icon_punch.png")
const MACHINE_GUN := preload("res://assets/gameplay/hud/icon_machine_gun.png")
const POWER := preload("res://assets/gameplay/hud/icon_power.png")
const REVERSE := preload("res://assets/gameplay/hud/icon_reverse.png")
const TROPHY_GOLD := preload("res://assets/gameplay/hud/icon_trophy_gold.png")
const RANK_COIN := preload("res://assets/gameplay/hud/icon_rank_coin.png")
const HUD_SOUND := preload("res://assets/gameplay/hud/icon_hud_sound.png")
const HUD_EXIT := preload("res://assets/gameplay/hud/icon_hud_exit.png")
static var _power_icon_cache: Dictionary = {}

static func oct_tile(canvas: Control, sz: Vector2, active: bool = false) -> void:
	var c := 7.0
	var pts := PackedVector2Array([
		Vector2(c, 0), Vector2(sz.x - c, 0),
		Vector2(sz.x, c), Vector2(sz.x, sz.y - c),
		Vector2(sz.x - c, sz.y), Vector2(c, sz.y),
		Vector2(0, sz.y - c), Vector2(0, c),
	])
	var rim_pts := PackedVector2Array([
		Vector2(c + 1.0, 2.0), Vector2(sz.x - c - 1.0, 2.0),
		Vector2(sz.x - 2.0, c + 1.0), Vector2(sz.x - 2.0, sz.y - c - 1.0),
		Vector2(sz.x - c - 1.0, sz.y - 2.0), Vector2(c + 1.0, sz.y - 2.0),
		Vector2(2.0, sz.y - c - 1.0), Vector2(2.0, c + 1.0),
	])
	var core_pts := PackedVector2Array([
		Vector2(c + 2.5, 4.0), Vector2(sz.x - c - 2.5, 4.0),
		Vector2(sz.x - 4.0, c + 2.5), Vector2(sz.x - 4.0, sz.y - c - 2.5),
		Vector2(sz.x - c - 2.5, sz.y - 4.0), Vector2(c + 2.5, sz.y - 4.0),
		Vector2(4.0, sz.y - c - 2.5), Vector2(4.0, c + 2.5),
	])
	canvas.draw_colored_polygon(pts, Color(0.02, 0.06, 0.12, 0.94))
	canvas.draw_colored_polygon(rim_pts, Color("#88c4f4") if active else Color("#5c98cb"))
	canvas.draw_colored_polygon(core_pts, Color("#1b4570") if active else Color("#102c4b"))
	canvas.draw_line(core_pts[0], core_pts[1], Color(0.75, 0.92, 1.0, 0.45), 1.4, true)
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


static func power_icon(power_type: int) -> Texture2D:
	if _power_icon_cache.has(power_type):
		return _power_icon_cache[power_type]
	if power_type == GameConfig.PowerType.MACHINE_GUN:
		_power_icon_cache[power_type] = MACHINE_GUN
		return MACHINE_GUN
	var body := ""
	match power_type:
		GameConfig.PowerType.SPIN_360:
			# Centered car with 4 outward red boxing punches & golden 360 arc
			body = '<circle cx="64" cy="64" r="46" fill="none" stroke="#facc15" stroke-width="4" stroke-dasharray="14 8" opacity="0.9"/>'
			body += '<rect x="49" y="42" width="30" height="44" rx="8" fill="#0ea5e9" stroke="#e0f2fe" stroke-width="2.5"/>'
			body += '<rect x="53" y="50" width="22" height="12" rx="3" fill="#082f49"/>'
			body += '<rect x="45" y="48" width="5" height="11" rx="2" fill="#0f172a"/><rect x="78" y="48" width="5" height="11" rx="2" fill="#0f172a"/>'
			body += '<rect x="45" y="69" width="5" height="11" rx="2" fill="#0f172a"/><rect x="78" y="69" width="5" height="11" rx="2" fill="#0f172a"/>'
			# 4 Outward boxing gloves (N, E, S, W)
			body += '<rect x="60" y="29" width="8" height="13" fill="#cbd5e1"/><rect x="52" y="10" width="24" height="20" rx="8" fill="#ef4444" stroke="#fef08a" stroke-width="2.2"/>'
			body += '<rect x="60" y="86" width="8" height="13" fill="#cbd5e1"/><rect x="52" y="98" width="24" height="20" rx="8" fill="#ef4444" stroke="#fef08a" stroke-width="2.2"/>'
			body += '<rect x="86" y="60" width="13" height="8" fill="#cbd5e1"/><rect x="98" y="52" width="20" height="24" rx="8" fill="#ef4444" stroke="#fef08a" stroke-width="2.2"/>'
			body += '<rect x="29" y="60" width="13" height="8" fill="#cbd5e1"/><rect x="10" y="52" width="20" height="24" rx="8" fill="#ef4444" stroke="#fef08a" stroke-width="2.2"/>'
		GameConfig.PowerType.DRONE_PUNCH:
			# 4-rotor FPV strike drone + underslung missile warhead
			body = '<path stroke="#94a3b8" stroke-width="6" stroke-linecap="round" d="M32 34L96 94M96 34L32 94"/>'
			for pos in [[32, 34], [96, 34], [32, 94], [96, 94]]:
				body += '<circle cx="%d" cy="%d" r="19" fill="#1e1b4b" fill-opacity="0.72" stroke="#f472b6" stroke-width="4"/>' % pos
				body += '<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#fbcfe8" stroke-width="3" stroke-linecap="round"/>' % [pos[0] - 12, pos[1] - 5, pos[0] + 12, pos[1] + 5]
			body += '<polygon points="64,38 78,52 75,78 53,78 50,52" fill="#334155" stroke="#e2e8f0" stroke-width="2.4"/>'
			body += '<polygon points="64,96 71,72 57,72" fill="#f97316" stroke="#fde047" stroke-width="2"/>'
			body += '<circle cx="64" cy="56" r="5" fill="#ec4899" stroke="#ffffff" stroke-width="1.5"/>'
		GameConfig.PowerType.GIANT_GLOVE:
			# Oversized power glove with golden shockwave rays
			body = '<polygon points="64,6 75,30 100,14 89,40 118,42 95,62 118,86 88,88 94,116 64,98 34,116 40,88 10,86 33,62 10,42 39,40 28,14 53,30" fill="#f97316" stroke="#fde047" stroke-width="2.4"/>'
			body += '<rect x="30" y="54" width="22" height="24" rx="5" fill="#94a3b8" stroke="#f8fafc" stroke-width="2"/>'
			body += '<rect x="44" y="38" width="52" height="52" rx="18" fill="#ef4444" stroke="#ffffff" stroke-width="2.5"/>'
			body += '<path d="M52 54h26M52 64h18" stroke="#ffffff" stroke-width="4" stroke-linecap="round" opacity="0.85"/>'
		GameConfig.PowerType.BULLDOZER:
			# Heavy yellow-black striped bulldozer scoop blade + push arms
			body = '<path stroke="#94a3b8" stroke-width="7" stroke-linecap="round" d="M28 84L44 68M100 84L84 68"/>'
			body += '<path d="M22 46 Q64 26 106 46 L98 84 Q64 72 30 84 Z" fill="#facc15" stroke="#fef9c3" stroke-width="3"/>'
			body += '<polygon points="40,40 50,40 42,80 32,80" fill="#0f172a"/><polygon points="60,36 70,36 62,76 52,76" fill="#0f172a"/><polygon points="80,40 90,40 82,80 72,80" fill="#0f172a"/>'
			body += '<path d="M20 96h88" stroke="#fb923c" stroke-width="5" stroke-linecap="round"/>'
		GameConfig.PowerType.IRON_SHIELD:
			# Hexagonal glowing energy shield dome
			body = '<polygon points="64,14 106,36 102,82 64,114 26,82 22,36" fill="#0369a1" stroke="#38bdf8" stroke-width="5"/>'
			body += '<polygon points="64,26 94,43 91,76 64,100 37,76 34,43" fill="#0ea5e9" fill-opacity="0.55" stroke="#bae6fd" stroke-width="2.5"/>'
			body += '<path stroke="#e0f2fe" stroke-width="2.5" d="M64 26v74M35 45l58 30M93 45L35 75" opacity="0.72"/>'
		GameConfig.PowerType.TRAP_CIRCLE:
			# Glowing purple black-hole vortex spiral
			body = '<circle cx="64" cy="64" r="46" fill="none" stroke="#c084fc" stroke-width="5" opacity="0.85"/>'
			body += '<path d="M64 18 A46 46 0 0 1 110 64 M64 110 A46 46 0 0 1 18 64" fill="none" stroke="#e879f9" stroke-width="6" stroke-linecap="round"/>'
			body += '<path d="M64 30 A34 34 0 0 0 30 64 M64 98 A34 34 0 0 0 98 64" fill="none" stroke="#a855f7" stroke-width="5" stroke-linecap="round"/>'
			body += '<circle cx="64" cy="64" r="20" fill="#05030a" stroke="#f0abfc" stroke-width="3.5"/>'
		GameConfig.PowerType.TYRE_JAM:
			# Racing tire locked with cyan ice crystal spikes
			body = '<circle cx="64" cy="64" r="36" fill="#1e293b" stroke="#64748b" stroke-width="8"/>'
			body += '<circle cx="64" cy="64" r="18" fill="#0f172a" stroke="#38bdf8" stroke-width="4"/>'
			for a_i in 6:
				var ang := float(a_i) * PI / 3.0
				var c_p := Vector2(64, 64) + Vector2.RIGHT.rotated(ang) * 46.0
				var d_p := Vector2(64, 64) + Vector2.RIGHT.rotated(ang) * 26.0
				var p_v := Vector2(-sin(ang), cos(ang)) * 7.0
				body += '<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="#7dd3fc" stroke="#ffffff" stroke-width="1.5"/>' % [c_p.x, c_p.y, d_p.x + p_v.x, d_p.y + p_v.y, d_p.x - p_v.x, d_p.y - p_v.y]
		GameConfig.PowerType.PUNCH_LOCK:
			# Red glove blocked by amber-crimson padlock shield
			body = '<rect x="34" y="42" width="44" height="40" rx="14" fill="#ef4444" stroke="#fca5a5" stroke-width="2.5" opacity="0.82"/>'
			body += '<circle cx="64" cy="64" r="44" fill="none" stroke="#f43f5e" stroke-width="7"/>'
			body += '<line x1="34" y1="94" x2="94" y2="34" stroke="#f43f5e" stroke-width="8" stroke-linecap="round"/>'
			body += '<rect x="52" y="64" width="32" height="26" rx="5" fill="#fbbf24" stroke="#ffffff" stroke-width="2.2"/><path d="M59 64v-8a9 9 0 0 1 18 0v8" fill="none" stroke="#fde68a" stroke-width="4.5"/>'
		_:
			body = '<polygon points="70,16 38,68 62,68 56,112 90,56 66,56" fill="#facc15" stroke="#ffffff" stroke-width="2.5"/>'
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">%s</svg>' % body
	var img := Image.new()
	if img.load_svg_from_string(svg, 1.5) == OK:
		img.generate_mipmaps()
		var tex := ImageTexture.create_from_image(img)
		_power_icon_cache[power_type] = tex
		return tex
	_power_icon_cache[power_type] = POWER
	return POWER
