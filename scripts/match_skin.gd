extends RefCounted
## Native match-setup skin. Fixed action art is cropped from the approved mockup;
## selection controls have scalable procedural gradient/glow skins and retain real Button hitboxes.
const UI := preload("res://scripts/menu_style.gd")
const GARAGE := preload("res://scripts/garage_skin.gd")
const CYAN := Color("#7afaff")
const WHITE := Color("#faffff")
const MUTED := Color("#dce9f6")
const PANEL := Color("#06141e")
const BORDER := Color("#24495e")

static var _textures: Dictionary = {}

static func _texture(selected: bool) -> Texture2D:
	if _textures.has(selected):
		return _textures[selected]
	# Nine-slice art: compact texture, scalable edges and soft glow.
	var tw := 128
	var th := 64
	var img := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	var hi := Color("#124151") if selected else Color("#1b3543")
	var low := Color("#07616c") if selected else Color("#091923")
	var edge := Color("#c4ffff") if selected else Color("#4b7187")
	for y in th:
		for x in tw:
			var point := Vector2(float(x)+0.5,float(y)+0.5)-Vector2(tw,th)*0.5
			var q := point.abs()-Vector2(56.0,24.0)+Vector2(8.0,8.0)
			var d := q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.0)-8.0
			var c := Color.TRANSPARENT
			if d <= 0.0:
				var t := clampf(float(y-8)/48.0,0.0,1.0)
				c = hi.lerp(low,t)
				if selected:
					c = c.lerp(Color("#00bad0"), exp(d/4.0)*0.72)
				var outline := smoothstep(-2.0,-0.15,d)
				c = c.lerp(edge,outline)
			elif selected:
				c = Color(0.04,0.94,1.0,exp(-d/2.15)*0.78)
			else:
				c = Color(edge.r,edge.g,edge.b,clampf(1.0-d,0.0,1.0)*0.55)
			img.set_pixel(x,y,c)
	var tex := ImageTexture.create_from_image(img)
	_textures[selected] = tex
	return tex

static func skin(selected: bool, tone: Color = Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _texture(selected)
	s.texture_margin_left=18
	s.texture_margin_right=18
	s.texture_margin_top=18
	s.texture_margin_bottom=18
	s.expand_margin_left=7
	s.expand_margin_right=7
	s.expand_margin_top=7
	s.expand_margin_bottom=7
	s.content_margin_left=6
	s.content_margin_right=6
	s.content_margin_top=3
	s.content_margin_bottom=3
	s.modulate_color=tone
	return s

static func button(parent: Control, name: String, label_text: String, r: Rect2, cb: Callable, selected: bool=false, font_size: int=19) -> Button:
	var b := UI.button(parent,name,label_text,r,cb,selected,font_size)
	b.add_theme_font_override("font",UI.HEADING)
	b.add_theme_stylebox_override("normal",skin(selected))
	b.add_theme_stylebox_override("hover",skin(true,Color(1.03,1.03,1.03)))
	b.add_theme_stylebox_override("pressed",skin(true,Color(0.78,0.92,0.96)))
	b.add_theme_stylebox_override("focus",UI.style(Color.TRANSPARENT,CYAN,8,1))
	b.add_theme_stylebox_override("disabled",skin(false,Color(0.55,0.65,0.7)))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,WHITE)
	b.add_theme_color_override("font_disabled_color",Color("#738897"))
	return b

static func _art_style(tex: Texture2D, mod: Color=Color.WHITE) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = tex
	st.modulate_color = mod
	# The exact authored art includes its glow, so keep its original aspect and margins
	# in the layout rather than adding a second border.
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		st.set_content_margin(side,0.0)
	return st

static func art_button(parent:Control, name:String, accessibility_text:String, tex:Texture2D, rect:Rect2, cb:Callable) -> Button:
	var b := UI.button(parent,name,accessibility_text,rect,cb,false,18)
	b.tooltip_text=accessibility_text
	b.add_theme_stylebox_override("normal",_art_style(tex))
	b.add_theme_stylebox_override("hover",_art_style(tex,Color(1.14,1.14,1.14)))
	b.add_theme_stylebox_override("pressed",_art_style(tex,Color(0.79,0.9,0.95)))
	b.add_theme_stylebox_override("focus",UI.style(Color.TRANSPARENT,CYAN,9,2))
	b.add_theme_stylebox_override("disabled",_art_style(tex,Color(0.5,0.5,0.5)))
	# The label is part of the fixed approved graphic; leave the native button text
	# populated so the interactive control continues to have a readable name.
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
		b.add_theme_color_override(state,Color.TRANSPARENT)
	return b

static func section(parent:Control, text:String, x:float,y:float,w:float,pt:int=22) -> void:
	GARAGE.section(parent,text,Vector2(x,y),w,pt)

static func rule(parent:Control,r:Rect2) -> void:
	GARAGE.rule(parent,r,Color("#31657a"))

static func arena_card(parent:Control, name:String, title:String, art:Texture2D, r:Rect2, active:bool, cb:Callable) -> Button:
	var b := button(parent,name,"",r,cb,active)
	# Keep the bright native frame and exact cropped scene art separate.
	UI.image_rect(b,art,Rect2(4,4,r.size.x-8,r.size.y-27),true)
	UI.rect(b,Rect2(4,r.size.y-25,r.size.x-8,21),Color("#0b1925"))
	var fsz := 11 if (r.size.x < 118.0 and title.length() >= 14) else (12 if (r.size.x < 118.0 and title.length() >= 11) else (14 if r.size.x < 118.0 else 15))
	var cap := UI.label(b,title,Rect2(2,r.size.y-26,r.size.x-4,23),fsz,WHITE,true,HORIZONTAL_ALIGNMENT_CENTER)
	cap.add_theme_font_size_override("font_size",fsz)
	cap.clip_text = true
	b.tooltip_text = title
	return b
