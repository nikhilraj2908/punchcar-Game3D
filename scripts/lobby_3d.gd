extends Control
## Actual two-screen menu: live configurable garage, then illustrated match setup.
const UI := preload("res://scripts/menu_style.gd")
const GARAGE := preload("res://scripts/garage_skin.gd")
const MATCH_SKIN := preload("res://scripts/match_skin.gd")
const MATCH_HEADER := preload("res://assets/ui/match/heading_banner.png")
const MATCH_START := preload("res://assets/ui/match/start_button.png")
const MATCH_BACK := preload("res://assets/ui/match/back_button.png")
const MATCH_POWERS := preload("res://assets/ui/match/powers_button.png")
const MATCH_SPEAKER := preload("res://assets/ui/match/speaker.png")
const ARENA_CARDS := [
	preload("res://assets/ui/match/card_cyber.png"),
	preload("res://assets/ui/match/card_rooftop.png"),
	preload("res://assets/ui/match/card_glacier.png"),
	preload("res://assets/ui/match/card_volcano.png"),
	preload("res://assets/ui/match/hero_skydeck.png"),
]
const GARAGE_ART := preload("res://assets/ui/garage/garage_environment.png")
const GARAGE_CARD_IMAGES := [
	preload("res://assets/ui/garage/card_Cyber_Raptor.png"),
	preload("res://assets/ui/garage/card_Brute_Gold.png"),
	preload("res://assets/ui/garage/card_Volt_Buggy.png"),
	preload("res://assets/ui/garage/card_Iron_Titan.png"),
	preload("res://assets/ui/garage/card_Plasma_Viper.png"),
	preload("res://assets/ui/garage/card_Crimson_Fury.png"),
]
const KART_SCENE := preload("res://scenes/Kart3D.tscn")
const MATCH_SCENE_PATH := "res://scenes/Match3D.tscn"
const LOADER_PATH := "res://scenes/Loading3D.tscn"
const FLEET_IMAGES := [
	preload("res://assets/ui/kart_Cyber_Raptor.jpg"),
	preload("res://assets/ui/kart_Brute_Gold.jpg"),
	preload("res://assets/ui/kart_Volt_Buggy.jpg"),
	preload("res://assets/ui/kart_Iron_Titan.jpg"),
	preload("res://assets/ui/kart_Plasma_Viper.jpg"),
	preload("res://assets/ui/kart_Crimson_Fury.jpg"),
]
const ARENA_IMAGES := [
	preload("res://assets/ui/match/hero_cyber.png"),
	preload("res://assets/ui/match/hero_rooftop.png"),
	preload("res://assets/ui/match/hero_glacier.png"),
	preload("res://assets/ui/match/hero_volcano.png"),
	preload("res://assets/ui/match/hero_skydeck.png"),
]

var _page := 0
var _powers_modal_open := false
var _canvas: Control
var _ui_root: Control
var _garage_svc: SubViewportContainer
var _garage_backdrop: TextureRect
var _preview_kart: Kart3D
var _turntable_yaw := 2.25
var _dragging := false
var _touch_index := -1
var _rotate_pause := 4.0
var _arena_hero: TextureRect

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_canvas = Control.new()
	_canvas.size = Vector2(1280, 720)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_update_canvas_fit(false)
	_build_3d_stage()
	_rebuild_ui()
	get_viewport().size_changed.connect(_on_resized)

func _layout_metrics() -> Dictionary:
	var w := maxf(1280.0, _canvas.size.x)
	var h := maxf(720.0, _canvas.size.y)
	var margin := 23.0
	var gap := 14.0
	var avail_w := w - margin * 2.0 - gap
	var left_w := floorf(avail_w * 0.5037)
	var right_w := avail_w - left_w
	return {
		"w": w,
		"h": h,
		"margin": margin,
		"gap": gap,
		"left_x": margin,
		"left_w": left_w,
		"right_x": margin + left_w + gap,
		"right_w": right_w,
	}

func _garage_metrics() -> Dictionary:
	var w := maxf(1280.0, _canvas.size.x)
	var h := maxf(720.0, _canvas.size.y)
	var left := floorf(w * 0.53)
	return {"w":w, "h":h, "left":left, "right_x":left+5.0, "right_w":w-left-15.0, "y":maxf(0.0,(h-720.0)*0.5)}

func _sync_garage_stage_rect() -> void:
	if not is_instance_valid(_garage_svc):
		return
	var m := _garage_metrics()
	var left: float = m["left"]
	var y: float = m["y"]
	_garage_svc.position = Vector2(0, 49+y)
	_garage_svc.size = Vector2(left, 535)
	if is_instance_valid(_garage_backdrop):
		_garage_backdrop.position = Vector2(0, y+49)
		_garage_backdrop.size = Vector2(left, 671)

func _update_canvas_fit(rebuild: bool = true) -> void:
	var area := get_viewport_rect().size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	var s := minf(area.x / 1280.0, area.y / 720.0)
	if s <= 0.0:
		s = 1.0
	var new_size := Vector2(maxf(1280.0, area.x / s), maxf(720.0, area.y / s))
	_canvas.scale = Vector2.ONE * s
	_canvas.position = Vector2.ZERO
	if not _canvas.size.is_equal_approx(new_size):
		_canvas.size = new_size
		if rebuild:
			_rebuild_ui()
			return
	_sync_garage_stage_rect()

func _on_resized() -> void:
	_update_canvas_fit(true)

func _process(delta: float) -> void:
	if _page != 0 or not is_instance_valid(_preview_kart):
		return
	_rotate_pause = maxf(0.0, _rotate_pause - delta)
	if not _dragging and _touch_index == -1 and _rotate_pause <= 0:
		_turntable_yaw += delta * 0.22
		_preview_kart.rotation.y = _turntable_yaw

func _build_3d_stage() -> void:
	_garage_backdrop = UI.image_rect(_canvas, GARAGE_ART, Rect2(0,49,678,671), true)
	_garage_backdrop.name = "GarageEnvironment"
	_garage_svc = SubViewportContainer.new()
	_garage_svc.name = "LiveGarage"
	_sync_garage_stage_rect()
	_garage_svc.stretch = true
	_garage_svc.mouse_filter = Control.MOUSE_FILTER_STOP
	_garage_svc.gui_input.connect(_on_stage_input)
	_canvas.add_child(_garage_svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if DisplayServer.get_name() == "headless" else SubViewport.UPDATE_WHEN_VISIBLE
	vp.msaa_3d = Viewport.MSAA_2X
	_garage_svc.add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#0b1726")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#b6d8ff")
	e.ambient_light_energy = 0.64
	e.glow_enabled = true
	e.glow_intensity = 0.62
	var env := WorldEnvironment.new()
	env.environment = e
	world.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 39.0
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 4.6, 12.4), Vector3(0, 1.15, 0), Vector3.UP)
	cam.current = true
	_light(world, Vector3(-42, -40, 0), Color("#e8f5ff"), 2.1, true)
	_light(world, Vector3(-34, 150, 0), Color("#ffc28a"), 1.05, false)
	_light(world, Vector3(-10, -130, 0), Color("#47dfff"), 0.6, false)
	# Photo-quality background remains a separate art plate. Render a REAL 3D turntable.
	_platform_disc(world, 4.55, 4.68, 0.37, -0.35, Color("#13202a"), 0.75)
	_platform_disc(world, 4.52, 4.55, 0.10, -0.13, Color("#83929e"), 0.9)
	_platform_disc(world, 4.42, 4.50, 0.12, -0.06, Color("#263641"), 0.72)
	_platform_ring(world, 4.30, 4.43, 0.035, Color("#00efff"), true)
	_platform_ring(world, 4.45, 4.49, -0.08, Color("#688797"), false)
	# Machined side panels, orange marker lights and fasteners on the platform.
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var bracket := Node3D.new()
		bracket.position = Vector3(sin(a)*4.51, -0.27, cos(a)*4.51)
		bracket.rotation.y = a
		world.add_child(bracket)
		_box(bracket, Vector3.ZERO, Vector3(0.72,0.22,0.13), Color("#23313e"))
		if i % 3 == 1:
			_box(bracket, Vector3(0,-0.015,0.078), Vector3(0.56,0.065,0.025), Color("#ff9727"), true)
		else:
			_box(bracket, Vector3(0,0.035,0.08), Vector3(0.12,0.035,0.025), Color("#8aa9b7"))
	_preview_kart = KART_SCENE.instantiate() as Kart3D
	world.add_child(_preview_kart)
	_preview_kart.set_physics_process(false)
	_preview_kart.collision_layer = 0
	_preview_kart.collision_mask = 0
	_refresh_preview_kart()

func _platform_disc(world: Node3D, top: float, bottom: float, depth: float, y: float, color: Color, metallic: float) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = depth
	mesh.radial_segments = 96
	mi.mesh = mesh
	mi.position.y = y
	mi.material_override = _mat(color, false, metallic)
	world.add_child(mi)

func _platform_ring(world: Node3D, inner: float, outer: float, y: float, color: Color, glow: bool) -> void:
	var mi := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	ring.rings = 96
	ring.ring_segments = 16
	mi.mesh = ring
	mi.position.y = y
	mi.material_override = _mat(color,glow,0.6)
	world.add_child(mi)

func _mat(c: Color, glow: bool = false, metallic: float = 0.15) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.55
	m.metallic = metallic
	m.emission_enabled = glow
	if glow:
		m.emission = c
		m.emission_energy_multiplier = 1.6
	return m

func _box(world: Node3D, pos: Vector3, dims: Vector3, c: Color, glow: bool = false) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	node.mesh = mesh
	node.position = pos
	node.material_override = _mat(c, glow)
	world.add_child(node)

func _light(world: Node3D, rot: Vector3, c: Color, energy: float, shadows: bool) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot
	l.light_color = c
	l.light_energy = energy
	l.shadow_enabled = shadows
	world.add_child(l)

func _refresh_preview_kart() -> void:
	_preview_kart.setup_kart("", false, 0, GameConfig.body_index, GameConfig.paint_index, GameConfig.wheel_index, GameConfig.glove_index, GameConfig.trail_index)
	_preview_kart.set_physics_process(false)
	_preview_kart.position = Vector3.ZERO
	_preview_kart.rotation.y = _turntable_yaw

func _on_stage_input(event: InputEvent) -> void:
	if _page != 0 or _powers_modal_open:
		return
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			_rotate_pause = 2.0
	elif event is InputEventMouseMotion and _dragging and event.device != InputEvent.DEVICE_ID_EMULATION:
		_turntable_yaw += event.relative.x * 0.012
	elif event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
		elif not event.pressed and _touch_index == event.index:
			_touch_index = -1
			_rotate_pause = 2.0
	elif event is InputEventScreenDrag and event.index == _touch_index and not _dragging:
		_turntable_yaw += event.relative.x * 0.012
	_preview_kart.rotation.y = _turntable_yaw

func _input(event: InputEvent) -> void:
	# Release a drag even when the pointer leaves the garage viewport.
	if event is InputEventMouseButton and not event.pressed:
		_dragging = false
	if event is InputEventScreenTouch and not event.pressed and event.index == _touch_index:
		_touch_index = -1
		_rotate_pause = 2.0
	if _powers_modal_open and event.is_action_pressed("ui_cancel"):
		_powers_modal_open = false
		_rebuild_ui()
		get_viewport().set_input_as_handled()

func _rebuild_ui() -> void:
	if is_instance_valid(_ui_root):
		_canvas.remove_child(_ui_root)
		_ui_root.queue_free()
	var m := _layout_metrics()
	var w := float(m["w"])
	var h := float(m["h"])
	_ui_root = Control.new()
	_ui_root.name = "GaragePage" if _page == 0 else "MatchSetupPage"
	_ui_root.size = Vector2(w, h)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_ui_root)
	_sync_garage_stage_rect()
	_garage_svc.visible = _page == 0
	_garage_backdrop.visible = _page == 0
	_dragging = false
	_touch_index = -1
	if _page == 0:
		_build_garage_header()
		_build_garage_page()
	else:
		_build_match_header()
		_build_match_setup_page()
	if _powers_modal_open:
		_build_powers_modal()

func _heading(txt: String, x: float, y: float, width: float = 300, color: Color = UI.WHITE) -> void:
	UI.rect(_ui_root, Rect2(x, y + 5, 3, 18), UI.AMBER)
	UI.label(_ui_root, txt, Rect2(x + 11, y, width - 11, 28), 17, color, true)

func _pick_fleet(i: int) -> void:
	GameConfig.select_fleet(i)
	_turntable_yaw = 2.25
	_rotate_pause = 1.0
	_refresh_preview_kart()
	_rebuild_ui()

func _card(node_name: String, title: String, tex: Texture2D, r: Rect2, selected: bool, cb: Callable, accent: Color, cover: bool = false) -> void:
	var b := UI.button(_ui_root, node_name, "", r, cb, selected)
	var edge := 3.0
	var image_height := r.size.y - 25.0
	UI.image_rect(b, tex, Rect2(edge, edge, r.size.x - edge * 2, image_height - 2), cover)
	UI.rect(b, Rect2(edge, image_height, r.size.x - edge * 2, 22), Color("#102236") if not selected else Color("#0b4355"))
	UI.rect(b, Rect2(edge, edge, 3, image_height - 2), accent)
	UI.label(b, title, Rect2(5, image_height, r.size.x - 10, 23), 13, UI.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)

func _build_garage_header() -> void:
	var m := _garage_metrics()
	var w: float = m["w"]
	var y: float = m["y"]
	UI.rect(_ui_root, Rect2(0,y,w,50),Color("#06121d"))
	GARAGE.polygon(_ui_root, PackedVector2Array([Vector2(0,y),Vector2(w*.52,y),Vector2(w*.493,y+50),Vector2(0,y+50)]), Color("#0d202c"))
	GARAGE.rule(_ui_root,Rect2(10,y+48,w*.49,2),Color("#19d6ef"))
	for x in [22.0, 37.0]:
		GARAGE.polygon(_ui_root,PackedVector2Array([Vector2(x+7,y+14),Vector2(x+17,y+14),Vector2(x+4,y+32),Vector2(x-6,y+32)]),GARAGE.AMBER)
	UI.label(_ui_root,"PUNCH CAR ROYALE",Rect2(60,y+3,288,44),22,GARAGE.WHITE,true)
	GARAGE.polygon(_ui_root,PackedVector2Array([Vector2(321,y+7),Vector2(325,y+7),Vector2(307,y+43),Vector2(304,y+43)]),GARAGE.AMBER)
	UI.label(_ui_root,"GARAGE",Rect2(356,y+1,280,47),32,GARAGE.WHITE,true)
	GARAGE.button(_ui_root,"SoundButton","SOUND: "+("OFF" if GameConfig.muted else "ON"),Rect2(w-168,y+7,155,36),func():
		GameConfig.muted = not GameConfig.muted
		_rebuild_ui()
	,false,16)

func _garage_card(i: int, r: Rect2) -> void:
	var selected := GameConfig.fleet_index == i
	var f: Dictionary = GameConfig.FLEET[i]
	var b := GARAGE.button(_ui_root,"Fleet%d"%i,"",r,func(): _pick_fleet(i),selected)
	UI.image_rect(b,GARAGE_CARD_IMAGES[i],Rect2(5,4,r.size.x-10,r.size.y-27),false)
	var lab := UI.label(b,String(f["name"]),Rect2(4,r.size.y-23,r.size.x-8,21),14,GARAGE.WHITE,false,HORIZONTAL_ALIGNMENT_CENTER)
	lab.add_theme_font_override("font",GARAGE.BOLD)
	b.tooltip_text = String(f["name"])

func _build_garage_page() -> void:
	var m := _garage_metrics()
	var y: float = m["y"]
	var lw: float = m["left"]
	var rx: float = m["right_x"]
	var rw: float = m["right_w"]
	var ix := rx + 14.0
	var iw := rw - 28.0
	# The left half is the real interactive 3D stage. Minimal caption, exactly as approved.
	var preset: Dictionary = GameConfig.FLEET[GameConfig.fleet_index]
	UI.rect(_ui_root,Rect2(0,y+575,lw,145),Color(0.01,0.04,0.07,0.55))
	GARAGE.button(_ui_root,"PreviousKart","‹",Rect2(lw*.13,y+602,60,54),func():
		_pick_fleet(posmod(GameConfig.fleet_index-1,GameConfig.FLEET.size()))
	,false,42)
	GARAGE.button(_ui_root,"NextKart","›",Rect2(lw*.87-60,y+602,60,54),func():
		_pick_fleet((GameConfig.fleet_index+1)%GameConfig.FLEET.size())
	,false,42)
	UI.label(_ui_root,String(preset["name"]).to_upper(),Rect2(lw*.22,y+592,lw*.56,49),35,GARAGE.WHITE,true,HORIZONTAL_ALIGNMENT_CENTER)
	GARAGE.rule(_ui_root,Rect2(lw*.29,y+644,lw*.42,3),GARAGE.AMBER)
	UI.label(_ui_root,"Drag to rotate",Rect2(lw*.25,y+651,lw*.5,35),19,UI.WHITE,true,HORIZONTAL_ALIGNMENT_CENTER)
	# Vertical PAINT strip on left edge of live 3D garage preview
	var px := 16.0
	var py := y + 76.0
	var pw := 98.0
	var ph := 472.0
	UI.panel(_ui_root, Rect2(px, py, pw, ph), Color(0.018, 0.055, 0.083, 0.88), Color("#214557"), 14, 1)
	GARAGE.section(_ui_root, "PAINT", Vector2(px + 12.0, py + 10.0), pw - 16.0, 18)
	var sw := 40.0
	var sw_x := px + (pw - sw) * 0.5
	var sw_y0 := py + 50.0
	var sw_step := (ph - 66.0 - sw) / maxf(1.0, float(GameConfig.PAINTS.size() - 1))
	for i in GameConfig.PAINTS.size():
		var p: Dictionary = GameConfig.PAINTS[i]
		var b := GARAGE.button(_ui_root, "Paint%d" % i, "", Rect2(sw_x, sw_y0 + i * sw_step, sw, sw), func():
			GameConfig.paint_index = i
			_refresh_preview_kart()
			_rebuild_ui()
		, GameConfig.paint_index == i)
		b.tooltip_text = p["name"]
		GARAGE.swatch(b, p["primary"], GameConfig.paint_index == i)

	# Single clean customization panel using the freed right-side space.
	UI.panel(_ui_root, Rect2(rx, y + 57, rw, 541), Color(0.018, 0.055, 0.083, 0.98), Color("#214557"), 15, 1)
	GARAGE.section(_ui_root, "KART CHASSIS", Vector2(ix, y + 63), iw, 23)
	var gap := 10.0
	var card_w := (iw - 2.0 * gap) / 3.0
	for i in GameConfig.FLEET.size():
		_garage_card(i, Rect2(ix + (i % 3) * (card_w + gap), y + 98 + int(i / 3.0) * 111.0, card_w, 102.0))
	GARAGE.rule(_ui_root, Rect2(ix, y + 320, iw, 2))
	var colgap := 18.0
	var colw := (iw - colgap) / 2.0
	var cx2 := ix + colw + colgap
	GARAGE.section(_ui_root, "WHEELS", Vector2(ix, y + 328), colw, 21)
	GARAGE.section(_ui_root, "GLOVE SKIN", Vector2(cx2, y + 328), colw, 21)
	UI.rect(_ui_root, Rect2(cx2 - colgap * 0.5, y + 334, 1, 132), Color("#204958"))
	var bw := (colw - 8.0) / 2.0
	for i in GameConfig.WHEELS.size():
		GARAGE.button(_ui_root, "Wheel%d" % i, GameConfig.WHEELS[i]["name"], Rect2(ix + (i % 2) * (bw + 8.0), y + 365 + int(i / 2.0) * 49.0, bw, 41.0), func():
			GameConfig.wheel_index = i
			_refresh_preview_kart()
			_rebuild_ui()
		, GameConfig.wheel_index == i, 15)
	for i in GameConfig.GLOVES.size():
		GARAGE.button(_ui_root, "Glove%d" % i, GameConfig.GLOVES[i]["name"], Rect2(cx2 + (i % 2) * (bw + 8.0), y + 365 + int(i / 2.0) * 49.0, bw, 41.0), func():
			GameConfig.glove_index = i
			_refresh_preview_kart()
			_rebuild_ui()
		, GameConfig.glove_index == i, 15)
	GARAGE.rule(_ui_root, Rect2(ix, y + 472, iw, 2))
	GARAGE.section(_ui_root, "NITRO TRAIL", Vector2(ix, y + 480), colw, 20)
	GARAGE.section(_ui_root, "TUNING", Vector2(cx2, y + 480), colw, 20)
	var rem := GameConfig.get_remaining_upgrade_points()
	UI.label(_ui_root, "(%d PTS)" % rem, Rect2(cx2 + 117, y + 480, colw - 117, 30), 17, GARAGE.AMBER, true)
	UI.rect(_ui_root, Rect2(cx2 - colgap * 0.5, y + 490, 1, 96), Color("#204958"))
	var tw := (colw - 10.0) / 3.0
	for i in GameConfig.TRAILS.size():
		GARAGE.button(_ui_root, "Trail%d" % i, GameConfig.TRAILS[i]["name"], Rect2(ix + i * (tw + 5.0), y + 520, tw, 54.0), func():
			GameConfig.trail_index = i
			_refresh_preview_kart()
			_rebuild_ui()
		, GameConfig.trail_index == i, 13)
	var stats := [["speed", "SPD", GameConfig.upg_speed], ["punch", "PNC", GameConfig.upg_punch], ["turn", "GRP", GameConfig.upg_turn]]
	for i in stats.size():
		var key: String = stats[i][0]
		var value: int = stats[i][2]
		var x := cx2 + i * (tw + 5.0)
		UI.panel(_ui_root, Rect2(x, y + 518, tw, 58.0), Color("#102431"), GARAGE.OUTLINE, 7)
		var lab := UI.label(_ui_root, "%s %d" % [stats[i][1], value], Rect2(x, y + 520, tw, 24), 15, GARAGE.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER)
		lab.add_theme_font_override("font", GARAGE.BOLD)
		var minus := GARAGE.button(_ui_root, "Minus" + key, "−", Rect2(x + 5, y + 546, (tw - 16) / 2, 25), func():
			if GameConfig.adjust_upgrade(key, -1): _rebuild_ui()
		, false, 18)
		minus.disabled = value <= 0
		var plus := GARAGE.button(_ui_root, "Plus" + key, "+", Rect2(x + tw / 2 + 3, y + 546, (tw - 16) / 2, 25), func():
			if GameConfig.adjust_upgrade(key, 1): _rebuild_ui()
		, false, 18)
		plus.disabled = rem <= 0 or value >= GameConfig.UPGRADE_MAX
	GARAGE.button(_ui_root, "NextButton", "NEXT: MATCH SETUP  »", Rect2(rx + rw * 0.10, y + 621, rw * 0.84, 62), func():
		_page = 1
		_rebuild_ui()
	, true, 28, true)

func _match_metrics() -> Dictionary:
	var w := maxf(1280.0,_canvas.size.x)
	var h := maxf(720.0,_canvas.size.y)
	var m := 17.0
	var g := 16.0
	var available := w-m*2-g
	var left_w := floorf(available*0.59)
	return {"w":w,"h":h,"y":maxf(0.0,(h-720)*0.5),"left_x":m,"left_w":left_w,"right_x":m+left_w+g,"right_w":available-left_w}

func _build_match_header() -> void:
	var m := _match_metrics()
	var w:float=m["w"]
	var y:float=m["y"]
	# Exact brand/title strip from the supplied original UI, no baked-in interactive controls.
	UI.rect(_ui_root,Rect2(0,y,w,52),Color("#05131f"))
	var banner := UI.image_rect(_ui_root,MATCH_HEADER,Rect2(0,y,670,52),false)
	banner.name="MatchTitleArt"
	banner.stretch_mode=TextureRect.STRETCH_SCALE
	MATCH_SKIN.rule(_ui_root,Rect2(670,y+11,w-860,2))
	var snd := MATCH_SKIN.button(_ui_root,"SoundButton","     SOUND: "+("OFF" if GameConfig.muted else "ON"),Rect2(w-171,y+8,153,35),func():
		GameConfig.muted=not GameConfig.muted
		_rebuild_ui()
	,false,14)
	UI.image_rect(snd,MATCH_SPEAKER,Rect2(10,7,26,21),false)

func _build_match_setup_page() -> void:
	var m := _match_metrics()
	var w:float=m["w"]
	var y:float=m["y"]
	var lx:float=m["left_x"]
	var lw:float=m["left_w"]
	var rx:float=m["right_x"]
	var rw:float=m["right_w"]
	var ix:=rx+24.0
	var iw:=rw-48.0
	var current:Dictionary=GameConfig.ARENAS[GameConfig.arena_index]
	# Reference: wide illustration without the old redundant caption overlays.
	UI.rect(_ui_root,Rect2(0,y+52,w,668),Color("#06141e"))
	_arena_hero=UI.image_rect(_ui_root,ARENA_IMAGES[GameConfig.arena_index],Rect2(lx,y+59,lw,394),true)
	_arena_hero.name="ArenaHero"
	UI.panel(_ui_root,Rect2(lx,y+59,lw,394),Color.TRANSPARENT,Color("#28566b"),13,2)
	MATCH_SKIN.section(_ui_root,String(current["name"]).to_upper(),lx+12,y+457,lw-24,30)
	GARAGE.rule(_ui_root,Rect2(lx+50,y+493,minf(lw-70,420),3),GARAGE.AMBER)
	var ag:=8.0
	var aw:float=(lw-ag*(GameConfig.ARENAS.size()-1))/GameConfig.ARENAS.size()
	for i in GameConfig.ARENAS.size():
		var arena:Dictionary=GameConfig.ARENAS[i]
		MATCH_SKIN.arena_card(_ui_root,"Arena%d"%i,String(arena["name"]),ARENA_CARDS[i],Rect2(lx+i*(aw+ag),y+513,aw,105),GameConfig.arena_index==i,func():
			GameConfig.arena_index=i
			_rebuild_ui()
		)
	MATCH_SKIN.art_button(_ui_root,"BackButton","BACK TO GARAGE",MATCH_BACK,Rect2(lx-1,y+640,minf(lw,323),61),func():
		_page=0
		_rebuild_ui()
	)
	# Match parameters panel. Every button is a live native Godot control.
	UI.panel(_ui_root,Rect2(rx,y+57,rw,480),MATCH_SKIN.PANEL,MATCH_SKIN.BORDER,15,1)
	MATCH_SKIN.section(_ui_root,"MATCH MODE",ix,y+61,iw,23)
	for i in GameConfig.MODES.size():
		var mode:Dictionary=GameConfig.MODES[i]
		var mode_r:=Rect2(ix,y+96+i*69,iw,60)
		var b:=MATCH_SKIN.button(_ui_root,"Mode%d"%i,"",mode_r,func():
			GameConfig.mode_index=i
			_rebuild_ui()
		,GameConfig.mode_index==i)
		UI.label(b,String(mode["title"]).to_upper(),Rect2(27,2,iw-44,31),25,MATCH_SKIN.WHITE,true)
		UI.label(b,String(mode["desc"]),Rect2(28,32,iw-45,24),16,MATCH_SKIN.MUTED)
		b.tooltip_text = String(mode["title"])+": "+String(mode["desc"])
	MATCH_SKIN.rule(_ui_root,Rect2(rx+15,y+306,rw-30,2))
	MATCH_SKIN.section(_ui_root,"BOTS",ix,y+310,iw,23)
	var gap:=9.0
	var bw:float=(iw-gap*2)/3
	var bots:=[11,7,0]
	for i in bots.size():
		var count:int=bots[i]
		MATCH_SKIN.button(_ui_root,"Bot%d"%count,str(count),Rect2(ix+i*(bw+gap),y+345,bw,33),func():
			GameConfig.bot_count=count
			_rebuild_ui()
		,GameConfig.bot_count==count,21)
	MATCH_SKIN.rule(_ui_root,Rect2(rx+15,y+391,rw-30,2))
	MATCH_SKIN.section(_ui_root,"CAMERA STYLE",ix,y+394,iw,22)
	var cameras:=["SMASH 3D","ACTION","ISO 2.5D"]
	for i in cameras.size():
		MATCH_SKIN.button(_ui_root,"Camera%d"%i,cameras[i],Rect2(ix+i*(bw+gap),y+428,bw,36),func():
			GameConfig.camera_style=i
			_rebuild_ui()
		,GameConfig.camera_style==i,17)
	MATCH_SKIN.rule(_ui_root,Rect2(rx+15,y+483,rw-30,2))
	MATCH_SKIN.section(_ui_root,"AUTO-DRIVE",ix,y+489,iw*.52,21)
	var auto_gap:=7.0
	var auto_w:=minf(108.0,iw*.22)
	MATCH_SKIN.button(_ui_root,"AutoOn","ON",Rect2(ix+iw-auto_w*2-auto_gap,y+493,auto_w,33),func():
		GameConfig.auto_accelerate=true
		_rebuild_ui()
	,GameConfig.auto_accelerate,18)
	MATCH_SKIN.button(_ui_root,"AutoOff","OFF",Rect2(ix+iw-auto_w,y+493,auto_w,33),func():
		GameConfig.auto_accelerate=false
		_rebuild_ui()
	,not GameConfig.auto_accelerate,18)
	var powers_w:=minf(rw-20,350.0)
	MATCH_SKIN.art_button(_ui_root,"PowersButton","VIEW 9 TACTICAL POWERS",MATCH_POWERS,Rect2(rx+rw-powers_w,y+546,powers_w,56),func():
		_powers_modal_open=true
		_rebuild_ui()
	)
	MATCH_SKIN.art_button(_ui_root,"StartButton","START MATCH",MATCH_START,Rect2(rx-3,y+615,rw+2,94),_start_match)

func _start_match() -> void:
	GameConfig.loading_target = MATCH_SCENE_PATH
	get_tree().change_scene_to_file(LOADER_PATH)

func _build_powers_modal() -> void:
	for child in _ui_root.get_children():
		if child is Button:
			(child as Button).focus_mode = Control.FOCUS_NONE
			(child as Button).disabled = true
	var lm := _layout_metrics()
	var w := float(lm["w"])
	var h := float(lm["h"])
	var dim := UI.rect(_ui_root, Rect2(0, 0, w, h), Color(0.015, 0.025, 0.05, 0.86))
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var modal_w := 972.0
	var modal_h := 580.0
	var mx := (w - modal_w) * 0.5
	var my := (h - modal_h) * 0.5
	UI.panel(_ui_root, Rect2(mx, my, modal_w, modal_h), Color("#0e1b2d"), UI.CYAN, 10, 2)
	_heading("9 TACTICAL POWERS", mx + 26.0, my + 20.0, 700, UI.CYAN)
	for i in GameConfig.POWER_ORDER.size():
		var info: Dictionary = GameConfig.POWERS[GameConfig.POWER_ORDER[i]]
		var x := mx + 26.0 + (i % 3) * 309
		var y := my + 62.0 + int(i / 3.0) * 142
		UI.panel(_ui_root, Rect2(x, y, 300, 132), Color("#13283c"), UI.LINE)
		UI.rect(_ui_root, Rect2(x + 9, y + 11, 4, 25), info["color"])
		UI.label(_ui_root, info["short"], Rect2(x + 21, y + 8, 270, 31), 17, info["color"], true)
		var desc := UI.label(_ui_root, info["desc"], Rect2(x + 14, y + 44, 270, 75), 15, UI.MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var close := MATCH_SKIN.button(_ui_root, "ClosePowers", "CLOSE", Rect2(mx + (modal_w - 292.0) * 0.5, my + 507.0, 292, 51), func():
		_powers_modal_open = false
		_rebuild_ui()
	, true, 20)
	close.grab_focus()
