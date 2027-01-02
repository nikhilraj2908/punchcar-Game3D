extends Control
## Actual two-screen menu: live configurable garage, then illustrated match setup.
const UI := preload("res://scripts/menu_style.gd")
const GARAGE := preload("res://scripts/garage_skin.gd")
const BUTTONS := preload("res://scripts/punchcar_buttons.gd")
const HOME := preload("res://scripts/home_skin.gd")
const PROFILE := preload("res://scripts/profile_skin.gd")
const MATCH_SKIN := preload("res://scripts/match_skin.gd")
const HOME_BG := preload("res://assets/ui/home/home_garage_bg.png")
const HOME_LOGO := preload("res://assets/ui/home/home_logo.png")
const MATCH_HEADER := preload("res://assets/ui/match/heading_banner.png")
const MATCH_BACK := preload("res://assets/ui/match/back_button.png")
const MATCH_SPEAKER := preload("res://assets/ui/match/speaker.png")
const ARENA_CARDS := [
	preload("res://assets/ui/match/card_cyber.png"),
	preload("res://assets/snes_battle/preview.png"),
	preload("res://assets/antarctica/preview.png"),
	preload("res://assets/volcano/preview.png"),
	preload("res://assets/ui/match/hero_skydeck.png"),
	preload("res://assets/skate/preview.png"),
	preload("res://assets/desert/preview.png"),
	preload("res://assets/graveyard/preview.png"),
]
const GARAGE_ART := preload("res://assets/ui/garage/garage_environment.png")
const GARAGE_CARD_IMAGES := [
	preload("res://assets/ui/garage/card_Cyber_Raptor.png"),
	preload("res://assets/ui/garage/card_Brute_Gold.png"),
	preload("res://assets/ui/garage/card_Volt_Buggy.png"),
	preload("res://assets/ui/garage/card_Iron_Titan.png"),
	preload("res://assets/ui/garage/card_Plasma_Viper.png"),
	preload("res://assets/ui/garage/card_Crimson_Fury.png"),
	preload("res://assets/ui/garage/card_Phantom_GT.png"),
	preload("res://assets/ui/garage/card_Solar_Striker.png"),
	preload("res://assets/ui/garage/card_Apex_Horizon.png"),
	preload("res://assets/ui/garage/card_Punch_Muscle.png"),
]
const WHEEL_EXTRA_IMAGES := [
	preload("res://assets/ui/garage/wheel_volt.png"),
	preload("res://assets/ui/garage/wheel_inferno.png"),
	preload("res://assets/ui/garage/wheel_plasma.png"),
	preload("res://assets/ui/garage/wheel_spike.png"),
]
const VICTORY_CELEB_SCRIPT := preload("res://scripts/victory_celebration.gd")
const KART_SCENE := preload("res://scenes/Kart3D.tscn")
const MATCH_SCENE_PATH := "res://scenes/Match3D.tscn"
const LOADER_PATH := "res://scenes/Loading3D.tscn"
const ARENA_IMAGES := [
	preload("res://assets/ui/match/hero_cyber.png"),
	preload("res://assets/snes_battle/preview.png"),
	preload("res://assets/antarctica/preview.png"),
	preload("res://assets/volcano/preview.png"),
	preload("res://assets/ui/match/hero_skydeck.png"),
	preload("res://assets/skate/preview.png"),
	preload("res://assets/desert/preview.png"),
	preload("res://assets/graveyard/preview.png"),
]

const PARTS := preload("res://assets/ui/garage/equipment.png")
const EQUIP := preload("res://assets/ui/garage/equip.svg")
const MATCH_DD := preload("res://scripts/match_dropdown_skin.gd")
const EXIT_MODAL := preload("res://scripts/exit_confirm_modal.gd")
var _tuning := false
var _celebrate := false
var _celeb_preview_t := 0.0
var _page := 0
var _fleet_scroll_x := 0.0
var _wheel_scroll_x := 0.0
var _prof_fleet_scroll_x := 0.0
var _prof_wheel_scroll_x := 0.0
var _prof_cat := 0
var _prof_dropdown_open := false
var _prof_card_scroll_x := 0.0
var _arena_scroll_x := 0.0
var _match_dropdown := ""
var _powers_modal_open := false
var _home_modal := ""
var _exit_modal_opened_ms: int = 0
var _shop_tab := 0
var _shop_feedback := ""
var _shop_feedback_ok := true
var _unlock_kind := ""
var _unlock_index := 0
var _name_draft := ""
var _avatar_draft := 0
var _room_name_draft := ""
var _join_ip_draft := ""
var _room_max_players := 4
var _lan_feedback := ""
var _canvas: Control
var _ui_root: Control
var _garage_svc: SubViewportContainer
var _garage_backdrop: TextureRect
var _preview_kart: Kart3D
var _deck := Node3D.new()
var _stage_camera := Camera3D.new()
var _turntable_yaw := 2.32
var _turntable_goal := -2.32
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
	_room_name_draft = "%s's Arena" % GameConfig.player_name
	_build_3d_stage()
	_rebuild_ui()
	AdManager.hide_banner()
	AdManager.preload_native_ad()
	AdManager.preload_rewarded()
	get_viewport().size_changed.connect(_on_resized)
	LanManager.rooms_changed.connect(_on_lan_rooms_changed)
	LanManager.room_state_changed.connect(_on_lan_state_changed)
	LanManager.connection_failed_msg.connect(func(msg: String):
		_lan_feedback = msg
		if _home_modal == "room_lobby":
			_home_modal = "join_room"
		_rebuild_ui()
	)
	LanManager.host_disconnected.connect(func():
		_lan_feedback = "Host closed the room."
		if _home_modal == "room_lobby":
			_home_modal = ""
		_rebuild_ui()
	)
	LanManager.start_discovery()


func _exit_tree() -> void:
	if not LanManager.is_online():
		LanManager.stop_discovery()


func _on_lan_rooms_changed() -> void:
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit:
		return
	if _page == 0 and (_home_modal == "" or _home_modal == "rooms" or _home_modal == "join_room"):
		_rebuild_ui()


func _on_lan_state_changed() -> void:
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit:
		return
	if LanManager.is_online() and LanManager.is_host() == false and LanManager.peers.size() > 0 and (_home_modal == "join_room" or _home_modal == "rooms"):
		_home_modal = "room_lobby"
	_rebuild_ui()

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
	var w: float = m["w"]
	var left: float = m["left"]
	var y: float = m["y"]
	if _page != 3:
		_prof_dropdown_open = false
	if _page == 0:
		var stage_w := minf(w * 0.72, 940.0)
		_garage_svc.position = Vector2((w - stage_w) * 0.5 + 32.0, y + 108.0)
		_garage_svc.size = Vector2(stage_w, 520.0)
		if is_instance_valid(_garage_backdrop):
			_garage_backdrop.texture = HOME_BG
			_garage_backdrop.position = Vector2.ZERO
			_garage_backdrop.size = Vector2(w, maxf(720.0, float(m["h"])))
	elif _page == 3 or _page == 4:
		if is_instance_valid(_garage_backdrop):
			_garage_backdrop.texture = GARAGE_ART
			_garage_backdrop.position = Vector2.ZERO
			_garage_backdrop.size = Vector2(w, maxf(720.0, float(m["h"])))
	else:
		_garage_svc.position = Vector2(25, 65 + y)
		_garage_svc.size = Vector2(left-25, 535)
		if is_instance_valid(_garage_backdrop):
			_garage_backdrop.texture = GARAGE_ART
			_garage_backdrop.position = Vector2(0, y + 49)
			_garage_backdrop.size = Vector2(w, 671)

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
	if (_page != 0 and _page != 1) or not is_instance_valid(_preview_kart):
		return
	if _page == 1 and _celebrate:
		_celeb_preview_t = fmod(_celeb_preview_t + delta, 6.5)
		var pose: Dictionary = VICTORY_CELEB_SCRIPT.evaluate_style_pose(GameConfig.celebration_index, _celeb_preview_t, delta)
		_preview_kart.set_celebration_pose(
			float(pose["body_y"]), float(pose["pitch"]), float(pose["roll"]),
			float(pose["fl_lift"]), float(pose["fr_lift"]), float(pose["steer"]),
			float(pose["rear_spin"]), float(pose["front_spin"]),
			float(pose["glove_pitch"]), float(pose["glove_yaw"]), float(pose["glove_ext"]),
			float(pose["headlight"]), float(pose["nitro"]), delta,
			float(pose["body_yaw"]), bool(pose["spin_gloves"]), float(pose["spin_scale"])
		)
	else:
		_preview_kart.update_nitro_preview(delta)
	_rotate_pause = maxf(0.0, _rotate_pause - delta)
	if _page == 1 and not _dragging and _touch_index == -1 and _rotate_pause <= 0:
		_turntable_yaw = lerp_angle(_turntable_yaw, _turntable_goal, minf(1.0, delta * 4.2))
		_preview_kart.rotation.y = _turntable_yaw

func _build_3d_stage() -> void:
	_garage_backdrop = UI.image_rect(_canvas, HOME_BG, Rect2(0, 0, 1280, 720), true)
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
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.background_color = Color(0.0, 0.0, 0.0, 0.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#b6d8ff")
	e.ambient_light_energy = 0.64
	e.glow_enabled = true
	e.glow_intensity = 0.62
	var env := WorldEnvironment.new()
	env.environment = e
	world.add_child(env)
	var cam := _stage_camera
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 39.0
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 4.6, 12.4), Vector3(0, 1.15, 0), Vector3.UP)
	cam.current = true
	_light(world, Vector3(-42, -40, 0), Color("#e8f5ff"), 2.1, true)
	_light(world, Vector3(-34, 150, 0), Color("#ffc28a"), 1.05, false)
	_light(world, Vector3(-10, -130, 0), Color("#47dfff"), 0.6, false)
	# Photo-quality background remains a separate art plate. Render a REAL 3D turntable.
	world.add_child(_deck)
	_platform_disc(_deck, 4.55, 4.68, 0.37, -0.35, Color("#13202a"), 0.75)
	_platform_disc(_deck, 4.52, 4.55, 0.10, -0.13, Color("#83929e"), 0.9)
	_platform_disc(_deck, 4.42, 4.50, 0.12, -0.06, Color("#263641"), 0.72)
	_platform_ring(_deck, 4.30, 4.43, 0.035, Color("#00efff"), true)
	_platform_ring(_deck, 4.45, 4.49, -0.08, Color("#688797"), false)
	# Machined side panels, orange marker lights and fasteners on the platform.
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var bracket := Node3D.new()
		bracket.position = Vector3(sin(a)*4.51, -0.27, cos(a)*4.51)
		bracket.rotation.y = a
		_deck.add_child(bracket)
		_box(bracket, Vector3.ZERO, Vector3(0.72,0.22,0.13), Color("#23313e"))
		if i % 3 == 1:
			_box(bracket, Vector3(0,-0.015,0.078), Vector3(0.56,0.065,0.025), Color("#ff9727"), true)
		else:
			_box(bracket, Vector3(0,0.035,0.08), Vector3(0.12,0.035,0.025), Color("#8aa9b7"))
	_preview_kart = KART_SCENE.instantiate() as Kart3D
	world.add_child(_preview_kart)
	_preview_kart.set_physics_process(false)
	_preview_kart.set_process(false)
	_preview_kart.spawn_shield_timer = 0.0
	_preview_kart.collision_layer = 0
	_preview_kart.collision_mask = 0
	_refresh_preview_kart()

func _platform_disc(world: Node3D, top: float, bottom: float, depth: float, y: float, color: Color, metallic: float) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = depth
	mesh.radial_segments = 48
	mi.mesh = mesh
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _mat(color, false, metallic)
	world.add_child(mi)

func _platform_ring(world: Node3D, inner: float, outer: float, y: float, color: Color, glow: bool) -> void:
	var mi := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	ring.rings = 48
	ring.ring_segments = 8
	mi.mesh = ring
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = _mat(c, glow)
	world.add_child(node)

func _light(world: Node3D, rot: Vector3, c: Color, energy: float, shadows: bool) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot
	l.light_color = c
	l.light_energy = energy
	l.shadow_enabled = shadows
	world.add_child(l)

func _sync_stage_camera() -> void:
	if not is_instance_valid(_stage_camera) or not _stage_camera.is_inside_tree():
		return
	var chassis: Dictionary = GameConfig.CHASSIS[clampi(GameConfig.body_index, 0, GameConfig.CHASSIS.size() - 1)]
	var is_muscle := int(chassis.get("model_idx", -1)) == 9
	if _page != 3:
		_prof_dropdown_open = false
	if _page == 0:
		_stage_camera.fov = 35.5
		_stage_camera.look_at_from_position(Vector3(0.0, 4.6, 12.4), Vector3(0.0, 1.15, 0.0), Vector3.UP)
	else:
		_stage_camera.fov = 38.5 if is_muscle else 36.5
		var cam_pos := Vector3(0.0, 5.1, 14.3) if is_muscle else Vector3(0.0, 4.6, 12.4)
		_stage_camera.look_at_from_position(cam_pos, Vector3(0.0, 1.15, 0.0), Vector3.UP)


func _refresh_preview_kart() -> void:
	_preview_kart.setup_kart("", false, 0, GameConfig.body_index, GameConfig.paint_index, GameConfig.wheel_index, GameConfig.glove_index, GameConfig.trail_index)
	_preview_kart.set_physics_process(false)
	_preview_kart.set_process(false)
	_preview_kart.spawn_shield_timer = 0.0
	_preview_kart.position = Vector3.ZERO
	_preview_kart.rotation.y = _turntable_yaw
	_sync_stage_camera()
	LanManager.sync_local_profile()


func _exit_celebration_preview() -> void:
	_celebrate = false
	_celeb_preview_t = 0.0
	if is_instance_valid(_preview_kart):
		_preview_kart.prepare_for_victory_celebration()
		_refresh_preview_kart()

func _on_stage_input(event: InputEvent) -> void:
	if (_page != 0 and _page != 1) or _powers_modal_open or not _home_modal.is_empty():
		return
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			_rotate_pause = 2.0
	elif event is InputEventMouseMotion and _dragging and event.device != InputEvent.DEVICE_ID_EMULATION:
		_turntable_yaw += event.relative.x * 0.012
		_turntable_goal = _turntable_yaw
	elif event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
		elif not event.pressed and _touch_index == event.index:
			_touch_index = -1
			_rotate_pause = 2.0
	elif event is InputEventScreenDrag and event.index == _touch_index and not _dragging:
		_turntable_yaw += event.relative.x * 0.012
		_turntable_goal = _turntable_yaw
	_preview_kart.rotation.y = _turntable_yaw

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		_handle_back_press()


func _input(event: InputEvent) -> void:
	# Release a drag even when the pointer leaves the garage viewport.
	if event is InputEventMouseButton and not event.pressed:
		_dragging = false
	if event is InputEventScreenTouch and not event.pressed and event.index == _touch_index:
		_touch_index = -1
		_rotate_pause = 2.0
	if EXIT_MODAL.is_back_input(event):
		_handle_back_press()
		get_viewport().set_input_as_handled()


func _handle_back_press() -> void:
	if _powers_modal_open:
		_powers_modal_open = false
		_rebuild_ui()
		return
	if not _match_dropdown.is_empty():
		_match_dropdown = ""
		_rebuild_ui()
		return
	if _home_modal == "exit_confirm":
		if Time.get_ticks_msec() - _exit_modal_opened_ms >= 350:
			_home_modal = ""
			_rebuild_ui()
		return
	if not _home_modal.is_empty():
		if _home_modal == "room_lobby" and LanManager.is_online():
			LanManager.leave_room()
		_home_modal = ""
		_shop_feedback = ""
		_rebuild_ui()
		return
	if _page == 4:
		_page = 2
		_rebuild_ui()
		return
	if _page != 0:
		if _page == 1:
			_exit_celebration_preview()
		_page = 0
		_rebuild_ui()
		return
	open_exit_confirmation()


func open_exit_confirmation() -> void:
	if _home_modal == "exit_confirm":
		return
	_powers_modal_open = false
	_match_dropdown = ""
	_home_modal = "exit_confirm"
	_exit_modal_opened_ms = Time.get_ticks_msec()
	_rebuild_ui()

func _rebuild_ui() -> void:
	if is_instance_valid(_ui_root):
		_canvas.remove_child(_ui_root)
		_ui_root.queue_free()
	var m := _layout_metrics()
	var w := float(m["w"])
	var h := float(m["h"])
	_ui_root = Control.new()
	_ui_root.name = "HomePage" if _page == 0 else ("GaragePage" if _page == 1 else ("MatchSetupPage" if _page == 2 else ("ProfilePage" if _page == 3 else "PowersPage")))
	_ui_root.size = Vector2(w, h)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_ui_root)
	_sync_garage_stage_rect()
	var old_shadow := _canvas.get_node_or_null("ContactShadow")
	if old_shadow:
		_canvas.remove_child(old_shadow)
		old_shadow.queue_free()
	_deck.visible = _page == 1
	_sync_stage_camera()
	_garage_svc.visible = (_page == 0 or _page == 1)
	_garage_backdrop.visible = (_page == 0 or _page == 1 or _page == 3 or _page == 4)
	_dragging = false
	_touch_index = -1
	if _page != 3:
		_prof_dropdown_open = false
	if _page == 0:
		_turntable_yaw = 2.32
		_preview_kart.rotation.y = _turntable_yaw
		_build_home_page()
		_upright(_ui_root)
	elif _page == 1:
		_build_garage_header()
		_build_garage_page()
	elif _page == 2:
		_build_match_header()
		_build_match_setup_page()
	elif _page == 3:
		_build_profile_page()
		_build_profile_header()
	else:
		_build_powers_page()
		_build_powers_header()
	if _powers_modal_open:
		_build_powers_modal()
	elif not _home_modal.is_empty():
		_build_home_modal()

func _heading(txt: String, x: float, y: float, width: float = 300, color: Color = UI.WHITE) -> void:
	UI.rect(_ui_root, Rect2(x, y + 5, 3, 18), UI.AMBER)
	UI.label(_ui_root, txt, Rect2(x + 11, y, width - 11, 28), 17, color, true)

func _pick_fleet(i: int) -> void:
	GameConfig.select_fleet(i)
	var m := _garage_metrics()
	var iw := float(m["right_w"]) - 28.0 - 52.0
	var fw := floorf((iw - 20.0) / 3.0)
	_ensure_carousel_item_visible(i, GameConfig.FLEET.size(), "_fleet_scroll_x", fw, 10.0, iw)
	_turntable_goal = -2.32
	_turntable_yaw = -2.32
	_rotate_pause = 1.0
	_refresh_preview_kart()
	_rebuild_ui()


func _ensure_carousel_item_visible(idx: int, total: int, prop_name: String, item_w: float, gap: float, view_w: float) -> void:
	if total <= 0:
		return
	var cur_x := float(get(prop_name))
	var step := item_w + gap
	var left := float(idx) * step
	var right := left + item_w
	var max_scroll := maxf(0.0, float(total) * step - gap - view_w)
	if left < cur_x:
		set(prop_name, clampf(left - 8.0, 0.0, max_scroll))
	elif right > cur_x + view_w:
		set(prop_name, clampf(right - view_w + 8.0, 0.0, max_scroll))

func _card(node_name: String, title: String, tex: Texture2D, r: Rect2, selected: bool, cb: Callable, accent: Color, cover: bool = false) -> void:
	var b := UI.button(_ui_root, node_name, "", r, cb, selected)
	var edge := 3.0
	var image_height := r.size.y - 25.0
	UI.image_rect(b, tex, Rect2(edge, edge, r.size.x - edge * 2, image_height - 2), cover)
	UI.rect(b, Rect2(edge, image_height, r.size.x - edge * 2, 22), Color("#102236") if not selected else Color("#0b4355"))
	UI.rect(b, Rect2(edge, edge, 3, image_height - 2), accent)
	UI.label(b, title, Rect2(5, image_height, r.size.x - 10, 23), 13, UI.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)

func _upright(root: Node) -> void:
	for n in root.get_children():
		if n is Label and n.get_theme_font("font") == UI.HEADING:
			n.add_theme_font_override("font", GARAGE.BOLD)
		_upright(n)

func _build_home_page() -> void:
	var m := _garage_metrics()
	var w: float = m["w"]
	var y: float = m["y"]
	# Soft contact shadow on the ring already painted into the garage.
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5,0.5)
	fade.fill_to = Vector2(1,0.5)
	fade.width = 256
	fade.height = 64
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("020915ca"),Color("02091500")])
	var shadow := UI.image_rect(_ui_root,fade,Rect2(w/2-220,y+412,440,120),false)
	shadow.stretch_mode = TextureRect.STRETCH_SCALE
	shadow.reparent(_canvas, false)
	shadow.name = "ContactShadow"
	_canvas.move_child(shadow, _garage_svc.get_index())
	# Subtle dark header gradient strip across top
	UI.rect(_ui_root, Rect2(0, y, w, 90), Color(0.02, 0.05, 0.11, 0.62))
	UI.rect(_ui_root, Rect2(0, y + 88, w, 1), Color("#234966"))

	# Top-Left: Clickable Level Shield + Player Name + Rank + XP Bar (opens Profile)
	var top_prof := Button.new()
	top_prof.name = "ProfileTopButton"
	top_prof.position = Vector2(14, y + 6)
	top_prof.size = Vector2(308, 76)
	top_prof.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	top_prof.tooltip_text = "Open Player Profile"
	top_prof.add_theme_stylebox_override("normal", UI.style(Color.TRANSPARENT, Color.TRANSPARENT, 10, 0))
	top_prof.add_theme_stylebox_override("hover", UI.style(Color(0.08, 0.22, 0.36, 0.52), Color("#38bdf8"), 10, 1))
	top_prof.add_theme_stylebox_override("pressed", UI.style(Color(0.05, 0.14, 0.24, 0.65), Color("#67e8f9"), 10, 1))
	top_prof.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#67e8f9"), 10, 2))
	top_prof.pressed.connect(func():
		_page = 3
		_rebuild_ui()
	)
	_ui_root.add_child(top_prof)
	HOME.shield_badge(_ui_root, Rect2(20, y + 8, 72, 76), GameConfig.player_level)
	UI.label(_ui_root, GameConfig.player_name, Rect2(102, y + 6, 212, 26), 21, Color("#ffffff"), true)
	UI.label(_ui_root, GameConfig.get_rank_title(), Rect2(102, y + 29, 212, 18), 11, Color("#38bdf8"), true)
	var xp_bg := UI.panel(_ui_root, Rect2(102, y + 50, 210, 18), Color(0.03, 0.09, 0.16, 0.90), Color("#366b8e"), 5, 1)
	var xp_ratio := clampf(float(GameConfig.player_xp) / maxf(1.0, float(GameConfig.player_xp_max)), 0.0, 1.0)
	UI.rect(xp_bg, Rect2(2, 2, maxf(6.0, 206.0 * xp_ratio), 14), Color("#22d3ee"))
	var xp_lbl := UI.label(_ui_root, "%s / %s XP" % [PROFILE.fmt_num(GameConfig.player_xp), PROFILE.fmt_num(GameConfig.player_xp_max)], Rect2(108, y + 48, 200, 22), 12, Color("#f8fafc"), true)
	xp_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	xp_lbl.add_theme_constant_override("shadow_offset_x", 1)
	xp_lbl.add_theme_constant_override("shadow_offset_y", 1)

	# Top-Center: Metallic PUNCH CAR emblem
	var logo := UI.image_rect(_ui_root, HOME_LOGO, Rect2((w - 300.0) * 0.5, y + 2.0, 300.0, 162.0), false)
	logo.name = "HomeLogo"

	# Top-Right: Coins Pill + Orange SHOP button + SOUND toggle
	var rx_edge := w - 22.0
	var coin_p := HOME.panel(_ui_root, Rect2(rx_edge - 364.0, y + 14, 198.0, 54), 10)
	HOME.coin_icon(coin_p, Rect2(10, 9, 36, 36))
	UI.label(coin_p, "%d COINS" % GameConfig.coins, Rect2(54, 6, 138, 24), 19, Color("#ffca50"), true)
	UI.label(coin_p, "Win & KO to earn", Rect2(54, 29, 138, 18), 11, Color("#9bb8ce"), false)
	BUTTONS.orange_button(_ui_root, "ShopButton", "SHOP", Rect2(rx_edge - 154.0, y + 14, 154.0, 54), func():
		_shop_feedback = ""
		_home_modal = "shop"
		_rebuild_ui()
	, 21)
	BUTTONS.slate_button(_ui_root, "SoundButton", "SOUND: " + ("OFF" if GameConfig.muted else "ON"), Rect2(rx_edge - 154.0, y + 74, 154.0, 30), func():
		GameConfig.muted = not GameConfig.muted
		GameConfig.save_progress()
		_rebuild_ui()
	, 13)

	# Top-Left Quick Celebration Picker pill above Player Card
	var cur_celeb: Dictionary = GameConfig.CELEBRATIONS[clampi(GameConfig.celebration_index, 0, GameConfig.CELEBRATIONS.size() - 1)]
	var celeb_accent: Color = cur_celeb["accent"]
	var hcb := BUTTONS.slate_button(_ui_root, "HomeCelebrationButton", "", Rect2(26, y + 114, 276, 52), func():
		_page = 1
		_tuning = false
		_celebrate = true
		_celeb_preview_t = 0.0
		_turntable_goal = -2.32
		_turntable_yaw = -2.32
		_preview_kart.rotation.y = _turntable_yaw
		_rebuild_ui()
	, 12, HORIZONTAL_ALIGNMENT_LEFT)
	UI.rect(hcb, Rect2(8, 9, 4, 34), celeb_accent)
	UI.label(hcb, "WIN CELEBRATION", Rect2(18, 6, 172, 16), 10, Color("#9bb8ce"), true)
	UI.label(hcb, String(cur_celeb["name"]).to_upper(), Rect2(18, 22, 186, 22), 14, celeb_accent, true)
	UI.panel(hcb, Rect2(204, 14, 62, 24), Color("#0b2b40"), celeb_accent, 5, 1)
	UI.label(hcb, "CHANGE", Rect2(204, 14, 62, 24), 10, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)

	# Left Column: Player Card + Profile Button + Orange CUSTOMIZE button
	HOME.panel(_ui_root, Rect2(26, y + 176, 276, 184), 12)
	HOME.shield_badge(_ui_root, Rect2(42, y + 186, 54, 58), GameConfig.player_level)
	UI.label(_ui_root, GameConfig.player_name, Rect2(106, y + 182, 184, 24), 19, Color("#ffffff"), true)
	UI.label(_ui_root, "Lv %d • %s" % [GameConfig.player_level, GameConfig.get_rank_title()], Rect2(106, y + 206, 184, 18), 11, Color("#a9c4da"))
	UI.label(_ui_root, "W %d  •  KO %d  •  %d%% WIN" % [GameConfig.total_wins, GameConfig.total_kos, GameConfig.get_win_rate_pct()], Rect2(106, y + 225, 184, 18), 11, Color("#fbbf24"), true)
	BUTTONS.slate_button(_ui_root, "ProfileButton", "VIEW PROFILE", Rect2(40, y + 250, 248, 32), func():
		_page = 3
		_rebuild_ui()
	, 13)
	BUTTONS.orange_button(_ui_root, "CustomizeButton", "CUSTOMIZE", Rect2(40, y + 290, 248, 56), func():
		_page = 1
		_tuning = false
		_celebrate = false
		_celeb_preview_t = 0.0
		_turntable_goal = -2.32
		_turntable_yaw = -2.32
		_preview_kart.rotation.y = _turntable_yaw
		_rebuild_ui()
	, 21)

	# Left Column Bottom: PLAY WITH FRIENDS (Same Network Rooms)
	HOME.panel(_ui_root, Rect2(26, y + 374, 276, 286), 12)
	UI.panel(_ui_root, Rect2(28,y+376,272,32), Color("#253f57"),Color.TRANSPARENT,6,0)
	UI.label(_ui_root, "PLAY WITH FRIENDS", Rect2(42, y + 381, 244, 26), 18, Color("#ffffff"), true)
	var lan_rooms := LanManager.get_discovered_rooms()
	UI.label(_ui_root, "Same Network  •  IP: %s" % LanManager.get_local_ipv4(), Rect2(42, y + 410, 244, 18), 11, Color("#9bb8ce"))
	if lan_rooms.is_empty():
		UI.panel(_ui_root, Rect2(40, y + 436, 248, 160), Color(0.03, 0.08, 0.14, 0.72), Color("#2c516e"), 8, 1)
		var empty_lbl := UI.label(_ui_root, "Scanning your Wi-Fi / LAN...\nNo rooms open nearby yet.\n\nUse CREATE ROOM or JOIN ROOM\nto connect on same network.", Rect2(50, y + 448, 228, 136), 12, Color("#94a3b8"), false, HORIZONTAL_ALIGNMENT_CENTER)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		for i in mini(3, lan_rooms.size()):
			var rm: Dictionary = lan_rooms[i]
			var r_ip := String(rm["ip"])
			var r_port := int(rm["port"])
			var r_name := String(rm["room"])
			var rb := BUTTONS.slate_button(_ui_root, "Room%d" % i, "", Rect2(40, y + 434 + i * 56, 248, 50), func():
				_lan_feedback = ""
				var err := LanManager.join_room(r_ip, r_port)
				if err.is_empty():
					_home_modal = "room_lobby" if LanManager.peers.size() > 0 else "join_room"
				else:
					_lan_feedback = err
					_home_modal = "join_room"
				_rebuild_ui()
			, 14, HORIZONTAL_ALIGNMENT_LEFT)
			UI.label(rb, r_name, Rect2(12, 5, 224, 24), 15, Color("#ffffff"), true)
			UI.label(rb, "[%d/%d] • %s" % [int(rm["players"]), int(rm["max_players"]), r_ip], Rect2(12, 25, 224, 20), 12, Color("#93c5fd"))
	BUTTONS.slate_button(_ui_root, "MoreRoomsButton", "MORE / JOIN BY IP  »", Rect2(40, y + 610, 248, 36), func():
		_lan_feedback = ""
		LanManager.refresh_discovery()
		_home_modal = "rooms"
		_rebuild_ui()
	, 14)

	# Center Column: Car Name above turntable + Orange PLAY + CREATE / JOIN ROOM (or live LAN room controls)
	var cx := w * 0.5
	var preset: Dictionary = GameConfig.FLEET[GameConfig.fleet_index]
	var car_lbl := UI.label(_ui_root, String(preset["name"]).to_upper(), Rect2(cx - 220, y + 188, 440, 36), 27, Color("#ffffff"), true, HORIZONTAL_ALIGNMENT_CENTER)
	car_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	car_lbl.add_theme_constant_override("shadow_offset_x", 2)
	car_lbl.add_theme_constant_override("shadow_offset_y", 2)
	if LanManager.is_online():
		BUTTONS.orange_button(_ui_root, "PlayButton", "OPEN LAN ROOM (%d/%d)" % [LanManager.peers.size(), LanManager.max_players], Rect2(cx - 170, y + 550, 340, 80), func():
			_home_modal = "room_lobby"
			_rebuild_ui()
		, 24)
		var sec_lbl := "MATCH SETUP" if LanManager.is_host() else "CUSTOMIZE"
		BUTTONS.slate_button(_ui_root, "CreateRoomButton", sec_lbl, Rect2(cx - 170, y + 644, 162, 42), func():
			_page = 2 if LanManager.is_host() else 1
			if _page == 1:
				_tuning = false
				_turntable_goal = -2.32
				_turntable_yaw = -2.32
				_preview_kart.rotation.y = _turntable_yaw
			_rebuild_ui()
		, 14)
		BUTTONS.slate_button(_ui_root, "JoinRoomButton", "LEAVE ROOM", Rect2(cx + 8, y + 644, 162, 42), func():
			LanManager.leave_room()
			_rebuild_ui()
		, 14)
	else:
		BUTTONS.orange_button(_ui_root, "PlayButton", "PLAY", Rect2(cx - 160, y + 550, 320, 80), func():
			_page = 2
			_rebuild_ui()
		, 30)
		BUTTONS.slate_button(_ui_root, "CreateRoomButton", "CREATE ROOM", Rect2(cx - 160, y + 644, 152, 42), func():
			_lan_feedback = ""
			if _room_name_draft.is_empty():
				_room_name_draft = "%s's Arena" % GameConfig.player_name
			_home_modal = "create_room"
			_rebuild_ui()
		, 14)
		BUTTONS.slate_button(_ui_root, "JoinRoomButton", "JOIN ROOM", Rect2(cx + 8, y + 644, 152, 42), func():
			_lan_feedback = ""
			LanManager.refresh_discovery()
			_home_modal = "join_room"
			_rebuild_ui()
		, 14)

	# Right Vertical Sidebar: Daily Rewards, Leaderboard, Settings, Discord
	var side_items := [
		{"id": "daily", "name": "DailyButton", "title": "DAILY\nREWARDS", "glyph": "gift"},
		{"id": "leaderboard", "name": "LeaderboardButton", "title": "LEADERBOARD", "glyph": "podium"},
		{"id": "settings", "name": "SettingsButton", "title": "SETTINGS", "glyph": "gear"},
		{"id": "discord", "name": "DiscordButton", "title": "DISCORD", "glyph": "discord"},
	]
	var sx := w - 114.0
	for i in side_items.size():
		var item: Dictionary = side_items[i]
		var sy := y + 186.0 + float(i) * 92.0
		var b := BUTTONS.slate_button(_ui_root, String(item["name"]), "", Rect2(sx, sy, 92.0, 82.0), func():
			_shop_feedback = ""
			_name_draft = GameConfig.player_name
			_home_modal = String(item["id"])
			_rebuild_ui()
		, 11)
		BUTTONS.symbol(b, String(item["glyph"]))
		var area := Rect2(4,43,b.size.x-8,34) if i == 0 else Rect2(4,48,b.size.x-8,25)
		BUTTONS.caption(b,String(item["title"]),area,11 if i == 0 else 12)


func _styled_line_edit(r: Rect2, val: String, hint: String) -> LineEdit:
	var le := LineEdit.new()
	le.position = r.position
	le.size = r.size
	le.text = val
	le.placeholder_text = hint
	le.add_theme_font_override("font", UI.REGULAR)
	le.add_theme_font_size_override("font_size", 16)
	le.add_theme_color_override("font_color", Color.WHITE)
	le.add_theme_color_override("font_placeholder_color", Color("#64748b"))
	le.add_theme_stylebox_override("normal", UI.style(Color("#081523"), Color("#2c5b7c"), 7, 1))
	le.add_theme_stylebox_override("focus", UI.style(Color("#0b1d30"), Color("#38bdf8"), 7, 2))
	_ui_root.add_child(le)
	return le


func _build_home_modal() -> void:
	for child in _ui_root.get_children():
		if child is Button:
			(child as Button).focus_mode = Control.FOCUS_NONE
			(child as Button).disabled = true
	var lm := _layout_metrics()
	var w := float(lm["w"])
	var h := float(lm["h"])
	var dim := UI.rect(_ui_root, Rect2(0, 0, w, h), Color(0.015, 0.025, 0.05, 0.84))
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	if _home_modal in ["create_room", "join_room", "rooms", "room_lobby"]:
		_build_lan_modal(w, h)
		return
	if _home_modal == "shop":
		_build_shop_modal(w, h)
		return
	if _home_modal == "unlock_part":
		_build_unlock_modal(w, h)
		return
	if _home_modal == "edit_profile":
		_build_edit_profile_modal(w, h)
		return
	if _home_modal == "exit_confirm":
		EXIT_MODAL.build_into(_ui_root, w, h, func():
			_home_modal = ""
			_rebuild_ui()
		, func():
			GameConfig.confirm_exit_game()
		, "CloseHomeModal")
		return
	var mw := 580.0 if (_home_modal == "leaderboard" or _home_modal == "settings") else 520.0
	var mh := 430.0 if (_home_modal == "leaderboard" or _home_modal == "settings") else 360.0
	var mx := (w - mw) * 0.5
	var my := (h - mh) * 0.5
	UI.panel(_ui_root, Rect2(mx, my, mw, mh), Color("#0d1b2c"), Color("#38bdf8"), 12, 2)
	var title := ""
	var body := ""
	match _home_modal:
		"daily":
			title = "DAILY REWARDS"
			if not GameConfig.daily_claimed:
				body = "Welcome back, %s!\nClaim your daily +100 Coins bonus right now." % GameConfig.player_name
			else:
				body = "Daily +100 Coins already claimed today!\nPlay matches to earn even more Coins & XP."
		"leaderboard":
			title = "ARENA LEADERBOARD"
			var entries: Array[Dictionary] = [
				{"name": GameConfig.player_name, "level": GameConfig.player_level, "xp": GameConfig.player_xp, "you": true},
				{"name": "ApexViper", "level": 18, "xp": 1450, "you": false},
				{"name": "CyberKing", "level": 15, "xp": 2100, "you": false},
				{"name": "VortexQueen", "level": 13, "xp": 980, "you": false},
				{"name": "VortexKing", "level": 11, "xp": 1890, "you": false},
				{"name": "NitroRex", "level": 10, "xp": 1540, "you": false},
			]
			entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				if int(a["level"]) != int(b["level"]):
					return int(a["level"]) > int(b["level"])
				return int(a["xp"]) > int(b["xp"])
			)
			var lb_lines: Array[String] = []
			for i in entries.size():
				var e: Dictionary = entries[i]
				var you_tag := "  [YOU]" if bool(e["you"]) else ""
				lb_lines.append("#%d  %-13s  Lv %2d  (%d XP)%s" % [i + 1, String(e["name"]), int(e["level"]), int(e["xp"]), you_tag])
			lb_lines.append("\nYour Record: %d Matches  •  %d Wins  •  %d Total KOs" % [GameConfig.total_matches, GameConfig.total_wins, GameConfig.total_kos])
			body = "\n".join(lb_lines)
		"settings":
			title = "PROFILE & SETTINGS"
			body = "Progress saves automatically to user://save.cfg."
		"discord":
			title = "COMMUNITY & DISCORD"
			body = "Challenge friends on your local network or jump straight into Match Setup!"
	_heading(title, mx + 24.0, my + 20.0, mw - 48.0, UI.CYAN)
	var msg := UI.label(_ui_root, body, Rect2(mx + 26.0, my + 60.0, mw - 52.0, mh - 150.0), 15, UI.WHITE, false)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	msg.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	if _home_modal == "daily" and not GameConfig.daily_claimed:
		BUTTONS.orange_button(_ui_root, "ClaimDailyButton", "CLAIM +100 COINS", Rect2(mx + 40.0, my + mh - 74.0, 220.0, 48.0), func():
			GameConfig.claim_daily_reward()
			Sound3D.play_pickup()
			_home_modal = ""
			_rebuild_ui()
		, 17)
	elif _home_modal == "daily" and GameConfig.daily_claimed:
		BUTTONS.slate_button(_ui_root, "WatchAdCoinsButton", "+50 COINS (AD)", Rect2(mx + 40.0, my + mh - 74.0, 220.0, 48.0), func():
			AdManager.show_rewarded(func(_amt: int, _tp: String):
				GameConfig.coins += 50
				GameConfig.save_progress()
				Sound3D.play_pickup()
				_rebuild_ui()
			)
		, 15)
	elif _home_modal == "settings":
		UI.label(_ui_root, "PLAYER NAME", Rect2(mx + 26.0, my + 98.0, 180.0, 22), 13, Color("#93c5fd"), true)
		var pname := _styled_line_edit(Rect2(mx + 26.0, my + 122.0, mw - 180.0, 38.0), _name_draft, "Enter driver name")
		pname.name = "SettingsNameInput"
		pname.text_changed.connect(func(txt: String): _name_draft = txt)
		BUTTONS.orange_button(_ui_root, "SaveNameButton", "SAVE NAME", Rect2(mx + mw - 144.0, my + 122.0, 118.0, 38.0), func():
			var clean := pname.text.strip_edges()
			if not clean.is_empty():
				GameConfig.player_name = clean.substr(0, 16)
				_room_name_draft = "%s's Arena" % GameConfig.player_name
				GameConfig.save_progress()
				LanManager.sync_local_profile()
			_rebuild_ui()
		, 14)
		BUTTONS.slate_button(_ui_root, "ModalSoundToggle", "SOUND: " + ("OFF" if GameConfig.muted else "ON"), Rect2(mx + 26.0, my + 178.0, 256.0, 42.0), func():
			GameConfig.muted = not GameConfig.muted
			GameConfig.save_progress()
			_rebuild_ui()
		, 15)
		BUTTONS.slate_button(_ui_root, "ModalAutoToggle", "AUTO-DRIVE: " + ("ON" if GameConfig.auto_accelerate else "OFF"), Rect2(mx + 298.0, my + 178.0, 256.0, 42.0), func():
			GameConfig.auto_accelerate = not GameConfig.auto_accelerate
			GameConfig.save_progress()
			_rebuild_ui()
		, 15)
		BUTTONS.slate_button(_ui_root, "ResetLv1Button", "START LV 1 CAREER", Rect2(mx + 26.0, my + 240.0, 256.0, 40.0), func():
			GameConfig.reset_progress(true)
			_refresh_preview_kart()
			_rebuild_ui()
		, 14)
		BUTTONS.slate_button(_ui_root, "ResetDefaultButton", "RESET TO LV 12 DEFAULTS", Rect2(mx + 298.0, my + 240.0, 256.0, 40.0), func():
			GameConfig.reset_progress(false)
			_refresh_preview_kart()
			_rebuild_ui()
		, 14)
	var close_x := mx + mw - 190.0 if (_home_modal == "daily" and not GameConfig.daily_claimed) else mx + (mw - 180.0) * 0.5
	var close := BUTTONS.slate_button(_ui_root, "CloseHomeModal", "CLOSE", Rect2(close_x, my + mh - 74.0, 160.0, 48.0), func():
		_home_modal = ""
		_rebuild_ui()
	, 17)
	close.grab_focus()


func _build_shop_modal(w: float, h: float) -> void:
	var mw := 790.0
	var mh := 552.0
	var mx := (w - mw) * 0.5
	var my := (h - mh) * 0.5
	UI.panel(_ui_root, Rect2(mx, my, mw, mh), Color("#0d1b2c"), Color("#38bdf8"), 12, 2)
	_heading("COIN SHOP & GARAGE PERKS", mx + 24.0, my + 18.0, 440.0, UI.CYAN)
	var bal_p := HOME.panel(_ui_root, Rect2(mx + mw - 270.0, my + 14.0, 246.0, 40.0), 8)
	HOME.coin_icon(bal_p, Rect2(8, 5, 30, 30))
	UI.label(bal_p, "%d COINS  •  LV %d" % [GameConfig.coins, GameConfig.player_level], Rect2(44, 6, 196, 28), 16, Color("#ffca50"), true)

	_lan_chip("ShopTabPerks", "GARAGE PERKS (5)", Rect2(mx + 24.0, my + 62.0, 210.0, 34.0), _shop_tab == 0, func():
		_shop_tab = 0
		_shop_feedback = ""
		_rebuild_ui()
	, 14)
	_lan_chip("ShopTabCosmetics", "GLOVES & PAINTS (6)", Rect2(mx + 244.0, my + 62.0, 220.0, 34.0), _shop_tab == 1, func():
		_shop_tab = 1
		_shop_feedback = ""
		_rebuild_ui()
	, 14)
	UI.label(_ui_root, "Earn Coins & XP from KOs and match wins. Leveling up unlocks bonus gear free!", Rect2(mx + 24.0, my + 100.0, mw - 48.0, 20), 12, Color("#94a3b8"))

	var col_w := 362.0
	var card_h := 94.0
	var start_y := my + 128.0
	if _shop_tab == 0:
		for i in GameConfig.PERK_ORDER.size():
			var pid: String = GameConfig.PERK_ORDER[i]
			var def: Dictionary = GameConfig.PERK_DEFS[pid]
			var tier: int = GameConfig.get_perk_tier(pid)
			var costs: Array = def["costs"]
			var reqs: Array = def["req_levels"]
			var labels: Array = def["tier_labels"]
			var cx := mx + 24.0 + float(i % 2) * (col_w + 18.0)
			var cy := start_y + float(int(i / 2.0)) * (card_h + 12.0)
			var accent: Color = def["color"]
			UI.panel(_ui_root, Rect2(cx, cy, col_w, card_h), Color("#091625"), Color("#295372"), 9, 1)
			UI.rect(_ui_root, Rect2(cx + 8.0, cy + 10.0, 4.0, card_h - 20.0), accent)
			UI.label(_ui_root, "%s  (%d/%d)" % [String(def["title"]), tier, costs.size()], Rect2(cx + 18.0, cy + 8.0, 220.0, 24), 15, Color.WHITE, true)
			UI.label(_ui_root, String(def["summary"]), Rect2(cx + 18.0, cy + 32.0, 220.0, 22), 12, Color("#94a3b8"))
			var cur_txt := "Now: %s" % String(labels[tier])
			if tier < costs.size():
				cur_txt += "  ->  Next: %s" % String(labels[tier + 1])
			UI.label(_ui_root, cur_txt, Rect2(cx + 18.0, cy + 56.0, 232.0, 22), 12, accent, true)

			var btn_r := Rect2(cx + col_w - 110.0, cy + 22.0, 98.0, 48.0)
			if tier >= costs.size():
				var max_b := BUTTONS.slate_button(_ui_root, "ShopPerk%s" % pid, "MAXED", btn_r, func(): pass, 13)
				max_b.disabled = true
			else:
				var req_lvl := int(reqs[tier])
				var cost := int(costs[tier])
				if GameConfig.player_level < req_lvl:
					var lock_b := BUTTONS.slate_button(_ui_root, "ShopPerk%s" % pid, "REQ LV %d" % req_lvl, btn_r, func():
						_shop_feedback = "%s unlocks at Level %d." % [String(def["title"]), req_lvl]
						_shop_feedback_ok = false
						_rebuild_ui()
					, 12)
					lock_b.modulate = Color(0.85, 0.85, 0.9, 0.85)
				else:
					BUTTONS.orange_button(_ui_root, "ShopPerk%s" % pid, "BUY\n%dc" % cost, btn_r, func():
						var err := GameConfig.buy_perk(pid)
						if err.is_empty():
							_shop_feedback = "Upgraded %s to %s!" % [String(def["title"]), String(labels[tier + 1])]
							_shop_feedback_ok = true
							Sound3D.play_pickup()
						else:
							_shop_feedback = err
							_shop_feedback_ok = false
						_rebuild_ui()
					, 13)
	else:
		var cos_items: Array[Dictionary] = [
			{"kind": "glove", "idx": 1, "name": GameConfig.GLOVES[1]["name"], "part": 5, "color": Color("#00f0ff")},
			{"kind": "glove", "idx": 2, "name": GameConfig.GLOVES[2]["name"], "part": 6, "color": Color("#e8eff8")},
			{"kind": "paint", "idx": 3, "name": GameConfig.PAINTS[3]["name"], "part": -1, "color": GameConfig.PAINTS[3]["primary"]},
			{"kind": "paint", "idx": 5, "name": GameConfig.PAINTS[5]["name"], "part": -1, "color": GameConfig.PAINTS[5]["primary"]},
			{"kind": "paint", "idx": 8, "name": GameConfig.PAINTS[8]["name"], "part": -1, "color": GameConfig.PAINTS[8]["primary"]},
			{"kind": "paint", "idx": 9, "name": GameConfig.PAINTS[9]["name"], "part": -1, "color": GameConfig.PAINTS[9]["primary"]},
		]
		for i in cos_items.size():
			var item: Dictionary = cos_items[i]
			var kind: String = item["kind"]
			var idx: int = int(item["idx"])
			var is_glove := kind == "glove"
			var info: Dictionary = GameConfig.get_glove_unlock_info(idx) if is_glove else GameConfig.get_paint_unlock_info(idx)
			var req_lvl := int(info.get("req_level", 1))
			var cost := int(info.get("cost", 100))
			var unlocked := GameConfig.is_glove_unlocked(idx) if is_glove else GameConfig.is_paint_unlocked(idx)
			var equipped := (GameConfig.glove_index == idx) if is_glove else (GameConfig.paint_index == idx)
			var cx := mx + 24.0 + float(i % 2) * (col_w + 18.0)
			var cy := start_y + float(int(i / 2.0)) * (card_h + 12.0)
			UI.panel(_ui_root, Rect2(cx, cy, col_w, card_h), Color("#091625"), Color("#295372"), 9, 1)
			if int(item["part"]) >= 0:
				UI.image_rect(_ui_root, _part(int(item["part"])), Rect2(cx + 10.0, cy + 16.0, 62.0, 62.0), false)
			else:
				UI.panel(_ui_root, Rect2(cx + 16.0, cy + 20.0, 52.0, 52.0), item["color"], GameConfig.PAINTS[idx]["secondary"], 26, 3)
			var type_str := "GLOVE SKIN" if is_glove else "KART PAINT"
			UI.label(_ui_root, String(item["name"]), Rect2(cx + 82.0, cy + 12.0, 165.0, 24), 16, Color.WHITE, true)
			UI.label(_ui_root, "%s • Free at Lv %d" % [type_str, req_lvl], Rect2(cx + 82.0, cy + 38.0, 168.0, 20), 12, Color("#93c5fd"))
			var status_txt := "Equipped!" if equipped else ("Unlocked (Free Lv %d)" % req_lvl if unlocked else "Buy early or hit Lv %d" % req_lvl)
			UI.label(_ui_root, status_txt, Rect2(cx + 82.0, cy + 58.0, 168.0, 20), 11, Color("#34d399") if unlocked else Color("#fbbf24"))
			var btn_r := Rect2(cx + col_w - 110.0, cy + 22.0, 98.0, 48.0)
			if equipped:
				var eq_b := BUTTONS.slate_button(_ui_root, "ShopCos%d" % i, "EQUIPPED", btn_r, func(): pass, 12)
				eq_b.disabled = true
			elif unlocked:
				BUTTONS.slate_button(_ui_root, "ShopCos%d" % i, "EQUIP", btn_r, func():
					if is_glove:
						GameConfig.glove_index = idx
						_turntable_goal = -2.32
					else:
						GameConfig.paint_index = idx
					GameConfig.save_progress()
					_refresh_preview_kart()
					_shop_feedback = "Equipped %s!" % String(item["name"])
					_shop_feedback_ok = true
					_rebuild_ui()
				, 13)
			else:
				BUTTONS.orange_button(_ui_root, "ShopCos%d" % i, "BUY\n%dc" % cost, btn_r, func():
					var err := GameConfig.buy_glove(idx) if is_glove else GameConfig.buy_paint(idx)
					if err.is_empty():
						_shop_feedback = "Unlocked & equipped %s!" % String(item["name"])
						_shop_feedback_ok = true
						Sound3D.play_pickup()
						if is_glove:
							_turntable_goal = -2.32
						_refresh_preview_kart()
					else:
						_shop_feedback = err
						_shop_feedback_ok = false
					_rebuild_ui()
				, 13)

	if not _shop_feedback.is_empty():
		var fcol := Color("#34d399") if _shop_feedback_ok else Color("#f87171")
		UI.label(_ui_root, _shop_feedback, Rect2(mx + 24.0, my + mh - 102.0, mw - 48.0, 24), 14, fcol, true, HORIZONTAL_ALIGNMENT_CENTER)
	var close := BUTTONS.slate_button(_ui_root, "CloseHomeModal", "CLOSE", Rect2(mx + (mw - 170.0) * 0.5, my + mh - 64.0, 170.0, 46.0), func():
		_shop_feedback = ""
		_home_modal = ""
		_rebuild_ui()
	, 16)
	close.grab_focus()


func _build_unlock_modal(w: float, h: float) -> void:
	var mw := 480.0
	var mh := 290.0
	var mx := (w - mw) * 0.5
	var my := (h - mh) * 0.5
	UI.panel(_ui_root, Rect2(mx, my, mw, mh), Color("#0d1b2c"), Color("#fbbf24"), 12, 2)
	var is_glove := _unlock_kind == "glove"
	var item_name := String(GameConfig.GLOVES[_unlock_index]["name"]) if is_glove else String(GameConfig.PAINTS[_unlock_index]["name"])
	var info := GameConfig.get_glove_unlock_info(_unlock_index) if is_glove else GameConfig.get_paint_unlock_info(_unlock_index)
	var cost := int(info.get("cost", 100))
	var req_lvl := int(info.get("req_level", 13))
	_heading("LOCKED ITEM: %s" % item_name.to_upper(), mx + 22.0, my + 20.0, mw - 44.0, Color("#fbbf24"))
	var desc := UI.label(_ui_root, "Unlock %s free by reaching Level %d (you are Level %d),\nor buy early right now for %d Coins!\nYour balance: %d Coins." % [item_name, req_lvl, GameConfig.player_level, cost, GameConfig.coins], Rect2(mx + 24.0, my + 68.0, mw - 48.0, 120.0), 15, UI.WHITE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not _shop_feedback.is_empty():
		UI.label(_ui_root, _shop_feedback, Rect2(mx + 24.0, my + 178.0, mw - 48.0, 24), 13, Color("#f87171"), true, HORIZONTAL_ALIGNMENT_CENTER)
	var buy_btn := BUTTONS.orange_button(_ui_root, "UnlockBuyButton", "BUY FOR %dc" % cost, Rect2(mx + 24.0, my + mh - 68.0, 180.0, 46.0), func():
		var err := GameConfig.buy_glove(_unlock_index) if is_glove else GameConfig.buy_paint(_unlock_index)
		if err.is_empty():
			Sound3D.play_pickup()
			_shop_feedback = ""
			_home_modal = ""
			if is_glove:
				_turntable_goal = -2.32
			_refresh_preview_kart()
		else:
			_shop_feedback = err
		_rebuild_ui()
	, 16)
	buy_btn.disabled = GameConfig.coins < cost
	BUTTONS.slate_button(_ui_root, "UnlockOpenShop", "SHOP", Rect2(mx + 216.0, my + mh - 68.0, 110.0, 46.0), func():
		_shop_tab = 1
		_shop_feedback = ""
		_home_modal = "shop"
		_rebuild_ui()
	, 15)
	var close := BUTTONS.slate_button(_ui_root, "CloseHomeModal", "CANCEL", Rect2(mx + mw - 142.0, my + mh - 68.0, 118.0, 46.0), func():
		_shop_feedback = ""
		_home_modal = ""
		_rebuild_ui()
	, 15)
	close.grab_focus()


func _build_edit_profile_modal(w: float, h: float) -> void:
	var mw := 560.0
	var mh := 390.0
	var mx := (w - mw) * 0.5
	var my := (h - mh) * 0.5
	UI.panel(_ui_root, Rect2(mx, my, mw, mh), Color("#0d1b2c"), Color("#38bdf8"), 12, 2)
	_heading("EDIT DRIVER PROFILE", mx + 24.0, my + 20.0, mw - 48.0, UI.CYAN)
	UI.label(_ui_root, "DRIVER NAME", Rect2(mx + 24.0, my + 64.0, 200.0, 20.0), 12, Color("#93c5fd"), true)
	var name_in := _styled_line_edit(Rect2(mx + 24.0, my + 88.0, mw - 48.0, 40.0), _name_draft, "Enter driver name")
	name_in.name = "EditProfileNameInput"
	name_in.text_changed.connect(func(txt: String): _name_draft = txt)
	UI.label(_ui_root, "SELECT AVATAR", Rect2(mx + 24.0, my + 144.0, 240.0, 20.0), 12, Color("#93c5fd"), true)
	var av_gap := 16.0
	var av_size := 104.0
	var av_x0 := mx + (mw - (av_size * 4.0 + av_gap * 3.0)) * 0.5
	for i in 4:
		var ar := Rect2(av_x0 + float(i) * (av_size + av_gap), my + 174.0, av_size, av_size)
		var sel := (_avatar_draft == i)
		var ab := Button.new()
		ab.name = "EditAvatar%d" % i
		ab.position = ar.position
		ab.size = ar.size
		ab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ab.add_theme_stylebox_override("normal", UI.style(Color("#0c2e45") if sel else Color("#081626"), Color("#22f3ff") if sel else Color("#28516e"), 10, 2 if sel else 1))
		ab.add_theme_stylebox_override("hover", UI.style(Color("#123952"), Color("#67e8f9"), 10, 2))
		ab.add_theme_stylebox_override("pressed", UI.style(Color("#092234"), Color.WHITE, 10, 2))
		ab.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#67e8f9"), 10, 2))
		ab.pressed.connect(func():
			_avatar_draft = i
			_name_draft = name_in.text
			_rebuild_ui()
		)
		_ui_root.add_child(ab)
		PROFILE.hex_avatar(ab, Rect2(8.0, 8.0, av_size - 16.0, av_size - 16.0), i, Color("#22f3ff") if sel else Color("#3b698a"))

	BUTTONS.orange_button(_ui_root, "SaveProfileButton", "SAVE PROFILE", Rect2(mx + 24.0, my + mh - 68.0, 220.0, 48.0), func():
		var clean := name_in.text.strip_edges()
		if not clean.is_empty():
			GameConfig.player_name = clean.substr(0, 16)
			_room_name_draft = "%s's Arena" % GameConfig.player_name
		GameConfig.avatar_index = clampi(_avatar_draft, 0, 3)
		GameConfig.save_progress()
		LanManager.sync_local_profile()
		Sound3D.play_pickup()
		_home_modal = ""
		_rebuild_ui()
	, 17)
	var cancel := BUTTONS.slate_button(_ui_root, "CloseHomeModal", "CANCEL", Rect2(mx + mw - 184.0, my + mh - 68.0, 160.0, 48.0), func():
		_home_modal = ""
		_rebuild_ui()
	, 16)
	cancel.grab_focus()


func _lan_chip(node_name: String, txt: String, r: Rect2, active: bool, cb: Callable, pt: int) -> Button:
	if active:
		return BUTTONS.orange_button(_ui_root, node_name, txt, r, cb, pt)
	return BUTTONS.slate_button(_ui_root, node_name, txt, r, cb, pt)


func _build_lan_modal(w: float, h: float) -> void:
	var mw := 640.0
	var mh := 450.0
	var mx := (w - mw) * 0.5
	var my := (h - mh) * 0.5
	UI.panel(_ui_root, Rect2(mx, my, mw, mh), Color("#0d1b2c"), Color("#38bdf8"), 12, 2)
	var local_ip := LanManager.get_local_ipv4()

	if _home_modal == "create_room":
		_heading("CREATE SAME-NETWORK ROOM", mx + 24.0, my + 20.0, mw - 48.0, UI.CYAN)
		UI.label(_ui_root, "Your Wi-Fi / LAN IP: %s  (Friends on same Wi-Fi auto-discover or join via IP)" % local_ip, Rect2(mx + 26.0, my + 54.0, mw - 52.0, 24), 13, Color("#93c5fd"))
		UI.label(_ui_root, "ROOM NAME", Rect2(mx + 26.0, my + 90.0, 200.0, 22), 14, UI.WHITE, true)
		var name_edit := _styled_line_edit(Rect2(mx + 26.0, my + 116.0, mw - 52.0, 40.0), _room_name_draft, "Enter room name")
		name_edit.name = "CreateRoomNameInput"
		name_edit.text_changed.connect(func(txt: String): _room_name_draft = txt)
		UI.label(_ui_root, "MAX HUMAN PLAYERS", Rect2(mx + 26.0, my + 172.0, 240.0, 22), 14, UI.WHITE, true)
		var cap_opts := [2, 4, 6, 8]
		for i in cap_opts.size():
			var cnt := int(cap_opts[i])
			_lan_chip("RoomCap%d" % cnt, str(cnt), Rect2(mx + 26.0 + float(i) * 90.0, my + 198.0, 80.0, 36.0), _room_max_players == cnt, func():
				_room_max_players = cnt
				_rebuild_ui()
			, 15)
		UI.label(_ui_root, "FILL REMAINING WITH AI BOTS", Rect2(mx + 26.0, my + 248.0, 300.0, 22), 14, UI.WHITE, true)
		var bot_opts := [0, 3, 7, 10]
		for i in bot_opts.size():
			var bcnt := int(bot_opts[i])
			_lan_chip("RoomBots%d" % bcnt, str(bcnt), Rect2(mx + 26.0 + float(i) * 90.0, my + 274.0, 80.0, 36.0), GameConfig.bot_count == bcnt, func():
				GameConfig.bot_count = bcnt
				_rebuild_ui()
			, 15)
		if not _lan_feedback.is_empty():
			UI.label(_ui_root, _lan_feedback, Rect2(mx + 26.0, my + 324.0, mw - 52.0, 24), 14, Color("#f87171"), true)
		BUTTONS.orange_button(_ui_root, "ConfirmCreateRoomButton", "OPEN ROOM", Rect2(mx + 26.0, my + mh - 68.0, 240.0, 48.0), func():
			name_edit.release_focus()
			_room_name_draft = name_edit.text
			var err := LanManager.host_room(_room_name_draft, _room_max_players)
			if err.is_empty():
				_lan_feedback = ""
				_home_modal = "room_lobby"
			else:
				_lan_feedback = err
			_rebuild_ui()
		, 18)
		var cancel := BUTTONS.slate_button(_ui_root, "CloseHomeModal", "CANCEL", Rect2(mx + mw - 186.0, my + mh - 68.0, 160.0, 48.0), func():
			_home_modal = ""
			_rebuild_ui()
		, 16)
		cancel.grab_focus()
		return

	if _home_modal == "join_room" or _home_modal == "rooms":
		_heading("SAME-NETWORK ROOMS  (Wi-Fi / LAN)", mx + 24.0, my + 20.0, mw - 160.0, UI.CYAN)
		BUTTONS.slate_button(_ui_root, "RefreshRoomsButton", "REFRESH", Rect2(mx + mw - 134.0, my + 16.0, 110.0, 34.0), func():
			LanManager.refresh_discovery()
			_rebuild_ui()
		, 13)
		var rooms := LanManager.get_discovered_rooms()
		if rooms.is_empty():
			UI.panel(_ui_root, Rect2(mx + 26.0, my + 62.0, mw - 52.0, 198.0), Color("#081523"), Color("#264966"), 8, 1)
			var empty_msg := UI.label(_ui_root, "No LAN rooms discovered yet.\nAsk a friend on the same Wi-Fi / hotspot to open CREATE ROOM,\nor enter their Host IP below (use 127.0.0.1 for two windows on this PC).", Rect2(mx + 42.0, my + 86.0, mw - 84.0, 150.0), 15, Color("#94a3b8"), false, HORIZONTAL_ALIGNMENT_CENTER)
			empty_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		else:
			for i in mini(3, rooms.size()):
				var rm: Dictionary = rooms[i]
				var ry := my + 62.0 + float(i) * 64.0
				UI.panel(_ui_root, Rect2(mx + 26.0, ry, mw - 52.0, 56.0), Color("#0a192b"), Color("#2f6387"), 8, 1)
				var arena_name := String(GameConfig.ARENAS[clampi(int(rm["arena"]), 0, GameConfig.ARENAS.size() - 1)]["name"])
				UI.label(_ui_root, String(rm["room"]), Rect2(mx + 40.0, ry + 6.0, 290.0, 24), 16, Color.WHITE, true)
				UI.label(_ui_root, "%s  •  [%d/%d]  •  %s:%d" % [arena_name, int(rm["players"]), int(rm["max_players"]), String(rm["ip"]), int(rm["port"])], Rect2(mx + 40.0, ry + 30.0, 390.0, 20), 12, Color("#93c5fd"))
				var r_ip := String(rm["ip"])
				var r_port := int(rm["port"])
				BUTTONS.orange_button(_ui_root, "JoinFoundRoom%d" % i, "JOIN", Rect2(mx + mw - 134.0, ry + 9.0, 96.0, 38.0), func():
					_lan_feedback = ""
					var err := LanManager.join_room(r_ip, r_port)
					if err.is_empty():
						_home_modal = "room_lobby" if LanManager.peers.size() > 0 else "join_room"
					else:
						_lan_feedback = err
					_rebuild_ui()
				, 15)
		UI.label(_ui_root, "DIRECT IP JOIN  (Your IP: %s)" % local_ip, Rect2(mx + 26.0, my + 272.0, mw - 52.0, 22), 14, UI.WHITE, true)
		var ip_edit := _styled_line_edit(Rect2(mx + 26.0, my + 298.0, mw - 208.0, 40.0), _join_ip_draft, "Enter host IP (e.g. 192.168.1.45)")
		ip_edit.name = "JoinIpInput"
		ip_edit.text_changed.connect(func(txt: String): _join_ip_draft = txt)
		var submit_ip := func():
			ip_edit.release_focus()
			_join_ip_draft = ip_edit.text
			var raw_ip := _join_ip_draft.strip_edges()
			var c_ip := raw_ip
			var c_port := LanManager.DEFAULT_GAME_PORT
			if ":" in raw_ip:
				var segs := raw_ip.split(":")
				c_ip = segs[0]
				if segs.size() > 1 and segs[1].is_valid_int():
					c_port = int(segs[1])
			var err := LanManager.join_room(c_ip, c_port)
			_lan_feedback = LanManager.status_text if err.is_empty() else err
			_rebuild_ui()
		ip_edit.text_submitted.connect(func(_txt: String): submit_ip.call())
		BUTTONS.orange_button(_ui_root, "ConnectIpButton", "CONNECT", Rect2(mx + mw - 170.0, my + 298.0, 144.0, 40.0), submit_ip, 16)
		var note := _lan_feedback if not _lan_feedback.is_empty() else LanManager.status_text
		if not note.is_empty():
			var ncol := Color("#f87171") if ("fail" in note.to_lower() or "could not" in note.to_lower() or "closed" in note.to_lower()) else Color("#38bdf8")
			UI.label(_ui_root, note, Rect2(mx + 26.0, my + 346.0, mw - 52.0, 26), 14, ncol, true)
		var close := BUTTONS.slate_button(_ui_root, "CloseHomeModal", "CLOSE", Rect2(mx + (mw - 160.0) * 0.5, my + mh - 64.0, 160.0, 44.0), func():
			_home_modal = ""
			_rebuild_ui()
		, 16)
		close.grab_focus()
		return

	# Live Room Lobby Modal ("room_lobby")
	var sorted_peers := LanManager.get_sorted_peers()
	var is_host := LanManager.is_host()
	_heading("LAN ROOM: %s" % LanManager.room_name, mx + 24.0, my + 18.0, mw - 48.0, UI.CYAN)
	var sub_txt := "Host IP: %s:%d  •  Players: %d/%d  (Share IP on same Wi-Fi)" % [LanManager.connected_ip, LanManager.host_port, sorted_peers.size(), LanManager.max_players]
	UI.label(_ui_root, sub_txt, Rect2(mx + 26.0, my + 50.0, mw - 52.0, 22), 13, Color("#93c5fd"))

	# Left box: Connected Players Roster
	UI.panel(_ui_root, Rect2(mx + 24.0, my + 80.0, 326.0, 286.0), Color("#081523"), Color("#29587a"), 8, 1)
	UI.label(_ui_root, "CONNECTED PLAYERS", Rect2(mx + 36.0, my + 88.0, 300.0, 24), 14, UI.AMBER, true)
	if sorted_peers.is_empty():
		UI.label(_ui_root, LanManager.status_text, Rect2(mx + 36.0, my + 130.0, 300.0, 40), 14, UI.CYAN)
	else:
		for i in sorted_peers.size():
			var p: Dictionary = sorted_peers[i]
			var py := my + 118.0 + float(i) * 32.0
			if py > my + 332.0:
				break
			var pid := int(p.get("peer_id", 0))
			var body_name := String(GameConfig.CHASSIS[clampi(int(p.get("body", 0)), 0, GameConfig.CHASSIS.size() - 1)]["name"])
			var tag := "[HOST]" if pid == 1 else ("[READY]" if bool(p.get("ready", false)) else "[WAIT]")
			var tag_col := Color("#facc15") if pid == 1 else (Color("#34d399") if bool(p.get("ready", false)) else Color("#94a3b8"))
			UI.label(_ui_root, "%d. %s (%s)" % [i + 1, String(p.get("name", "Player")), body_name], Rect2(mx + 36.0, py, 226.0, 24), 13, Color.WHITE, pid == LanManager.local_peer_id())
			UI.label(_ui_root, tag, Rect2(mx + 266.0, py, 74.0, 24), 12, tag_col, true, HORIZONTAL_ALIGNMENT_RIGHT)

	# Right box: Synced Arena / Mode / Bots
	var rx_box := mx + 364.0
	var rw_box := mw - 388.0
	UI.panel(_ui_root, Rect2(rx_box, my + 80.0, rw_box, 286.0), Color("#081523"), Color("#29587a"), 8, 1)
	UI.label(_ui_root, "MATCH RULES", Rect2(rx_box + 12.0, my + 88.0, rw_box - 24.0, 24), 14, UI.AMBER, true)
	var cur_arena := String(GameConfig.ARENAS[clampi(GameConfig.arena_index, 0, GameConfig.ARENAS.size() - 1)]["name"])
	var cur_mode := String(GameConfig.MODES[clampi(GameConfig.mode_index, 0, GameConfig.MODES.size() - 1)]["title"])
	UI.label(_ui_root, "ARENA: " + cur_arena, Rect2(rx_box + 12.0, my + 124.0, rw_box - 24.0, 24), 14, Color.WHITE, true)
	if is_host:
		BUTTONS.slate_button(_ui_root, "LanPrevArena", "‹ PREV", Rect2(rx_box + 12.0, my + 150.0, 108.0, 30.0), func():
			GameConfig.arena_index = GameConfig.cycle_arena_index(GameConfig.arena_index, -1)
			LanManager.sync_room_match_settings()
		, 12)
		BUTTONS.slate_button(_ui_root, "LanNextArena", "NEXT ›", Rect2(rx_box + rw_box - 120.0, my + 150.0, 108.0, 30.0), func():
			GameConfig.arena_index = GameConfig.cycle_arena_index(GameConfig.arena_index, 1)
			LanManager.sync_room_match_settings()
		, 12)
	UI.label(_ui_root, "MODE: " + cur_mode, Rect2(rx_box + 12.0, my + 194.0, rw_box - 24.0, 24), 14, Color.WHITE, true)
	if is_host:
		BUTTONS.slate_button(_ui_root, "LanNextMode", "CYCLE MODE", Rect2(rx_box + 12.0, my + 220.0, rw_box - 24.0, 30.0), func():
			GameConfig.mode_index = (GameConfig.mode_index + 1) % GameConfig.MODES.size()
			LanManager.sync_room_match_settings()
		, 12)
	UI.label(_ui_root, "AI BOTS: %d" % GameConfig.bot_count, Rect2(rx_box + 12.0, my + 266.0, rw_box - 24.0, 24), 14, Color.WHITE, true)
	if is_host:
		var b_choices := [0, 3, 7, 10]
		for i in b_choices.size():
			var bc := int(b_choices[i])
			_lan_chip("LanBots%d" % bc, str(bc), Rect2(rx_box + 12.0 + float(i) * 56.0, my + 294.0, 50.0, 30.0), GameConfig.bot_count == bc, func():
				GameConfig.bot_count = bc
				LanManager.sync_room_match_settings()
			, 12)
	else:
		UI.label(_ui_root, "Host controls match settings\nand starts the match.", Rect2(rx_box + 12.0, my + 298.0, rw_box - 24.0, 44), 12, Color("#94a3b8"))

	if is_host:
		BUTTONS.orange_button(_ui_root, "StartLanMatchButton", "START MATCH", Rect2(mx + 24.0, my + mh - 68.0, 220.0, 48.0), func():
			LanManager.start_network_match()
		, 18)
		BUTTONS.slate_button(_ui_root, "RoomCustomizeButton", "CUSTOMIZE KART", Rect2(mx + 256.0, my + mh - 68.0, 176.0, 48.0), func():
			_home_modal = ""
			_page = 1
			_tuning = false
			_turntable_goal = -2.32
			_turntable_yaw = -2.32
			_preview_kart.rotation.y = _turntable_yaw
			_rebuild_ui()
		, 14)
		var leave := BUTTONS.slate_button(_ui_root, "LeaveRoomButton", "CLOSE ROOM", Rect2(mx + mw - 184.0, my + mh - 68.0, 160.0, 48.0), func():
			LanManager.leave_room()
			_home_modal = ""
			_rebuild_ui()
		, 14)
		leave.grab_focus()
	else:
		var my_ready := bool(LanManager.peers.get(LanManager.local_peer_id(), {}).get("ready", false))
		BUTTONS.orange_button(_ui_root, "ReadyRoomButton", "UNREADY" if my_ready else "READY UP", Rect2(mx + 24.0, my + mh - 68.0, 200.0, 48.0), func():
			LanManager.toggle_ready()
		, 17)
		BUTTONS.slate_button(_ui_root, "RoomCustomizeButton", "CUSTOMIZE KART", Rect2(mx + 236.0, my + mh - 68.0, 196.0, 48.0), func():
			_home_modal = ""
			_page = 1
			_tuning = false
			_turntable_goal = -2.32
			_turntable_yaw = -2.32
			_preview_kart.rotation.y = _turntable_yaw
			_rebuild_ui()
		, 14)
		var leave := BUTTONS.slate_button(_ui_root, "LeaveRoomButton", "LEAVE ROOM", Rect2(mx + mw - 184.0, my + mh - 68.0, 160.0, 48.0), func():
			LanManager.leave_room()
			_home_modal = ""
			_rebuild_ui()
		, 14)
		leave.grab_focus()


func _build_garage_header() -> void:
	var m := _garage_metrics()
	var w: float = m["w"]
	var y: float = m["y"]
	UI.rect(_ui_root, Rect2(0, y, w, 52), Color("#071320"))
	GARAGE.rule(_ui_root, Rect2(0, y + 50, w, 2), Color("#1b8eb0"))
	BUTTONS.slate_button(_ui_root, "BackToLobbyButton", "«  BACK TO LOBBY", Rect2(18, y + 8, 176, 36), func():
		_exit_celebration_preview()
		_page = 0
		_rebuild_ui()
	, 14)
	var cx := w * 0.5
	GARAGE.polygon(_ui_root, PackedVector2Array([Vector2(cx - 255, y), Vector2(cx + 255, y), Vector2(cx + 225, y + 50), Vector2(cx - 225, y + 50)]), Color("#0f2334"))
	GARAGE.polygon(_ui_root, PackedVector2Array([Vector2(cx - 255, y), Vector2(cx - 249, y), Vector2(cx - 220, y + 50), Vector2(cx - 226, y + 50)]), GARAGE.AMBER)
	GARAGE.polygon(_ui_root, PackedVector2Array([Vector2(cx + 249, y), Vector2(cx + 255, y), Vector2(cx + 226, y + 50), Vector2(cx + 220, y + 50)]), GARAGE.AMBER)
	UI.label(_ui_root, "PUNCH CAR /", Rect2(cx - 228, y + 4, 232, 42), 21, GARAGE.WHITE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.label(_ui_root, "CUSTOMIZE", Rect2(cx + 12, y + 4, 208, 42), 21, GARAGE.AMBER, true, HORIZONTAL_ALIGNMENT_LEFT)
	BUTTONS.orange_button(_ui_root, "GarageShopButton", "SHOP", Rect2(w - 284, y + 8, 84, 36), func():
		_shop_tab = 1
		_shop_feedback = ""
		_home_modal = "shop"
		_rebuild_ui()
	, 14)
	var coin_p := HOME.panel(_ui_root, Rect2(w - 190, y + 8, 172, 36), 8)
	UI.image_rect(coin_p, _part(11), Rect2(8, 4, 28, 28),false)
	UI.label(coin_p, "%d COINS" % GameConfig.coins, Rect2(40, 4, 126, 28), 16, Color("#fbbf24"), true)

func _garage_card(i: int, r: Rect2, parent: Control = null) -> Button:
	var host := parent if parent != null else _ui_root
	var selected := GameConfig.fleet_index == i
	var f: Dictionary = GameConfig.FLEET[i]
	var card_ref: Array = []
	var b := GARAGE.button(host, "Fleet%d" % i, "", r, func():
		var cb_btn: Button = card_ref[0]
		if cb_btn.get_meta("swiped", false):
			cb_btn.set_meta("swiped", false)
			return
		_pick_fleet(i)
	, selected)
	card_ref.append(b)
	b.clip_contents = true
	if parent != null:
		b.custom_minimum_size = r.size
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		_bind_card_swipe(b, parent.get_parent() as ScrollContainer)
	var label_h := 20.0 if r.size.y < 76.0 else 28.0
	var top_pad := 23.0 if selected else 8.0
	UI.image_rect(b, GARAGE_CARD_IMAGES[i], Rect2(8, top_pad, r.size.x - 16, r.size.y - label_h - top_pad - 3.0), false)
	if selected:
		UI.panel(b, Rect2(6, 5, 70, 16), Color("#1ae0f6"), Color("#67e8f9"), 4, 1)
		UI.label(b, "EQUIPPED", Rect2(6, 4, 70, 17), 9, Color("#062334"), true, HORIZONTAL_ALIGNMENT_CENTER)
	var lab_sz := 12 if r.size.y < 76.0 else 15
	while GARAGE.BOLD.get_string_size(String(f["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, lab_sz).x > r.size.x - 12.0 and lab_sz > 9:
		lab_sz -= 1
	var lab := UI.label(b, String(f["name"]), Rect2(5, r.size.y - label_h - 2, r.size.x - 10, label_h), lab_sz, GARAGE.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER)
	lab.add_theme_font_override("font", GARAGE.BOLD)
	lab.clip_text = true
	b.tooltip_text = String(f["name"])
	return b

func _wheel_tex(index: int) -> Texture2D:
	if index >= 4 and index - 4 < WHEEL_EXTRA_IMAGES.size():
		return WHEEL_EXTRA_IMAGES[index - 4]
	return _part(index)

func _part(index: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = PARTS
	var row := floori(index / 4.0)
	var col := index % 4
	var top := [0,390,704]
	var bottom := [384,692,1086]
	atlas.region = Rect2(col*362,top[row],362,bottom[row]-top[row])
	atlas.filter_clip = true
	return atlas

func _part_card(kind: String, i: int, r: Rect2, parent: Control = null) -> Button:
	var host := parent if parent != null else _ui_root
	var wheel := kind == "Wheel"
	var glove := kind == "Glove"
	var data: Dictionary = GameConfig.WHEELS[i] if wheel else (GameConfig.GLOVES[i] if glove else GameConfig.TRAILS[i])
	var current: int = GameConfig.wheel_index if wheel else (GameConfig.glove_index if glove else GameConfig.trail_index)
	var unlocked := true if not glove else GameConfig.is_glove_unlocked(i)
	var active := unlocked and current == i
	var part_ref: Array = []
	var b := GARAGE.button(host, kind + str(i), "", r, func():
		var cb_btn: Button = part_ref[0]
		if cb_btn.get_meta("swiped", false):
			cb_btn.set_meta("swiped", false)
			return
		if glove and not GameConfig.is_glove_unlocked(i):
			_unlock_kind = "glove"
			_unlock_index = i
			_shop_feedback = ""
			_home_modal = "unlock_part"
			_rebuild_ui()
			return
		match kind:
			"Wheel":
				GameConfig.wheel_index = i
				var wm := _garage_metrics()
				var wi_w := (float(wm["right_w"]) - 28.0 - 18.0) / 2.0 - 52.0
				var wc_w := floorf((wi_w - 8.0) / 2.0)
				_ensure_carousel_item_visible(i, GameConfig.WHEELS.size(), "_wheel_scroll_x", wc_w, 8.0, wi_w)
				_turntable_goal = -2.32
				_rotate_pause = 0.0
			"Glove":
				GameConfig.glove_index = i
				_turntable_goal = -2.32
				_rotate_pause = 0.0
			"Trail":
				GameConfig.trail_index = i
				_turntable_goal = 0.56
				_rotate_pause = 0.0
		GameConfig.save_progress()
		_refresh_preview_kart()
		_rebuild_ui()
	, active)
	part_ref.append(b)
	b.clip_contents = true
	if parent != null:
		b.custom_minimum_size = r.size
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		_bind_card_swipe(b, parent.get_parent() as ScrollContainer)
	var info := GameConfig.get_glove_unlock_info(i) if glove else {}
	b.tooltip_text = String(data["name"]) if unlocked else ("%s (Unlock Lv %d or %dc)" % [String(data["name"]), int(info.get("req_level", 13)), int(info.get("cost", 140))])
	var part_tex: Texture2D = _wheel_tex(i) if wheel else _part(i + (4 if glove else 8))
	var compact := r.size.y <= 56.0
	var foot_h := 16.0 if compact else 20.0
	var has_top_badge := glove and (not unlocked or active)
	var art_top := 22.0 if has_top_badge else 4.0
	var art := UI.image_rect(b, part_tex, Rect2(4, art_top, r.size.x - 8, r.size.y - foot_h - art_top - 2.0), false)
	if not unlocked:
		art.modulate = Color(0.55, 0.58, 0.65, 0.85)
		UI.panel(b, Rect2(5, 4, r.size.x - 10, 16), Color(0.06, 0.08, 0.14, 0.94), Color("#fbbf24"), 4, 1)
		var ltag := UI.label(b, "LV %d • %dc" % [int(info.get("req_level", 13)), int(info.get("cost", 140))], Rect2(5, 3, r.size.x - 10, 17), 9, Color("#fbbf24"), true, HORIZONTAL_ALIGNMENT_CENTER)
		ltag.add_theme_font_override("font", GARAGE.BOLD)
	if kind == "Trail":
		art.position.x = r.size.x * 0.14
		art.size.x = r.size.x * 0.72
		art.stretch_mode = TextureRect.STRETCH_SCALE
	if active and glove:
		UI.panel(b, Rect2(5, 4, 68, 16), Color("#20deef"), Color.TRANSPARENT, 3, 0)
		var tag := UI.label(b, "EQUIPPED", Rect2(5, 3, 68, 17), 9, Color("#071827"), false, HORIZONTAL_ALIGNMENT_CENTER)
		tag.add_theme_font_override("font", GARAGE.BOLD)
	var max_lbl_w := r.size.x - 6.0
	var pt := 10 if compact else 11
	while UI.REGULAR.get_string_size(data["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > max_lbl_w and pt > 7:
		pt -= 1
	var p_lbl := UI.label(b, data["name"], Rect2(3, r.size.y - foot_h - 1, r.size.x - 6.0, foot_h), pt, UI.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER)
	p_lbl.clip_text = true
	return b


func _make_h_carousel(id_prefix: String, r: Rect2, item_count: int, card_w: float, gap: float, scroll_prop: String, show_dots: bool = true) -> HBoxContainer:
	var gutter := 26.0
	var view_r := Rect2(r.position.x + gutter, r.position.y, maxf(40.0, r.size.x - gutter * 2.0), r.size.y)
	var sc := ScrollContainer.new()
	sc.name = id_prefix + "Scroll"
	sc.position = view_r.position
	sc.size = view_r.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.clip_contents = true
	sc.follow_focus = false
	_ui_root.add_child(sc)

	var hbox := HBoxContainer.new()
	hbox.name = id_prefix + "Row"
	hbox.add_theme_constant_override("separation", int(gap))
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(hbox)

	var step := card_w + gap
	var max_scroll := maxf(0.0, float(item_count) * step - gap - view_r.size.x)
	var start_x := clampf(float(get(scroll_prop)), 0.0, max_scroll)
	set(scroll_prop, start_x)
	var hbar := sc.get_h_scroll_bar()

	var dot_row: HBoxContainer = null
	var dots: Array[Panel] = []
	var page_count := maxi(1, ceili(float(item_count) * step / maxf(1.0, view_r.size.x)))
	if show_dots:
		dot_row = HBoxContainer.new()
		dot_row.position = Vector2(view_r.position.x + (view_r.size.x - float(page_count) * 14.0) * 0.5, view_r.position.y + view_r.size.y + 4.0)
		dot_row.size = Vector2(float(page_count) * 14.0, 8.0)
		dot_row.alignment = BoxContainer.ALIGNMENT_CENTER
		dot_row.add_theme_constant_override("separation", 5)
		dot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui_root.add_child(dot_row)
		for di in page_count:
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(7.0, 7.0)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot_row.add_child(dot)
			dots.append(dot)

	var btn_h := minf(48.0, view_r.size.y - 6.0)
	var btn_w := 22.0
	var left_b := GARAGE.button(_ui_root, id_prefix + "Left", "‹", Rect2(r.position.x, r.position.y + (r.size.y - btn_h) * 0.5, btn_w, btn_h), func():
		var nxt := clampf(float(sc.scroll_horizontal) - step, 0.0, max_scroll)
		set(scroll_prop, nxt)
		var tw := sc.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sc, "scroll_horizontal", int(round(nxt)), 0.20)
	, false, 18)
	var right_b := GARAGE.button(_ui_root, id_prefix + "Right", "›", Rect2(r.position.x + r.size.x - btn_w, r.position.y + (r.size.y - btn_h) * 0.5, btn_w, btn_h), func():
		var nxt := clampf(float(sc.scroll_horizontal) + step, 0.0, max_scroll)
		set(scroll_prop, nxt)
		var tw := sc.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sc, "scroll_horizontal", int(round(nxt)), 0.20)
	, false, 18)
	for ab in [left_b, right_b]:
		ab.modulate = Color(1.0, 1.0, 1.0, 0.90)

	var sync_chrome := func(sx_val: float) -> void:
		if not is_instance_valid(sc):
			return
		set(scroll_prop, clampf(sx_val, 0.0, max_scroll))
		if is_instance_valid(left_b):
			left_b.visible = sx_val > 6.0
		if is_instance_valid(right_b):
			right_b.visible = sx_val < max_scroll - 6.0
		var active_dot := 0
		if max_scroll > 1.0 and page_count > 1:
			active_dot = mini(page_count - 1, int(round((sx_val / max_scroll) * float(page_count - 1))))
		for di in dots.size():
			var on := di == active_dot
			dots[di].add_theme_stylebox_override("panel", UI.style(Color("#22e6f5") if on else Color("#33536d"), Color.TRANSPARENT, 4, 0))

	if hbar != null:
		hbar.value_changed.connect(func(v: float): sync_chrome.call(v))
	sc.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
				var delta_s := (-step * 0.75) if mb.button_index == MOUSE_BUTTON_WHEEL_UP else (step * 0.75)
				var nxt := clampf(float(sc.scroll_horizontal) + delta_s, 0.0, max_scroll)
				sc.scroll_horizontal = int(round(nxt))
				sync_chrome.call(float(sc.scroll_horizontal))
	)
	sc.set_deferred("scroll_horizontal", int(round(start_x)))
	sync_chrome.call(start_x)
	return hbox


func _bind_card_swipe(btn: Button, sc: ScrollContainer) -> void:
	if sc == null:
		return
	var drag := {"down": false, "start_x": 0.0, "last_x": 0.0}
	btn.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					drag["down"] = true
					drag["start_x"] = mb.global_position.x
					drag["last_x"] = mb.global_position.x
					btn.set_meta("swiped", false)
				else:
					drag["down"] = false
		elif ev is InputEventMouseMotion and bool(drag["down"]):
			var mm := ev as InputEventMouseMotion
			var gx := mm.global_position.x
			var dx := gx - float(drag["last_x"])
			drag["last_x"] = gx
			if absf(gx - float(drag["start_x"])) > 7.0:
				btn.set_meta("swiped", true)
				sc.scroll_horizontal = maxi(0, sc.scroll_horizontal - int(round(dx)))
	)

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
	UI.label(_ui_root,"Drag to rotate",Rect2(lw*.25,y+651,lw*.5,35),17,UI.WHITE,false,HORIZONTAL_ALIGNMENT_CENTER)
	# Vertical PAINT strip on left edge of live 3D garage preview
	var px := 16.0
	var py := y + 115.0
	var pw := 98.0
	var ph := 436.0
	UI.panel(_ui_root, Rect2(px, py, pw, ph), Color(0.018, 0.055, 0.083, 0.88), Color("#214557"), 14, 1)
	GARAGE.section(_ui_root, "PAINT", Vector2(px + 12.0, py + 10.0), pw - 16.0, 16)
	var sw := clampf((ph - 70.0) / float(GameConfig.PAINTS.size()) - 3.0, 26.0, 36.0)
	var sw_x := px + (pw - sw) * 0.5
	var sw_y0 := py + 48.0
	var sw_step := (ph - 62.0 - sw) / maxf(1.0, float(GameConfig.PAINTS.size() - 1))
	for i in GameConfig.PAINTS.size():
		var p: Dictionary = GameConfig.PAINTS[i]
		var unlocked := GameConfig.is_paint_unlocked(i)
		var b := GARAGE.button(_ui_root, "Paint%d" % i, "", Rect2(sw_x, sw_y0 + i * sw_step, sw, sw), func():
			if not GameConfig.is_paint_unlocked(i):
				_unlock_kind = "paint"
				_unlock_index = i
				_shop_feedback = ""
				_home_modal = "unlock_part"
				_rebuild_ui()
				return
			GameConfig.paint_index = i
			GameConfig.save_progress()
			_refresh_preview_kart()
			_rebuild_ui()
		, unlocked and GameConfig.paint_index == i)
		var p_info := GameConfig.get_paint_unlock_info(i)
		b.tooltip_text = String(p["name"]) if unlocked else ("%s (Lv %d or %dc)" % [String(p["name"]), int(p_info.get("req_level", 13)), int(p_info.get("cost", 100))])
		GARAGE.swatch(b, p["primary"], unlocked and GameConfig.paint_index == i)
		if not unlocked:
			UI.panel(b, Rect2(sw - 16.0, sw - 11.0, 18.0, 13.0), Color("#091522"), Color("#fbbf24"), 3, 1)
			UI.label(b, "%d" % int(p_info.get("req_level", 13)), Rect2(sw - 16.0, sw - 12.0, 18.0, 14.0), 9, Color("#fbbf24"), true, HORIZONTAL_ALIGNMENT_CENTER)

	# Single clean customization panel using the freed right-side space.
	UI.panel(_ui_root, Rect2(rx, y + 76, rw, 645), Color(0.018, 0.055, 0.083, 0.98), Color("#214557"), 15, 1)
	GARAGE.section(_ui_root, "GARAGE CUSTOMIZATION", Vector2(ix, y + 81), iw - 155.0, 20)
	BUTTONS.slate_button(_ui_root, "SoundButton", "SOUND: " + ("OFF" if GameConfig.muted else "ON"), Rect2(ix + iw - 144.0, y + 81, 144.0, 28), func():
		GameConfig.muted = not GameConfig.muted
		GameConfig.save_progress()
		_rebuild_ui()
	, 12)
	GARAGE.rule(_ui_root, Rect2(ix, y + 116, iw, 1))
	if _celebrate:
		_build_celebration_panel(ix, y, iw)
	else:
		GARAGE.section(_ui_root, "KART CHASSIS (%d)" % GameConfig.FLEET.size(), Vector2(ix, y + 121), iw - 80.0, 20)
		UI.label(_ui_root, "←  SCROLL  →", Rect2(ix + iw - 108.0, y + 123, 108.0, 20), 11, Color("#64748b"), true, HORIZONTAL_ALIGNMENT_RIGHT)
		var gap := 10.0
		var fleet_inner_w := iw - 52.0
		var card_w := floorf((fleet_inner_w - 2.0 * gap) / 3.0)
		var fleet_row := _make_h_carousel("Fleet", Rect2(ix, y + 146.0, iw, 174.0), GameConfig.FLEET.size(), card_w, gap, "_fleet_scroll_x", true)
		for i in GameConfig.FLEET.size():
			_garage_card(i, Rect2(0.0, 0.0, card_w, 172.0), fleet_row)
		GARAGE.rule(_ui_root, Rect2(ix, y + 338, iw, 2))
		var colgap := 18.0
		var colw := (iw - colgap) / 2.0
		var cx2 := ix + colw + colgap
		if _tuning:
			_tuning_panel(ix, y, iw)
		else:
			GARAGE.section(_ui_root, "WHEELS (%d)" % GameConfig.WHEELS.size(), Vector2(ix, y + 346), colw, 18)
			GARAGE.section(_ui_root, "GLOVE SKIN", Vector2(cx2, y + 346), colw, 18)
			GARAGE.section(_ui_root, "NITRO TRAIL", Vector2(ix, y + 486), colw, 18)
			UI.rect(_ui_root, Rect2(cx2 - 9, y + 362, 1, 240), Color("#264458"))
			var wheel_inner_w := colw - 52.0
			var ww := floorf((wheel_inner_w - 8.0) / 2.0)
			var gw := (colw - 8.0) / 2.0
			var tw := (colw - 12.0) / 3.0
			var wheel_row := _make_h_carousel("Wheel", Rect2(ix, y + 374.0, colw, 92.0), GameConfig.WHEELS.size(), ww, 8.0, "_wheel_scroll_x", true)
			for i in GameConfig.WHEELS.size():
				_part_card("Wheel", i, Rect2(0.0, 0.0, ww, 90.0), wheel_row)
			for i in GameConfig.GLOVES.size():
				_part_card("Glove", i, Rect2(cx2 + float(i % 2) * (gw + 8.0), y + 374.0 + float(int(i / 2.0)) * 114.0, gw, 108.0))
			for i in GameConfig.TRAILS.size():
				_part_card("Trail", i, Rect2(ix + float(i) * (tw + 6.0), y + 516.0, tw, 84.0))
	UI.panel(_ui_root, Rect2(rx + 1, y + 612, rw - 2, 108), Color("#112537"), Color("#294964"), 3, 1)
	GARAGE.button(_ui_root, "TuningButton", "PARTS" if _tuning else "TUNING", Rect2(ix, y + 634, 98, 46), func():
		_exit_celebration_preview()
		_tuning = not _tuning
		_rebuild_ui()
	, _tuning, 14)
	GARAGE.button(_ui_root, "CelebrationButton", "PARTS" if _celebrate else "CELEBRATION", Rect2(ix + 106, y + 634, 174, 46), func():
		if _celebrate:
			_exit_celebration_preview()
		else:
			_tuning = false
			_celebrate = true
			_celeb_preview_t = 0.0
			_turntable_goal = -2.32
			_turntable_yaw = -2.32
			_preview_kart.rotation.y = _turntable_yaw
		_rebuild_ui()
	, _celebrate, 14)
	var apply := GARAGE.button(_ui_root, "NextButton", "APPLY & EQUIP  »", Rect2(ix + 290, y + 628, iw - 290, 54), func():
		_exit_celebration_preview()
		_page = 0
		_rebuild_ui()
	, false, 20, true)
	apply.size.y = 54
	UI.label(_ui_root, "TUNE: %d/%d  •  WIN: %s" % [GameConfig.get_used_upgrade_points(), GameConfig.get_upgrade_pool(), GameConfig.get_celebration_name().to_upper()], Rect2(ix + 290, y + 686, iw - 290, 20), 11, Color("#9bb8ce"), true, HORIZONTAL_ALIGNMENT_CENTER)
	for state in ["normal","hover","pressed","hover_pressed"]:
		var style := StyleBoxTexture.new()
		style.texture = EQUIP
		var light := 1.15 if state=="hover" else (1.0 if state=="normal" else 0.85)
		style.modulate_color = Color(light,light,light)
		apply.add_theme_stylebox_override(state,style)
	for child in _ui_root.get_children():
		if child is Label and child.text in ["PAINT","GARAGE CUSTOMIZATION","KART CHASSIS","WHEELS","GLOVE SKIN","NITRO TRAIL"]:
			child.add_theme_font_override("font",GARAGE.BOLD)

func _build_celebration_panel(ix: float, y: float, iw: float) -> void:
	GARAGE.section(_ui_root, "VICTORY CELEBRATIONS", Vector2(ix, y + 121), iw - 126.0, 20)
	GARAGE.button(_ui_root, "ReplayCelebrationPreview", "REPLAY MOVE", Rect2(ix + iw - 120.0, y + 120.0, 120.0, 28.0), func():
		_celeb_preview_t = 0.0
		_rotate_pause = 6.0
	, false, 12)
	UI.label(_ui_root, "Live 3D preview plays on your kart at left! Pick your signature championship celebration:", Rect2(ix, y + 148, iw, 20), 12, Color("#93c5fd"))
	var ch := 78.0
	var cgap := 8.0
	var y0 := y + 174.0
	for i in GameConfig.CELEBRATIONS.size():
		var cel: Dictionary = GameConfig.CELEBRATIONS[i]
		var selected := GameConfig.celebration_index == i
		var accent: Color = cel["accent"]
		var cr := Rect2(ix, y0 + float(i) * (ch + cgap), iw, ch)
		var cb := GARAGE.button(_ui_root, "Celebrate%d" % i, "", cr, func():
			GameConfig.celebration_index = i
			GameConfig.save_progress()
			LanManager.sync_local_profile()
			_celeb_preview_t = 0.0
			_rotate_pause = 6.0
			_rebuild_ui()
		, selected)
		UI.rect(cb, Rect2(6, 8, 5, ch - 16), accent)
		var badge_col := Color(accent.r, accent.g, accent.b, 0.18)
		UI.panel(cb, Rect2(20, 14, 72, 50), badge_col, accent, 8, 1)
		var ic := TextureRect.new()
		ic.position = Vector2(44, 18)
		ic.size = Vector2(24, 24)
		var icon_name := "trophy" if i == 0 else ("car" if i == 1 or i == 4 else "ko")
		ic.texture = PROFILE.svg_icon(icon_name, "#ffffff")
		ic.modulate = accent
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(ic)
		UI.label(cb, String(cel["badge"]), Rect2(20, 44, 72, 16), 10, accent, true, HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(cb, String(cel["short"]), Rect2(104, 10, iw - 220.0, 26), 18, Color.WHITE, true)
		var d_lbl := UI.label(cb, String(cel["desc"]), Rect2(104, 38, iw - 210.0, 32), 13, Color("#cbd5e1"))
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if selected:
			UI.panel(cb, Rect2(iw - 102, 24, 88, 28), Color("#1ae0f6"), Color("#67e8f9"), 5, 1)
			UI.label(cb, "EQUIPPED", Rect2(iw - 102, 24, 88, 28), 11, Color("#062334"), true, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			UI.panel(cb, Rect2(iw - 102, 24, 88, 28), Color("#0b2033"), Color("#2c5b7c"), 5, 1)
			UI.label(cb, "SELECT", Rect2(iw - 102, 24, 88, 28), 11, Color("#93c5fd"), true, HORIZONTAL_ALIGNMENT_CENTER)


func _tuning_panel(ix: float, y: float, iw: float) -> void:
	var tw := (iw-10)/3
	var rem := GameConfig.get_remaining_upgrade_points()
	var pool := GameConfig.get_upgrade_pool()
	GARAGE.section(_ui_root,"TUNING   /   %d / %d PTS AVAILABLE" % [rem, pool],Vector2(ix,y+390),iw,18)
	UI.label(_ui_root, "Level up (+1 pt/lvl after Lv 12) or buy Extra Tuning Slots in Coin Shop!", Rect2(ix, y + 428, iw, 24), 12, Color("#7dd3fc"))
	var stats := [["speed", "SPD", GameConfig.upg_speed], ["punch", "PNC", GameConfig.upg_punch], ["turn", "GRP", GameConfig.upg_turn]]
	for i in stats.size():
		var key: String = stats[i][0]
		var value: int = stats[i][2]
		var x := ix + i * (tw + 5.0)
		UI.panel(_ui_root, Rect2(x, y + 462, tw, 58.0), Color("#102431"), GARAGE.OUTLINE, 7)
		var lab := UI.label(_ui_root, "%s %d" % [stats[i][1], value], Rect2(x, y + 464, tw, 24), 15, GARAGE.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER)
		lab.add_theme_font_override("font", GARAGE.BOLD)
		var minus := GARAGE.button(_ui_root, "Minus" + key, "−", Rect2(x + 5, y + 490, (tw - 16) / 2, 25), func():
			if GameConfig.adjust_upgrade(key, -1): _rebuild_ui()
		, false, 18)
		minus.disabled = value <= 0
		var plus := GARAGE.button(_ui_root, "Plus" + key, "+", Rect2(x + tw / 2 + 3, y + 490, (tw - 16) / 2, 25), func():
			if GameConfig.adjust_upgrade(key, 1): _rebuild_ui()
		, false, 18)
		plus.disabled = rem <= 0 or value >= GameConfig.UPGRADE_MAX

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
	var snd := MATCH_SKIN.button(_ui_root,"SoundButton"," SOUND: "+("OFF" if GameConfig.muted else "ON"),Rect2(w-171,y+8,153,35),func():
		GameConfig.muted=not GameConfig.muted
		GameConfig.save_progress()
		_rebuild_ui()
	,false,14)
	UI.image_rect(snd,MATCH_SPEAKER,Rect2(10,7,26,21),false)

func _toggle_match_dropdown(key: String) -> void:
	_match_dropdown = "" if _match_dropdown == key else key
	_rebuild_ui()


func _bot_options() -> Array:
	return [
		[11, "11 BOTS", "(Max)", "Full 12-car arena chaos"],
		[7, "7 BOTS", "(Medium)", "Balanced 8-car skirmish"],
		[0, "0 BOTS", "(Solo)", "LAN room friends or practice only"],
	]


func _difficulty_options() -> Array:
	var out: Array = []
	for d: Dictionary in GameConfig.DIFFICULTIES:
		out.append([int(d["id"]), String(d["title"]), String(d["tag"]), String(d["desc"])])
	return out


func _camera_options() -> Array:
	return [
		["SMASH 3D", "(Standard)", "Dynamic behind-car battle cam"],
		["ACTION", "(Close)", "Low and punchy chase view"],
		["ISO 2.5D", "(Top-Down)", "High tactical arena overhead"],
	]


func _auto_options() -> Array:
	return [
		[true, "ON", "(Auto Cruise)", "Automatic throttle while you steer & punch"],
		[false, "OFF", "(Manual Control)", "Full manual throttle, braking & drifting"],
	]


func _build_match_setup_page() -> void:
	var m := _match_metrics()
	var w: float = m["w"]
	var h: float = m["h"]
	var y: float = m["y"]
	var lx: float = m["left_x"]
	var lw: float = m["left_w"]
	var rx: float = m["right_x"]
	var rw: float = m["right_w"]
	var ix := rx + 20.0
	var iw := rw - 40.0
	var current: Dictionary = GameConfig.ARENAS[GameConfig.arena_index]

	UI.rect(_ui_root, Rect2(0.0, y + 52.0, w, maxf(668.0, h - y - 52.0)), Color("#05131e"))

	# Left Column: Selected Arena hero showcase, scrollable horizontal arena strip, Back to Garage CTA.
	_arena_hero = MATCH_DD.selected_arena_frame(_ui_root, ARENA_IMAGES[GameConfig.arena_index], String(current["name"]), Rect2(lx, y + 60.0, lw, 412.0))
	var ag := 8.0
	var aw := 132.0
	var arena_row := _make_h_carousel("Arena", Rect2(lx, y + 484.0, lw, 112.0), GameConfig.ARENAS.size(), aw, ag, "_arena_scroll_x", true)
	for i: int in GameConfig.ARENA_DISPLAY_ORDER:
		var arena: Dictionary = GameConfig.ARENAS[i]
		var ac_ref: Array = []
		var card := MATCH_SKIN.arena_card(arena_row, "Arena%d" % i, String(arena["name"]), ARENA_CARDS[i], Rect2(0.0, 0.0, aw, 108.0), GameConfig.arena_index == i, func():
			var cb_btn: Button = ac_ref[0]
			if cb_btn.get_meta("swiped", false):
				cb_btn.set_meta("swiped", false)
				return
			GameConfig.arena_index = i
			_match_dropdown = ""
			GameConfig.save_progress()
			LanManager.sync_room_match_settings()
			_rebuild_ui()
		)
		ac_ref.append(card)
		card.custom_minimum_size = Vector2(aw, 108.0)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		_bind_card_swipe(card, arena_row.get_parent() as ScrollContainer)
	MATCH_SKIN.art_button(_ui_root, "BackButton", "BACK TO GARAGE", MATCH_BACK, Rect2(lx - 1.0, y + 612.0, minf(lw, 316.0), 62.0), func():
		_match_dropdown = ""
		_page = 0
		_rebuild_ui()
	)

	# Right Column: Sleek dropdown-driven Match Configuration card + Start Match CTA.
	UI.panel(_ui_root, Rect2(rx, y + 60.0, rw, 534.0), Color(0.028, 0.072, 0.125, 0.94), Color("#265978"), 12, 2)
	GARAGE.rule(_ui_root, Rect2(rx + 28.0, y + 60.0, rw * 0.42, 2.0), MATCH_DD.BORDER_GLOW)
	UI.label(_ui_root, "/", Rect2(rx + 20.0, y + 70.0, 18.0, 28.0), 20, MATCH_DD.ACCENT_ORANGE, true)
	UI.label(_ui_root, "MATCH CONFIGURATION", Rect2(rx + 36.0, y + 70.0, rw - 56.0, 28.0), 20, UI.WHITE, true)
	MATCH_SKIN.rule(_ui_root, Rect2(rx + 18.0, y + 102.0, rw - 36.0, 2.0))

	var cur_mode: Dictionary = GameConfig.MODES[clampi(GameConfig.mode_index, 0, GameConfig.MODES.size() - 1)]
	MATCH_DD.field_label(_ui_root, "MATCH MODE", ix, y + 110.0, iw)
	MATCH_DD.dropdown_row(_ui_root, "ModeDropdown", "clock", String(cur_mode["title"]).to_upper(), "", String(cur_mode["desc"]), _match_dropdown == "mode", _match_dropdown == "" or _match_dropdown == "mode", Rect2(ix, y + 129.0, iw, 54.0), func():
		_toggle_match_dropdown("mode")
	)

	var bot_main := "%d BOTS" % GameConfig.bot_count
	var bot_tag := ""
	for bo in _bot_options():
		if int(bo[0]) == GameConfig.bot_count:
			bot_main = String(bo[1])
			bot_tag = String(bo[2])
			break
	MATCH_DD.field_label(_ui_root, "NUMBER OF BOTS", ix, y + 193.0, iw)
	MATCH_DD.dropdown_row(_ui_root, "BotsDropdown", "bot", bot_main, bot_tag, "", _match_dropdown == "bots", _match_dropdown == "bots", Rect2(ix, y + 212.0, iw, 44.0), func():
		_toggle_match_dropdown("bots")
	)

	var cur_diff: Dictionary = GameConfig.get_difficulty_spec()
	MATCH_DD.field_label(_ui_root, "BOT DIFFICULTY", ix, y + 266.0, iw)
	MATCH_DD.dropdown_row(_ui_root, "DifficultyDropdown", "difficulty", String(cur_diff["title"]), String(cur_diff["tag"]), "", _match_dropdown == "difficulty", _match_dropdown == "difficulty", Rect2(ix, y + 285.0, iw, 44.0), func():
		_toggle_match_dropdown("difficulty")
	)

	var cam_opts := _camera_options()
	var cam_idx := clampi(GameConfig.camera_style, 0, cam_opts.size() - 1)
	var cur_cam: Array = cam_opts[cam_idx]
	MATCH_DD.field_label(_ui_root, "CAMERA STYLE", ix, y + 339.0, iw)
	MATCH_DD.dropdown_row(_ui_root, "CameraDropdown", "camera", String(cur_cam[0]), String(cur_cam[1]), "", _match_dropdown == "camera", _match_dropdown == "camera", Rect2(ix, y + 358.0, iw, 44.0), func():
		_toggle_match_dropdown("camera")
	)

	var auto_main := "ON" if GameConfig.auto_accelerate else "OFF"
	var auto_tag := "(Auto Cruise)" if GameConfig.auto_accelerate else "(Manual Control)"
	MATCH_DD.field_label(_ui_root, "AUTO-DRIVE", ix, y + 412.0, iw)
	MATCH_DD.dropdown_row(_ui_root, "AutoDropdown", "wheel", auto_main, auto_tag, "", _match_dropdown == "auto", _match_dropdown == "auto", Rect2(ix, y + 431.0, iw, 44.0), func():
		_toggle_match_dropdown("auto")
	)

	MATCH_DD.field_label(_ui_root, "TACTICAL POWERS", ix, y + 485.0, iw)
	MATCH_DD.dropdown_row(_ui_root, "PowersButton", "bolt", "%d POWERS EQUIPPED" % GameConfig.POWER_ORDER.size(), "", "", false, false, Rect2(ix, y + 504.0, iw, 48.0), func():
		_match_dropdown = ""
		_page = 4
		_rebuild_ui()
	, true)

	MATCH_DD.start_cta(_ui_root, "StartButton", Rect2(rx, y + 604.0, rw, 74.0), func():
		_match_dropdown = ""
		_start_match()
	)

	if not _match_dropdown.is_empty() and not _powers_modal_open:
		_build_match_dropdown_overlay(m)


func _build_match_dropdown_overlay(m: Dictionary) -> void:
	var w: float = m["w"]
	var h: float = m["h"]
	var y: float = m["y"]
	var ix: float = float(m["right_x"]) + 20.0
	var iw: float = float(m["right_w"]) - 40.0

	var dismiss := Button.new()
	dismiss.name = "DropdownBackdrop"
	dismiss.position = Vector2.ZERO
	dismiss.size = Vector2(w, maxf(720.0, h))
	dismiss.text = ""
	var dim := UI.style(Color(0.0, 0.02, 0.04, 0.28), Color.TRANSPARENT, 0, 0)
	for st_name in ["normal", "hover", "pressed", "focus"]:
		dismiss.add_theme_stylebox_override(st_name, dim)
	dismiss.pressed.connect(func():
		_match_dropdown = ""
		_rebuild_ui()
	)
	_ui_root.add_child(dismiss)

	match _match_dropdown:
		"mode":
			var dr := Rect2(ix, y + 187.0, iw, 198.0)
			MATCH_DD.drawer_panel(_ui_root, dr)
			for i in GameConfig.MODES.size():
				var mode: Dictionary = GameConfig.MODES[i]
				MATCH_DD.drawer_option(_ui_root, "Mode%d" % i, String(mode["title"]).to_upper(), String(mode["desc"]), GameConfig.mode_index == i, Rect2(ix + 10.0, dr.position.y + 10.0 + float(i) * 60.0, iw - 20.0, 54.0), func():
					GameConfig.mode_index = i
					_match_dropdown = ""
					GameConfig.save_progress()
					LanManager.sync_room_match_settings()
					_rebuild_ui()
				)
		"bots":
			var bots := _bot_options()
			var dr := Rect2(ix, y + 260.0, iw, 178.0)
			MATCH_DD.drawer_panel(_ui_root, dr)
			for i in bots.size():
				var bo: Array = bots[i]
				var count: int = int(bo[0])
				MATCH_DD.drawer_option(_ui_root, "Bot%d" % count, "%s %s" % [String(bo[1]), String(bo[2])], String(bo[3]), GameConfig.bot_count == count, Rect2(ix + 10.0, dr.position.y + 10.0 + float(i) * 54.0, iw - 20.0, 48.0), func():
					GameConfig.bot_count = count
					_match_dropdown = ""
					GameConfig.save_progress()
					LanManager.sync_room_match_settings()
					_rebuild_ui()
				)
		"difficulty":
			var diffs := _difficulty_options()
			var dr := Rect2(ix, y + 333.0, iw, 178.0)
			MATCH_DD.drawer_panel(_ui_root, dr)
			for i in diffs.size():
				var d: Array = diffs[i]
				var d_id: int = int(d[0])
				MATCH_DD.drawer_option(_ui_root, "Difficulty%d" % d_id, "%s %s" % [String(d[1]), String(d[2])], String(d[3]), GameConfig.bot_difficulty == d_id, Rect2(ix + 10.0, dr.position.y + 10.0 + float(i) * 54.0, iw - 20.0, 48.0), func():
					GameConfig.bot_difficulty = d_id
					_match_dropdown = ""
					GameConfig.save_progress()
					_rebuild_ui()
				)
		"camera":
			var cams := _camera_options()
			var dr := Rect2(ix, y + 406.0, iw, 178.0)
			MATCH_DD.drawer_panel(_ui_root, dr)
			for i in cams.size():
				var cam: Array = cams[i]
				MATCH_DD.drawer_option(_ui_root, "Camera%d" % i, "%s %s" % [String(cam[0]), String(cam[1])], String(cam[2]), GameConfig.camera_style == i, Rect2(ix + 10.0, dr.position.y + 10.0 + float(i) * 54.0, iw - 20.0, 48.0), func():
					GameConfig.camera_style = i
					_match_dropdown = ""
					GameConfig.save_progress()
					_rebuild_ui()
				)
		"auto":
			var autos := _auto_options()
			var dr := Rect2(ix, y + 479.0, iw, 124.0)
			MATCH_DD.drawer_panel(_ui_root, dr)
			for i in autos.size():
				var opt: Array = autos[i]
				var enabled: bool = bool(opt[0])
				var node_id := "AutoOn" if enabled else "AutoOff"
				MATCH_DD.drawer_option(_ui_root, node_id, "%s %s" % [String(opt[1]), String(opt[2])], String(opt[3]), GameConfig.auto_accelerate == enabled, Rect2(ix + 10.0, dr.position.y + 10.0 + float(i) * 54.0, iw - 20.0, 48.0), func():
					GameConfig.auto_accelerate = enabled
					_match_dropdown = ""
					GameConfig.save_progress()
					_rebuild_ui()
				)


func _build_powers_header() -> void:
	var m := _garage_metrics()
	var w: float = m["w"]
	var y: float = m["y"]
	UI.rect(_ui_root, Rect2(0.0, y, w, 52.0), Color("#071320"))
	GARAGE.rule(_ui_root, Rect2(0.0, y + 50.0, w, 2.0), Color("#1b8eb0"))
	BUTTONS.slate_button(_ui_root, "PowersTopBackButton", "«  BACK TO MATCH SETUP", Rect2(18.0, y + 8.0, 212.0, 36.0), func():
		_page = 2
		_rebuild_ui()
	, 12)
	var cx := w * 0.5
	GARAGE.polygon(_ui_root, PackedVector2Array([Vector2(cx - 315.0, y), Vector2(cx + 315.0, y), Vector2(cx + 285.0, y + 50.0), Vector2(cx - 285.0, y + 50.0)]), Color("#0f2334"))
	GARAGE.polygon(_ui_root, PackedVector2Array([Vector2(cx - 315.0, y), Vector2(cx - 309.0, y), Vector2(cx - 280.0, y + 50.0), Vector2(cx - 286.0, y + 50.0)]), GARAGE.AMBER)
	GARAGE.polygon(_ui_root, PackedVector2Array([Vector2(cx + 309.0, y), Vector2(cx + 315.0, y), Vector2(cx + 286.0, y + 50.0), Vector2(cx + 280.0, y + 50.0)]), GARAGE.AMBER)
	UI.label(_ui_root, "PUNCH CAR /", Rect2(cx - 295.0, y + 4.0, 216.0, 42.0), 20, GARAGE.WHITE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.label(_ui_root, "ARENA GIFT POWERS", Rect2(cx - 70.0, y + 4.0, 355.0, 42.0), 20, GARAGE.AMBER, true, HORIZONTAL_ALIGNMENT_LEFT)
	var coin_p := HOME.panel(_ui_root, Rect2(w - 208.0, y + 8.0, 190.0, 36.0), 8)
	HOME.coin_icon(coin_p, Rect2(8.0, 4.0, 28.0, 28.0))
	UI.label(coin_p, "%s COINS" % PROFILE.fmt_num(GameConfig.coins), Rect2(42.0, 4.0, 142.0, 28.0), 16, Color("#fbbf24"), true)
	UI.label(_ui_root, "ALL 9 POWERS EQUIPPED — COLLECT MYSTERY BOXES IN THE ARENA TO TRIGGER (5s DURATION EACH)", Rect2(18.0, y + 57.0, w - 180.0, 24.0), 13, Color("#d4e9ff"), true, HORIZONTAL_ALIGNMENT_CENTER)
	BUTTONS.slate_button(_ui_root, "SoundButton", "SOUND: " + ("OFF" if GameConfig.muted else "ON"), Rect2(w - 146.0, y + 56.0, 128.0, 26.0), func():
		GameConfig.muted = not GameConfig.muted
		GameConfig.save_progress()
		_rebuild_ui()
	, 12)


func _build_powers_page() -> void:
	var m := _garage_metrics()
	var w: float = m["w"]
	var h: float = m["h"]
	var y: float = m["y"]
	UI.rect(_ui_root, Rect2(0.0, y + 52.0, w, maxf(668.0, h - y - 52.0)), Color(0.016, 0.048, 0.092, 0.78))
	var lx := 26.0
	var gx := 15.0
	var gy := 14.0
	var cw := (w - lx * 2.0 - gx * 2.0) / 3.0
	var ch := 171.0
	var top_y := y + 90.0
	for i in GameConfig.POWER_ORDER.size():
		var p_type: int = GameConfig.POWER_ORDER[i]
		var info: Dictionary = GameConfig.POWERS[p_type]
		var col := i % 3
		var row := int(i / 3.0)
		var cr := Rect2(lx + float(col) * (cw + gx), top_y + float(row) * (ch + gy), cw, ch)
		MATCH_DD.power_card(_ui_root, "PowerCard%d" % i, p_type, info, cr)
	var fy := y + 648.0
	BUTTONS.slate_button(_ui_root, "BackToSetupButton", "«  BACK TO SETUP", Rect2(lx, fy + 2.0, 206.0, 48.0), func():
		_page = 2
		_rebuild_ui()
	, 14)
	UI.label(_ui_root, "All 9 Arena Powers are active in your tactical loadout", Rect2(lx + 218.0, fy + 8.0, w - lx * 2.0 - 486.0, 36.0), 15, Color("#b8cfe3"), false, HORIZONTAL_ALIGNMENT_CENTER)
	MATCH_DD.cta_button(_ui_root, "ConfirmLoadoutButton", "CONFIRM LOADOUT  »", Rect2(w - lx - 252.0, fy, 252.0, 52.0), func():
		_page = 2
		_rebuild_ui()
	, 18)

func _start_match() -> void:
	if LanManager.is_online():
		if LanManager.is_host():
			LanManager.start_network_match()
		return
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


func _build_profile_header() -> void:
	var m := _garage_metrics()
	var w: float = m["w"]
	var y: float = m["y"]
	UI.rect(_ui_root, Rect2(0.0, y, w, 52.0), Color("#071320"))
	GARAGE.rule(_ui_root, Rect2(0.0, y + 50.0, w, 2.0), Color("#1b8eb0"))
	BUTTONS.slate_button(_ui_root, "BackToLobbyButton", "◀  BACK TO LOBBY", Rect2(18.0, y + 8.0, 174.0, 34.0), func():
		_prof_dropdown_open = false
		_page = 0
		_rebuild_ui()
	, 13)
	var cx := w * 0.5
	UI.label(_ui_root, "PUNCH CAR", Rect2(cx - 280.0, y + 4.0, 214.0, 42.0), 21, Color("#f59e0b"), true, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.label(_ui_root, "/", Rect2(cx - 64.0, y + 4.0, 22.0, 42.0), 21, Color("#94a3b8"), true, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_ui_root, "PLAYER PROFILE", Rect2(cx - 40.0, y + 4.0, 310.0, 42.0), 21, Color("#67e8f9"), true, HORIZONTAL_ALIGNMENT_LEFT)
	var coin_p := UI.panel(_ui_root, Rect2(w - 208.0, y + 8.0, 188.0, 34.0), Color(0.24, 0.18, 0.06, 0.85), Color("#c6942c"), 9, 1)
	HOME.coin_icon(coin_p, Rect2(8.0, 3.0, 28.0, 28.0))
	UI.label(coin_p, "%s COINS" % PROFILE.fmt_num(GameConfig.coins), Rect2(42.0, 3.0, 140.0, 28.0), 15, Color("#fbbf24"), true)
	BUTTONS.slate_button(_ui_root, "SoundButton", "SOUND: " + ("OFF" if GameConfig.muted else "ON"), Rect2(w - 148.0, y + 56.0, 124.0, 26.0), func():
		GameConfig.muted = not GameConfig.muted
		GameConfig.save_progress()
		_rebuild_ui()
	, 11)


func _build_profile_page() -> void:
	var m := _garage_metrics()
	var w: float = m["w"]
	var h: float = m["h"]
	var y: float = m["y"]
	UI.rect(_ui_root, Rect2(0.0, y + 52.0, w, maxf(668.0, h - y - 52.0)), Color(0.015, 0.044, 0.086, 0.80))

	var lx := 24.0
	var gap := 18.0
	var lw := clampf(w * 0.308, 390.0, 416.0)
	var rx := lx + lw + gap
	var rw := w - rx - 24.0
	var py := y + 88.0
	var ph := 606.0

	# Left Panel: Driver Identity, XP Progress, Total Wallet, 6 Career Stats, Summary, Actions.
	UI.panel(_ui_root, Rect2(lx, py, lw, ph), Color(0.024, 0.064, 0.118, 0.94), Color("#2d6386"), 12, 1)
	GARAGE.rule(_ui_root, Rect2(lx + 42.0, py, lw - 84.0, 2.0), Color("#22e6f5"))
	GARAGE.rule(_ui_root, Rect2(lx + 42.0, py + ph - 2.0, lw - 84.0, 2.0), Color("#22e6f5"))

	PROFILE.hex_avatar(_ui_root, Rect2(lx + 16.0, py + 12.0, 82.0, 82.0), GameConfig.avatar_index)
	UI.label(_ui_root, GameConfig.player_name, Rect2(lx + 108.0, py + 14.0, lw - 124.0, 28.0), 23, Color("#ffffff"), true)
	UI.label(_ui_root, GameConfig.get_rank_title(), Rect2(lx + 108.0, py + 44.0, lw - 124.0, 18.0), 12, Color("#38bdf8"), true)
	var arena_tag := String(GameConfig.ARENAS[clampi(GameConfig.arena_index, 0, GameConfig.ARENAS.size() - 1)]["id"]).to_upper()
	UI.label(_ui_root, "[%s]" % arena_tag, Rect2(lx + 108.0, py + 64.0, lw - 124.0, 18.0), 11, Color("#94a3b8"))
	GARAGE.rule(_ui_root, Rect2(lx + 14.0, py + 102.0, lw - 28.0, 1.0), Color("#234e6b"))

	HOME.shield_badge(_ui_root, Rect2(lx + 18.0, py + 110.0, 56.0, 62.0), GameConfig.player_level)
	UI.label(_ui_root, "%s / %s XP" % [PROFILE.fmt_num(GameConfig.player_xp), PROFILE.fmt_num(GameConfig.player_xp_max)], Rect2(lx + 84.0, py + 109.0, lw - 100.0, 24.0), 18, Color("#ffffff"), true)
	var xp_track := UI.panel(_ui_root, Rect2(lx + 84.0, py + 137.0, lw - 102.0, 12.0), Color(0.03, 0.08, 0.14, 0.95), Color("#326688"), 6, 1)
	var xp_frac := clampf(float(GameConfig.player_xp) / maxf(1.0, float(GameConfig.player_xp_max)), 0.0, 1.0)
	UI.rect(xp_track, Rect2(2.0, 2.0, maxf(6.0, (lw - 106.0) * xp_frac), 8.0), Color("#22e6f5"))
	var next_txt := GameConfig.get_next_level_unlock_text()
	var next_w := lw - 100.0
	var next_pt := 10
	var next_line := "%s  NEXT LEVEL" % next_txt
	while UI.HEADING.get_string_size(next_line, HORIZONTAL_ALIGNMENT_LEFT, -1, next_pt).x > next_w and next_pt > 7:
		next_pt -= 1
	var next_lbl := UI.label(_ui_root, next_line, Rect2(lx + 84.0, py + 153.0, next_w, 18.0), next_pt, Color("#fbbf24"), true)
	next_lbl.clip_text = true

	# Highlighted Total Wallet Gold Card
	UI.panel(_ui_root, Rect2(lx + 16.0, py + 186.0, lw - 32.0, 60.0), Color(0.24, 0.18, 0.06, 0.72), Color("#b98d2e"), 10, 1)
	HOME.coin_icon(_ui_root, Rect2(lx + 28.0, py + 196.0, 40.0, 40.0))
	UI.label(_ui_root, "TOTAL WALLET:", Rect2(lx + 78.0, py + 192.0, lw - 108.0, 16.0), 10, Color("#cbd5e1"), true)
	UI.label(_ui_root, "%s COINS" % PROFILE.fmt_num(GameConfig.coins), Rect2(lx + 78.0, py + 209.0, lw - 108.0, 28.0), 22, Color("#facc15"), true)

	var summary := GameConfig.get_collection_summary()
	var sw := (lw - 32.0 - 10.0) * 0.5
	var sh := 68.0
	var s_gap := 9.0
	var sy0 := py + 258.0
	var win_rate := GameConfig.get_win_rate_pct()
	var streak_val := "%d WIN%s" % [GameConfig.best_win_streak, "" if GameConfig.best_win_streak == 1 else "S"]
	var stats := [
		["matches", "TOTAL MATCHES", PROFILE.fmt_num(GameConfig.total_matches), "", "#7dd3fc"],
		["wins", "WINS", PROFILE.fmt_num(GameConfig.total_wins), "(%d%%)" % win_rate, "#fbbf24"],
		["kos", "TOTAL KOs", PROFILE.fmt_num(GameConfig.total_kos), "", "#e2e8f0"],
		["damage", "DAMAGE DEALT", PROFILE.fmt_num(GameConfig.total_damage_dealt), "", "#fb923c"],
		["streak", "BEST STREAK", streak_val, "", "#fb923c"],
		["car", "FAVORITE CAR", GameConfig.get_favorite_car_name().to_upper(), "", "#fdba74"],
	]
	for i in stats.size():
		var col_i := i % 2
		var row_i := int(i / 2.0)
		var st_arr: Array = stats[i]
		var tr := Rect2(lx + 16.0 + float(col_i) * (sw + 10.0), sy0 + float(row_i) * (sh + s_gap), sw, sh)
		PROFILE.stat_tile(_ui_root, tr, String(st_arr[0]), String(st_arr[1]), String(st_arr[2]), String(st_arr[3]), String(st_arr[4]))

	var perk_pts := GameConfig.perk_armor + GameConfig.perk_power + GameConfig.perk_nitro + GameConfig.shop_tuning_bonus + GameConfig.perk_bounty
	UI.panel(_ui_root, Rect2(lx + 16.0, py + 490.0, lw - 32.0, 34.0), Color("#081726"), Color("#244c6b"), 8, 1)
	UI.label(_ui_root, "PAINTS: %d/%d  •  PERKS: %d/12  •  STREAK NOW: %d" % [int(summary["paints"]), GameConfig.PAINTS.size(), perk_pts, GameConfig.current_win_streak], Rect2(lx + 22.0, py + 493.0, lw - 44.0, 28.0), 11, Color("#cbd5e1"), true, HORIZONTAL_ALIGNMENT_CENTER)
	GARAGE.rule(_ui_root, Rect2(lx + 14.0, py + 534.0, lw - 28.0, 1.0), Color("#234e6b"))

	var bw := (lw - 32.0 - 10.0) * 0.5
	var edit_btn := BUTTONS.slate_button(_ui_root, "EditProfileButton", "    EDIT PROFILE", Rect2(lx + 16.0, py + 544.0, bw, 46.0), func():
		_prof_dropdown_open = false
		_name_draft = GameConfig.player_name
		_avatar_draft = GameConfig.avatar_index
		_home_modal = "edit_profile"
		_rebuild_ui()
	, 12)
	var edit_ic := TextureRect.new()
	edit_ic.position = Vector2(12.0, 15.0)
	edit_ic.size = Vector2(16.0, 16.0)
	edit_ic.texture = PROFILE.svg_icon("edit", "#7dd3fc")
	edit_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edit_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	edit_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edit_btn.add_child(edit_ic)
	var lb_btn := BUTTONS.slate_button(_ui_root, "ProfileLeaderboardButton", "    VIEW LEADERBOARD", Rect2(lx + 26.0 + bw, py + 544.0, bw, 46.0), func():
		_prof_dropdown_open = false
		_home_modal = "leaderboard"
		_rebuild_ui()
	, 12)
	var lb_ic := TextureRect.new()
	lb_ic.position = Vector2(10.0, 15.0)
	lb_ic.size = Vector2(16.0, 16.0)
	lb_ic.texture = PROFILE.svg_icon("wins", "#fbbf24")
	lb_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lb_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lb_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb_btn.add_child(lb_ic)

	# Right Panel: My Collection (Category Bar, Featured Showcase Cards, Current Equipped Loadout)
	_prof_cat = clampi(_prof_cat, 0, 4)
	UI.panel(_ui_root, Rect2(rx, py, rw, ph), Color(0.022, 0.060, 0.114, 0.94), Color("#2d6386"), 12, 1)
	var ix := rx + 18.0
	var iw := rw - 36.0

	UI.label(_ui_root, "MY COLLECTION", Rect2(ix, py + 10.0, iw - 120.0, 30.0), 19, Color("#ffffff"), true)
	BUTTONS.slate_button(_ui_root, "ProfileOpenGarageButton", "GARAGE  ▶", Rect2(rx + rw - 116.0, py + 12.0, 98.0, 28.0), func():
		_prof_dropdown_open = false
		_page = 1
		_tuning = false
		_turntable_goal = -2.32
		_turntable_yaw = -2.32
		_preview_kart.rotation.y = _turntable_yaw
		_rebuild_ui()
	, 11)

	var pct_txt := "%d%% COMPLETED" % int(summary["percent"])
	var pct_w := GARAGE.BOLD.get_string_size(pct_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var pct_lbl := UI.label(_ui_root, pct_txt, Rect2(ix, py + 44.0, pct_w + 8.0, 18.0), 12, Color("#fbbf24"), true)
	pct_lbl.add_theme_font_override("font", GARAGE.BOLD)
	UI.label(_ui_root, "(%d / %d ITEMS UNLOCKED)" % [int(summary["unlocked"]), int(summary["total"])], Rect2(ix + pct_w + 8.0, py + 44.0, iw - pct_w - 8.0, 18.0), 12, Color("#cbd5e1"), true)
	var col_bar := UI.panel(_ui_root, Rect2(ix, py + 66.0, iw, 10.0), Color(0.03, 0.08, 0.14, 0.95), Color("#2c5b7c"), 5, 1)
	var col_frac := clampf(float(summary["unlocked"]) / maxf(1.0, float(summary["total"])), 0.0, 1.0)
	UI.rect(col_bar, Rect2(2.0, 2.0, maxf(6.0, (iw - 4.0) * col_frac), 6.0), Color("#22e6f5"))

	var cats: Array[Dictionary] = [
		{"key": "KARTS", "full": "KART CHASSIS", "u": int(summary["chassis"]), "tot": GameConfig.FLEET.size(), "icon": "car"},
		{"key": "WHEELS", "full": "WHEELS", "u": int(summary["wheels"]), "tot": GameConfig.WHEELS.size(), "icon": "wheel"},
		{"key": "GLOVES", "full": "GLOVES", "u": int(summary["gloves"]), "tot": GameConfig.GLOVES.size(), "icon": "glove"},
		{"key": "TRAILS", "full": "TRAILS", "u": int(summary["trails"]), "tot": GameConfig.TRAILS.size(), "icon": "trail"},
		{"key": "PAINTS", "full": "PAINTS", "u": int(summary["paints"]), "tot": GameConfig.PAINTS.size(), "icon": "paint"},
	]

	# Category Toolbar Bar
	UI.panel(_ui_root, Rect2(ix, py + 86.0, iw, 54.0), Color("#081828"), Color("#204c6b"), 10, 1)
	var cur_cat: Dictionary = cats[_prof_cat]
	var dd_w := 204.0
	var dd_b := Button.new()
	dd_b.name = "ProfileCategoryDropdown"
	dd_b.position = Vector2(ix + 6.0, py + 92.0)
	dd_b.size = Vector2(dd_w, 42.0)
	dd_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	dd_b.add_theme_stylebox_override("normal", UI.style(Color("#0d2236"), Color("#38bdf8") if _prof_dropdown_open else Color("#2f6184"), 8, 2 if _prof_dropdown_open else 1))
	dd_b.add_theme_stylebox_override("hover", UI.style(Color("#12304c"), Color("#67e8f9"), 8, 2))
	dd_b.add_theme_stylebox_override("pressed", UI.style(Color("#0a1a2a"), Color.WHITE, 8, 2))
	dd_b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#67e8f9"), 8, 2))
	dd_b.pressed.connect(func():
		_prof_dropdown_open = not _prof_dropdown_open
		_rebuild_ui()
	)
	_ui_root.add_child(dd_b)
	UI.label(dd_b, "CATEGORY:", Rect2(10.0, 4.0, dd_w - 30.0, 14.0), 9, Color("#94a3b8"), true)
	var dd_val := "%s (%d/%d)" % [String(cur_cat["full"]), int(cur_cat["u"]), int(cur_cat["tot"])]
	var dd_pt := 11
	while GARAGE.BOLD.get_string_size(dd_val, HORIZONTAL_ALIGNMENT_LEFT, -1, dd_pt).x > dd_w - 34.0 and dd_pt > 8:
		dd_pt -= 1
	var dd_lbl := UI.label(dd_b, dd_val, Rect2(10.0, 18.0, dd_w - 32.0, 19.0), dd_pt, Color("#ffffff"), false)
	dd_lbl.add_theme_font_override("font", GARAGE.BOLD)
	UI.label(dd_b, "▲" if _prof_dropdown_open else "▼", Rect2(dd_w - 24.0, 11.0, 18.0, 20.0), 10, Color("#cbd5e1"), true, HORIZONTAL_ALIGNMENT_CENTER)

	var tabs_x := ix + dd_w + 14.0
	var tabs_w := iw - dd_w - 20.0
	var t_gap := 7.0
	var tab_w := floorf((tabs_w - 4.0 * t_gap) / 5.0)
	for ci in cats.size():
		var c_item: Dictionary = cats[ci]
		var on: bool = ci == _prof_cat
		var tb := Button.new()
		tb.name = "ProfTab%d" % ci
		tb.position = Vector2(tabs_x + float(ci) * (tab_w + t_gap), py + 92.0)
		tb.size = Vector2(tab_w, 42.0)
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var t_bg := Color("#0e304c") if on else Color("#0b1d30")
		var t_edge := Color("#f59e0b") if on else Color("#275272")
		tb.add_theme_stylebox_override("normal", UI.style(t_bg, t_edge, 8, 2 if on else 1))
		tb.add_theme_stylebox_override("hover", UI.style(t_bg.lightened(0.14), Color("#fbbf24") if on else Color("#5fd3ff"), 8, 2))
		tb.add_theme_stylebox_override("pressed", UI.style(t_bg.darkened(0.15), Color.WHITE, 8, 2))
		tb.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#67e8f9"), 8, 2))
		var cap_ci := ci
		tb.pressed.connect(func():
			_prof_cat = cap_ci
			_prof_dropdown_open = false
			_prof_card_scroll_x = 0.0
			_rebuild_ui()
		)
		_ui_root.add_child(tb)
		var tic := TextureRect.new()
		tic.position = Vector2(8.0, 11.0)
		tic.size = Vector2(20.0, 20.0)
		tic.texture = PROFILE.svg_icon(String(c_item["icon"]), "#38bdf8" if on else "#86a7c2")
		tic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(tic)
		var ttl := UI.label(tb, String(c_item["key"]), Rect2(31.0, 4.0, tab_w - 36.0, 18.0), 11, Color("#ffffff") if on else Color("#cbd5e1"), false)
		ttl.add_theme_font_override("font", GARAGE.BOLD)
		UI.label(tb, "(%d/%d)" % [int(c_item["u"]), int(c_item["tot"])], Rect2(31.0, 21.0, tab_w - 36.0, 16.0), 10, Color("#7dd3fc") if on else Color("#94a3b8"), false)

	# Active Category Showcase Cards (Large portrait cards with clean horizontal scrolling)
	var active_count: int = int(cur_cat["tot"])
	var card_gap := 10.0
	var view_w := iw - 52.0
	var card_w := floorf((view_w - 4.0 * card_gap) / 5.0)
	var card_h := 244.0
	var cards_row := _make_h_carousel("ProfCards", Rect2(ix, py + 154.0, iw, card_h + 4.0), active_count, card_w, card_gap, "_prof_card_scroll_x", false)
	if active_count <= 5:
		cards_row.custom_minimum_size.x = view_w
		cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var cards_sc := cards_row.get_parent() as ScrollContainer
	for i in active_count:
		var c_ref: Array = []
		var card_btn: Button = null
		if _prof_cat == 0:
			var f: Dictionary = GameConfig.FLEET[i]
			card_btn = PROFILE.showcase_card(cards_row, "ProfFleet%d" % i, String(f["name"]), GARAGE_CARD_IMAGES[i], Rect2(0.0, 0.0, card_w, card_h), true, GameConfig.fleet_index == i, func():
				var cb_btn: Button = c_ref[0]
				if cb_btn.get_meta("swiped", false):
					cb_btn.set_meta("swiped", false)
					return
				_prof_dropdown_open = false
				GameConfig.select_fleet(i)
				_refresh_preview_kart()
				_rebuild_ui()
			)
		elif _prof_cat == 1:
			var w_item: Dictionary = GameConfig.WHEELS[i]
			card_btn = PROFILE.showcase_card(cards_row, "ProfWheel%d" % i, String(w_item["name"]), _wheel_tex(i), Rect2(0.0, 0.0, card_w, card_h), true, GameConfig.wheel_index == i, func():
				var cb_btn: Button = c_ref[0]
				if cb_btn.get_meta("swiped", false):
					cb_btn.set_meta("swiped", false)
					return
				_prof_dropdown_open = false
				GameConfig.wheel_index = i
				GameConfig.save_progress()
				_refresh_preview_kart()
				_rebuild_ui()
			)
		elif _prof_cat == 2:
			var g_item: Dictionary = GameConfig.GLOVES[i]
			var g_unlocked := GameConfig.is_glove_unlocked(i)
			var g_info := GameConfig.get_glove_unlock_info(i)
			var g_lock := "Lv %d • %dc" % [int(g_info.get("req_level", 13)), int(g_info.get("cost", 140))]
			card_btn = PROFILE.showcase_card(cards_row, "ProfGlove%d" % i, String(g_item["name"]), _part(4 + i), Rect2(0.0, 0.0, card_w, card_h), g_unlocked, g_unlocked and GameConfig.glove_index == i, func():
				var cb_btn: Button = c_ref[0]
				if cb_btn.get_meta("swiped", false):
					cb_btn.set_meta("swiped", false)
					return
				_prof_dropdown_open = false
				if not GameConfig.is_glove_unlocked(i):
					_unlock_kind = "glove"
					_unlock_index = i
					_shop_feedback = ""
					_home_modal = "unlock_part"
					_rebuild_ui()
					return
				GameConfig.glove_index = i
				GameConfig.save_progress()
				_refresh_preview_kart()
				_rebuild_ui()
			, g_lock)
		elif _prof_cat == 3:
			var t_item: Dictionary = GameConfig.TRAILS[i]
			card_btn = PROFILE.showcase_card(cards_row, "ProfTrail%d" % i, String(t_item["name"]), _part(8 + i), Rect2(0.0, 0.0, card_w, card_h), true, GameConfig.trail_index == i, func():
				var cb_btn: Button = c_ref[0]
				if cb_btn.get_meta("swiped", false):
					cb_btn.set_meta("swiped", false)
					return
				_prof_dropdown_open = false
				GameConfig.trail_index = i
				GameConfig.save_progress()
				_refresh_preview_kart()
				_rebuild_ui()
			, "", false, 10.0)
		else:
			var p_item: Dictionary = GameConfig.PAINTS[i]
			var p_unlocked := GameConfig.is_paint_unlocked(i)
			var p_info := GameConfig.get_paint_unlock_info(i)
			var p_lock := "Lv %d • %dc" % [int(p_info.get("req_level", 13)), int(p_info.get("cost", 100))]
			card_btn = PROFILE.showcase_card(cards_row, "ProfPaint%d" % i, String(p_item["name"]), null, Rect2(0.0, 0.0, card_w, card_h), p_unlocked, p_unlocked and GameConfig.paint_index == i, func():
				var cb_btn: Button = c_ref[0]
				if cb_btn.get_meta("swiped", false):
					cb_btn.set_meta("swiped", false)
					return
				_prof_dropdown_open = false
				if not GameConfig.is_paint_unlocked(i):
					_unlock_kind = "paint"
					_unlock_index = i
					_shop_feedback = ""
					_home_modal = "unlock_part"
					_rebuild_ui()
					return
				GameConfig.paint_index = i
				GameConfig.save_progress()
				_refresh_preview_kart()
				_rebuild_ui()
			, p_lock, false, 10.0, p_item)
		c_ref.append(card_btn)
		card_btn.custom_minimum_size = Vector2(card_w, card_h)
		card_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		_bind_card_swipe(card_btn, cards_sc)

	# Bottom Panel: Current Equipped Loadout (Wheels, Punch, Trail quick slots)
	UI.panel(_ui_root, Rect2(ix, py + 416.0, iw, 132.0), Color(0.032, 0.080, 0.145, 0.94), Color("#2a5c80"), 12, 1)
	UI.label(_ui_root, "CURRENT EQUIPPED LOADOUT", Rect2(ix, py + 424.0, iw, 20.0), 12, Color("#e2f4ff"), true, HORIZONTAL_ALIGNMENT_CENTER)
	var slot_gap := 12.0
	var slot_w := floorf((iw - 24.0 - slot_gap * 2.0) / 3.0)
	var slot_y := py + 450.0
	var slot_h := 84.0
	var eq_w := clampi(GameConfig.wheel_index, 0, GameConfig.WHEELS.size() - 1)
	var eq_g := clampi(GameConfig.glove_index, 0, GameConfig.GLOVES.size() - 1)
	var eq_t := clampi(GameConfig.trail_index, 0, GameConfig.TRAILS.size() - 1)
	PROFILE.loadout_slot(_ui_root, "LoadoutWheelsCard", "WHEELS:", String(GameConfig.WHEELS[eq_w]["name"]), _wheel_tex(eq_w), Rect2(ix + 12.0, slot_y, slot_w, slot_h), func():
		_prof_cat = 1
		_prof_dropdown_open = false
		_prof_card_scroll_x = 0.0
		_rebuild_ui()
	)
	PROFILE.loadout_slot(_ui_root, "LoadoutGloveCard", "PUNCH:", String(GameConfig.GLOVES[eq_g]["name"]), _part(4 + eq_g), Rect2(ix + 12.0 + slot_w + slot_gap, slot_y, slot_w, slot_h), func():
		_prof_cat = 2
		_prof_dropdown_open = false
		_prof_card_scroll_x = 0.0
		_rebuild_ui()
	)
	PROFILE.loadout_slot(_ui_root, "LoadoutTrailCard", "TRAIL:", String(GameConfig.TRAILS[eq_t]["name"]), _part(8 + eq_t), Rect2(ix + 12.0 + (slot_w + slot_gap) * 2.0, slot_y, slot_w, slot_h), func():
		_prof_cat = 3
		_prof_dropdown_open = false
		_prof_card_scroll_x = 0.0
		_rebuild_ui()
	)

	UI.label(_ui_root, "Select any category tab to view and manage items  •  Click an item to equip or unlock", Rect2(ix, py + 558.0, iw, 24.0), 11, Color("#94a3b8"), false, HORIZONTAL_ALIGNMENT_CENTER)

	# Category Dropdown Menu Overlay
	if _prof_dropdown_open:
		var menu_h := float(cats.size()) * 36.0 + 10.0
		UI.panel(_ui_root, Rect2(ix + 6.0, py + 138.0, 224.0, menu_h), Color(0.03, 0.08, 0.14, 0.98), Color("#38bdf8"), 8, 2)
		for ci in cats.size():
			var c_opt: Dictionary = cats[ci]
			var opt_on: bool = ci == _prof_cat
			var ob := Button.new()
			ob.name = "ProfileCatOpt%d" % ci
			ob.position = Vector2(ix + 11.0, py + 143.0 + float(ci) * 36.0)
			ob.size = Vector2(214.0, 32.0)
			ob.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			ob.add_theme_stylebox_override("normal", UI.style(Color("#123959") if opt_on else Color("#09192a"), Color("#38bdf8") if opt_on else Color.TRANSPARENT, 6, 1))
			ob.add_theme_stylebox_override("hover", UI.style(Color("#18486e"), Color("#67e8f9"), 6, 1))
			ob.add_theme_stylebox_override("pressed", UI.style(Color("#0c243a"), Color.WHITE, 6, 1))
			var cap_o := ci
			ob.pressed.connect(func():
				_prof_cat = cap_o
				_prof_dropdown_open = false
				_prof_card_scroll_x = 0.0
				_rebuild_ui()
			)
			_ui_root.add_child(ob)
			var ol := UI.label(ob, "%s (%d/%d)" % [String(c_opt["full"]), int(c_opt["u"]), int(c_opt["tot"])], Rect2(10.0, 4.0, 194.0, 24.0), 11, Color("#ffffff") if opt_on else Color("#cbd5e1"), false)
			ol.add_theme_font_override("font", GARAGE.BOLD)

# Skate Park integration
