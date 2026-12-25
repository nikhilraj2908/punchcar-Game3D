extends RefCounted
## Shared, cached SVG skins. All children ignore input so the Button owns focus and clicks.
static var cache := {}
const ICONS := {
	"play": '<path d="M6 4 Q6 1 9 3 L28 14 Q31 16 28 18 L9 29 Q6 31 6 28Z"/>',
	"cart": '<path d="M1 3H7L9 7H30L26 18H11L12 21H27V24H10L5 6H1Z"/><circle cx="13" cy="28" r="2.4"/><circle cx="24" cy="28" r="2.4"/>',
	"wrench": '<path fill-rule="evenodd" d="M29 6L24 11L20 7L25 2Q14 0 15 12L3 24A4 4 0 0 0 9 30L21 17Q32 18 29 6ZM5 27a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0-3.2 0"/><path d="M2 3L6 2L14 10L10 14L2 6ZM19 22L22 19L30 26L26 30Z"/>',
	"speaker": '<path d="M1 11H7L15 4V28L7 21H1Z"/><path fill="none" stroke="#deefff" stroke-width="3" d="M19 10Q26 16 19 22M23 5Q35 16 23 27"/>',
	"gift": '<path d="M2 10H14V15H2ZM18 10H30V15H18ZM4 17H14V30H4ZM18 17H28V30H18Z"/><path fill="none" stroke="#deefff" stroke-width="2" d="M16 10C-5 9 8 -8 16 10C37 9 24 -8 16 10"/>',
	"podium": '<path d="M1 20H10V30H1ZM12 13H21V30H12ZM23 22H31V30H23ZM16 0L18 4L23 5L19 8L20 12L16 10L12 12L13 8L9 5L14 4Z"/>',
	"gear": '<path fill-rule="evenodd" d="M13 1H19L20 5L23 6L27 4L30 9L27 12L28 14L32 15V20L28 21L26 24L28 27L23 30L20 27L19 31H13L12 27L9 26L5 28L2 23L5 20L4 18L0 17V12L4 11L6 8L4 5L9 2L12 5ZM10 16a6 6 0 1 0 12 0a6 6 0 1 0-12 0"/>',
	"discord": '<path fill-rule="evenodd" d="M6 6L12 4L13 7H19L20 4L26 6Q31 14 31 24L23 28L20 24L24 21Q16 25 8 21L12 24L9 28L1 24Q1 14 6 6ZM8 16a3 3.5 0 1 0 6 0a3 3.5 0 1 0-6 0M18 16a3 3.5 0 1 0 6 0a3 3.5 0 1 0-6 0"/>'
}

static func _texture(key: String, svg: String) -> Texture2D:
	if not cache.has(key):
		var img := Image.new()
		if img.load_svg_from_string(svg, 2.0) != OK:
			push_error("Invalid button art " + key)
			return null
		img.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(img)
	return cache[key]

static func _skin(hot: bool, r: Vector2, room: bool) -> Texture2D:
	var w := roundi(r.x)
	var h := roundi(r.y)
	var key := "%d-%d-%d-%d" % [w,h,int(hot),int(room)]
	if cache.has(key):
		return cache[key]
	var depth := 4 if hot else (0 if room else 2)
	var rad := 9 if hot else 6
	var edge := 1 if room else 2
	var face := h-depth
	var colors := ["#ffbe39","#e76a13","#c8470c","#fff498","#ffa334","#993c0a"] if hot else ["#3a6081","#294963","#1c354e","#739cbb","#446889","#101d30"]
	if room:
		colors = ["#233e54","#213c52","#1f384e","#446987","#355673","#19304b"]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">' % [w,h]
	svg += '<defs><linearGradient id="face" x2="0" y2="1"><stop stop-color="%s"/><stop offset=".59" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient><linearGradient id="rim" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs><rect width="100%%" height="100%%" rx="6" fill="%s"/>' % colors
	svg += '<rect width="%d" height="%d" rx="%d" fill="url(#rim)"/><rect x="%d" y="%d" width="%d" height="%d" rx="%d" fill="url(#face)"/>' % [w,face,rad,edge,edge,w-edge*2,face-edge*2,rad-edge]
	if hot:
		svg += '<path fill="#fff595" opacity=".16" d="M4 26L27 3h11L4 37ZM4 42L43 3h4L4 46Z"/>'
		svg += '<path fill="#ffda73" opacity=".22" d="M%d %dl35 -35v10l-25 25Z"/>' % [w-39,face-3]
		svg += '<path stroke="#ffed9c" opacity=".65" stroke-width="1.5" d="M10 3H%d"/>' % (w-10)
	return _texture(key,svg+'</svg>')

static func _icon(key: String) -> Texture2D:
	return _texture(key,'<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 32 32"><g fill="white">'+String(ICONS[key])+'</g></svg>')

static func symbol(b: Button, key: String) -> void:
	var t := TextureRect.new()
	t.texture = _icon(key)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = Vector2((b.size.x-36)*0.5,7 if key=="gift" else 10)
	t.size = Vector2(36,36)
	t.modulate = Color("#def3ff")
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)

static func orange_button(parent: Control, id: String, title: String, r: Rect2, cb: Callable, px: int) -> Button:
	return _make(parent,id,title,r,cb,px,true,HORIZONTAL_ALIGNMENT_CENTER)

static func slate_button(parent: Control, id: String, title: String, r: Rect2, cb: Callable, px: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Button:
	return _make(parent,id,title,r,cb,px,false,align)

static func _make(parent: Control, id: String, title: String, r: Rect2, cb: Callable, px: int, hot: bool, align: HorizontalAlignment) -> Button:
	var b := Button.new()
	b.name = id
	b.position = r.position
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = title
	b.alignment = align
	b.pivot_offset = r.size * 0.5
	var art := _skin(hot,r.size,id.begins_with("Room"))
	var states := {"normal":1.0, "hover":1.16, "pressed":0.83, "hover_pressed":0.86, "disabled":0.59}
	for state in states:
		var style := StyleBoxTexture.new()
		style.texture = art
		style.set_texture_margin_all(0)
		style.set_content_margin_all(0)
		style.content_margin_bottom = 3
		var v: float = states[state]
		style.modulate_color = Color(v,v,v)
		b.add_theme_stylebox_override(state,style)
	var halo := StyleBoxFlat.new()
	halo.bg_color = Color.TRANSPARENT
	halo.set_corner_radius_all(9)
	halo.shadow_color = Color("#ff860036") if hot else Color("#000b1f66")
	halo.shadow_size = 6 if hot else 2
	halo.shadow_offset = Vector2(0,2)
	b.draw.connect(func(): b.draw_style_box(halo,Rect2(Vector2.ZERO,b.size)))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(2)
	focus.set_corner_radius_all(10)
	focus.border_color = Color("#b7efff")
	b.add_theme_stylebox_override("focus",focus)
	var key: String = {"PlayButton":"play","ShopButton":"cart","CustomizeButton":"wrench","SoundButton":"speaker"}.get(id,"")
	# Draw the caption separately so Button theme modulation cannot dim it.
	b.text = ""
	b.clip_contents = true
	if title != "":
		var pt := int({"PlayButton":45,"ShopButton":23,"CustomizeButton":26,"CreateRoomButton":16,"JoinRoomButton":16,"MoreRoomsButton":16,"SoundButton":14}.get(id,px))
		var side := int(r.size.y * (0.54 if hot else 0.62)) if key != "" else 0
		var gap := 10 if side else 0
		var label := caption(b,title,Rect2(0,0,r.size.x-side-gap-18,r.size.y),pt,hot)
		var font := label.get_theme_font("font")
		var width := ceilf(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x)+4
		var x := floorf((r.size.x-side-gap-width)*0.5)
		label.position = Vector2(x+side+gap,0)
		label.size = Vector2(width,r.size.y-(4 if hot else 2))
		if side:
			for offset in [2,0]:
				var icon := TextureRect.new()
				icon.texture = _icon(key)
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				icon.size = Vector2(side,side)
				icon.position = Vector2(x,floorf((r.size.y-side)*0.5)-2+offset)
				icon.modulate = Color("#502106a0") if offset else Color("#fffcef")
				b.add_child(icon)
	b.size = r.size
	parent.add_child(b)
	b.pressed.connect(cb)
	b.mouse_entered.connect(func(): _motion(b,1.025))
	b.mouse_exited.connect(func(): _motion(b,1.0))
	b.button_down.connect(func(): _motion(b,0.97))
	b.button_up.connect(func(): _motion(b,1.0))
	return b

static func _motion(b: Button, factor: float) -> void:
	if not b.is_inside_tree():
		return
	if b.has_meta("motion"):
		var previous: Tween = b.get_meta("motion")
		if previous.is_valid():
			previous.kill()
	var tween := b.create_tween()
	b.set_meta("motion",tween)
	tween.tween_property(b,"scale",Vector2.ONE*factor,0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func caption(b: Button, title: String, rect: Rect2, pt: int, hot: bool = false) -> Label:
	var label := Label.new()
	label.name = "Caption"
	label.text = title
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.position = rect.position
	var font := FontVariation.new()
	font.base_font = preload("res://assets/ui/garage/GarageBold.ttf")
	font.variation_transform = Transform2D(Vector2(0.92,0),Vector2.DOWN,Vector2.ZERO)
	label.add_theme_font_override("font",font)
	label.add_theme_constant_override("line_spacing",0)
	while pt > 8:
		var extent := font.get_multiline_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pt)
		if extent.x <= rect.size.x-4 and extent.y <= rect.size.y:
			break
		pt -= 1
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_color_override("font_color",Color.WHITE)
	label.add_theme_color_override("font_shadow_color",Color("#722500ed") if hot else Color("#041224ef"))
	label.add_theme_constant_override("shadow_offset_x",0)
	label.add_theme_constant_override("shadow_offset_y",2 if hot else 1)
	label.add_theme_constant_override("shadow_outline_size",2 if hot else 1)
	label.add_theme_color_override("font_outline_color",Color("#88380080") if hot else Color("#10273980"))
	label.add_theme_constant_override("outline_size",1)
	label.size = rect.size
	b.add_child(label)
	label.size = rect.size
	return label
