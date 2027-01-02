extends CharacterBody3D
class_name Kart3D
## 3D Cyber Colosseum combat kart with sculpted chassis kits, custom wheels,
## 3D coil-spring boxing glove, 9 tactical powers, status visuals, and pit-avoiding AI.

signal eliminated_3d(kart: Kart3D, killer: Kart3D)
signal hit_landed_3d(attacker: Kart3D, victim: Kart3D, is_mega: bool, is_blocked: bool)
signal damage_dealt_3d(attacker: Kart3D, amount: float)
signal power_activated_3d(kart: Kart3D, power_type: int)
signal shockwave_3d(pos: Vector3, color: Color, radius: float)
signal gun_fired_3d(shooter: Kart3D, muzzle_pos: Vector3, fire_dir: Vector3)
signal drone_bomb_requested(shooter: Kart3D)
signal punch_fired_3d(kart: Kart3D, is_mega: bool, charge: float, front_pos: Vector3)
signal crash_impact_3d(impact_pos: Vector3, involves_player: bool)
signal power_use_requested
signal skid_mark_3d(left_pos: Vector3, right_pos: Vector3, fwd_dir: Vector3, floor_norm: Vector3, intensity: float, is_brake: bool, is_turning: bool)

const GRAVITY := 48.0
const MAX_KMH_SPEED := 32.26 # int(32.26 * 3.1) == 100 KM/H cap
const BODY_MODELS := [
	preload("res://assets/models/sports_body.glb"), preload("res://assets/models/bulky_body.glb"),
	preload("res://assets/models/buggy_body.glb"), preload("res://assets/models/tank_body.glb")]
const MUSCLE_MODEL := preload("res://assets/models/punch_car_muscle.glb")
const OFFROAD_WHEEL := preload("res://assets/models/offroad_wheel.glb")
const SLICK_WHEEL := preload("res://assets/models/slick_wheel.glb")
const GLOVE_MODEL := preload("res://assets/models/boxing_glove.glb")
const FPV_DRONE_MODEL := preload("res://assets/models/fpv_strike_drone.glb")
const MINIGUN_MODEL := preload("res://assets/models/minigun_turret.glb")
const CYBER_PILOT := preload("res://scripts/cyber_pilot.gd")
var _ground_contact: MeshInstance3D
var _previous_visual_speed := 0.0
const NITRO_SHADER := preload("res://assets/models/nitro_flame.gdshader")
var _locator_ring: MeshInstance3D
var _locator_pulse: MeshInstance3D
var _steer_visual := 0.0
var _smooth_turn := 0.0
var touch_reverse := false
var touch_punch := false
var input_enabled := true
var _punch_reach := 5.4
var _dozer_hit_cooldown := 0.0
var _crash_fx_cooldown := 0.0

@export var kart_name := "Player"
@export var is_player := false

var roster_idx := 0
var peer_id := 0
var is_human_remote := false
var remote_controlled := false
var upg_speed := 1
var upg_punch := 0
var upg_turn := 1
var _remote_iso_steer := false
var _net_target_pos := Vector3.ZERO
var _net_target_yaw := 0.0
var _net_initialized := false
var kills := 0
var streak := 0
var is_leader := false
var hp := 100.0
var max_hp := 100.0
var power_dur_bonus := 0.0
var boost_speed_bonus := 0.0
var boost_dur_mult := 1.0
var is_alive := true
var is_falling := false
var crash_eliminated := false

var speed := 0.0
var boost_timer := 0.0
var hit_flash := 0.0
var wobble_timer := 0.0

var held_power: int = GameConfig.PowerType.NONE
var active_power: int = GameConfig.PowerType.NONE
var buff_timers: Dictionary = {}
var power_timer := 0.0
var tyre_jam_timer := 0.0
var punch_lock_timer := 0.0
var spawn_shield_timer := 2.8

var steer_input := Vector2.ZERO
var throttle_input := 0.0
var turn_axis := 0.0
var reverse_held := false
var punch_held := false
var knockback_vel := Vector3.ZERO
var last_attacker: Kart3D = null
var last_attack_time := -10.0

var body_idx := 0
var paint_idx := 1
var wheel_idx := 1
var glove_idx := 0
var trail_idx := 0

var _glove_ext := 0.0
var _glove_state := 0 # 0=idle, 1=extending, 2=retracting, 3=cooldown
var _glove_timer := 0.0
var _punch_charge := 0.0
var _active_punch_scale := 1.0
var _was_punch_held := false
var _punch_charge_armed := false
var _drive_vel := Vector3.ZERO
var _drive_vel_ready := false
var _drone_tick := 0.0
var _spin_tick := 0.0
var _gun_cooldown := 0.0
var _gun_shot_parity := false
var _ai_timer := 0.0
var _ai_punch_cd := 0.0
var _ai_target: Kart3D = null
var _ai_stuck_timer := 0.0
var _ai_unstuck_timer := 0.0
var _ai_unstuck_turn := 1.0
var _ai_unstuck_cd := 0.0
var _ai_throttle := 1.0
var _ai_orbit_accum := 0.0
var _ai_roam_target := Vector3.ZERO
var _ai_roam_timer := 0.0
var _ai_progress_timer := 0.0
var _ai_progress_pos := Vector3.ZERO
var _ai_crowd_timer := 0.0
var _ai_avoid_target: Kart3D = null
var _ai_avoid_timer := 0.0
var _ai_flank_sign := 1.0
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _skid_emit_timer := 0.0
var _up_kick_timer := 0.0
var _steep_stall_t := 0.0
var _steep_climb_t := 0.0
var _wall_fall_t := 0.0
var _prev_phys_y := 0.0
var _last_skid_pos := Vector3(99999.0, 0.0, 99999.0)
var _last_skid_rl := Vector3(99999.0, 0.0, 99999.0)
var _last_skid_rr := Vector3(99999.0, 0.0, 99999.0)
var _net_prev_yaw := 0.0
var _net_prev_speed := 0.0

var _body_root: Node3D
var _steer_fl: Node3D
var _steer_fr: Node3D
var _wheel_meshes: Array[Node3D] = []
var _nitro_flames: Array[Dictionary] = []
var _glove_pivot: Node3D
var _glove_mesh: Node3D
var _spring_coils: Array[MultiMeshInstance3D] = []
var _front_coil_ext := -999.0
var _spin_gloves: Array[Dictionary] = []
var _jcb_blade: Node3D
var _drone_node: Node3D
var _drone_missile: Node3D
var _drone_rotors: Array[Node3D] = []
var _drone_base_y := 2.95
var _drone_reload_timer := 0.0
var _machine_gun_node: Node3D
var _gun_barrels: Node3D
var _gun_muzzle: Marker3D
var _gun_top_y := 3.6
var _spin_ring: Node3D
var _iron_shield_mesh: MeshInstance3D
var _punch_block_ring: MeshInstance3D
var _spawn_halo: MeshInstance3D
var _hover_ring: MeshInstance3D
var _jam_ring: MeshInstance3D
var _lock_marker: MeshInstance3D
var _streak_aura: Node3D
var _leader_crown: Node3D
var _leader_crown_halo: MeshInstance3D
var _name_label: Label3D
var _hp_bar_bg: MeshInstance3D
var _hp_bar_fill: MeshInstance3D
var _headlight_mats: Array[StandardMaterial3D] = []
var _muscle_celebration: Node3D = null
var _hull_width := 3.45
var _hull_len := 4.8
var _steer_base_y := 0.72
var _ai_decision_cd := 0.0
var _ai_steer_cached := Vector2.ZERO
var _ai_sought_box := false
var _ground_ray_q: PhysicsRayQueryParameters3D = null
var _skid_ray_q: PhysicsRayQueryParameters3D = null
var _ai_ray_q: PhysicsRayQueryParameters3D = null
var _any_power_vis := false
var _nitro_vis_cd := 0.0
var _cached_glove_cfg: Dictionary = {}
var _cached_is_muscle := false
static var _shadow_proxy_mesh: BoxMesh = null
static var _cached_dark_mat: StandardMaterial3D = null
static var _cached_chrome_mat: StandardMaterial3D = null
static var _cached_coil_mesh: TorusMesh = null
static var _cached_hp_bg_mesh: QuadMesh = null
static var _cached_hp_fill_mesh: QuadMesh = null
static var _cached_hp_bg_mat: StandardMaterial3D = null
static var _cached_nitro_meshes: Dictionary = {}
const SPRING_COIL_COUNT := 7
static var _addon_mesh_cache: Dictionary = {}
static var _glove_decor_cache: Dictionary = {}
static var _cached_shield_mesh: SphereMesh = null
static var _cached_shield_mat: ShaderMaterial = null
static var _mg_palette_mats: Dictionary = {}


func _is_skatepark_arena() -> bool:
	if GameConfig.arena_index < 0 or GameConfig.arena_index >= GameConfig.ARENAS.size():
		return false
	return String(GameConfig.ARENAS[GameConfig.arena_index].get("id", "")) == "skatepark"


func _is_desert_arena() -> bool:
	if GameConfig.arena_index < 0 or GameConfig.arena_index >= GameConfig.ARENAS.size():
		return false
	return String(GameConfig.ARENAS[GameConfig.arena_index].get("id", "")) == "desert"


func _configure_floor_physics() -> void:
	var is_skate := _is_skatepark_arena()
	floor_max_angle = deg_to_rad(84.0 if is_skate else 52.0)
	floor_snap_length = (1.75 if is_player else 1.45) if is_skate else 0.85
	floor_constant_speed = is_skate
	floor_stop_on_slope = true
	wall_min_slide_angle = deg_to_rad(2.0)


func _ready() -> void:
	_rng.randomize()
	collision_layer = 2
	collision_mask = 3
	_configure_floor_physics()


func setup_kart(p_name: String, p_is_player: bool, p_roster: int, p_body: int, p_paint: int, p_wheel: int, p_glove: int, p_trail: int = 0, p_peer_id: int = 0, p_spd: int = -1, p_pnc: int = -1, p_trn: int = -1, p_max_hp: float = -1.0, p_power_bonus: float = -1.0, p_boost_spd: float = -1.0, p_boost_dur: float = -1.0) -> void:
	kart_name = p_name
	is_player = p_is_player
	_configure_floor_physics()
	roster_idx = p_roster
	peer_id = p_peer_id
	is_human_remote = false
	remote_controlled = false
	_net_initialized = false
	_rng.seed = int(Time.get_ticks_usec()) ^ (p_roster * 7919 + 13)
	_ai_flank_sign = -1.0 if (p_roster % 2 == 0) else 1.0
	_ai_timer = float(p_roster % 5) * 0.22
	_ai_punch_cd = float(p_roster % 4) * 0.18
	_ai_decision_cd = 0.0
	_ai_steer_cached = Vector2.ZERO
	_ai_sought_box = false
	_ai_roam_timer = 0.0
	_ai_progress_timer = 0.0
	_ai_progress_pos = Vector3.ZERO
	_ai_orbit_accum = 0.0
	_ai_crowd_timer = 0.0
	_ai_throttle = 1.0
	var diff_spec := GameConfig.get_difficulty_spec()
	var is_offline_bot := (not p_is_player and p_max_hp < 0.0)
	upg_speed = GameConfig.upg_speed if (p_spd < 0 and p_is_player) else (int(diff_spec["bot_spd"]) if (p_spd < 0 and is_offline_bot) else (1 if p_spd < 0 else p_spd))
	upg_punch = GameConfig.upg_punch if (p_pnc < 0 and p_is_player) else (int(diff_spec["bot_pnc"]) if (p_pnc < 0 and is_offline_bot) else (0 if p_pnc < 0 else p_pnc))
	upg_turn = GameConfig.upg_turn if (p_trn < 0 and p_is_player) else (int(diff_spec["bot_trn"]) if (p_trn < 0 and is_offline_bot) else (1 if p_trn < 0 else p_trn))
	body_idx = p_body
	paint_idx = p_paint
	wheel_idx = p_wheel
	glove_idx = p_glove
	trail_idx = p_trail
	max_hp = GameConfig.get_player_max_hp() if (p_max_hp < 0.0 and p_is_player) else (float(diff_spec["max_hp"]) if is_offline_bot else (100.0 if p_max_hp < 0.0 else p_max_hp))
	hp = max_hp
	power_dur_bonus = GameConfig.get_player_power_duration(0.0) if (p_power_bonus < 0.0 and p_is_player) else (0.0 if p_power_bonus < 0.0 else p_power_bonus)
	boost_speed_bonus = GameConfig.get_boost_speed_bonus() if (p_boost_spd < 0.0 and p_is_player) else (0.0 if p_boost_spd < 0.0 else p_boost_spd)
	boost_dur_mult = GameConfig.get_boost_duration_mult() if (p_boost_dur < 0.0 and p_is_player) else (1.0 if p_boost_dur < 0.0 else p_boost_dur)
	spawn_shield_timer = 2.8
	_drive_vel = Vector3.ZERO
	_drive_vel_ready = false
	_punch_charge_armed = false
	build_visuals()


func build_visuals() -> void:
	for c in get_children():
		if not (c is CollisionShape3D):
			remove_child(c)
			c.queue_free()
	_wheel_meshes.clear()
	_nitro_flames.clear()
	_spring_coils.clear()
	_front_coil_ext = -999.0
	_spin_gloves.clear()
	_headlight_mats.clear()
	_muscle_celebration = null
	_machine_gun_node = null
	_gun_barrels = null
	_gun_muzzle = null

	var chassis: Dictionary = GameConfig.CHASSIS[clampi(body_idx, 0, GameConfig.CHASSIS.size() - 1)]
	var paint: Dictionary = GameConfig.PAINTS[clampi(paint_idx, 0, GameConfig.PAINTS.size() - 1)]
	var wheel_cfg: Dictionary = GameConfig.WHEELS[clampi(wheel_idx, 0, GameConfig.WHEELS.size() - 1)]
	var glove_cfg: Dictionary = GameConfig.GLOVES[clampi(glove_idx, 0, GameConfig.GLOVES.size() - 1)]

	if _cached_dark_mat == null:
		_cached_dark_mat = StandardMaterial3D.new()
		_cached_dark_mat.albedo_color = Color("#0f172a")
		_cached_dark_mat.roughness = 0.72
	var dark_mat := _cached_dark_mat

	if _cached_chrome_mat == null:
		_cached_chrome_mat = StandardMaterial3D.new()
		_cached_chrome_mat.albedo_color = Color("#cbd5e1")
		_cached_chrome_mat.metallic = 0.85
		_cached_chrome_mat.roughness = 0.2
	var chrome_mat := _cached_chrome_mat

	_body_root = Node3D.new()
	add_child(_body_root)

	# Model is authored with Y-up, -Z forward in glTF/Godot. Root stays at ground.
	var hull_w: float = float(chassis["hull_width"])
	var hull_l: float = float(chassis["hull_len"])
	_hull_width = hull_w
	_hull_len = hull_l
	var model_idx: int = int(chassis.get("model_idx", body_idx))
	var is_muscle := model_idx == 9
	_steer_base_y = 0.608 if is_muscle else 0.72
	var trail_style: int = clampi(trail_idx, 0, GameConfig.TRAILS.size() - 1)
	if is_muscle:
		var muscle_body: Node3D = MUSCLE_MODEL.instantiate()
		muscle_body.rotation.y = PI
		muscle_body.scale = Vector3.ONE * 1.08
		_body_root.add_child(muscle_body)
		_setup_muscle_kart(muscle_body, paint, wheel_cfg, glove_cfg, dark_mat, chrome_mat, trail_style)
	else:
		var clamp_idx: int = clampi(model_idx, 0, 3)
		var body: Node3D = (CYBER_PILOT.BODY if body_idx == 1 else BODY_MODELS[clamp_idx]).instantiate()
		_body_root.add_child(body)
		_repaint_model(body, {
			"PaintPrimary": paint["primary"], "PaintSecondary": paint["secondary"],
			"PaintStripe": paint["stripe"], "PaintGlow": paint["glow"], "Headlight": paint["glow"]
		})
		_attach_chassis_kit(body, String(chassis.get("kit", "")), paint, dark_mat, chrome_mat)
		var ex_x: float = hull_w * 0.28
		var ex_z: float = [2.66, 2.71, 2.51, 2.81][clamp_idx]
		_build_nitro_plumes(ex_x, 0.55, ex_z, trail_style)

		var wx := hull_w * 0.54
		_steer_fl = Node3D.new()
		_steer_fl.position = Vector3(-wx, 0.72, -1.52)
		_body_root.add_child(_steer_fl)
		_steer_fr = Node3D.new()
		_steer_fr.position = Vector3(wx, 0.72, -1.52)
		_body_root.add_child(_steer_fr)

		var rl := Node3D.new()
		rl.position = Vector3(-wx, 0.72, 1.52)
		_body_root.add_child(rl)
		var rr := Node3D.new()
		rr.position = Vector3(wx, 0.72, 1.52)
		_body_root.add_child(rr)

		var rear_sc: float = float(wheel_cfg["rear_scale"])
		for idx in 4:
			var wp: Node3D = [_steer_fl, _steer_fr, rl, rr][idx]
			var w := _create_wheel_mesh(wheel_cfg, rear_sc if idx >= 2 else 1.0)
			_disable_shadows_recursive(w)
			wp.add_child(w)
			_wheel_meshes.append(w)

	if not is_player and not kart_name.is_empty():
		_disable_shadows_recursive(_body_root)
		if _shadow_proxy_mesh == null:
			_shadow_proxy_mesh = BoxMesh.new()
		var proxy := MeshInstance3D.new()
		proxy.name = "BotShadowProxy"
		proxy.mesh = _shadow_proxy_mesh
		proxy.scale = Vector3(hull_w * 0.88, 1.35, hull_l * 0.92)
		proxy.position = Vector3(0.0, 0.95, 0.0)
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_body_root.add_child(proxy)

	var collider := get_node("CollisionShape3D") as CollisionShape3D
	# Analytical capsule along Z gives C1-smooth ramp climbing and faster physics than a convex mesh.
	var cap := CapsuleShape3D.new()
	cap.radius = 1.00
	cap.height = maxf(2.6, hull_l)
	collider.shape = cap
	collider.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	collider.position.y = 1.02

	if CYBER_PILOT.presentation_enabled() and not kart_name.is_empty():
		_ground_contact = CYBER_PILOT.shadow_plane()
		add_child(_ground_contact)
		_ground_contact.top_level = true
	_previous_visual_speed = speed

	# Hidden locator ring node retained for compatibility checks; never rendered under kart
	if is_player and not kart_name.is_empty():
		_locator_ring = _make_torus(3.25, 3.55, 0.16, Color("#00e5ff"), 32, 8)
		_locator_ring.visible = false
		add_child(_locator_ring)
		_locator_pulse = _make_torus(3.55, 3.68, 0.18, Color("#ffffff"), 32, 8)
		_locator_pulse.visible = false
		add_child(_locator_pulse)

	# 3D Multi-Ring Chrome Spring & Boxing Glove on front (-Z is forward)
	_glove_pivot = Node3D.new()
	_glove_pivot.position = Vector3(0.0, 0.84, -3.25) if is_muscle else Vector3(0.0, 1.18, -hull_l * 0.52)
	if is_muscle:
		_glove_pivot.scale = Vector3.ONE * 1.18
	_body_root.add_child(_glove_pivot)

	var coil_mi := _create_spring_multimesh(chrome_mat)
	_glove_pivot.add_child(coil_mi)
	_spring_coils.append(coil_mi)

	_glove_mesh = Node3D.new()
	_glove_pivot.add_child(_glove_mesh)
	var glove_visual := _build_glove_visual(glove_cfg)
	_disable_shadows_recursive(glove_visual)
	_glove_mesh.add_child(glove_visual)
	_glove_mesh.position = Vector3(0, 0, -0.97)

	# Make sure glove config cached before _ensure_spin_gloves
	_cached_glove_cfg = glove_cfg
	_cached_is_muscle = is_muscle
	# 3 Additional Boxing Gloves (Back, Left, Right) shown during 360° Punch (lazy for match karts)
	if kart_name.is_empty():
		_ensure_spin_gloves()

	# Power-up Visual Attachments
	_jcb_blade = _build_bulldozer_blade(hull_w, hull_l, dark_mat)
	_disable_shadows_recursive(_jcb_blade)
	add_child(_jcb_blade)

	# Roof-mounted FPV Strike Drone carrying an attached RPG warhead
	_drone_node = FPV_DRONE_MODEL.instantiate()
	_drone_base_y = 3.95 if is_muscle else 3.35
	_drone_node.position = Vector3(0.0, _drone_base_y, 0.05)
	_drone_node.scale = Vector3.ONE * (2.02 if is_muscle else 1.86)
	_drone_node.visible = false
	_drone_missile = _drone_node.find_child("Missile", true, false) as Node3D
	_drone_rotors.clear()
	for r_idx in 4:
		var rn := _drone_node.find_child("Rotor%d" % r_idx, true, false) as Node3D
		if rn != null:
			_drone_rotors.append(rn)
	_disable_shadows_recursive(_drone_node)
	add_child(_drone_node)

	_spin_ring = Node3D.new()
	_spin_ring.visible = false
	_spin_ring.add_child(_make_torus(4.7, 5.25, 0.45, Color("#fde047"), 28, 8))
	_spin_ring.add_child(_make_torus(5.55, 5.95, 0.28, Color("#fb923c"), 28, 8))
	add_child(_spin_ring)

	# Electric-cyan hex energy dome covering the car
	if _cached_shield_mesh == null:
		_cached_shield_mesh = SphereMesh.new()
		_cached_shield_mesh.radius = 3.85
		_cached_shield_mesh.height = 6.8
		_cached_shield_mesh.radial_segments = 24
		_cached_shield_mesh.rings = 16
	if _cached_shield_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
uniform float floor_local_y = -1.22;
varying vec3 v_local;
float hex_dist(vec2 p) {
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 gv = (dot(a, a) < dot(b, b)) ? a : b;
	return max(abs(gv.x), dot(abs(gv), vec2(0.5, 0.8660254)));
}
void vertex() {
	v_local = VERTEX;
}
void fragment() {
	if (v_local.y < floor_local_y - 0.02) {
		discard;
	}
	vec3 dir = normalize(v_local);
	float u = (atan(dir.z, dir.x) / 6.2831853 + 0.5) * 18.0 + TIME * 0.22;
	float v = (asin(clamp(dir.y, -0.999, 0.999)) / 1.5707963) * 5.2;
	float hd = hex_dist(vec2(u, v));
	float hex_edge = smoothstep(0.425, 0.488, hd) * smoothstep(0.975, 0.80, dir.y);
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 1.9);
	float floor_band = smoothstep(floor_local_y + 0.10, floor_local_y, v_local.y);
	float shimmer = 0.88 + 0.12 * sin(v_local.y * 3.6 - TIME * 4.2);
	vec3 deep_blue = vec3(0.02, 0.46, 0.98);
	vec3 electric_cyan = vec3(0.14, 0.86, 1.0);
	vec3 crisp_rim = vec3(0.48, 0.92, 1.0);
	vec3 col = mix(deep_blue, electric_cyan, clamp(fresnel * 0.82 + hex_edge * 0.85, 0.0, 1.0));
	col = mix(col, crisp_rim, clamp(floor_band * 0.42 + fresnel * hex_edge * 0.55, 0.0, 1.0));
	float alpha = clamp((0.14 + fresnel * 0.46 + hex_edge * (0.28 + 0.36 * fresnel) + floor_band * 0.28) * shimmer, 0.0, 0.82);
	ALBEDO = col;
	ALPHA = alpha;
}"""
		_cached_shield_mat = ShaderMaterial.new()
		_cached_shield_mat.shader = sh
	_iron_shield_mesh = MeshInstance3D.new()
	_iron_shield_mesh.mesh = _cached_shield_mesh
	_iron_shield_mesh.position = Vector3(0.0, 1.38 if is_muscle else 1.18, 0.0)
	_iron_shield_mesh.scale = Vector3(1.16, 1.06, 1.44) if is_muscle else Vector3(1.05, 0.96, 1.32)
	_iron_shield_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_iron_shield_mesh.visible = false
	_iron_shield_mesh.material_override = _cached_shield_mat
	add_child(_iron_shield_mesh)

	_punch_block_ring = _make_torus(3.2, 3.65, 0.55, Color("#f43f5e"), 22, 8)
	_punch_block_ring.visible = false
	add_child(_punch_block_ring)

	# Roof-mounted Machine Gun turret (GLB turntable centered at base pivot, facing -Z)
	_machine_gun_node = Node3D.new()
	var mount_cfg := _get_minigun_mount(String(chassis.get("id", "sports")))
	_machine_gun_node.position = mount_cfg["pos"]
	_machine_gun_node.visible = false
	var gun_scale: float = float(mount_cfg["scale"])
	var gun_model := MINIGUN_MODEL.instantiate() as Node3D
	gun_model.rotation.y = PI
	gun_model.scale = Vector3.ONE * gun_scale
	# Original turret turntable base sits at (0.0, 0.8563, -1.3149) with barrel pointing +Z.
	gun_model.position = Vector3(0.0, -0.8563, -1.3149) * gun_scale
	_machine_gun_node.add_child(gun_model)
	_gun_barrels = gun_model.find_child("Barrel bone_03", true, false) as Node3D
	_gun_muzzle = Marker3D.new()
	_gun_muzzle.position = Vector3(0.0, 0.5721 * gun_scale, -2.2205 * gun_scale)
	_machine_gun_node.add_child(_gun_muzzle)
	_gun_top_y = _machine_gun_node.position.y + 0.98 * gun_scale
	_apply_minigun_palette(gun_model)
	_disable_shadows_recursive(_machine_gun_node)
	add_child(_machine_gun_node)

	# Spawn Halo, Pit Hover Ring, Tyre Jam Ring, Punch Lock Marker, Streak Aura, Leader Crown
	_spawn_halo = _make_torus(2.9, 3.25, 1.8, Color("#93c5fd"), 22, 8)
	_spawn_halo.visible = not kart_name.is_empty()
	add_child(_spawn_halo)

	_hover_ring = _make_torus(2.6, 3.1, 0.35, Color("#34d399"), 22, 8)
	_hover_ring.visible = false
	add_child(_hover_ring)

	_jam_ring = _make_torus(2.8, 3.3, 0.75, Color("#38bdf8"), 22, 8)
	_jam_ring.visible = false
	add_child(_jam_ring)

	_lock_marker = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.9, 0.9, 0.9)
	_lock_marker.mesh = lm
	_lock_marker.position = Vector3(0.0, 5.05 if is_muscle else 4.4, 0.0)
	_lock_marker.rotation_degrees = Vector3(45.0, 45.0, 0.0)
	_lock_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lock_marker.visible = false
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#f43f5e")
	lmat.emission_enabled = true
	lmat.emission = Color("#f43f5e")
	lmat.emission_energy_multiplier = 2.0
	_lock_marker.material_override = lmat
	add_child(_lock_marker)

	_streak_aura = Node3D.new()
	_streak_aura.visible = false
	_streak_aura.add_child(_make_torus(3.1, 3.4, 0.45, Color("#f97316"), 22, 8))
	_streak_aura.add_child(_make_torus(3.4, 3.7, 0.95, Color("#facc15"), 22, 8))
	add_child(_streak_aura)

	_leader_crown = _build_leader_crown()
	_leader_crown.scale = Vector3.ONE * 1.12
	_leader_crown.position = Vector3(0.0, 5.65 if is_muscle else 5.05, 0.0)
	_leader_crown.visible = false
	add_child(_leader_crown)

	# Nameplate (screen-space Hud3D marker displays crisp rival name + HP; node kept invisible to avoid 3D duplicate clutter)
	_name_label = Label3D.new()
	_name_label.text = kart_name
	_name_label.visible = false
	_name_label.position = Vector3(0.0, 4.75 if is_muscle else 4.1, 0.0)
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.font_size = 44
	_name_label.outline_size = 8
	_name_label.modulate = Color("#34d399") if is_player else Color.WHITE
	add_child(_name_label)

	_build_hp_bar()


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows_recursive(child)


func _make_torus(inner_r: float, outer_r: float, y_pos: float, col: Color, rings: int = 22, segs: int = 8) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = inner_r
	tor.outer_radius = outer_r
	tor.rings = rings
	tor.ring_segments = segs
	m.mesh = tor
	m.position = Vector3(0.0, y_pos, 0.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.7
	m.material_override = mat
	return m


func _build_bulldozer_blade(hull_w: float, hull_l: float, dark_mat: StandardMaterial3D) -> Node3D:
	var root := Node3D.new()
	root.visible = false
	var z_face := -hull_l * 0.84
	var blade_w := 7.6
	var blade_h := 2.05

	var dozer_yellow := StandardMaterial3D.new()
	dozer_yellow.albedo_color = Color("#f59e0b")
	dozer_yellow.metallic = 0.55
	dozer_yellow.roughness = 0.28

	var armor_steel := StandardMaterial3D.new()
	armor_steel.albedo_color = Color("#334155")
	armor_steel.metallic = 0.78
	armor_steel.roughness = 0.26

	var edge_steel := StandardMaterial3D.new()
	edge_steel.albedo_color = Color("#cbd5e1")
	edge_steel.metallic = 0.88
	edge_steel.roughness = 0.18

	var danger_glow := StandardMaterial3D.new()
	danger_glow.albedo_color = Color("#ff4500")
	danger_glow.emission_enabled = true
	danger_glow.emission = Color("#ff5500")
	danger_glow.emission_energy_multiplier = 1.65
	danger_glow.roughness = 0.25

	# Heavy angled main moldboard shield + top spill crest + bottom cutting lip
	var main_plate := _add_box(root, Vector3(0.0, 1.15, z_face), Vector3(blade_w, blade_h, 0.92), dozer_yellow)
	main_plate.rotation_degrees.x = -14.0
	var top_crest := _add_box(root, Vector3(0.0, 2.26, z_face + 0.14), Vector3(blade_w + 0.25, 0.34, 0.68), dark_mat)
	top_crest.rotation_degrees.x = -12.0
	_add_box(root, Vector3(0.0, 0.22, z_face - 0.34), Vector3(blade_w + 0.2, 0.34, 0.72), armor_steel)

	# Bold black steel hazard vertical/diagonal ribs across the shield face
	for rx: float in [-2.85, -1.42, 0.0, 1.42, 2.85]:
		var rib := _add_box(root, Vector3(rx, 1.18, z_face - 0.44), Vector3(0.28, blade_h * 0.88, 0.22), dark_mat)
		rib.rotation_degrees.x = -14.0

	# Glowing orange-crimson hazard lights along the upper crest so rivals see danger from afar
	for lx: float in [-3.1, -1.55, 0.0, 1.55, 3.1]:
		_add_box(root, Vector3(lx, 2.28, z_face - 0.18), Vector3(0.56, 0.20, 0.24), danger_glow)

	# Angled outer scoop wing blades flaring past both left & right wheels (total ~8.8m span)
	for side_sign: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side_sign * (blade_w * 0.5 + 0.38), 1.08, z_face - 0.42)
		wing.rotation_degrees = Vector3(-10.0, -side_sign * 34.0, 0.0)
		root.add_child(wing)
		_add_box(wing, Vector3.ZERO, Vector3(1.55, blade_h * 0.96, 0.54), dozer_yellow)
		_add_box(wing, Vector3(side_sign * 0.72, 0.0, -0.08), Vector3(0.26, blade_h * 1.02, 0.62), armor_steel)
		_add_box(wing, Vector3(0.0, blade_h * 0.48, -0.10), Vector3(1.58, 0.26, 0.64), dark_mat)

	# 7 long tapered steel ripper teeth / spikes with glowing hazard tips along bottom leading edge
	for sx: float in [-3.3, -2.2, -1.1, 0.0, 1.1, 2.2, 3.3]:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.03
		cone.bottom_radius = 0.31
		cone.height = 1.55
		cone.radial_segments = 6
		spike.mesh = cone
		spike.position = Vector3(sx, 0.44, z_face - 1.05)
		spike.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
		spike.material_override = edge_steel
		root.add_child(spike)

		var tip := MeshInstance3D.new()
		var tip_cone := CylinderMesh.new()
		tip_cone.top_radius = 0.018
		tip_cone.bottom_radius = 0.17
		tip_cone.height = 0.52
		tip_cone.radial_segments = 6
		tip.mesh = tip_cone
		tip.position = Vector3(sx, 0.48, z_face - 1.62)
		tip.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
		tip.material_override = danger_glow
		root.add_child(tip)

	# Heavy hydraulic push arms bolting the blade cleanly into the front chassis bumper
	var arm_len := absf(z_face + hull_l * 0.44) + 0.6
	for ax: float in [-maxf(1.35, hull_w * 0.44), maxf(1.35, hull_w * 0.44)]:
		_add_box(root, Vector3(ax, 0.72, z_face + arm_len * 0.5), Vector3(0.42, 0.42, arm_len), dark_mat)
		_add_box(root, Vector3(ax, 1.22, z_face + arm_len * 0.45), Vector3(0.28, 0.28, arm_len * 0.85), dozer_yellow)
	return root


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = mat
	parent.add_child(m)
	return m


func _attach_chassis_kit(body: Node3D, kit: String, paint: Dictionary, dark_mat: Material, chrome_mat: Material) -> void:
	if kit.is_empty():
		return
	var primary_mat := StandardMaterial3D.new()
	primary_mat.albedo_color = paint["primary"]
	primary_mat.metallic = 0.45
	primary_mat.roughness = 0.26

	var glow_col: Color = paint["glow"]
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = glow_col
	glow_mat.emission_enabled = true
	glow_mat.emission = glow_col
	glow_mat.emission_energy_multiplier = 2.0

	match kit:
		"aero":
			# Phantom GT: Swan-neck F1 carbon/neon rear GT wing + roof intake + front aero canards
			_add_box(body, Vector3(0.0, 2.34, 2.28), Vector3(3.28, 0.10, 0.62), dark_mat).rotation_degrees.x = -12.0
			_add_box(body, Vector3(0.0, 2.38, 2.48), Vector3(3.32, 0.06, 0.10), glow_mat)
			for sx: float in [-0.72, 0.72]:
				_add_box(body, Vector3(sx, 1.92, 2.18), Vector3(0.11, 0.85, 0.34), chrome_mat)
			for ex: float in [-1.64, 1.64]:
				_add_box(body, Vector3(ex, 2.33, 2.24), Vector3(0.08, 0.56, 0.76), primary_mat)
				_add_box(body, Vector3(ex, 2.33, 1.88), Vector3(0.10, 0.52, 0.08), glow_mat)
			# Roof twin air intake & front aero splitter/canards
			_add_box(body, Vector3(0.0, 2.06, 0.22), Vector3(0.84, 0.28, 1.08), dark_mat)
			_add_box(body, Vector3(0.0, 2.18, -0.26), Vector3(0.68, 0.10, 0.14), glow_mat)
			_add_box(body, Vector3(0.0, 0.43, -2.62), Vector3(3.15, 0.09, 0.42), dark_mat)
			for cx: float in [-1.58, 1.58]:
				_add_box(body, Vector3(cx, 0.64, -2.42), Vector3(0.28, 0.22, 0.52), glow_mat)
		"baja":
			# Solar Striker: Overhead rally LED light rack + rock sliders + desert whip & twin fins
			_add_box(body, Vector3(0.0, 2.36, -0.32), Vector3(2.15, 0.10, 0.24), chrome_mat)
			var rally_mat := StandardMaterial3D.new()
			rally_mat.albedo_color = Color("#fef08a")
			rally_mat.emission_enabled = true
			rally_mat.emission = Color("#fbbf24")
			rally_mat.emission_energy_multiplier = 2.6
			for lx: float in [-0.74, -0.25, 0.25, 0.74]:
				var lamp := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.16
				cm.bottom_radius = 0.16
				cm.height = 0.22
				lamp.mesh = cm
				lamp.position = Vector3(lx, 2.48, -0.36)
				lamp.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				lamp.material_override = dark_mat
				body.add_child(lamp)
				var lens := MeshInstance3D.new()
				var lsm := SphereMesh.new()
				lsm.radius = 0.13
				lsm.height = 0.26
				lens.mesh = lsm
				lens.position = Vector3(lx, 2.48, -0.46)
				lens.material_override = rally_mat
				body.add_child(lens)
			for sx: float in [-1.52, 1.52]:
				_add_box(body, Vector3(sx, 0.64, 0.0), Vector3(0.24, 0.16, 2.15), chrome_mat)
				_add_box(body, Vector3(sx * 0.68, 2.08, 1.66), Vector3(0.10, 0.44, 0.78), primary_mat).rotation_degrees.z = -16.0 * signf(sx)
			# Whip antenna with glowing beacon orb
			_add_box(body, Vector3(-1.12, 2.55, 1.92), Vector3(0.06, 1.65, 0.06), chrome_mat)
			var beacon := MeshInstance3D.new()
			var bsm := SphereMesh.new()
			bsm.radius = 0.16
			bsm.height = 0.32
			beacon.mesh = bsm
			beacon.position = Vector3(-1.12, 3.42, 1.92)
			beacon.material_override = glow_mat
			body.add_child(beacon)
		"horizon":
			# Apex Horizon: Twin chrome supercharger blowers + armored cyber fender flares + radar battle wing
			for bx: float in [-0.52, 0.52]:
				_add_box(body, Vector3(bx, 1.88, -1.24), Vector3(0.46, 0.42, 0.88), chrome_mat)
				_add_box(body, Vector3(bx, 1.96, -1.68), Vector3(0.36, 0.24, 0.10), glow_mat)
			for fx: float in [-1.84, 1.84]:
				_add_box(body, Vector3(fx, 1.02, 0.05), Vector3(0.26, 0.22, 2.35), dark_mat)
				_add_box(body, Vector3(fx * 1.04, 1.04, 0.05), Vector3(0.07, 0.10, 2.10), glow_mat)
			_add_box(body, Vector3(0.0, 2.74, 1.54), Vector3(2.86, 0.14, 0.56), primary_mat)
			for px: float in [-0.95, 0.95]:
				_add_box(body, Vector3(px, 2.48, 1.54), Vector3(0.14, 0.52, 0.34), dark_mat)
			_add_box(body, Vector3(0.0, 2.82, 1.78), Vector3(2.90, 0.08, 0.10), glow_mat)


func _local_xform_relative(root_ancestor: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != root_ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _setup_muscle_kart(muscle_body: Node3D, paint: Dictionary, wheel_cfg: Dictionary, glove_cfg: Dictionary, dark_mat: Material, chrome_mat: Material, trail_style: int) -> void:
	_disable_shadows_recursive(muscle_body)
	var prim_col: Color = paint["primary"]
	var stripe_col: Color = paint["stripe"]
	var visor_col: Color = paint["visor"]
	var glow_col: Color = paint["glow"]

	# Select exhaust pipe geometry matching the equipped trail style and anchor twin nitro plumes.
	var ex_names := ["Exhaust1", "Exhaust2", "Exhaust3"]
	for ei in ex_names.size():
		var en := muscle_body.find_child(ex_names[ei], true, false) as Node3D
		if en != null:
			en.visible = (ei == trail_style)
	var ex_pos: Vector3 = [
		Vector3(0.743, 0.607, 3.399),
		Vector3(0.715, 0.635, 3.444),
		Vector3(1.057, 1.594, 3.971),
	][clampi(trail_style, 0, 2)]
	_build_nitro_plumes(ex_pos.x, ex_pos.y, ex_pos.z, trail_style)

	# Toggle Celebration spoiler/flag rig dynamically so it showcases cleanly during Victory Celebrations.
	var celeb := muscle_body.find_child("Celebration", true, false) as Node3D
	if celeb != null:
		celeb.visible = false
		_muscle_celebration = celeb

	# Hide static GLB PunchArm so our full selectable boxing glove (Classic Red / Cyber Cyan / Iron Spike / Champ Gold) mounts cleanly on the nose port.
	var punch_arm := muscle_body.find_child("PunchArm", true, false) as MeshInstance3D
	if punch_arm != null:
		punch_arm.visible = false
	_add_box(_body_root, Vector3(0.0, 0.84, -3.04), Vector3(0.64, 0.34, 0.48), dark_mat)
	_add_box(_body_root, Vector3(0.0, 0.84, -3.24), Vector3(0.52, 0.38, 0.14), chrome_mat)
	# Apply modular material customization (chassis paint, stripes, rims, calipers, helmet, headlights).
	for mi_n in muscle_body.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if base == null:
				continue
			var mname := String(base.resource_name)
			var ovr := base.duplicate() as StandardMaterial3D
			match mname:
				"paint", "PaintPrimary":
					# Match SmokeTest's PaintPrimary lookup while coloring the actual GLB body & wing paint.
					base.resource_name = "PaintPrimary"
					ovr.resource_name = "PaintPrimary"
					ovr.albedo_color = prim_col
					ovr.metallic = 0.72
					ovr.roughness = 0.26
				"stripe":
					ovr.albedo_color = stripe_col
					ovr.metallic = 0.18
					ovr.roughness = 0.26
				"glass":
					# Glossy tinted automotive windshield & windows matching the rest of the kart fleet.
					ovr.albedo_color = Color("#153554")
					ovr.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					ovr.metallic = 0.44
					ovr.roughness = 0.08
					ovr.clearcoat = 1.0
					ovr.clearcoat_roughness = 0.06
				"lens":
					ovr.albedo_color = Color("#eef6ff")
					ovr.emission_enabled = false
					ovr.emission = glow_col
					ovr.emission_energy_multiplier = 0.0
					ovr.set_meta("base_albedo", ovr.albedo_color)
					ovr.set_meta("base_emission_enabled", false)
					ovr.set_meta("base_emission", glow_col)
					ovr.set_meta("base_energy", 0.0)
					_headlight_mats.append(ovr)
				"amber":
					ovr.albedo_color = glow_col
					ovr.emission_enabled = true
					ovr.emission = glow_col
					ovr.emission_energy_multiplier = 0.65
				"helmet":
					ovr.albedo_color = visor_col
					ovr.metallic = 0.35
					ovr.roughness = 0.22
				"leather":
					ovr.albedo_color = glove_cfg["color"]
					ovr.metallic = float(glove_cfg["metal"])
					ovr.roughness = float(glove_cfg["rough"])
					ovr.clearcoat = 0.35
					ovr.clearcoat_roughness = 0.18
					var gg: Color = glove_cfg["glow"]
					if gg != Color.BLACK:
						ovr.emission_enabled = true
						ovr.emission = gg
						ovr.emission_energy_multiplier = 1.35
				"number", "flag":
					ovr.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(s, ovr)

	# Mount equipped standard wheel geometry & addons cleanly inside Punch Muscle's wheel arches.
	_mount_custom_wheels(muscle_body, wheel_cfg, [
		{"node": "Wheel_FL", "front": true, "side": "fl", "radius": 0.608, "width_ratio": 0.84},
		{"node": "Wheel_FR", "front": true, "side": "fr", "radius": 0.608, "width_ratio": 0.84},
		{"node": "Wheel_RL", "front": false, "side": "rl", "radius": 0.686, "width_ratio": 0.92},
		{"node": "Wheel_RR", "front": false, "side": "rr", "radius": 0.686, "width_ratio": 0.92},
	])


func _mount_custom_wheels(body_node: Node3D, wheel_cfg: Dictionary, wheel_specs: Array) -> void:
	## Replace a custom GLB model's built-in wheels with the equipped fleet wheel & 3D addons at exact axle centers.
	var use_slick := String(wheel_cfg.get("base", wheel_cfg["id"])) == "slick"
	var base_r := 0.690 if use_slick else 0.765
	var rear_sc := float(wheel_cfg["rear_scale"])
	for spec in wheel_specs:
		var wn := body_node.find_child(String(spec["node"]), true, false) as Node3D
		if wn == null:
			continue
		var rel_xf := _local_xform_relative(_body_root, wn)
		wn.visible = false
		var is_front := bool(spec["front"])
		var r_base := float(spec["radius"])
		var extra_sc := 1.0 if is_front else rear_sc
		var sc := (r_base / base_r) * extra_sc
		var w_ratio := float(spec.get("width_ratio", 1.0))
		var wp := Node3D.new()
		wp.position = Vector3(rel_xf.origin.x, r_base * extra_sc, rel_xf.origin.z)
		_body_root.add_child(wp)
		if is_front:
			if String(spec["side"]) == "fl":
				_steer_fl = wp
				_steer_base_y = wp.position.y
			else:
				_steer_fr = wp
		var w := _create_wheel_mesh(wheel_cfg, sc, w_ratio)
		_disable_shadows_recursive(w)
		wp.add_child(w)
		_wheel_meshes.append(w)


func _create_wheel_mesh(cfg: Dictionary, sc: float, width_ratio: float = 1.0) -> Node3D:
	var pivot := Node3D.new()
	pivot.scale = Vector3(sc * width_ratio, sc, sc)
	var wid := String(cfg["id"])
	var use_slick := String(cfg.get("base", wid)) == "slick"
	var wheel_visual: Node3D = (SLICK_WHEEL if use_slick else (CYBER_PILOT.WHEEL if body_idx == 1 else OFFROAD_WHEEL)).instantiate()
	pivot.add_child(wheel_visual)
	var rim_col: Color = cfg["rim"]
	var is_neon := bool(cfg["neon"])
	var groove_col := rim_col.darkened(0.16) if wid in ["slick", "gold"] else Color("#233344")
	var metallic_val := 0.78 if wid == "gold" else (0.86 if wid == "slick" else -1.0)
	var rough_val := 0.20 if wid == "gold" else (0.18 if wid == "slick" else -1.0)
	_repaint_model(wheel_visual, {"Rim": rim_col, "RimGlow": rim_col}, is_neon, groove_col, metallic_val, rough_val, wid == "gold")
	var addon := String(cfg.get("addon", ""))
	if not addon.is_empty():
		_add_wheel_addon(pivot, addon, rim_col, is_neon)
	return pivot


func _add_wheel_addon(pivot: Node3D, addon: String, rim_col: Color, is_neon: bool) -> void:
	var cache_key := "%s|%s|%d" % [addon, rim_col.to_html(false), int(is_neon)]
	if not _addon_mesh_cache.has(cache_key):
		var addon_root := Node3D.new()
		var glow_mat := StandardMaterial3D.new()
		glow_mat.albedo_color = rim_col
		glow_mat.metallic = 0.55 if not is_neon else 0.25
		glow_mat.roughness = 0.22
		if is_neon:
			glow_mat.emission_enabled = true
			glow_mat.emission = rim_col
			glow_mat.emission_energy_multiplier = 2.2
		var chrome := _cached_chrome_mat
		if chrome == null:
			chrome = StandardMaterial3D.new()
			chrome.albedo_color = Color("#e2e8f0")
			chrome.metallic = 0.92
			chrome.roughness = 0.15

		for side_x: float in [-0.385, 0.385]:
			match addon:
				"volt":
					var tor := MeshInstance3D.new()
					var tm := TorusMesh.new()
					tm.inner_radius = 0.34
					tm.outer_radius = 0.42
					tm.rings = 14
					tm.ring_segments = 6
					tor.mesh = tm
					tor.position = Vector3(side_x, 0.0, 0.0)
					tor.rotation_degrees = Vector3(0.0, 0.0, 90.0)
					tor.material_override = glow_mat
					addon_root.add_child(tor)
					for s in 6:
						var a := float(s) * TAU / 6.0
						var blade := MeshInstance3D.new()
						var bm := BoxMesh.new()
						bm.size = Vector3(0.04, 0.34, 0.065)
						blade.mesh = bm
						blade.position = Vector3(side_x, sin(a) * 0.19, cos(a) * 0.19)
						blade.rotation.x = a
						blade.material_override = glow_mat
						addon_root.add_child(blade)
				"inferno":
					var hub := MeshInstance3D.new()
					var htm := TorusMesh.new()
					htm.inner_radius = 0.16
					htm.outer_radius = 0.24
					htm.rings = 12
					htm.ring_segments = 6
					hub.mesh = htm
					hub.position = Vector3(side_x, 0.0, 0.0)
					hub.rotation_degrees = Vector3(0.0, 0.0, 90.0)
					hub.material_override = glow_mat
					addon_root.add_child(hub)
					for s in 8:
						var a := float(s) * TAU / 8.0
						var fin := MeshInstance3D.new()
						var fm := BoxMesh.new()
						fm.size = Vector3(0.05, 0.28, 0.085)
						fin.mesh = fm
						fin.position = Vector3(side_x, sin(a) * 0.26, cos(a) * 0.26)
						fin.rotation.x = a + 0.42
						fin.material_override = glow_mat if s % 2 == 0 else chrome
						addon_root.add_child(fin)
				"plasma":
					for rads in [[0.20, 0.26], [0.36, 0.42]]:
						var ring := MeshInstance3D.new()
						var rm := TorusMesh.new()
						rm.inner_radius = float(rads[0])
						rm.outer_radius = float(rads[1])
						rm.rings = 14
						rm.ring_segments = 6
						ring.mesh = rm
						ring.position = Vector3(side_x, 0.0, 0.0)
						ring.rotation_degrees = Vector3(0.0, 0.0, 90.0)
						ring.material_override = glow_mat
						addon_root.add_child(ring)
					var cap := MeshInstance3D.new()
					var cs := SphereMesh.new()
					cs.radius = 0.13
					cs.height = 0.26
					cs.radial_segments = 8
					cs.rings = 4
					cap.mesh = cs
					cap.position = Vector3(side_x, 0.0, 0.0)
					cap.material_override = chrome
					addon_root.add_child(cap)
				"spike":
					var cone_m := MeshInstance3D.new()
					var cm := CylinderMesh.new()
					cm.top_radius = 0.015
					cm.bottom_radius = 0.15
					cm.height = 0.28
					cm.radial_segments = 6
					cone_m.mesh = cm
					cone_m.position = Vector3(side_x + signf(side_x) * 0.11, 0.0, 0.0)
					cone_m.rotation_degrees = Vector3(0.0, 0.0, -90.0 if side_x > 0.0 else 90.0)
					cone_m.material_override = chrome
					addon_root.add_child(cone_m)
					for s in 8:
						var a := float(s) * TAU / 8.0
						var stud := MeshInstance3D.new()
						var sm := SphereMesh.new()
						sm.radius = 0.045
						sm.height = 0.09
						sm.radial_segments = 6
						sm.rings = 3
						stud.mesh = sm
						stud.position = Vector3(side_x, sin(a) * 0.37, cos(a) * 0.37)
						stud.material_override = chrome
						addon_root.add_child(stud)
		_addon_mesh_cache[cache_key] = _bake_node_meshes(addon_root)

	var merged_mi := MeshInstance3D.new()
	merged_mi.mesh = _addon_mesh_cache[cache_key]
	merged_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(merged_mi)


func _repaint_model(node: Node, palette: Dictionary, neon_rim: bool = true, groove_col: Color = Color("#233344"), rim_metal: float = -1.0, rim_rough: float = -1.0, warm_gold_sheen: bool = false) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				var base := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if base == null:
					continue
				var key := base.resource_name
				if palette.has(key):
					var mat := base.duplicate() as StandardMaterial3D
					mat.albedo_color = palette[key]
					if (key == "Rim" or key == "RimGlow") and rim_metal >= 0.0:
						mat.metallic = rim_metal
						mat.roughness = rim_rough
					if mat.emission_enabled:
						mat.emission = palette[key]
					if key == "RimGlow" and not neon_rim:
						if warm_gold_sheen:
							mat.emission_enabled = true
							mat.emission = Color("#c87d08")
							mat.emission_energy_multiplier = 0.28
							mat.albedo_color = palette[key]
						else:
							mat.emission_enabled = false
							mat.albedo_color = groove_col
					if key == "Headlight":
						mat.set_meta("base_albedo", mat.albedo_color)
						mat.set_meta("base_emission_enabled", mat.emission_enabled)
						mat.set_meta("base_emission", mat.emission)
						mat.set_meta("base_energy", mat.emission_energy_multiplier)
						_headlight_mats.append(mat)
					mi.set_surface_override_material(i, mat)
	for child in node.get_children():
		_repaint_model(child, palette, neon_rim, groove_col, rim_metal, rim_rough, warm_gold_sheen)


func _make_glove_mat(col: Color, metal: float, rough: float, coat: float = 0.35, glow: Color = Color.BLACK, glow_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = rough
	mat.clearcoat = coat
	mat.clearcoat_roughness = 0.18
	if glow_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = glow_energy
	return mat


func _orient_to_normal(node: Node3D, pos: Vector3, normal: Vector3, top_hint: Vector3 = Vector3.FORWARD) -> void:
	var up := normal.normalized()
	var projected := top_hint - up * up.dot(top_hint)
	if projected.length_squared() < 0.001:
		var alt := Vector3.RIGHT if absf(up.z) > 0.8 else Vector3.FORWARD
		projected = alt - up * up.dot(alt)
	var fwd := -projected.normalized()
	var right := up.cross(fwd).normalized()
	node.position = pos
	node.transform.basis = Basis(right, up, fwd)


func _add_glove_torus(parent: Node3D, z_pos: float, inner_r: float, outer_r: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = inner_r
	tor.outer_radius = outer_r
	tor.rings = 16
	tor.ring_segments = 6
	m.mesh = tor
	m.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	m.position = Vector3(0.0, 0.0, z_pos)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = mat
	parent.add_child(m)


func _add_cuff_ribs(parent: Node3D, rib_mat: Material, count: int = 8) -> void:
	for k in count:
		var a := float(k) * TAU / float(count)
		var rib := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.055, 0.045, 0.28)
		rib.mesh = bm
		rib.position = Vector3(cos(a) * 0.548, sin(a) * 0.548, 0.54)
		rib.rotation.z = a + PI * 0.5
		rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rib.material_override = rib_mat
		parent.add_child(rib)


func _build_nitro_plumes(ex_x: float, ex_y: float, ex_z: float, style: int) -> void:
	var plume_len: float = [2.35, 2.15, 2.22][style]
	var peak_r: float = [0.27, 0.33, 0.30][style]

	var core_mat := ShaderMaterial.new()
	core_mat.shader = NITRO_SHADER
	core_mat.set_shader_parameter("trail_style", float(style))
	core_mat.set_shader_parameter("boost_amount", 0.45)
	core_mat.set_shader_parameter("speed_factor", 1.0)
	core_mat.render_priority = 0

	var shell_mat := ShaderMaterial.new()
	shell_mat.shader = NITRO_SHADER
	shell_mat.set_shader_parameter("trail_style", float(style))
	shell_mat.set_shader_parameter("boost_amount", 0.45)
	shell_mat.set_shader_parameter("speed_factor", 1.0)
	shell_mat.render_priority = 1

	var fins_mat := ShaderMaterial.new()
	fins_mat.shader = NITRO_SHADER
	fins_mat.set_shader_parameter("trail_style", float(style))
	fins_mat.set_shader_parameter("boost_amount", 0.45)
	fins_mat.set_shader_parameter("speed_factor", 1.0)
	fins_mat.render_priority = 2

	if not _cached_nitro_meshes.has(style):
		var cm := _build_teardrop_mesh(0.62, 0.145, 0.095, 0.22, 8, 8, 0.0, style)
		var sm := _build_teardrop_mesh(plume_len * 0.92, peak_r * 0.88, 0.115, 0.16, 12, 12, 0.5, style)
		var fm := _build_flame_fins_mesh(plume_len, peak_r, style)
		var am := StandardMaterial3D.new()
		am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		am.cull_mode = BaseMaterial3D.CULL_DISABLED
		am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		am.vertex_color_use_as_albedo = true
		am.no_depth_test = false
		am.render_priority = 3
		if style == 0:
			am.albedo_color = Color(0.55, 0.97, 1.0, 1.0)
		elif style == 1:
			am.albedo_color = Color(1.0, 0.72, 0.22, 1.0)
		else:
			am.albedo_color = Color(0.88, 0.52, 1.0, 1.0)
		var st_m := _build_streak_shard_mesh(style)
		_cached_nitro_meshes[style] = [cm, sm, fm, am, st_m]
	var cached: Array = _cached_nitro_meshes[style]
	var accent_mat: StandardMaterial3D = cached[3]
	var layer_meshes: Array[Mesh] = [cached[0], cached[1], cached[2]]
	var layer_mats: Array[ShaderMaterial] = [core_mat, shell_mat, fins_mat]
	var streak_mesh: Mesh = cached[4]

	for side in [-1.0, 1.0]:
		var root := Node3D.new()
		root.position = Vector3(side * ex_x, ex_y, ex_z)
		_body_root.add_child(root)

		for li in 3:
			var mi := MeshInstance3D.new()
			mi.mesh = layer_meshes[li]
			mi.material_override = layer_mats[li]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)

		var accents: Array[Dictionary] = []
		var count := (4 if style == 0 else 5) if (is_player or kart_name.is_empty()) else 2
		for s in count:
			var smi := MeshInstance3D.new()
			smi.mesh = streak_mesh
			smi.material_override = accent_mat
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ang := float(s) * TAU / float(count) + (0.3 if side > 0.0 else 0.0)
			smi.rotation.z = ang
			root.add_child(smi)
			accents.append({"node": smi, "phase": float(s) / float(count) + (0.2 if side > 0.0 else 0.0), "base_angle": ang})

		_nitro_flames.append({
			"root": root,
			"mats": [core_mat, shell_mat, fins_mat],
			"accents": accents,
			"style": style,
			"len": plume_len,
			"phase": 0.0 if side < 0.0 else 1.7,
		})
	_update_nitro_visuals(kart_name.is_empty())


func _flame_radius_at(u: float, peak_r: float, mouth_r: float, peak_u: float, style: int, p_seed: float) -> float:
	if u <= peak_u:
		var t_in := clampf(u / maxf(0.01, peak_u), 0.0, 1.0)
		var ease := sin(t_in * PI * 0.5)
		return lerpf(mouth_r, peak_r, ease)
	var t_out := clampf((u - peak_u) / maxf(0.01, 1.0 - peak_u), 0.0, 1.0)
	var exp_p := 1.15 if style == 0 else (0.96 if style == 1 else 1.06)
	var base := peak_r * pow(maxf(0.0, 1.0 - t_out), exp_p)
	if p_seed >= 0.0:
		var freq := 14.0 if style == 0 else (18.0 if style == 1 else 15.0)
		var amp := 0.09 if style == 0 else (0.18 if style == 1 else 0.11)
		base *= (1.0 + amp * sin(t_out * freq + p_seed * TAU))
	return maxf(0.002, base)


func _push_flame_vtx(st: SurfaceTool, col: Color, nrm: Vector3, uv: Vector2, pos: Vector3) -> void:
	st.set_color(col)
	st.set_normal(nrm)
	st.set_uv(uv)
	st.add_vertex(pos)


func _build_teardrop_mesh(length: float, peak_r: float, mouth_r: float, peak_u: float, rings: int, radial: int, layer_role: float, style: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vtx_col := Color(0.25 if layer_role < 0.25 else 0.65, layer_role, 0.0, 1.0)
	var ring_verts: Array[Array] = []
	var ring_norms: Array[Array] = []
	var ring_uvs: Array[Array] = []
	for i in rings + 1:
		var u := float(i) / float(rings)
		var z := lerpf(-0.025, length, u)
		var r: float = 0.01 if i == rings else _flame_radius_at(u, peak_r, mouth_r, peak_u, style, -1.0)
		var pts: Array[Vector3] = []
		var nrms: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for j in radial + 1:
			var a := float(j) * TAU / float(radial)
			var w_mod := 1.0
			if layer_role >= 0.25 and style > 0 and i > 1 and i < rings:
				w_mod = 1.0 + 0.10 * sin(a * 5.0 + u * 9.0)
			var rad := r * w_mod
			pts.append(Vector3(cos(a) * rad, sin(a) * rad, z))
			var nrm := Vector3(cos(a), sin(a), 0.22 if u > peak_u else -0.35).normalized()
			nrms.append(nrm)
			uvs.append(Vector2(u, float(j) / float(radial)))
		ring_verts.append(pts)
		ring_norms.append(nrms)
		ring_uvs.append(uvs)

	for i in rings:
		for j in radial:
			var a_v: Vector3 = ring_verts[i][j]
			var b_v: Vector3 = ring_verts[i + 1][j]
			var c_v: Vector3 = ring_verts[i + 1][j + 1]
			var d_v: Vector3 = ring_verts[i][j + 1]
			var a_n: Vector3 = ring_norms[i][j]
			var b_n: Vector3 = ring_norms[i + 1][j]
			var c_n: Vector3 = ring_norms[i + 1][j + 1]
			var d_n: Vector3 = ring_norms[i][j + 1]
			var a_uv: Vector2 = ring_uvs[i][j]
			var b_uv: Vector2 = ring_uvs[i + 1][j]
			var c_uv: Vector2 = ring_uvs[i + 1][j + 1]
			var d_uv: Vector2 = ring_uvs[i][j + 1]
			_push_flame_vtx(st, vtx_col, a_n, a_uv, a_v)
			_push_flame_vtx(st, vtx_col, b_n, b_uv, b_v)
			_push_flame_vtx(st, vtx_col, c_n, c_uv, c_v)
			_push_flame_vtx(st, vtx_col, a_n, a_uv, a_v)
			_push_flame_vtx(st, vtx_col, c_n, c_uv, c_v)
			_push_flame_vtx(st, vtx_col, d_n, d_uv, d_v)
	return st.commit()


func _build_flame_fins_mesh(length: float, peak_r: float, style: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 12
	var fin_count := 6
	for k in fin_count:
		var ang := float(k) * PI / float(fin_count)
		var dir := Vector3(cos(ang), sin(ang), 0.0)
		var nrm := Vector3(-sin(ang), cos(ang), 0.0)
		var seed := float(k) / float(fin_count) + 0.08
		var col := Color(seed, 1.0, 0.0, 1.0)
		var p_l: Array[Vector3] = []
		var p_m: Array[Vector3] = []
		var p_r: Array[Vector3] = []
		var uv_e: Array[Vector2] = []
		var uv_m: Array[Vector2] = []
		for i in segs + 1:
			var u := float(i) / float(segs)
			var z := lerpf(-0.02, length, u)
			var w: float = 0.002 if i == segs else _flame_radius_at(u, peak_r, 0.12, 0.16, style, seed)
			p_l.append(-dir * w + Vector3(0.0, 0.0, z))
			p_m.append(Vector3(0.0, 0.0, z))
			p_r.append(dir * w + Vector3(0.0, 0.0, z))
			uv_e.append(Vector2(u, 1.0))
			uv_m.append(Vector2(u, 0.0))
		for i in segs:
			_push_flame_vtx(st, col, nrm, uv_e[i], p_l[i])
			_push_flame_vtx(st, col, nrm, uv_e[i + 1], p_l[i + 1])
			_push_flame_vtx(st, col, nrm, uv_m[i + 1], p_m[i + 1])
			_push_flame_vtx(st, col, nrm, uv_e[i], p_l[i])
			_push_flame_vtx(st, col, nrm, uv_m[i + 1], p_m[i + 1])
			_push_flame_vtx(st, col, nrm, uv_m[i], p_m[i])
			_push_flame_vtx(st, col, nrm, uv_m[i], p_m[i])
			_push_flame_vtx(st, col, nrm, uv_m[i + 1], p_m[i + 1])
			_push_flame_vtx(st, col, nrm, uv_e[i + 1], p_r[i + 1])
			_push_flame_vtx(st, col, nrm, uv_m[i], p_m[i])
			_push_flame_vtx(st, col, nrm, uv_e[i + 1], p_r[i + 1])
			_push_flame_vtx(st, col, nrm, uv_e[i], p_r[i])
	return st.commit()


func _build_streak_shard_mesh(style: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := 0.032 if style == 0 else (0.055 if style == 1 else 0.035)
	var len_s := 0.56 if style == 0 else (0.34 if style == 1 else 0.50)
	var head := Vector3(0.0, 0.0, -len_s * 0.25)
	var mid_l := Vector3(-half_w, 0.0, len_s * 0.18)
	var mid_r := Vector3(half_w, 0.0, len_s * 0.18)
	var mid_u := Vector3(0.0, half_w, len_s * 0.18)
	var mid_d := Vector3(0.0, -half_w, len_s * 0.18)
	var tail := Vector3(0.0, 0.0, len_s)
	var c_hot := Color(1.0, 0.94, 1.0, 0.95) if style == 2 else Color(1.0, 1.0, 1.0, 0.95)
	var c_tail := Color(1.0, 0.7, 0.4, 0.0) if style == 1 else (Color(0.58, 0.14, 1.0, 0.0) if style == 2 else Color(0.25, 0.85, 1.0, 0.0))
	var pairs_a: Array[Vector3] = [mid_l, mid_d]
	var pairs_b: Array[Vector3] = [mid_r, mid_u]
	var pairs_n: Array[Vector3] = [Vector3.UP, Vector3.RIGHT]
	for pi in 2:
		var p_a: Vector3 = pairs_a[pi]
		var p_b: Vector3 = pairs_b[pi]
		var n: Vector3 = pairs_n[pi]
		_push_flame_vtx(st, c_hot, n, Vector2.ZERO, head)
		_push_flame_vtx(st, c_hot, n, Vector2.ZERO, p_a)
		_push_flame_vtx(st, c_hot, n, Vector2.ZERO, p_b)
		_push_flame_vtx(st, c_hot, n, Vector2.ZERO, p_a)
		_push_flame_vtx(st, c_tail, n, Vector2.ONE, tail)
		_push_flame_vtx(st, c_hot, n, Vector2.ZERO, p_b)
	return st.commit()


func update_nitro_preview(delta: float) -> void:
	_time += delta
	_update_nitro_visuals(true)


func _get_coil_ring_mesh() -> TorusMesh:
	if _cached_coil_mesh == null:
		_cached_coil_mesh = TorusMesh.new()
		_cached_coil_mesh.inner_radius = 0.24
		_cached_coil_mesh.outer_radius = 0.38
		_cached_coil_mesh.rings = 14
		_cached_coil_mesh.ring_segments = 6
	return _cached_coil_mesh


func _create_spring_multimesh(chrome_mat: StandardMaterial3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = SPRING_COIL_COUNT
	mm.mesh = _get_coil_ring_mesh()
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.custom_aabb = AABB(Vector3(-0.6, -0.6, -7.2), Vector3(1.2, 1.2, 7.5))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.material_override = chrome_mat
	_update_spring_multimesh(mmi, 0.0)
	return mmi


static func _update_spring_multimesh(mmi: MultiMeshInstance3D, ext: float) -> void:
	var mm := mmi.multimesh
	if mm == null:
		return
	var b_rot := Basis(Vector3.RIGHT, PI * 0.5)
	var span := 0.68 + ext
	for i in mm.instance_count:
		var frac := float(i + 1) / float(mm.instance_count + 1)
		mm.set_instance_transform(i, Transform3D(b_rot, Vector3(0.0, 0.0, -0.12 - span * frac)))


static func _bake_node_meshes(src_root: Node3D) -> ArrayMesh:
	var groups: Dictionary = {}
	var mats_ordered: Array[Material] = []
	var stack: Array[Node] = [src_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var xf := Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != src_root:
				if cur is Node3D:
					xf = (cur as Node3D).transform * xf
				cur = cur.get_parent()
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.get_active_material(s)
				var key: String = str(m.get_instance_id()) if m != null else "default"
				if not groups.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					groups[key] = st
					mats_ordered.append(m)
				(groups[key] as SurfaceTool).append_from(mi.mesh, s, xf)
	var am := ArrayMesh.new()
	var idx := 0
	for key in groups.keys():
		var mesh_part := (groups[key] as SurfaceTool).commit()
		if mesh_part != null and mesh_part.get_surface_count() > 0:
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh_part.surface_get_arrays(0))
			if mats_ordered[idx] != null:
				am.surface_set_material(am.get_surface_count() - 1, mats_ordered[idx])
		idx += 1
	src_root.free()
	return am


func _ensure_spin_gloves() -> void:
	if not _spin_gloves.is_empty() or not is_instance_valid(_body_root):
		return
	var chrome_mat := _cached_chrome_mat
	var glove_cfg: Dictionary = _cached_glove_cfg if not _cached_glove_cfg.is_empty() else GameConfig.GLOVES[clampi(glove_idx, 0, GameConfig.GLOVES.size() - 1)]
	var side_y := 1.00 if _cached_is_muscle else 1.18
	var rear_y := 1.22 if _cached_is_muscle else side_y
	var side_x := 2.35 if _cached_is_muscle else _hull_width * 0.54
	var side_mounts := [
		{"pos": Vector3(0.0, rear_y, 3.46 if _cached_is_muscle else _hull_len * 0.54), "yaw": PI},
		{"pos": Vector3(-side_x, side_y, 0.0), "yaw": PI * 0.5},
		{"pos": Vector3(side_x, side_y, 0.0), "yaw": -PI * 0.5},
	]
	for sm in side_mounts:
		var spivot := Node3D.new()
		spivot.position = sm["pos"]
		spivot.rotation.y = float(sm["yaw"])
		if _cached_is_muscle:
			spivot.scale = Vector3.ONE * 1.14
		spivot.visible = false
		_body_root.add_child(spivot)
		var scoil := _create_spring_multimesh(chrome_mat)
		spivot.add_child(scoil)
		var sglove := Node3D.new()
		spivot.add_child(sglove)
		var svis := _build_glove_visual(glove_cfg)
		_disable_shadows_recursive(svis)
		sglove.add_child(svis)
		sglove.position = Vector3(0, 0, -0.97)
		_spin_gloves.append({"pivot": spivot, "glove": sglove, "coil_mmi": scoil, "last_ext": -999.0})


func prepare_for_victory_celebration() -> void:
	_ensure_spin_gloves()
	set_physics_process(false)
	input_enabled = false
	is_falling = false
	is_alive = true
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	_drive_vel = Vector3.ZERO
	_drive_vel_ready = false
	speed = 0.0
	scale = Vector3.ONE
	spawn_shield_timer = 0.0
	tyre_jam_timer = 0.0
	punch_lock_timer = 0.0
	wobble_timer = 0.0
	hit_flash = 0.0
	boost_timer = 0.0
	_punch_charge = 0.0
	_was_punch_held = false
	_punch_charge_armed = false
	_glove_state = 0
	_glove_ext = 0.0
	_active_punch_scale = 1.0
	held_power = GameConfig.PowerType.NONE
	active_power = GameConfig.PowerType.NONE
	power_timer = 0.0
	_drone_reload_timer = 0.0
	if is_instance_valid(_drone_missile):
		_drone_missile.visible = true
	buff_timers.clear()
	_update_buff_meshes()
	for sg in _spin_gloves:
		var spivot: Node3D = sg["pivot"]
		if is_instance_valid(spivot):
			spivot.visible = false
	for node in [_hp_bar_bg, _hp_bar_fill, _name_label, _locator_ring, _locator_pulse, _spawn_halo, _hover_ring, _jam_ring, _lock_marker, _streak_aura, _leader_crown, _iron_shield_mesh, _punch_block_ring, _machine_gun_node, _jcb_blade, _drone_node, _spin_ring]:
		if is_instance_valid(node):
			node.visible = false
	if is_instance_valid(_body_root):
		_body_root.position = Vector3.ZERO
		_body_root.rotation = Vector3.ZERO
	if is_instance_valid(_glove_pivot):
		_glove_pivot.rotation = Vector3.ZERO
	if is_instance_valid(_muscle_celebration):
		_muscle_celebration.visible = false
	_apply_glove_visual_pose()
	_update_nitro_visuals(true)


func set_celebration_pose(body_y_off: float, body_pitch: float, body_roll: float, fl_lift: float, fr_lift: float, steer_angle: float, rear_spin_delta: float, front_spin_delta: float, glove_pitch: float, glove_yaw: float, glove_ext: float, headlight_energy: float, nitro_boost: float, delta: float = 0.0, body_yaw_off: float = 0.0, spin_gloves_on: bool = false, spin_glove_scale: float = -1.0) -> void:
	_time += delta
	if is_instance_valid(_body_root):
		_body_root.position.y = body_y_off
		_body_root.rotation = Vector3(body_pitch, body_yaw_off, body_roll)
	if is_instance_valid(_steer_fl):
		_steer_fl.position.y = _steer_base_y + fl_lift
		_steer_fl.rotation.y = steer_angle
	if is_instance_valid(_steer_fr):
		_steer_fr.position.y = _steer_base_y + fr_lift
		_steer_fr.rotation.y = steer_angle
	for idx in _wheel_meshes.size():
		var w: Node3D = _wheel_meshes[idx]
		if is_instance_valid(w):
			var d_rot := front_spin_delta if idx < 2 else rear_spin_delta
			w.rotation.x -= d_rot
	if is_instance_valid(_glove_pivot):
		_glove_pivot.rotation.x = glove_pitch
		_glove_pivot.rotation.y = glove_yaw
	if is_instance_valid(_muscle_celebration):
		_muscle_celebration.visible = true
	for sg in _spin_gloves:
		var spivot: Node3D = sg["pivot"]
		if is_instance_valid(spivot):
			spivot.visible = spin_gloves_on
	if spin_gloves_on and _spin_gloves.is_empty():
		_ensure_spin_gloves()
		for sg in _spin_gloves:
			var spivot: Node3D = sg["pivot"]
			if is_instance_valid(spivot):
				spivot.visible = true
	if is_instance_valid(_spin_ring):
		_spin_ring.visible = spin_gloves_on
		if spin_gloves_on:
			_spin_ring.rotation.y += delta * 5.2
	_glove_ext = glove_ext
	_glove_state = 0
	_punch_charge = 0.0
	_active_punch_scale = spin_glove_scale if spin_glove_scale > 0.0 else 1.0
	_apply_glove_visual_pose(spin_glove_scale)
	for mat in _headlight_mats:
		if not is_instance_valid(mat):
			continue
		if headlight_energy > 0.05:
			mat.albedo_color = Color("#fffbeb")
			mat.emission_enabled = true
			mat.emission = Color("#fef08a")
			mat.emission_energy_multiplier = headlight_energy
		else:
			mat.albedo_color = mat.get_meta("base_albedo", Color.WHITE)
			mat.emission_enabled = bool(mat.get_meta("base_emission_enabled", false))
			mat.emission = mat.get_meta("base_emission", Color.BLACK)
			mat.emission_energy_multiplier = float(mat.get_meta("base_energy", 1.0))
	boost_timer = nitro_boost
	speed = 24.0 if nitro_boost > 0.0 else 6.0
	_update_nitro_visuals(nitro_boost <= 0.0)


func get_celebration_glove_tip_world() -> Vector3:
	if is_instance_valid(_glove_mesh):
		return _glove_mesh.global_position
	return global_position + (-global_transform.basis.z) * 3.2 + Vector3(0.0, 1.8, 0.0)


func get_celebration_bounds_extent() -> Vector3:
	return Vector3(_hull_width + 0.9, 2.9, _hull_len + 2.2)


func _update_nitro_visuals(preview_mode: bool = false, step_accents: bool = true) -> void:
	if _nitro_flames.is_empty():
		return
	var spd := maxf(Vector2(velocity.x, velocity.z).length(), absf(speed))
	var boosting := boost_timer > 0.0
	var hidden := not preview_mode and (not is_alive or is_falling)
	var reverse := not preview_mode and speed < -1.0

	var len_scale := 1.0
	var rad_scale := 1.0
	var boost_param := 0.45
	var spd_param := 0.85

	if preview_mode:
		len_scale = 1.04
		rad_scale = 1.0
		boost_param = 0.56
		spd_param = 0.92
	elif reverse:
		len_scale = 0.25
		rad_scale = 0.58
		boost_param = 0.05
		spd_param = 0.28
	elif boosting:
		len_scale = 1.58
		rad_scale = 1.24
		boost_param = 1.0
		spd_param = 1.35
	elif not hidden:
		var spd_norm := clampf(spd / 32.26, 0.0, 1.0)
		var sprint_bonus := clampf((spd - 22.8) / 9.5, 0.0, 1.0)
		len_scale = lerpf(0.45, 1.12, clampf(spd / 21.5, 0.0, 1.0)) + sprint_bonus * 0.30
		rad_scale = lerpf(0.76, 1.04, spd_norm) + sprint_bonus * 0.14
		boost_param = lerpf(0.14, 0.48, clampf(spd / 21.5, 0.0, 1.0)) + sprint_bonus * 0.36
		spd_param = lerpf(0.42, 1.0, spd_norm) + sprint_bonus * 0.20

	for entry in _nitro_flames:
		var root: Node3D = entry["root"]
		if not is_instance_valid(root):
			continue
		if root.visible != (not hidden):
			root.visible = not hidden
		if hidden:
			continue
		var ph: float = float(entry["phase"])
		var pulse := 1.0 + 0.065 * sin(_time * 28.0 + ph) + 0.03 * cos(_time * 43.0 - ph * 1.7)
		var r_pulse := 1.0 + 0.045 * sin(_time * 22.0 + ph * 0.9)
		root.scale = Vector3(rad_scale * r_pulse, rad_scale * r_pulse, len_scale * pulse)

		var prev_b := float(entry.get("_lb", -1.0))
		var prev_s := float(entry.get("_ls", -1.0))
		if absf(boost_param - prev_b) > 0.02 or absf(spd_param - prev_s) > 0.025:
			entry["_lb"] = boost_param
			entry["_ls"] = spd_param
			var mats: Array = entry["mats"]
			for m in mats:
				var sm := m as ShaderMaterial
				if sm != null:
					sm.set_shader_parameter("boost_amount", boost_param)
					sm.set_shader_parameter("speed_factor", spd_param)

		if not step_accents:
			continue
		var style: int = int(entry["style"])
		var p_len: float = float(entry["len"])
		var accents: Array = entry["accents"]
		var stream_spd := 2.4 if style == 0 else (1.85 if style == 1 else 2.6)
		for i in accents.size():
			var acc: Dictionary = accents[i]
			var anode: Node3D = acc["node"]
			if not is_instance_valid(anode):
				continue
			if reverse:
				if anode.visible:
					anode.visible = false
				continue
			if not anode.visible:
				anode.visible = true
			var ap: float = float(acc["phase"])
			var frac := fposmod(_time * stream_spd + ap, 1.0)
			var spin_rate := 0.45 if style == 0 else (1.2 if style == 1 else 3.2)
			var ang: float = float(acc["base_angle"]) + _time * spin_rate + (frac * 1.4 if style == 2 else 0.0)
			var rad := lerpf(0.24, 0.05, frac) if style == 0 else (lerpf(0.20, 0.36, sin(frac * PI)) if style == 1 else lerpf(0.22, 0.04, frac) + 0.05 * sin(frac * PI))
			anode.position = Vector3(cos(ang) * rad, sin(ang) * rad, lerpf(0.24, p_len * 1.12, frac))
			var s_tip := maxf(0.08, sin(frac * PI))
			anode.scale = Vector3(s_tip, s_tip, 0.65 + s_tip * 0.65)


func _build_star_mesh(outer_r: float, inner_r: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex := Vector3(0.0, height, 0.0)
	var rim: Array[Vector3] = []
	var skirt: Array[Vector3] = []
	for i in 10:
		var a := -PI * 0.5 + float(i) * TAU / 10.0
		var r := outer_r if (i % 2 == 0) else inner_r
		rim.append(Vector3(cos(a) * r, height * 0.38, sin(a) * r))
		skirt.append(Vector3(cos(a) * (r * 1.05), -0.09, sin(a) * (r * 1.05)))
	var center_ref := Vector3(0.0, -0.05, 0.0)
	for i in 10:
		var j := (i + 1) % 10
		_push_star_tri(st, apex, rim[j], rim[i], center_ref)
		_push_star_tri(st, rim[i], rim[j], skirt[j], center_ref)
		_push_star_tri(st, rim[i], skirt[j], skirt[i], center_ref)
	return st.commit()


func _push_star_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center_ref: Vector3) -> void:
	var v1 := b
	var v2 := c
	var tri_c := (a + v1 + v2) / 3.0
	var out_dir := (tri_c - center_ref).normalized()
	var n := (v2 - a).cross(v1 - a).normalized()
	if n.dot(out_dir) < 0.0:
		var tmp := v1
		v1 = v2
		v2 = tmp
		n = -n
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(v1)
	st.set_normal(n)
	st.add_vertex(v2)


func _build_glove_visual(cfg: Dictionary) -> Node3D:
	var visual: Node3D = (CYBER_PILOT.GLOVE if body_idx == 1 else GLOVE_MODEL).instantiate()
	var skin_id := String(cfg.get("id", "red"))
	var base_col: Color = cfg["color"]
	var cuff_col: Color = cfg["cuff"]
	var seam_col: Color = cfg.get("seam", Color("#141820"))
	var rim_col: Color = cfg.get("rim", Color("#cbd5e1"))
	var metal := float(cfg.get("metal", 0.1))
	var rough := float(cfg.get("rough", 0.25))
	var cuff_metal := float(cfg.get("cuff_metal", 0.15))
	var glow_col: Color = cfg.get("glow", Color.BLACK)
	var is_cyber := (skin_id == "cyber")

	var paint_mat := _make_glove_mat(base_col, metal, rough, 0.50 if not is_cyber else 0.40)
	var cuff_mat := _make_glove_mat(cuff_col, cuff_metal, clampf(rough + 0.04, 0.18, 0.42), 0.32)
	var seam_mat := _make_glove_mat(seam_col, 0.15 if not is_cyber else 0.1, 0.35, 0.2, glow_col, 1.9 if is_cyber else 0.0)
	var rim_mat := _make_glove_mat(rim_col, 0.72 if not is_cyber else 0.2, 0.16, 0.60, glow_col, 2.5 if is_cyber else 0.0)
	_apply_glove_materials(visual, paint_mat, cuff_mat, seam_mat, rim_mat)

	if not _glove_decor_cache.has(skin_id):
		var tmp := Node3D.new()
		match skin_id:
			"red":
				_decor_red_glove(tmp)
			"cyber":
				_decor_cyber_glove(tmp)
			"spiked":
				_decor_spiked_glove(tmp)
			"gold":
				_decor_gold_glove(tmp)
		_glove_decor_cache[skin_id] = _bake_node_meshes(tmp)
	var decor_mi := MeshInstance3D.new()
	decor_mi.mesh = _glove_decor_cache[skin_id]
	decor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(decor_mi)
	return visual


func _decor_red_glove(visual: Node3D) -> void:
	var strap_mat := _make_glove_mat(Color("#181c24"), 0.22, 0.38, 0.25)
	var rib_mat := _make_glove_mat(Color("#8c0c13"), 0.10, 0.26, 0.40)
	_add_glove_torus(visual, 0.35, 0.562, 0.618, strap_mat)
	_add_glove_torus(visual, 0.72, 0.506, 0.562, strap_mat)
	_add_cuff_ribs(visual, rib_mat, 8)


func _decor_cyber_glove(visual: Node3D) -> void:
	var armor_mat := _make_glove_mat(Color("#38475a"), 0.66, 0.22, 0.48)
	var neon_mat := _make_glove_mat(Color("#00f0ff"), 0.10, 0.18, 0.35, Color("#00f0ff"), 2.8)
	_add_glove_torus(visual, 0.35, 0.558, 0.616, neon_mat)
	_add_glove_torus(visual, 0.72, 0.505, 0.562, neon_mat)
	var plates := [
		{"pos": Vector3(0.0, 0.80, -0.24), "nrm": Vector3(0.0, 0.96, -0.26), "sz": Vector3(0.68, 0.07, 0.56), "hint": Vector3.FORWARD},
		{"pos": Vector3(-0.78, 0.24, -0.20), "nrm": Vector3(-0.94, 0.30, -0.14), "sz": Vector3(0.46, 0.07, 0.48), "hint": Vector3.UP},
		{"pos": Vector3(0.60, 0.60, -0.40), "nrm": Vector3(0.66, 0.72, -0.20), "sz": Vector3(0.36, 0.065, 0.42), "hint": Vector3.FORWARD},
	]
	for pl in plates:
		var pos: Vector3 = pl["pos"]
		var nrm: Vector3 = (pl["nrm"] as Vector3).normalized()
		var sz: Vector3 = pl["sz"]
		var hint: Vector3 = pl["hint"]
		var plate := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = sz
		plate.mesh = pm
		plate.material_override = armor_mat
		_orient_to_normal(plate, pos - nrm * 0.022, nrm, hint)
		visual.add_child(plate)
		var backing := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(sz.x + 0.085, sz.y * 0.68, sz.z + 0.085)
		backing.mesh = bm
		backing.material_override = neon_mat
		_orient_to_normal(backing, pos - nrm * 0.036, nrm, hint)
		visual.add_child(backing)
	var knuckle_bar := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.68, 0.045, 0.055)
	knuckle_bar.mesh = km
	knuckle_bar.material_override = neon_mat
	_orient_to_normal(knuckle_bar, Vector3(0.0, 0.46, -0.87), Vector3(0.0, 0.48, -0.88), Vector3.FORWARD)
	visual.add_child(knuckle_bar)
	for sx in [-1.0, 1.0]:
		var conduit := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.045, 0.04, 0.46)
		conduit.mesh = cm
		conduit.material_override = neon_mat
		_orient_to_normal(conduit, Vector3(sx * 0.36, 0.60, 0.14), Vector3(sx * 0.42, 0.78, 0.46), Vector3.FORWARD)
		visual.add_child(conduit)


func _decor_spiked_glove(visual: Node3D) -> void:
	var steel_strap := _make_glove_mat(Color("#12171e"), 0.65, 0.28, 0.30)
	var chrome_spike := _make_glove_mat(Color("#eef4fb"), 0.74, 0.14, 0.68)
	var collar_mat := _make_glove_mat(Color("#1b212a"), 0.70, 0.24, 0.35)
	_add_glove_torus(visual, 0.35, 0.562, 0.620, steel_strap)
	_add_glove_torus(visual, 0.72, 0.506, 0.562, steel_strap)
	for k in 8:
		var a := float(k) * TAU / 8.0
		var rivet := MeshInstance3D.new()
		var rs := SphereMesh.new()
		rs.radius = 0.076
		rs.height = 0.152
		rs.radial_segments = 8
		rs.rings = 4
		rivet.mesh = rs
		rivet.position = Vector3(cos(a) * 0.550, sin(a) * 0.550, 0.54)
		rivet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rivet.material_override = chrome_spike
		visual.add_child(rivet)
	var spikes := [
		{"pos": Vector3(-0.56, 0.43, -0.71), "nrm": Vector3(-0.56, 0.48, -0.68), "h": 0.44, "r": 0.135},
		{"pos": Vector3(-0.22, 0.48, -0.85), "nrm": Vector3(-0.22, 0.52, -0.83), "h": 0.45, "r": 0.135},
		{"pos": Vector3(0.22, 0.48, -0.85), "nrm": Vector3(0.22, 0.52, -0.83), "h": 0.45, "r": 0.135},
		{"pos": Vector3(0.56, 0.43, -0.71), "nrm": Vector3(0.56, 0.48, -0.68), "h": 0.44, "r": 0.135},
		{"pos": Vector3(-0.58, 0.62, -0.41), "nrm": Vector3(-0.62, 0.74, -0.22), "h": 0.48, "r": 0.148},
		{"pos": Vector3(0.0, 0.84, -0.30), "nrm": Vector3(0.0, 0.96, -0.26), "h": 0.50, "r": 0.152},
		{"pos": Vector3(0.58, 0.62, -0.41), "nrm": Vector3(0.62, 0.74, -0.22), "h": 0.48, "r": 0.148},
		{"pos": Vector3(-0.78, 0.36, -0.48), "nrm": Vector3(-0.84, 0.40, -0.36), "h": 0.43, "r": 0.132},
		{"pos": Vector3(0.78, 0.36, -0.48), "nrm": Vector3(0.84, 0.40, -0.36), "h": 0.43, "r": 0.132},
	]
	for sp in spikes:
		var pos: Vector3 = sp["pos"]
		var nrm: Vector3 = (sp["nrm"] as Vector3).normalized()
		var h_sp := float(sp["h"])
		var r_sp := float(sp["r"])
		var washer := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.bottom_radius = r_sp * 1.18
		wm.top_radius = r_sp * 1.02
		wm.height = 0.055
		wm.radial_segments = 8
		washer.mesh = wm
		washer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		washer.material_override = collar_mat
		_orient_to_normal(washer, pos + nrm * 0.012, nrm)
		visual.add_child(washer)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.bottom_radius = r_sp
		cm.top_radius = 0.008
		cm.height = h_sp
		cm.radial_segments = 8
		cone.mesh = cm
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.material_override = chrome_spike
		_orient_to_normal(cone, pos + nrm * (h_sp * 0.34), nrm)
		visual.add_child(cone)


func _decor_gold_glove(visual: Node3D) -> void:
	var gold_rib := _make_glove_mat(Color("#b87c04"), 0.65, 0.24, 0.40)
	var gold_trim := _make_glove_mat(Color("#fde047"), 0.72, 0.16, 0.58)
	var star_gold := _make_glove_mat(Color("#ffe45e"), 0.72, 0.15, 0.62, Color("#facc15"), 0.18)
	var star_edge := _make_glove_mat(Color("#784904"), 0.60, 0.28, 0.30)
	star_gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	star_edge.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_glove_torus(visual, 0.35, 0.562, 0.618, gold_trim)
	_add_glove_torus(visual, 0.72, 0.506, 0.562, gold_trim)
	_add_cuff_ribs(visual, gold_rib, 8)
	var stars := [
		{"pos": Vector3(0.0, 0.82, -0.26), "nrm": Vector3(0.0, 0.96, -0.26), "r": 0.35, "h": 0.105, "hint": Vector3.FORWARD},
		{"pos": Vector3(-0.78, 0.24, -0.22), "nrm": Vector3(-0.94, 0.30, -0.16), "r": 0.29, "h": 0.095, "hint": Vector3.UP},
		{"pos": Vector3(0.58, 0.62, -0.40), "nrm": Vector3(0.64, 0.72, -0.24), "r": 0.25, "h": 0.088, "hint": Vector3.FORWARD},
	]
	for st_cfg in stars:
		var pos: Vector3 = st_cfg["pos"]
		var nrm: Vector3 = (st_cfg["nrm"] as Vector3).normalized()
		var outer_r := float(st_cfg["r"])
		var star_h := float(st_cfg["h"])
		var hint: Vector3 = st_cfg["hint"]
		var rim_star := MeshInstance3D.new()
		rim_star.mesh = _build_star_mesh(outer_r * 1.12, outer_r * 0.50, star_h * 0.65)
		rim_star.material_override = star_edge
		_orient_to_normal(rim_star, pos - nrm * 0.008, nrm, hint)
		visual.add_child(rim_star)
		var top_star := MeshInstance3D.new()
		top_star.mesh = _build_star_mesh(outer_r, outer_r * 0.44, star_h)
		top_star.material_override = star_gold
		_orient_to_normal(top_star, pos + nrm * 0.006, nrm, hint)
		visual.add_child(top_star)


func _apply_glove_materials(node: Node, paint_mat: Material, cuff_mat: Material, seam_mat: Material, rim_mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				var base := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if base == null:
					continue
				match base.resource_name:
					"GlovePaint":
						mi.set_surface_override_material(i, CYBER_PILOT.keep_glove_maps(paint_mat as StandardMaterial3D,base) if body_idx==1 else paint_mat)
					"GloveCuff":
						mi.set_surface_override_material(i, CYBER_PILOT.keep_glove_maps(cuff_mat as StandardMaterial3D,base) if body_idx==1 else cuff_mat)
					"GloveSeam":
						mi.set_surface_override_material(i, CYBER_PILOT.keep_glove_maps(seam_mat as StandardMaterial3D,base) if body_idx==1 else seam_mat)
					"Chrome":
						mi.set_surface_override_material(i, CYBER_PILOT.keep_glove_maps(rim_mat as StandardMaterial3D,base) if body_idx==1 else rim_mat)
	for child in node.get_children():
		_apply_glove_materials(child, paint_mat, cuff_mat, seam_mat, rim_mat)


func _update_ground_contact() -> void:
	if not is_inside_tree() or not is_alive or is_falling:
		_ground_contact.visible = false
		return
	if is_on_floor():
		var fn := get_floor_normal()
		if fn.y > 0.975:
			var bx := Basis(Vector3.UP, global_rotation.y)
			_ground_contact.global_transform = Transform3D(bx, Vector3(global_position.x, global_position.y + 0.055, global_position.z))
			_ground_contact.visible = true
			return
	if not is_player and (Engine.get_physics_frames() & 1) != (roster_idx & 1):
		return
	var world := get_world_3d()
	if world == null:
		return
	if _ground_ray_q == null:
		_ground_ray_q = PhysicsRayQueryParameters3D.new()
		_ground_ray_q.collision_mask = 1
	_ground_ray_q.from = global_position + Vector3(0.0, 1.0, 0.0)
	_ground_ray_q.to = global_position - Vector3(0.0, 4.0, 0.0)
	var hit := world.direct_space_state.intersect_ray(_ground_ray_q)
	if hit.is_empty():
		_ground_contact.visible = false
		return
	var gp: Vector3 = hit["position"]
	var n: Vector3 = hit["normal"]
	if global_position.y-gp.y > 2.9 or n.y < .55:
		_ground_contact.visible = false
		return
	var b := Basis(Vector3.UP,global_rotation.y)
	var z := b.z.slide(n).normalized()
	_ground_contact.global_transform = Transform3D(Basis(n.cross(z).normalized(),n,z),gp+n*.055)
	_ground_contact.visible = true


func _process(delta: float) -> void:
	if is_instance_valid(_ground_contact):
		_update_ground_contact()
	if kart_name.is_empty():
		return
	if (is_physics_processing() or remote_controlled) and (remote_controlled or (is_alive and not is_falling and input_enabled)):
		_apply_glove_visual_pose()
		_update_wheels_and_visuals(delta)


func _physics_process(delta: float) -> void:
	_time += delta
	if remote_controlled:
		_step_remote_kart(delta)
		return
	if not is_alive or is_falling or not input_enabled:
		return

	_dozer_hit_cooldown = maxf(0.0, _dozer_hit_cooldown - delta)
	spawn_shield_timer = maxf(0.0, spawn_shield_timer - delta)
	tyre_jam_timer = maxf(0.0, tyre_jam_timer - delta)
	punch_lock_timer = maxf(0.0, punch_lock_timer - delta)
	boost_timer = maxf(0.0, boost_timer - delta)
	hit_flash = maxf(0.0, hit_flash - delta * 3.5)
	wobble_timer = maxf(0.0, wobble_timer - delta)
	_tick_powers(delta)

	if is_player:
		_read_human_input(delta, false)
	elif not is_human_remote:
		_update_ai(delta)

	_update_movement(delta)
	_step_glove(delta)


func apply_remote_input(p_throttle: float, p_turn: float, p_rev: bool, p_punch: bool, p_steer: Vector2, p_iso: bool) -> void:
	throttle_input = p_throttle
	turn_axis = p_turn
	reverse_held = p_rev
	punch_held = p_punch
	steer_input = p_steer
	_remote_iso_steer = p_iso


func get_network_snapshot() -> Array:
	return [
		roster_idx,
		global_position,
		rotation.y,
		speed,
		hp,
		held_power,
		active_power,
		power_timer,
		buff_timers.duplicate(),
		tyre_jam_timer,
		punch_lock_timer,
		spawn_shield_timer,
		boost_timer,
		_glove_ext,
		_active_punch_scale,
		_punch_charge,
		_glove_state,
		streak,
		is_leader,
		is_alive,
		is_falling,
	]


func apply_network_snapshot(snap: Array, instant: bool = false) -> void:
	if snap.size() < 21:
		return
	_net_target_pos = snap[1]
	_net_target_yaw = float(snap[2])
	speed = float(snap[3])
	hp = float(snap[4])
	held_power = int(snap[5])
	active_power = int(snap[6])
	power_timer = float(snap[7])
	var bt: Dictionary = snap[8]
	buff_timers = bt.duplicate()
	tyre_jam_timer = float(snap[9])
	punch_lock_timer = float(snap[10])
	spawn_shield_timer = float(snap[11])
	boost_timer = float(snap[12])
	_glove_ext = float(snap[13])
	_active_punch_scale = float(snap[14])
	_punch_charge = float(snap[15])
	_glove_state = int(snap[16])
	streak = int(snap[17])
	is_leader = bool(snap[18])
	is_alive = bool(snap[19])
	if not bool(snap[20]):
		is_falling = false
	if not _net_initialized or instant:
		_net_initialized = true
		global_position = _net_target_pos
		rotation.y = _net_target_yaw
	_update_hp_bar()
	_update_buff_meshes()


func _step_remote_kart(delta: float) -> void:
	if is_player and input_enabled and is_alive and not is_falling:
		_read_human_input(delta, true)
	if not is_alive or is_falling:
		return
	if _net_initialized:
		var prev_net_yaw := rotation.y
		var lerp_t := minf(delta * 20.0, 1.0)
		global_position = global_position.lerp(_net_target_pos, lerp_t)
		var yaw_diff := wrapf(_net_target_yaw - rotation.y, -PI, PI)
		_steer_visual = lerpf(_steer_visual, clampf(yaw_diff * 4.0, -1.0, 1.0), minf(delta * 14.0, 1.0))
		rotation.y = lerp_angle(rotation.y, _net_target_yaw, lerp_t)
		if delta > 0.0001 and global_position.y > -0.8:
			var yaw_rate := absf(wrapf(rotation.y - prev_net_yaw, -PI, PI)) / delta
			var decel := (_net_prev_speed - speed) / delta
			var is_brake := (reverse_held and speed > 4.2) or (decel > 50.0 and _net_prev_speed > 6.5)
			var is_drift := absf(speed) > 10.5 and (yaw_rate > 1.85 or tyre_jam_timer > 0.0)
			if is_brake or is_drift:
				var inten: float = clampf((_net_prev_speed - 3.0) / 14.0, 0.48, 1.0) if is_brake else clampf((yaw_rate - 1.45) / 2.2, 0.42, 1.0)
				if not has_power(GameConfig.PowerType.PIT_HOVER):
					_try_emit_skid_wheels(delta, -transform.basis.z, Vector3.UP, is_brake, inten, is_drift)
			else:
				_skid_emit_timer = maxf(0.0, _skid_emit_timer - delta)
		_net_prev_speed = speed
		_net_prev_yaw = rotation.y
	_apply_glove_visual_pose()
	_update_wheels_and_visuals(delta)


func _read_human_input(delta: float, remote_power_signal: bool) -> void:
	_up_kick_timer = maxf(0.0, _up_kick_timer - delta)
	var kb_x := Input.get_axis("move_left", "move_right")
	turn_axis = -kb_x if absf(kb_x) > 0.05 else -steer_input.x
	var joy_len := steer_input.length()
	var joy_active := absf(kb_x) <= 0.05 and joy_len > 0.12
	var iso_joy := (not GameConfig.auto_accelerate) and joy_active and GameConfig.camera_style == GameConfig.CameraStyle.ISO_25D
	_remote_iso_steer = iso_joy
	reverse_held = Input.is_action_pressed("move_down") or touch_reverse or (not iso_joy and not GameConfig.auto_accelerate and steer_input.y > 0.45)
	if reverse_held:
		_up_kick_timer = 0.0
		throttle_input = -1.0
	else:
		var joy_sprint := joy_active and ((iso_joy and joy_len > 0.82) or (not iso_joy and (steer_input.y < -0.72 or (joy_len > 0.82 and steer_input.y <= 0.35))))
		var up_held := Input.is_action_pressed("move_up") or joy_sprint
		if Input.is_action_just_pressed("move_up") and GameConfig.auto_accelerate:
			_up_kick_timer = 0.55
		var sprinting := up_held or (GameConfig.auto_accelerate and _up_kick_timer > 0.0)
		if sprinting:
			throttle_input = 1.45
		elif iso_joy:
			throttle_input = clampf(joy_len, 0.55, 1.0)
		elif GameConfig.auto_accelerate or (joy_active and steer_input.y <= 0.45):
			throttle_input = 1.0
		else:
			throttle_input = 0.0
	punch_held = Input.is_action_pressed("punch") or touch_punch
	if Input.is_action_just_pressed("use_power"):
		if remote_power_signal:
			power_use_requested.emit()
		else:
			use_power_3d()


func _read_keyboard() -> void:
	_read_human_input(0.016, false)


func _build_leader_crown() -> Node3D:
	var root := Node3D.new()
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#f59e0b")
	gold_mat.metallic = 0.86
	gold_mat.roughness = 0.18
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#b45309")
	gold_mat.emission_energy_multiplier = 1.45

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#0f172a")
	trim_mat.metallic = 0.50
	trim_mat.roughness = 0.32

	var trim := MeshInstance3D.new()
	var trm := CylinderMesh.new()
	trm.top_radius = 0.96
	trm.bottom_radius = 0.78
	trm.height = 0.18
	trm.radial_segments = 18
	trim.mesh = trm
	trim.position = Vector3(0.0, -0.27, 0.0)
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trim.material_override = trim_mat
	root.add_child(trim)

	var cushion := MeshInstance3D.new()
	var csh := SphereMesh.new()
	csh.radius = 0.56
	csh.height = 0.58
	cushion.mesh = csh
	cushion.position = Vector3(0.0, 0.06, 0.0)
	cushion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cushion.material_override = trim_mat
	root.add_child(cushion)

	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.88
	bm.bottom_radius = 0.70
	bm.height = 0.34
	bm.radial_segments = 18
	base.mesh = bm
	base.position = Vector3(0.0, -0.04, 0.0)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.material_override = gold_mat
	root.add_child(base)

	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color("#facc15")
	tip_mat.emission_enabled = true
	tip_mat.emission = Color("#f59e0b")
	tip_mat.emission_energy_multiplier = 2.0

	var gem_mat := StandardMaterial3D.new()
	gem_mat.albedo_color = Color("#06b6d4")
	gem_mat.emission_enabled = true
	gem_mat.emission = Color("#22d3ee")
	gem_mat.emission_energy_multiplier = 2.4

	for i in 5:
		var ang := float(i) * TAU / 5.0
		var prong := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.04
		pm.bottom_radius = 0.22
		pm.height = 0.58
		pm.radial_segments = 8
		prong.mesh = pm
		prong.position = Vector3(sin(ang) * 0.70, 0.34, cos(ang) * 0.70)
		prong.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prong.material_override = gold_mat
		root.add_child(prong)

		var tip := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = 0.115
		tm.height = 0.23
		tm.radial_segments = 8
		tm.rings = 4
		tip.mesh = tm
		tip.position = Vector3(sin(ang) * 0.70, 0.65, cos(ang) * 0.70)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tip.material_override = tip_mat
		root.add_child(tip)

	for s in [-1.0, 1.0]:
		var gem := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.14
		gm.height = 0.28
		gm.radial_segments = 8
		gm.rings = 4
		gem.mesh = gm
		gem.position = Vector3(0.0, 0.02, float(s) * 0.82)
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gem.material_override = gem_mat
		root.add_child(gem)

	_leader_crown_halo = MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 1.08
	hm.outer_radius = 1.16
	hm.rings = 24
	hm.ring_segments = 6
	_leader_crown_halo.mesh = hm
	_leader_crown_halo.position = Vector3(0.0, 0.22, 0.0)
	_leader_crown_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = Color("#f59e0b")
	_leader_crown_halo.material_override = hmat
	root.add_child(_leader_crown_halo)

	var top_ring := MeshInstance3D.new()
	var am := TorusMesh.new()
	am.inner_radius = 0.42
	am.outer_radius = 0.50
	am.rings = 18
	am.ring_segments = 6
	top_ring.mesh = am
	top_ring.position = Vector3(0.0, 0.96, 0.0)
	top_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var amat := StandardMaterial3D.new()
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.albedo_color = Color("#22d3ee")
	top_ring.material_override = amat
	root.add_child(top_ring)
	return root


func hud_marker_height() -> float:
	var y := 3.65 if _cached_is_muscle else 3.50
	if has_power(GameConfig.PowerType.DRONE_PUNCH):
		y = maxf(y, 6.25 if _cached_is_muscle else 5.55)
	if has_power(GameConfig.PowerType.MACHINE_GUN):
		y = maxf(y, _gun_top_y + 1.15)
	return y


func _build_hp_bar() -> void:
	var show_bar := false
	if _cached_hp_bg_mesh == null:
		_cached_hp_bg_mesh = QuadMesh.new()
		_cached_hp_bg_mesh.size = Vector2(2.8, 0.34)
	if _cached_hp_fill_mesh == null:
		_cached_hp_fill_mesh = QuadMesh.new()
		_cached_hp_fill_mesh.size = Vector2(2.64, 0.20)
	if _cached_hp_bg_mat == null:
		_cached_hp_bg_mat = StandardMaterial3D.new()
		_cached_hp_bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cached_hp_bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_cached_hp_bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cached_hp_bg_mat.albedo_color = Color(0.04, 0.08, 0.14, 0.88)

	_hp_bar_bg = MeshInstance3D.new()
	_hp_bar_bg.mesh = _cached_hp_bg_mesh
	_hp_bar_bg.position = Vector3(0.0, 3.42, 0.0)
	_hp_bar_bg.visible = show_bar
	_hp_bar_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_bg.material_override = _cached_hp_bg_mat
	add_child(_hp_bar_bg)

	_hp_bar_fill = MeshInstance3D.new()
	_hp_bar_fill.mesh = _cached_hp_fill_mesh
	_hp_bar_fill.position = Vector3(0.0, 3.42, 0.0)
	_hp_bar_fill.visible = show_bar
	_hp_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill_mat := StandardMaterial3D.new()
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_mat.render_priority = 1
	fill_mat.albedo_color = Color("#22c55e")
	_hp_bar_fill.material_override = fill_mat
	add_child(_hp_bar_fill)
	_update_hp_bar()


func _update_hp_bar() -> void:
	if not is_instance_valid(_hp_bar_fill):
		return
	var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_hp_bar_fill.scale.x = maxf(0.001, ratio)
	_hp_bar_fill.visible = false
	var mat := _hp_bar_fill.material_override as StandardMaterial3D
	if mat != null:
		if ratio > 0.55:
			mat.albedo_color = Color("#22c55e")
		elif ratio > 0.28:
			mat.albedo_color = Color("#f59e0b")
		else:
			mat.albedo_color = Color("#ef4444")


func _update_movement(delta: float) -> void:
	var spd_upg := float(upg_speed)
	var turn_upg := float(upg_turn)
	var jam_mult := 0.35 if tyre_jam_timer > 0.0 else 1.0
	var hover_mult := 1.22 if has_power(GameConfig.PowerType.PIT_HOVER) else 1.0
	var boost_mult := (1.35 + boost_speed_bonus) if boost_timer > 0.0 else 1.0

	var is_human := is_player or is_human_remote
	var arena_node := get_parent().get_parent() as Arena3D if get_parent() != null else null
	var on_ice := is_on_floor() and not has_power(GameConfig.PowerType.PIT_HOVER) and Arena3D.is_position_on_ice(global_position, arena_node)
	var diff_spec := GameConfig.get_difficulty_spec() if not is_human else {}
	var bot_spd_mult := float(diff_spec.get("speed_mult", 1.0)) if not is_human else 1.0
	var bot_trn_mult := float(diff_spec.get("turn_mult", 1.0)) if not is_human else 1.0
	var speed_cap := MAX_KMH_SPEED * jam_mult
	var cruise_spd := minf((23.5 if is_human else 18.8 * bot_spd_mult) * (1.0 + spd_upg * 0.05) * jam_mult * hover_mult * boost_mult, speed_cap)
	var sprint_active := is_human and throttle_input > 1.25
	var max_spd: float = speed_cap if sprint_active else cruise_spd
	var max_rev := -10.5 * jam_mult
	var turn_spd := (3.6 if tyre_jam_timer <= 0.0 else 1.6) * (1.0 + turn_upg * 0.075) * bot_trn_mult * (0.92 if on_ice else 1.0)
	if is_human and throttle_input < -0.1 and speed > 4.0:
		turn_spd *= 1.18
	var prev_speed := speed
	var prev_yaw := rotation.y

	if is_human:
		var iso_joy := _remote_iso_steer if is_human_remote else (absf(Input.get_axis("move_left", "move_right")) <= 0.05 and steer_input.length() > 0.15 and GameConfig.camera_style == GameConfig.CameraStyle.ISO_25D)
		if iso_joy and steer_input.length() > 0.08:
			var target_yaw := atan2(-steer_input.x, -steer_input.y)
			var diff := wrapf(target_yaw - rotation.y, -PI, PI)
			var step := clampf(diff, -turn_spd * delta, turn_spd * delta)
			rotation.y += step
			_steer_visual = lerpf(_steer_visual, clampf(diff, -1.0, 1.0), minf(delta * 16.0, 1.0))
		else:
			_smooth_turn = lerpf(_smooth_turn, turn_axis, minf(delta * 16.0, 1.0))
			var steer_scale := clampf(absf(speed) / 6.0 + 0.68, 0.68, 1.0)
			var dir_sign := -1.0 if speed < -1.0 else 1.0
			rotation.y += _smooth_turn * turn_spd * steer_scale * dir_sign * delta
			_steer_visual = _smooth_turn
	else:
		if _ai_unstuck_timer > 0.0:
			rotation.y += _ai_unstuck_turn * turn_spd * 0.96 * delta
			_steer_visual = _ai_unstuck_turn * 0.9
			throttle_input = -1.0
		elif steer_input.length() > 0.08:
			var target_yaw := atan2(-steer_input.x, -steer_input.y)
			var diff := wrapf(target_yaw - rotation.y, -PI, PI)
			rotation.y += clampf(diff, -turn_spd * delta, turn_spd * delta)
			_steer_visual = clampf(diff, -1.0, 1.0)
			throttle_input = clampf(_ai_throttle, -1.0, 1.0)
		else:
			_steer_visual = lerpf(_steer_visual, 0.0, minf(delta * 10.0, 1.0))
			throttle_input = 1.0

	var forward := -transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()

	if _wall_fall_t > 0.0:
		_wall_fall_t = maxf(0.0, _wall_fall_t - delta)
	var is_skate := _is_skatepark_arena()
	var floor_y_now: float = get_floor_normal().y if is_on_floor() else 1.0
	var real_vy := (global_position.y - _prev_phys_y) / maxf(delta, 0.001)
	if is_skate:
		var allow_snap := _wall_fall_t <= 0.0 and (floor_y_now >= 0.56 or real_vy > 4.5)
		floor_stop_on_slope = floor_y_now >= 0.65 and _wall_fall_t <= 0.0
		floor_snap_length = ((1.75 if is_player else 1.45) if allow_snap else 0.0)
	if is_on_floor() and floor_y_now >= 0.78:
		_steep_climb_t = 0.0
		if floor_y_now >= 0.94 and _wall_fall_t > 0.0 and _wall_fall_t < 0.45:
			_wall_fall_t = 0.0

	var on_steep_climb: bool = is_on_floor() and floor_y_now < 0.56
	if throttle_input > 0.1 and _wall_fall_t <= 0.0 and not on_steep_climb:
		var tgt_spd := max_spd if is_human else max_spd * clampf(throttle_input, 0.25, 1.0)
		if speed > tgt_spd:
			speed = move_toward(speed, tgt_spd, (14.0 if is_human else 28.0) * delta)
		else:
			var accel := 58.0 if speed < 0.0 else (52.0 if sprint_active else 46.0)
			speed = move_toward(speed, tgt_spd, accel * delta)
	elif on_steep_climb and _wall_fall_t <= 0.0:
		# Gravity fights uphill climbs on steep (>56 deg) walls just like real physics.
		var grav_brake := GRAVITY * (0.34 if sprint_active else 0.78) * clampf(1.0 - floor_y_now, 0.35, 1.0)
		speed = move_toward(speed, 0.0, grav_brake * delta)
	elif _wall_fall_t > 0.0 and not (is_on_floor() and floor_y_now >= 0.94):
		# Let gravity brake uphill engine push and roll the kart back down steep walls.
		speed = move_toward(speed, -7.5, 48.0 * delta)
	elif throttle_input < -0.1:
		var decel := (40.0 if on_ice else 58.0) if speed > 0.0 else (28.0 if on_ice else 40.0)
		speed = move_toward(speed, max_rev, decel * delta)
	else:
		speed = move_toward(speed, 0.0, (18.0 if on_ice else 36.0) * delta)

	var target_drive := forward * speed
	if not _drive_vel_ready:
		_drive_vel = target_drive
		_drive_vel_ready = true
	var hard_turn := absf(_steer_visual) > 0.55 and absf(speed) > 13.0
	var grip := 2.8 if not is_on_floor() else (6.5 if (hard_turn and throttle_input < -0.1) else (8.2 if hard_turn else 13.5))
	if on_ice:
		grip = 4.0 if (throttle_input < -0.1) else (4.6 if hard_turn else 6.0)
	if tyre_jam_timer > 0.0 and is_on_floor():
		grip = 4.5
	_drive_vel = _drive_vel.lerp(target_drive, 1.0 - exp(-grip * delta))

	var launched_up := knockback_vel.y > 0.5
	var horiz := _drive_vel + knockback_vel
	if knockback_vel.y > 0.0:
		velocity.y = maxf(velocity.y, knockback_vel.y)
		knockback_vel.y = 0.0
	var kb_damp := 8.5 if is_on_floor() else 6.2
	knockback_vel = knockback_vel.lerp(Vector3.ZERO, clampf(kb_damp * delta, 0.0, 1.0))

	if is_on_floor() and not launched_up:
		var fn := get_floor_normal()
		var drive_spd := _drive_vel.length()
		var flat_dir := (_drive_vel / drive_spd) if drive_spd > 0.05 else forward
		var slope_proj := flat_dir - fn * flat_dir.dot(fn)
		var slope_dir := slope_proj.normalized() if slope_proj.length_squared() > 0.002 else forward
		var is_steep_wall := fn.y < 0.56
		var sloped_stuck := fn.y < 0.82 and global_position.y > 1.4 and (real_vy < 2.2 or (is_on_wall() and real_vy < 6.0))
		if _wall_fall_t > 0.0 and fn.y < 0.94:
			# Active gravity slide-back off a steep/vertical wall.
			var peel := Vector3(fn.x, 0.0, fn.z)
			var peel_dir := peel.normalized() if peel.length_squared() > 0.001 else -forward
			velocity.x = lerpf(velocity.x, peel_dir.x * 11.5, minf(delta * 8.0, 1.0))
			velocity.z = lerpf(velocity.z, peel_dir.z * 11.5, minf(delta * 8.0, 1.0))
			velocity.y = minf(velocity.y, -3.5) - GRAVITY * 1.15 * delta
			_drive_vel = _drive_vel.lerp(peel_dir * 8.5, minf(delta * 8.0, 1.0))
		elif is_steep_wall or sloped_stuck:
			_steep_climb_t += delta
			var climb_limit := 0.72 if (sprint_active or speed >= 25.0) else 0.36
			var fast_entry := is_steep_wall and real_vy >= 4.0 and speed > 8.0 and _steep_climb_t < climb_limit
			if fast_entry:
				# Coast upward on real incoming ramp speed while gravity steadily bleeds speed.
				_steep_stall_t = maxf(0.0, _steep_stall_t - delta)
				velocity = slope_dir * maxf(speed, 0.0) - fn * (minf(speed * 0.22, 4.5) * clampf(fn.y * 1.4, 0.25, 1.0))
				if slope_dir.y > 0.45 and speed > 14.0:
					velocity += forward * minf(speed * 0.28, 6.2)
			else:
				_steep_stall_t += delta
				if _steep_stall_t < 0.16 and not is_on_wall() and fn.y >= 0.56:
					velocity.x = horiz.x
					velocity.z = horiz.z
					velocity.y -= GRAVITY * delta
				else:
					# Stalled on steep slope or tall wall: release grip and let gravity pull the car back down.
					_wall_fall_t = 0.62
					_steep_stall_t = 0.0
					floor_stop_on_slope = false
					floor_snap_length = 0.0
					var peel := Vector3(fn.x, 0.0, fn.z)
					var peel_dir := peel.normalized() if peel.length_squared() > 0.001 else -forward
					speed = -7.5
					_drive_vel = peel_dir * 8.5
					velocity = peel_dir * 11.5 + Vector3(0.0, -5.0, 0.0)
		elif velocity.y > maxf(slope_dir.y * drive_spd, 0.0) + 7.5:
			_steep_stall_t = maxf(0.0, _steep_stall_t - delta * 3.0)
			velocity.x = horiz.x
			velocity.z = horiz.z
			velocity.y -= GRAVITY * delta
		elif fn.y < 0.992 and drive_spd > 0.2 and not is_on_wall():
			_steep_stall_t = maxf(0.0, _steep_stall_t - delta * 3.0)
			# Align thrust along driveable slopes/curved skate ramps and gently keep tires hugging transitions.
			var climb_vel := slope_dir * drive_spd
			var kb_flat := Vector3(knockback_vel.x, 0.0, knockback_vel.z)
			velocity = climb_vel + kb_flat - fn * (minf(drive_spd * 0.26, 5.5) * clampf(fn.y * 1.4, 0.2, 1.0))
			if slope_dir.y > 0.45 and speed > 0.0:
				# Forward lip carry helps crest onto the upper concrete deck instead of launching backwards.
				velocity += forward * minf(drive_spd * 0.36, 7.8)
		else:
			_steep_stall_t = maxf(0.0, _steep_stall_t - delta * 3.0)
			velocity.x = horiz.x
			velocity.z = horiz.z
			velocity.y -= GRAVITY * delta
	else:
		_steep_stall_t = maxf(0.0, _steep_stall_t - delta * 2.0)
		velocity.x = horiz.x
		velocity.z = horiz.z
		velocity.y -= GRAVITY * delta
	_prev_phys_y = global_position.y
	var pre_horiz := Vector3(velocity.x, 0.0, velocity.z)
	move_and_slide()
	Arena3D.enforce_outer_bounds(self)
	if is_on_wall():
		var post_drive := Vector3(velocity.x - knockback_vel.x, 0.0, velocity.z - knockback_vel.z)
		_drive_vel = _drive_vel.lerp(post_drive, 0.88)
		var wn := get_wall_normal()
		wn.y = 0.0
		if wn.length_squared() > 0.01:
			var wn_norm := wn.normalized()
			if is_player and _crash_fx_cooldown <= 0.0 and (-wn_norm).dot(pre_horiz) > 20.5:
				_crash_fx_cooldown = 0.75
				crash_impact_3d.emit(global_position - wn_norm * 1.1, true)
			if global_position.y > 2.2 and (not is_on_floor() or get_floor_normal().y < 0.78) and (-wn_norm).dot(forward) > 0.35:
				_steep_stall_t += delta
				if _steep_stall_t >= 0.18 or real_vy < 2.5:
					# Tall vertical wall stopped upward progress: push out cleanly and let gravity drop the car down.
					_wall_fall_t = maxf(_wall_fall_t, 0.62)
					_steep_stall_t = 0.0
					floor_snap_length = 0.0
					speed = minf(speed, -6.5)
					_drive_vel = wn_norm * 8.5
					velocity.x = wn_norm.x * 10.5
					velocity.z = wn_norm.z * 10.5
					velocity.y = minf(velocity.y, -4.0)
			elif speed > 0.0 and (-wn_norm).dot(forward) > 0.45:
				var slide_fwd := maxf(0.0, Vector2(post_drive.x, post_drive.z).dot(Vector2(forward.x, forward.z)))
				speed = lerpf(speed, maxf(slide_fwd, 4.5), minf(delta * 10.0, 1.0))
	_check_and_emit_skid(delta, forward, prev_speed, prev_yaw, (reverse_held or throttle_input < -0.1))

	if _crash_fx_cooldown > 0.0:
		_crash_fx_cooldown = maxf(0.0, _crash_fx_cooldown - delta)
	# Check kart-to-kart collisions & wide Bulldozer plow sweep
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider()
		if other is Kart3D and other != self:
			var victim := other as Kart3D
			if victim.is_alive and not victim.is_falling:
				var push := (victim.global_position - global_position)
				push.y = 0.0
				if push.length() < 0.01:
					push = forward
				push = push.normalized()
				if has_power(GameConfig.PowerType.BULLDOZER) and _dozer_hit_cooldown <= 0.0:
					_trigger_bulldozer_hit(victim, push)
				else:
					var rel_spd := Vector2(_drive_vel.x - victim._drive_vel.x, _drive_vel.z - victim._drive_vel.z).length()
					if rel_spd > 19.0 and _crash_fx_cooldown <= 0.0:
						_crash_fx_cooldown = 0.65
						crash_impact_3d.emit((global_position + victim.global_position) * 0.5, is_player or victim.is_player)
					if not victim.has_power(GameConfig.PowerType.IRON_SHIELD):
						victim.knockback_vel += push * 11.5
	if has_power(GameConfig.PowerType.BULLDOZER) and _dozer_hit_cooldown <= 0.0:
		_sweep_bulldozer_hits(forward)


func _trigger_bulldozer_hit(victim: Kart3D, push_dir: Vector3) -> void:
	_dozer_hit_cooldown = 0.42
	var blocked := victim.has_power(GameConfig.PowerType.IRON_SHIELD)
	victim.apply_hit_3d(self, push_dir * 68.0 + Vector3(0.0, 6.8, 0.0), 24.0, true, false)
	hit_landed_3d.emit(self, victim, true, blocked)


func _sweep_bulldozer_hits(forward: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var right := global_transform.basis.x
	right.y = 0.0
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	var rammed := false
	for n in parent.get_children():
		if n == self or not (n is Kart3D):
			continue
		var victim := n as Kart3D
		if not victim.is_alive or victim.is_falling or victim.spawn_shield_timer > 0.0:
			continue
		var diff := victim.global_position - global_position
		if absf(diff.y) > 3.6:
			continue
		diff.y = 0.0
		var fwd_dist := diff.dot(forward)
		var lat_dist := absf(diff.dot(right))
		if fwd_dist >= 1.8 and fwd_dist <= 6.8 and lat_dist <= 4.35:
			var push := (diff.normalized() + forward * 0.45).normalized()
			var blocked := victim.has_power(GameConfig.PowerType.IRON_SHIELD)
			victim.apply_hit_3d(self, push * 68.0 + Vector3(0.0, 6.8, 0.0), 24.0, true, false)
			hit_landed_3d.emit(self, victim, true, blocked)
			rammed = true
	if rammed:
		_dozer_hit_cooldown = 0.42


func _check_and_emit_skid(delta: float, forward: Vector3, prev_speed: float, prev_yaw: float, braking_input: bool) -> void:
	if not is_player and _skid_emit_timer > delta:
		_skid_emit_timer -= delta
		return
	if delta <= 0.0001 or not is_on_floor() or has_power(GameConfig.PowerType.PIT_HOVER):
		_skid_emit_timer = maxf(0.0, _skid_emit_timer - delta)
		return
	var hvel := Vector3(velocity.x, 0.0, velocity.z)
	var hspd := hvel.length()
	var yaw_rate := absf(wrapf(rotation.y - prev_yaw, -PI, PI)) / delta
	var lateral_slip: float = absf(hvel.normalized().cross(forward).y) if hspd > 2.0 else 0.0
	var is_brake := braking_input and prev_speed > 3.5
	var is_turning := hspd > 4.5 and (yaw_rate > 0.50 or lateral_slip > 0.045 or absf(_steer_visual) > 0.16 or absf(turn_axis) > 0.16 or tyre_jam_timer > 0.0)
	var is_boost := hspd > 2.5 and (boost_timer > 0.0 or (is_player and throttle_input > 1.25) or absf(speed - prev_speed) / delta > 14.0)
	var is_desert := _is_desert_arena()
	var is_fast_drive := is_player and hspd > 14.5
	var desert_drive := is_desert and is_player and hspd > 2.2
	if not is_brake and not is_turning and not is_boost and not is_fast_drive and not desert_drive:
		_skid_emit_timer = maxf(0.0, _skid_emit_timer - delta)
		return
	var steer_factor := maxf(absf(_steer_visual), absf(turn_axis))
	var inten: float = clampf((prev_speed - 2.5) / 14.0, 0.56, 1.0) if is_brake else (clampf(maxf(maxf((yaw_rate - 0.35) / 1.5, lateral_slip * 4.2), steer_factor * 0.95), 0.65, 1.0) if is_turning else clampf((hspd - 2.0) / 24.0, 0.42, 0.90))
	_try_emit_skid_wheels(delta, forward, get_floor_normal(), is_brake, inten, is_turning)


func _try_emit_skid_wheels(delta: float, forward: Vector3, floor_norm: Vector3, is_brake: bool, intensity: float, is_turning: bool = false) -> void:
	_skid_emit_timer = maxf(0.0, _skid_emit_timer - delta)
	var min_dist_sq := 0.04 if (is_turning or is_brake) else 0.08
	if _skid_emit_timer > 0.0 or global_position.distance_squared_to(_last_skid_pos) < min_dist_sq:
		return
	_skid_emit_timer = (0.012 if (is_turning or is_brake) else 0.022) if is_player else 0.12
	_last_skid_pos = global_position
	var norm: Vector3 = floor_norm.normalized() if floor_norm.length_squared() > 0.1 else Vector3.UP
	var skid_x := _hull_width * 0.50
	if _wheel_meshes.size() >= 3 and is_instance_valid(_wheel_meshes[2]):
		skid_x = absf(to_local(_wheel_meshes[2].global_position).x)
	var rl_raw := to_global(Vector3(-skid_x, 0.35, 1.45))
	var rr_raw := to_global(Vector3(skid_x, 0.35, 1.45))
	var rl_pos := Vector3(rl_raw.x, global_position.y + 0.03, rl_raw.z)
	var rr_pos := Vector3(rr_raw.x, global_position.y + 0.03, rr_raw.z)
	if norm.y <= (0.96 if is_player else 0.80):
		var space := get_world_3d().direct_space_state
		if space != null:
			if _skid_ray_q == null:
				_skid_ray_q = PhysicsRayQueryParameters3D.new()
				_skid_ray_q.collision_mask = 1
			_skid_ray_q.exclude = [get_rid()]
			_skid_ray_q.from = rl_raw + Vector3(0.0, 1.2, 0.0)
			_skid_ray_q.to = rl_raw - Vector3(0.0, 1.8, 0.0)
			var hit_l := space.intersect_ray(_skid_ray_q)
			if not hit_l.is_empty():
				var hp_l: Vector3 = hit_l["position"] as Vector3
				if absf(hp_l.y - global_position.y) < 1.5:
					rl_pos = hp_l
					norm = (hit_l["normal"] as Vector3).normalized()
			_skid_ray_q.from = rr_raw + Vector3(0.0, 1.2, 0.0)
			_skid_ray_q.to = rr_raw - Vector3(0.0, 1.8, 0.0)
			var hit_r := space.intersect_ray(_skid_ray_q)
			if not hit_r.is_empty():
				var hp_r: Vector3 = hit_r["position"] as Vector3
				if absf(hp_r.y - global_position.y) < 1.5:
					rr_pos = hp_r
	var emit_l := rl_pos
	var emit_r := rr_pos
	var emit_fwd := forward
	var prev_mid := (_last_skid_rl + _last_skid_rr) * 0.5
	var cur_mid := (rl_pos + rr_pos) * 0.5
	var seg_vec := cur_mid - prev_mid
	var seg_sq := seg_vec.length_squared()
	if seg_sq > 0.01 and seg_sq < 16.0:
		emit_l = (_last_skid_rl + rl_pos) * 0.5
		emit_r = (_last_skid_rr + rr_pos) * 0.5
		var flat_seg := Vector3(seg_vec.x, 0.0, seg_vec.z)
		if flat_seg.length_squared() > 0.005:
			emit_fwd = flat_seg.normalized()
	_last_skid_rl = rl_pos
	_last_skid_rr = rr_pos
	skid_mark_3d.emit(emit_l, emit_r, emit_fwd, norm, intensity, is_brake, is_turning)


func _fire_punch_now(is_giant: bool, is_spin: bool, charge: float) -> void:
	_glove_state = 1
	_glove_timer = 0.0
	if not is_player and not is_human_remote:
		_ai_punch_cd = float(GameConfig.get_difficulty_spec()["punch_cd"])
	_punch_reach = (9.5 if is_giant else (8.4 if is_spin else 5.4)) * lerpf(1.0, 1.55, charge)
	_active_punch_scale = (2.45 if is_giant else (1.75 if is_spin else 1.0)) * lerpf(1.0, 2.35, charge)
	var fx_front := Vector3.ZERO
	if charge >= 0.45:
		fx_front = global_position + (-global_transform.basis.z) * 2.5 + Vector3(0.0, 1.0, 0.0)
		shockwave_3d.emit(fx_front, Color("#facc15"), lerpf(6.5, 13.0, charge))
	Sound3D.play_punch(is_giant or is_spin or charge >= 0.45, Sound3D.gain_for_car(self, is_player))
	punch_fired_3d.emit(self, is_giant or is_spin or charge >= 0.45, charge, fx_front)
	_trigger_punch_targets(is_giant, is_spin, charge)


func _step_glove(delta: float) -> void:
	var has_gun := has_power(GameConfig.PowerType.MACHINE_GUN)
	if has_gun:
		_step_machine_gun(delta)
	var is_giant := has_power(GameConfig.PowerType.GIANT_GLOVE)
	var is_spin := has_power(GameConfig.PowerType.SPIN_360)
	if not punch_held:
		_punch_charge_armed = false
	match _glove_state:
		0:
			if punch_lock_timer > 0.0 or has_gun:
				_was_punch_held = false
				_punch_charge_armed = false
				_punch_charge = 0.0
				_active_punch_scale = 2.45 if is_giant else 1.0
				_glove_ext = 0.0
			elif punch_held:
				if is_player or is_human_remote:
					if not _punch_charge_armed:
						_punch_charge_armed = true
						_fire_punch_now(is_giant, is_spin, 0.0)
					else:
						_was_punch_held = true
						_punch_charge = minf(1.0, _punch_charge + delta / 0.65)
						_glove_ext = -0.35 * _punch_charge
				else:
					_fire_punch_now(is_giant, is_spin, 0.0)
			elif _was_punch_held:
				var charge := _punch_charge
				_was_punch_held = false
				_punch_charge = 0.0
				_fire_punch_now(is_giant, is_spin, charge)
			else:
				_glove_ext = 0.0
				_active_punch_scale = 2.45 if is_giant else (1.55 if is_spin else 1.0)
		1, 2:
			_glove_timer += delta
			_glove_ext = sin(clampf(_glove_timer / 0.22, 0.0, 1.0) * PI) * _punch_reach
			if _glove_timer >= 0.22:
				_glove_ext = 0.0
				_glove_state = 3
				_glove_timer = 0.0
		3:
			_glove_timer += delta
			if _glove_timer >= 0.02:
				_glove_state = 0
				_active_punch_scale = 2.45 if is_giant else (1.55 if is_spin else 1.0)


func _apply_glove_visual_pose(override_scale: float = -1.0) -> void:
	var is_giant := has_power(GameConfig.PowerType.GIANT_GLOVE)
	var is_spin := has_power(GameConfig.PowerType.SPIN_360)
	var gscale := override_scale if override_scale > 0.0 else (_active_punch_scale if (_glove_state == 1 or _glove_state == 2) else ((2.45 if is_giant else (1.55 if is_spin else 1.0)) * (1.0 + 0.55 * _punch_charge)))
	var gpos := Vector3(0.0, 0.0, -0.97 - _glove_ext - (gscale - 1.0) * 0.40)
	if is_instance_valid(_glove_mesh):
		_glove_mesh.scale = Vector3.ONE * gscale
		_glove_mesh.position = gpos
	if not is_equal_approx(_front_coil_ext, _glove_ext):
		_front_coil_ext = _glove_ext
		for coil in _spring_coils:
			if is_instance_valid(coil):
				_update_spring_multimesh(coil, _glove_ext)
	for sg in _spin_gloves:
		var spivot: Node3D = sg["pivot"]
		if not is_instance_valid(spivot) or not spivot.visible:
			continue
		var sglove: Node3D = sg["glove"]
		if is_instance_valid(sglove):
			sglove.scale = Vector3.ONE * gscale
			sglove.position = gpos
		if not is_equal_approx(float(sg.get("last_ext", -999.0)), _glove_ext):
			sg["last_ext"] = _glove_ext
			var scoil_mmi: MultiMeshInstance3D = sg.get("coil_mmi")
			if is_instance_valid(scoil_mmi):
				_update_spring_multimesh(scoil_mmi, _glove_ext)


func _trigger_punch_targets(is_giant: bool, is_spin: bool, charge: float = 0.0) -> void:
	var reach := (14.0 if is_giant else (14.5 if is_spin else 8.6)) * lerpf(1.0, 1.35, charge)
	var forward := -global_transform.basis.z
	if is_spin:
		shockwave_3d.emit(global_position + Vector3(0, 1, 0), Color("#facc15"), 14.5)
	var bonus := 1.0 + float(upg_punch) * 0.12
	for n in get_parent().get_children():
		if not (n is Kart3D) or n == self:
			continue
		var victim := n as Kart3D
		if not victim.is_alive or victim.is_falling or victim.spawn_shield_timer > 0.0:
			continue
		var diff := victim.global_position - global_position
		if absf(diff.y) > 4.2:
			continue
		diff.y = 0.0
		var dist := diff.length()
		if dist > reach + 2.8 or dist < 0.01:
			continue
		var dir := diff / dist
		if not is_spin and forward.dot(dir) < 0.16:
			continue
		var force := (95.0 if is_giant else (74.0 if is_spin else 62.0)) * lerpf(1.0, 1.85, charge)
		var dmg := (18.0 if is_giant else (15.0 if is_spin else 12.5)) * bonus * lerpf(1.0, 1.8, charge)
		var blocked := victim.has_power(GameConfig.PowerType.IRON_SHIELD) or victim.has_power(GameConfig.PowerType.PUNCH_LOCK)
		victim.apply_hit_3d(self, dir * (force * 0.88) * bonus + Vector3(0.0, 7.6 if is_giant else 4.8, 0.0), dmg, is_giant or is_spin or charge >= 0.55)
		hit_landed_3d.emit(self, victim, is_giant or is_spin, blocked)
	var arena := get_parent().get_parent().get_node_or_null("Arena3D") as Arena3D
	if arena != null and global_position.y < 2.2:
		for crate in arena.breakable_crates:
			if not crate["active"]:
				continue
			var diff: Vector3 = crate["pos"] - global_position
			diff.y = 0
			if diff.length() < reach + 2.8 and (is_spin or forward.dot(diff.normalized()) > 0.2):
				arena.smash_crate(crate, self)


func _update_wheels_and_visuals(delta: float) -> void:
	var steer_vis := clampf(_steer_visual * 0.42, -0.42, 0.42)
	if is_instance_valid(_steer_fl):
		_steer_fl.rotation.y = lerpf(_steer_fl.rotation.y, steer_vis, delta * 12.0)
	if is_instance_valid(_steer_fr):
		_steer_fr.rotation.y = lerpf(_steer_fr.rotation.y, steer_vis, delta * 12.0)

	for w in _wheel_meshes:
		if is_instance_valid(w):
			w.rotation.x -= speed * delta / 0.72

	_nitro_vis_cd -= delta
	var step_acc := is_player or _nitro_vis_cd <= 0.0
	if _nitro_vis_cd <= 0.0:
		_nitro_vis_cd = 0.11
	_update_nitro_visuals(false, step_acc)

	# Body hover lift & wobble
	var has_powers := not buff_timers.is_empty()
	var hover_on := has_powers and has_power(GameConfig.PowerType.PIT_HOVER)
	if is_instance_valid(_body_root):
		if hover_on:
			_body_root.position.y = 0.65 + sin(_time * 12.0) * 0.14
		elif _body_root.position.y > 0.001:
			_body_root.position.y = lerpf(_body_root.position.y, 0.0, delta * 10.0)
		var pitch := 0.0
		var roll := 0.0
		if is_on_floor() and _wall_fall_t <= 0.0:
			var fn := get_floor_normal()
			if fn.y <= 0.999:
				var normal := transform.basis.inverse() * fn
				var max_tilt := 0.92 if _is_skatepark_arena() else 0.75
				pitch = clampf(atan2(normal.z, maxf(normal.y, 0.25)), -max_tilt, max_tilt)
				roll = clampf(-atan2(normal.x, maxf(normal.y, 0.25)), -0.75, 0.75)
		if body_idx == 1 or CYBER_PILOT.presentation_enabled():
			var accel_visual := clampf((speed-_previous_visual_speed)/maxf(delta,0.006),-18,18)
			_previous_visual_speed = speed
			pitch += clampf(-accel_visual*.004,-.075,.075)
			roll += clampf(-_steer_visual*absf(speed)/30.0*.14,-.14,.14)
		var body_roll := roll + (sin(_time * 28.0) * 0.18 * wobble_timer if wobble_timer > 0.0 else 0.0)
		_body_root.rotation.x = lerpf(_body_root.rotation.x, pitch, minf(delta * 10.0, 1.0))
		_body_root.rotation.z = lerpf(_body_root.rotation.z, body_roll, minf(delta * 12.0, 1.0))

	# Power & Status Visuals
	var drone_on := is_instance_valid(_drone_node) and _drone_node.visible
	if drone_on:
		_drone_node.position.y = _drone_base_y + sin(_time * 6.5) * 0.13
		_drone_node.rotation.z = sin(_time * 3.1) * 0.055 - clampf(_smooth_turn, -1.0, 1.0) * 0.12
		_drone_node.rotation.x = -0.08 + cos(_time * 4.2) * 0.04
		_drone_node.rotation.y = lerp_angle(_drone_node.rotation.y, _get_drone_aim_local_yaw(), minf(1.0, delta * 9.0))
		for r_i in _drone_rotors.size():
			var rnode := _drone_rotors[r_i]
			if is_instance_valid(rnode):
				rnode.rotation.y += delta * (42.0 if (r_i % 2 == 0) else -42.0)
	if is_instance_valid(_spin_ring) and _spin_ring.visible:
		_spin_ring.rotation.y += delta * 8.0
	if has_powers or _any_power_vis:
		_any_power_vis = has_powers
		if is_instance_valid(_iron_shield_mesh):
			var sh_vis := has_powers and has_power(GameConfig.PowerType.IRON_SHIELD)
			if _iron_shield_mesh.visible != sh_vis: _iron_shield_mesh.visible = sh_vis
		if is_instance_valid(_punch_block_ring):
			var pb_vis := has_powers and has_power(GameConfig.PowerType.PUNCH_LOCK)
			if _punch_block_ring.visible != pb_vis: _punch_block_ring.visible = pb_vis
			if pb_vis: _punch_block_ring.rotation.y -= delta * 4.5
		if is_instance_valid(_machine_gun_node):
			var mg_vis := has_powers and has_power(GameConfig.PowerType.MACHINE_GUN)
			if _machine_gun_node.visible != mg_vis: _machine_gun_node.visible = mg_vis
		if is_instance_valid(_hover_ring):
			if _hover_ring.visible != hover_on: _hover_ring.visible = hover_on
	if is_instance_valid(_spawn_halo):
		var sp_vis := spawn_shield_timer > 0.0 and not kart_name.is_empty()
		if _spawn_halo.visible != sp_vis: _spawn_halo.visible = sp_vis
		if sp_vis: _spawn_halo.rotation.y += delta * 3.0
	if is_instance_valid(_jam_ring):
		var jm_vis := tyre_jam_timer > 0.0
		if _jam_ring.visible != jm_vis: _jam_ring.visible = jm_vis
		if jm_vis: _jam_ring.rotation.y -= delta * 3.5
	var drone_lift := (2.40 if _cached_is_muscle else 1.85) if drone_on else 0.0
	var gun_on := is_instance_valid(_machine_gun_node) and _machine_gun_node.visible
	var hud_lift := maxf(drone_lift, maxf(0.0, (_gun_top_y + 0.55) - 3.42) if gun_on else 0.0)
	if is_instance_valid(_hp_bar_bg):
		_hp_bar_bg.position.y = 3.42 + hud_lift
	if is_instance_valid(_hp_bar_fill):
		_hp_bar_fill.position.y = 3.42 + hud_lift
	if is_instance_valid(_lock_marker):
		var lk_vis := punch_lock_timer > 0.0
		if _lock_marker.visible != lk_vis: _lock_marker.visible = lk_vis
		if lk_vis:
			_lock_marker.rotation.y += delta * 4.0
			_lock_marker.position.y = (5.05 if _cached_is_muscle else 4.4) + hud_lift
	if is_instance_valid(_name_label) and _name_label.visible:
		_name_label.position.y = (4.75 if _cached_is_muscle else 4.1) + hud_lift
	if is_instance_valid(_streak_aura):
		var st_vis := streak >= 2
		if _streak_aura.visible != st_vis: _streak_aura.visible = st_vis
		if st_vis: _streak_aura.rotation.y += delta * 4.0
	if is_instance_valid(_leader_crown):
		if _leader_crown.visible != is_leader: _leader_crown.visible = is_leader
		if is_leader:
			_leader_crown.rotation.y += delta * 2.2
			_leader_crown.position.y = (5.65 if _cached_is_muscle else 5.05) + hud_lift + sin(_time * 3.8) * 0.14
			if is_instance_valid(_leader_crown_halo):
				var hpulse := 1.0 + 0.11 * sin(_time * 5.2)
				_leader_crown_halo.scale = Vector3(hpulse, 1.0, hpulse)
				_leader_crown_halo.rotation.y -= delta * 2.6


func collect_power_3d(p_type: int) -> void:
	if not is_alive or is_falling:
		return
	held_power = p_type
	Sound3D.play_pickup(Sound3D.gain_for_car(self, is_player))


func use_power_3d() -> void:
	if not input_enabled or not is_alive or is_falling or held_power == GameConfig.PowerType.NONE:
		return
	var p := held_power
	held_power = GameConfig.PowerType.NONE
	var dur: float = float(GameConfig.POWERS.get(p, {}).get("duration", GameConfig.POWER_DURATION)) + power_dur_bonus
	buff_timers[p] = dur
	active_power = p
	power_timer = dur
	if p == GameConfig.PowerType.DRONE_PUNCH:
		_drone_tick = 0.25
		_drone_reload_timer = 0.0
		if is_instance_valid(_drone_missile):
			_drone_missile.visible = true
	elif p == GameConfig.PowerType.SPIN_360:
		_spin_tick = 0.08
	elif p == GameConfig.PowerType.IRON_SHIELD:
		tyre_jam_timer = 0.0
		punch_lock_timer = 0.0
	elif p == GameConfig.PowerType.MACHINE_GUN:
		_gun_cooldown = 0.0
	Sound3D.play_power(p, Sound3D.gain_for_car(self, is_player))
	power_activated_3d.emit(self, p)
	_update_buff_meshes()


func has_power(p: int) -> bool:
	return float(buff_timers.get(p, 0.0)) > 0.0


func _update_buff_meshes() -> void:
	var has_spin := has_power(GameConfig.PowerType.SPIN_360)
	if has_spin:
		_ensure_spin_gloves()
	_jcb_blade.visible = has_power(GameConfig.PowerType.BULLDOZER)
	_drone_node.visible = has_power(GameConfig.PowerType.DRONE_PUNCH)
	_spin_ring.visible = has_spin
	for sg in _spin_gloves:
		var spivot: Node3D = sg["pivot"]
		if is_instance_valid(spivot):
			spivot.visible = has_spin
	if is_instance_valid(_machine_gun_node):
		_machine_gun_node.visible = has_power(GameConfig.PowerType.MACHINE_GUN)
	if is_instance_valid(_iron_shield_mesh):
		_iron_shield_mesh.visible = has_power(GameConfig.PowerType.IRON_SHIELD)
	if is_instance_valid(_punch_block_ring):
		_punch_block_ring.visible = has_power(GameConfig.PowerType.PUNCH_LOCK)


func _tick_powers(delta: float) -> void:
	for p in buff_timers.keys():
		buff_timers[p] = maxf(0.0, float(buff_timers[p]) - delta)
		if float(buff_timers[p]) <= 0.0:
			buff_timers.erase(p)
	if _drone_reload_timer > 0.0:
		_drone_reload_timer = maxf(0.0, _drone_reload_timer - delta)
		if _drone_reload_timer <= 0.0 and is_instance_valid(_drone_missile):
			_drone_missile.visible = true
	if has_power(GameConfig.PowerType.DRONE_PUNCH):
		_drone_tick -= delta
		if _drone_tick <= 0.0:
			_drone_tick = 1.35
			on_drone_missile_launched()
			drone_bomb_requested.emit(self)
	if not has_power(active_power):
		active_power = GameConfig.PowerType.NONE if buff_timers.is_empty() else int(buff_timers.keys().back())
	power_timer = float(buff_timers.get(active_power, 0.0))
	_update_buff_meshes()


func on_drone_missile_launched() -> void:
	_drone_reload_timer = 0.42
	if is_instance_valid(_drone_missile):
		_drone_missile.visible = false


func get_drone_missile_launch_pos() -> Vector3:
	if is_instance_valid(_drone_missile) and _drone_missile.is_inside_tree():
		return _drone_missile.global_position
	if is_instance_valid(_drone_node) and _drone_node.is_inside_tree():
		return _drone_node.global_position + Vector3(0.0, 0.25, 0.0)
	return global_position + Vector3(0.0, _drone_base_y + 0.25, 0.0)


func _get_drone_aim_local_yaw() -> float:
	var parent := get_parent()
	if parent == null:
		return 0.0
	var best: Kart3D = null
	var best_d := 72.0
	for n in parent.get_children():
		if n == self or not (n is Kart3D):
			continue
		var other := n as Kart3D
		if not other.is_alive or other.is_falling or other.spawn_shield_timer > 0.0:
			continue
		var d := global_position.distance_to(other.global_position)
		if d < best_d:
			best_d = d
			best = other
	if not is_instance_valid(best):
		return 0.0
	var world_dir := best.global_position - global_position
	world_dir.y = 0.0
	if world_dir.length_squared() < 0.01:
		return 0.0
	var local_dir := global_transform.basis.inverse() * world_dir.normalized()
	return atan2(-local_dir.x, -local_dir.z)


const MINIGUN_MOUNT_TABLE := {
	"sports": {"pos": Vector3(0.0, 2.00, -0.04), "scale": 1.52},
	"aero_gt": {"pos": Vector3(0.0, 2.19, -0.04), "scale": 1.52},
	"bulky": {"pos": Vector3(0.0, 2.68, 0.03), "scale": 1.62},
	"buggy": {"pos": Vector3(0.0, 2.42, 0.10), "scale": 1.50},
	"baja_striker": {"pos": Vector3(0.0, 2.60, 0.10), "scale": 1.52},
	"tank": {"pos": Vector3(0.0, 2.85, 0.03), "scale": 1.68},
	"apex_horizon": {"pos": Vector3(0.0, 2.85, 0.03), "scale": 1.68},
	"punch_muscle": {"pos": Vector3(0.0, 2.57, 0.14), "scale": 1.78},
}


const MINIGUN_PART_PALETTE := {
	"Barrels": "chrome",
	"Mount": "chrome",
	"Mounting_piece": "chrome",
	"Frame_peice": "chrome",
	"Main_body": "crimson",
	"Main_frame": "cobalt",
	"Base_frame": "cobalt",
	"Stationary_assembly": "cobalt",
	"Rotary_assembly": "gold",
	"Bracket": "gold",
	"Plug": "gold",
	"Case": "orange",
	"Belt_reciever": "orange",
	"Ejector": "orange",
	"Cable": "emerald",
	"Piston": "emerald",
	"Assembly_piece": "cyan_glow",
	"Camera": "cyan_glow",
}


static func _make_mg_mat(albedo: Color, metallic: float, roughness: float, normal_tex: Texture2D, emit: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.metallic = metallic
	mat.roughness = roughness
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if normal_tex != null:
		mat.normal_enabled = true
		mat.normal_texture = normal_tex
	if emit_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emit
		mat.emission_energy_multiplier = emit_energy
	return mat


static func _ensure_minigun_palette_mats(gun_root: Node3D) -> void:
	if not _mg_palette_mats.is_empty():
		return
	var norm_tex: Texture2D = null
	var stack: Array[Node] = [gun_root]
	while not stack.is_empty() and norm_tex == null:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var m: Material = (n as MeshInstance3D).get_active_material(0)
			if m is BaseMaterial3D:
				norm_tex = (m as BaseMaterial3D).normal_texture
		for ch in n.get_children():
			stack.append(ch)
	_mg_palette_mats = {
		"chrome": _make_mg_mat(Color("#e2e8f0"), 0.88, 0.20, norm_tex),
		"cobalt": _make_mg_mat(Color("#2563eb"), 0.55, 0.28, norm_tex),
		"crimson": _make_mg_mat(Color("#ef4444"), 0.45, 0.28, norm_tex),
		"gold": _make_mg_mat(Color("#facc15"), 0.78, 0.22, norm_tex),
		"orange": _make_mg_mat(Color("#f97316"), 0.48, 0.28, norm_tex),
		"emerald": _make_mg_mat(Color("#10b981"), 0.45, 0.30, norm_tex, Color("#10b981"), 0.35),
		"cyan_glow": _make_mg_mat(Color("#22d3ee"), 0.50, 0.20, norm_tex, Color("#06b6d4"), 1.35),
	}


static func _apply_minigun_palette(gun_root: Node3D) -> void:
	_ensure_minigun_palette_mats(gun_root)
	var stack: Array[Node] = [gun_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var mat_key := "cobalt"
			for prefix in MINIGUN_PART_PALETTE.keys():
				if mi.name.begins_with(String(prefix)):
					mat_key = String(MINIGUN_PART_PALETTE[prefix])
					break
			mi.material_override = _mg_palette_mats[mat_key]
		for ch in n.get_children():
			stack.append(ch)


func _get_minigun_mount(chassis_id: String) -> Dictionary:
	return MINIGUN_MOUNT_TABLE.get(chassis_id, {"pos": Vector3(0.0, 2.35, 0.03), "scale": 1.58})


func _step_machine_gun(delta: float) -> void:
	_gun_cooldown = maxf(0.0, _gun_cooldown - delta)
	var target_dir := -global_transform.basis.z
	target_dir.y = 0.0
	target_dir = target_dir.normalized()
	var parent := get_parent()
	if parent != null:
		var best: Kart3D = null
		var best_score := INF
		for n in parent.get_children():
			if n == self or not (n is Kart3D):
				continue
			var other := n as Kart3D
			if not other.is_alive or other.is_falling or other.spawn_shield_timer > 0.0:
				continue
			var diff := other.global_position - global_position
			var dist := diff.length()
			if dist > 65.0 or dist < 0.2:
				continue
			var align := target_dir.dot(Vector3(diff.x, 0.0, diff.z).normalized())
			var score := dist - align * 18.0
			if score < best_score:
				best_score = score
				best = other
		if is_instance_valid(best):
			var barrel_origin := (_machine_gun_node.global_position + Vector3(0.0, 0.58, 0.0)) if is_instance_valid(_machine_gun_node) else global_position
			var d := (best.global_position + Vector3(0.0, 0.9, 0.0)) - barrel_origin
			if d.length() > 0.1:
				target_dir = d.normalized()
	if is_instance_valid(_machine_gun_node):
		var local_dir := global_transform.basis.inverse() * target_dir
		_machine_gun_node.rotation.y = atan2(-local_dir.x, -local_dir.z)
		if punch_held and is_instance_valid(_gun_barrels):
			_gun_barrels.rotate_object_local(Vector3.UP, delta * 28.0)
	if punch_held and punch_lock_timer <= 0.0 and _gun_cooldown <= 0.0:
		_gun_cooldown = 0.12
		_gun_shot_parity = not _gun_shot_parity
		var muzzle := _gun_muzzle.global_position if is_instance_valid(_gun_muzzle) else (global_position + Vector3(0.0, 2.6, 0.0) + target_dir * 2.1)
		Sound3D.play_gun_shot(Sound3D.gain_for_car(self, is_player))
		gun_fired_3d.emit(self, muzzle, target_dir)


func _drone_auto_punch() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var best: Kart3D = null
	var best_d := 22.0
	for n in parent.get_children():
		if n == self or not (n is Kart3D):
			continue
		var other := n as Kart3D
		if not other.is_alive or other.is_falling or other.spawn_shield_timer > 0.0 or absf(other.global_position.y - global_position.y) > 4.2:
			continue
		var d := global_position.distance_to(other.global_position)
		if d < best_d:
			best_d = d
			best = other
	if is_instance_valid(best):
		var dir := (best.global_position - global_position)
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
		var blocked := best.has_power(GameConfig.PowerType.IRON_SHIELD)
		best.apply_hit_3d(self, dir * 42.0 + Vector3(0.0, 4.5, 0.0), 18.0, false)
		hit_landed_3d.emit(self, best, false, blocked)


func apply_hit_3d(attacker: Kart3D, impulse: Vector3, dmg: float, is_mega: bool, is_punch: bool = true) -> void:
	if not is_alive or is_falling or spawn_shield_timer > 0.0:
		return
	var involves_player := is_player or (is_instance_valid(attacker) and attacker.is_player)
	var hit_gain := Sound3D.GAIN_PLAYER if involves_player else Sound3D.gain_for_car(self, false)
	# Immunity Shield blocks all weapons, punches, rams & blasts; Punch Block blocks melee punches only.
	var shield_immune := has_power(GameConfig.PowerType.IRON_SHIELD)
	var punch_blocked := is_punch and has_power(GameConfig.PowerType.PUNCH_LOCK)
	if shield_immune or punch_blocked:
		Sound3D.play_shield_deflect(hit_gain)
		hit_flash = 0.25
		if shield_immune and is_instance_valid(attacker) and attacker != self and (is_punch or attacker.global_position.distance_to(global_position) < 8.5):
			var reb := (attacker.global_position - global_position)
			reb.y = 0.0
			reb = reb.normalized() if reb.length() > 0.05 else Vector3.FORWARD
			attacker.knockback_vel += reb * 46.0 + Vector3(0.0, 4.8, 0.0)
			attacker.knockback_vel.y = minf(attacker.knockback_vel.y, 6.5)
			attacker.wobble_timer = 0.8
			attacker.hit_flash = 0.35
		return

	if is_instance_valid(attacker) and not attacker.is_player and not attacker.is_human_remote:
		var ds := GameConfig.get_difficulty_spec()
		var kb_m := float(ds["kb_mult"])
		impulse = Vector3(impulse.x * kb_m, impulse.y, impulse.z * kb_m)
		dmg *= float(ds["dmg_mult"])

	knockback_vel.x += impulse.x
	knockback_vel.z += impulse.z
	if impulse.y > 0.0:
		knockback_vel.y = clampf(maxf(knockback_vel.y, impulse.y), 0.0, 8.8)
	wobble_timer = 0.85 if is_mega else 0.45
	hit_flash = 0.5
	if attacker != null and attacker != self:
		last_attacker = attacker
		last_attack_time = Time.get_ticks_msec() / 1000.0
	Sound3D.play_hit(is_mega, hit_gain)
	if dmg > 0.0:
		var dealt := minf(hp, dmg)
		hp = maxf(0.0, hp - dmg)
		if is_instance_valid(attacker) and attacker != self:
			damage_dealt_3d.emit(attacker, dealt)
		_update_hp_bar()
		if hp <= 0.0:
			_trigger_elimination(attacker)


func fall_into_pit_3d(pit_pos: Vector3, trap_owner_id: int = -1) -> void:
	if not is_alive or is_falling:
		return
	if has_power(GameConfig.PowerType.PIT_HOVER) or spawn_shield_timer > 0.0 or trap_owner_id == get_instance_id():
		return
	is_falling = true
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	Sound3D.play_pit_fall(Sound3D.GAIN_PLAYER if is_player else Sound3D.gain_for_car(self, false))
	var killer: Kart3D = last_attacker if (is_instance_valid(last_attacker) and (Time.get_ticks_msec() / 1000.0 - last_attack_time) <= 6.0) else null
	if killer == null and trap_owner_id > 0 and is_instance_id_valid(trap_owner_id):
		var owner_obj := instance_from_id(trap_owner_id)
		if owner_obj is Kart3D and owner_obj != self:
			killer = owner_obj as Kart3D
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "global_position", pit_pos + Vector3(0.0, -8.5, 0.0), 0.45)
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.45)
	var k_id := killer.get_instance_id() if is_instance_valid(killer) else 0
	tw.chain().tween_callback(func():
		is_alive = false
		var k: Kart3D = instance_from_id(k_id) as Kart3D if (k_id != 0 and is_instance_id_valid(k_id)) else null
		eliminated_3d.emit(self, k)
		queue_free()
	)


func detach_wreck_data() -> Dictionary:
	if not is_instance_valid(_body_root):
		return {}
	for entry in _nitro_flames:
		var nroot: Node3D = entry.get("root")
		if is_instance_valid(nroot):
			nroot.visible = false
	for sg in _spin_gloves:
		var sroot := sg.get("root") as Node3D
		if is_instance_valid(sroot):
			sroot.visible = false
	var proxy := _body_root.get_node_or_null("BotShadowProxy") as Node3D
	if is_instance_valid(proxy):
		proxy.visible = false
	for hm in _headlight_mats:
		if is_instance_valid(hm):
			hm.emission_enabled = false
	var paint_col: Color = GameConfig.PAINTS[clampi(paint_idx, 0, GameConfig.PAINTS.size() - 1)]["primary"]
	var w := _body_root
	var wheels_dup := _wheel_meshes.duplicate()
	var coils_dup := _spring_coils.duplicate()
	var g_pivot := _glove_pivot
	var g_mesh := _glove_mesh
	_body_root = null
	_glove_pivot = null
	_glove_mesh = null
	_wheel_meshes.clear()
	_spring_coils.clear()
	w.position = Vector3.ZERO
	return {
		"wreck": w,
		"wheels": wheels_dup,
		"glove_pivot": g_pivot,
		"glove_mesh": g_mesh,
		"spring_coils": coils_dup,
		"paint_col": paint_col,
		"hull_w": _hull_width,
		"hull_l": _hull_len,
		"is_muscle": _cached_is_muscle,
	}


func detach_wreck_visual() -> Node3D:
	return detach_wreck_data().get("wreck") as Node3D


func _trigger_elimination(killer: Kart3D) -> void:
	if is_falling:
		return
	is_falling = true
	crash_eliminated = true
	input_enabled = false
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var involves_player := is_player or (is_instance_valid(killer) and killer.is_player)
	var ko_gain := Sound3D.GAIN_FULL if involves_player else Sound3D.gain_for_crash(global_position, false)
	Sound3D.play_ko(killer.streak + 1 if is_instance_valid(killer) else 1, ko_gain, involves_player)
	is_alive = false
	eliminated_3d.emit(self, killer)
	queue_free()


func _update_ai(delta: float) -> void:
	var diff_spec := GameConfig.get_difficulty_spec()
	_ai_unstuck_cd = maxf(0.0, _ai_unstuck_cd - delta)
	_ai_punch_cd = maxf(0.0, _ai_punch_cd - delta)
	_ai_avoid_timer = maxf(0.0, _ai_avoid_timer - delta)
	if _ai_avoid_timer <= 0.0:
		_ai_avoid_target = null

	if _ai_unstuck_timer > 0.0:
		_ai_unstuck_timer = maxf(0.0, _ai_unstuck_timer - delta)
		punch_held = false
		return

	_ai_roam_timer = maxf(0.0, _ai_roam_timer - delta)

	var arena := get_parent().get_parent().get_node_or_null("Arena3D") as Arena3D
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	if _ai_progress_pos == Vector3.ZERO:
		_ai_progress_pos = global_position
	_ai_progress_timer += delta
	if _ai_progress_timer >= 1.15:
		var moved_2d := Vector2(global_position.x - _ai_progress_pos.x, global_position.z - _ai_progress_pos.z).length()
		_ai_progress_timer = 0.0
		_ai_progress_pos = global_position
		if moved_2d < 4.2 and _ai_unstuck_cd <= 0.0:
			_ai_trigger_unstuck(arena, true)
			return

	if _ai_throttle > 0.45 and horiz_spd < 2.2 and _ai_unstuck_cd <= 0.0:
		_ai_stuck_timer += delta
		if _ai_stuck_timer >= 0.72:
			_ai_trigger_unstuck(arena, true)
			return
	else:
		_ai_stuck_timer = maxf(0.0, _ai_stuck_timer - delta * 2.5)

	_ai_timer -= delta
	if _ai_timer <= 0.0 or not is_instance_valid(_ai_target) or not _ai_target.is_alive or _ai_target.is_falling or _ai_target == _ai_avoid_target:
		_ai_timer = _rng.randf_range(0.95, 1.75)
		_ai_target = _ai_select_target()

	var is_roaming := _ai_roam_timer > 0.0
	punch_held = false
	_ai_decision_cd -= delta
	var goal_dist := 999.0
	if _ai_decision_cd <= 0.0 or _ai_steer_cached == Vector2.ZERO:
		var react_step := float(diff_spec["decision_cd"]) + float(roster_idx % 3) * 0.01
		var ai_dt := maxf(delta, react_step) if _ai_decision_cd <= 0.0 else delta
		_ai_decision_cd = react_step
		_ai_sought_box = false
		var desired := Vector2.ZERO

		# Priority 1: temporary disperse / roam lane after breaking out of a pile or orbit loop.
		if is_roaming:
			var to_roam := Vector2(_ai_roam_target.x - global_position.x, _ai_roam_target.z - global_position.z)
			goal_dist = to_roam.length()
			if goal_dist < 10.0:
				_ai_roam_timer = 0.0
				is_roaming = false
			else:
				desired = to_roam.normalized()

		# Priority 2: seek uncrowded nearby Mystery Box if not holding a power.
		if not is_roaming and held_power == GameConfig.PowerType.NONE and arena != null:
			var box_pos := _ai_find_uncrowded_box(arena)
			if box_pos != Vector3.INF:
				var to_box := Vector2(box_pos.x - global_position.x, box_pos.z - global_position.z)
				goal_dist = to_box.length()
				desired = to_box.normalized()
				_ai_sought_box = true

		# Priority 3: spread engagement & flanking pursuit toward chosen opponent.
		if not is_roaming and not _ai_sought_box:
			if is_instance_valid(_ai_target):
				var diff := _ai_target.global_position - global_position
				var flat := Vector2(diff.x, diff.z)
				goal_dist = flat.length()
				var base_dir := flat.normalized() if goal_dist > 0.05 else Vector2(sin(rotation.y), cos(rotation.y))
				if goal_dist > 14.0:
					var perp := Vector2(-base_dir.y, base_dir.x) * _ai_flank_sign
					desired = (base_dir + perp * 0.28).normalized()
				else:
					desired = base_dir
			else:
				desired = Vector2(-global_position.x, -global_position.z).normalized()

		desired = _ai_apply_separation(ai_dt, arena, desired)
		desired = _ai_avoid_hazards_and_walls(arena, desired)
		_ai_steer_cached = desired.normalized() if desired.length() > 0.01 else Vector2.ZERO
	elif is_instance_valid(_ai_target):
		goal_dist = Vector2(_ai_target.global_position.x - global_position.x, _ai_target.global_position.z - global_position.z).length()
	var sought_box := _ai_sought_box
	steer_input = _ai_steer_cached

	# Angle-modulated throttle + continuous orbit detector prevents fixed-radius circling around targets/boxes.
	var angle_diff := 0.0
	if steer_input.length() > 0.08:
		var target_yaw := atan2(-steer_input.x, -steer_input.y)
		angle_diff = wrapf(target_yaw - rotation.y, -PI, PI)
		var abs_diff := absf(angle_diff)
		if abs_diff > 2.05 and goal_dist < 14.0:
			_ai_throttle = -0.35
		elif abs_diff > 1.25:
			_ai_throttle = 0.28
		elif abs_diff > 0.72:
			_ai_throttle = 0.62
		else:
			_ai_throttle = 1.0

		if abs_diff > 0.78 and horiz_spd > 4.0 and goal_dist < 22.0:
			_ai_orbit_accum += abs_diff * delta * 2.4
			if _ai_orbit_accum >= 4.2:
				_ai_trigger_unstuck(arena, true)
				return
		else:
			_ai_orbit_accum = maxf(0.0, _ai_orbit_accum - delta * 4.5)
	else:
		_ai_throttle = 1.0
		_ai_orbit_accum = 0.0

	if not is_roaming and not sought_box and is_instance_valid(_ai_target):
		var facing_target := absf(angle_diff) < 0.72 or has_power(GameConfig.PowerType.SPIN_360)
		if has_power(GameConfig.PowerType.MACHINE_GUN):
			var gun_cone := 0.38 if GameConfig.bot_difficulty == GameConfig.BotDifficulty.EASY else 0.62
			punch_held = goal_dist < 48.0 and absf(angle_diff) < gun_cone
		elif goal_dist < 9.6 and facing_target and _ai_punch_cd <= 0.0:
			punch_held = (_glove_state == 0)
		if held_power != GameConfig.PowerType.NONE and (goal_dist < 24.0 or held_power == GameConfig.PowerType.MACHINE_GUN or held_power == GameConfig.PowerType.IRON_SHIELD):
			if _rng.randf() < float(diff_spec["power_chance"]):
				use_power_3d()


func _ai_trigger_unstuck(arena: Arena3D, break_cluster: bool) -> void:
	_ai_stuck_timer = 0.0
	_ai_orbit_accum = 0.0
	_ai_crowd_timer = 0.0
	_ai_unstuck_timer = 0.56
	_ai_unstuck_cd = 1.45
	_ai_unstuck_turn = -1.0 if _rng.randf() < 0.5 else 1.0
	punch_held = false
	if break_cluster:
		if is_instance_valid(_ai_target):
			_ai_avoid_target = _ai_target
			_ai_avoid_timer = 3.2
		_ai_target = null
		_ai_pick_roam_point(arena)


func _ai_pick_roam_point(arena: Arena3D) -> void:
	var best_pt := Vector3.ZERO
	var best_score := -INF
	var parent := get_parent()
	if arena != null and not arena.open_spawn_points.is_empty():
		var pts := arena.open_spawn_points
		for _try in 8:
			var cand: Vector3 = pts[_rng.randi_range(0, pts.size() - 1)]
			var d := Vector2(cand.x - global_position.x, cand.z - global_position.z).length()
			if d < 24.0:
				continue
			var crowd := _count_cars_near(parent, cand, 22.0)
			var score := minf(d, 95.0) - float(crowd) * 35.0 - absf(cand.y - global_position.y) * 2.5
			if score > best_score:
				best_score = score
				best_pt = cand
	else:
		for _try in 8:
			var cand := Vector3(_rng.randf_range(-Arena3D.PILOT.half_w() + 28.0, Arena3D.PILOT.half_w() - 28.0), global_position.y, _rng.randf_range(-Arena3D.PILOT.half_h() + 26.0, Arena3D.PILOT.half_h() - 26.0))
			if arena != null and _is_near_pit(arena, cand, 13.0):
				continue
			var d := Vector2(cand.x - global_position.x, cand.z - global_position.z).length()
			if d < 28.0:
				continue
			var crowd := _count_cars_near(parent, cand, 24.0)
			var score := minf(d, 95.0) - float(crowd) * 35.0
			if score > best_score:
				best_score = score
				best_pt = cand
	_ai_roam_target = best_pt
	_ai_roam_timer = 2.0 if best_score > -INF else 0.0


func _count_cars_near(parent: Node, pos: Vector3, radius: float) -> int:
	if parent == null:
		return 0
	var count := 0
	for n in parent.get_children():
		if n == self or not (n is Kart3D):
			continue
		var k := n as Kart3D
		if k.is_alive and not k.is_falling and Vector2(k.global_position.x - pos.x, k.global_position.z - pos.z).length() < radius:
			count += 1
	return count


func _is_near_pit(arena: Arena3D, pos: Vector3, extra: float) -> bool:
	for p in arena.pits:
		var pp: Vector3 = p["pos"]
		if Vector2(pos.x - pp.x, pos.z - pp.z).length() < float(p["radius"]) + extra:
			return true
	return false


func _ai_select_target() -> Kart3D:
	var parent := get_parent()
	if parent == null:
		return null
	var karts: Array[Kart3D] = []
	for n in parent.get_children():
		if n is Kart3D:
			var k := n as Kart3D
			if k != self and k.is_alive and not k.is_falling:
				karts.append(k)
	if karts.is_empty():
		return null

	var best_kart: Kart3D = null
	var best_score := INF
	for other in karts:
		var diff := other.global_position - global_position
		var flat_d := Vector2(diff.x, diff.z).length()
		var score := flat_d + absf(diff.y) * 4.2
		var hunter_count := 0
		var crowd_count := 0
		for peer in karts:
			if peer == other:
				continue
			if peer._ai_target == other and not peer.is_player:
				hunter_count += 1
			if peer.global_position.distance_to(other.global_position) < 22.0:
				crowd_count += 1
		score += float(hunter_count) * 34.0
		if crowd_count >= 2:
			score += float(crowd_count - 1) * 26.0
		if other == _ai_avoid_target and karts.size() > 1:
			score += 90.0
		if other == _ai_target:
			score -= 12.0
		if other.is_player and hunter_count < 2 and flat_d < 40.0:
			score += float(GameConfig.get_difficulty_spec()["aggro_bonus"])
		score += _rng.randf_range(0.0, 8.0)
		if score < best_score:
			best_score = score
			best_kart = other
	return best_kart


func _ai_find_uncrowded_box(arena: Arena3D) -> Vector3:
	var parent := get_parent()
	var world := get_world_3d()
	var space := world.direct_space_state if world != null else null
	var ray_orig := global_position + Vector3(0.0, 1.05, 0.0)
	var best_pos := Vector3.INF
	var best_d := 26.0
	for m in arena.mystery_boxes:
		if not m["active"]:
			continue
		var mp: Vector3 = m["pos"]
		if absf(mp.y - global_position.y) > 4.5:
			continue
		var flat := Vector2(mp.x - global_position.x, mp.z - global_position.z)
		var d := flat.length()
		if d >= best_d:
			continue
		if space != null and d > 3.5:
			var ray_dir := Vector3(flat.x, 0.0, flat.y) / d
			if _cast_wall_ray(space, ray_orig, ray_dir, minf(d - 1.5, 22.0)) > 0.0:
				continue
		var contested := false
		var near_box := 0
		if parent != null:
			for n in parent.get_children():
				if n == self or not (n is Kart3D):
					continue
				var peer := n as Kart3D
				if not peer.is_alive or peer.is_falling:
					continue
				var pd := Vector2(mp.x - peer.global_position.x, mp.z - peer.global_position.z).length()
				if pd < 11.5:
					near_box += 1
				if pd < d * 0.85 or near_box >= 2:
					contested = true
					break
		if not contested:
			best_d = d
			best_pos = mp
	return best_pos


func _ai_apply_separation(delta: float, arena: Arena3D, desired: Vector2) -> Vector2:
	var parent := get_parent()
	if parent == null:
		return desired
	var close_others := 0
	var out := desired
	for n in parent.get_children():
		if n == self or not (n is Kart3D):
			continue
		var other := n as Kart3D
		if not other.is_alive or other.is_falling:
			continue
		var away := Vector2(global_position.x - other.global_position.x, global_position.z - other.global_position.z)
		var d := away.length()
		if d < 12.5:
			close_others += 1
		var min_sep := 5.5 if other == _ai_target else 11.0
		if d < min_sep and d > 0.05:
			var nrm := away / d
			out += nrm * ((min_sep - d) / min_sep) * 1.95
	if close_others >= 3 and _ai_roam_timer <= 0.0:
		_ai_crowd_timer += delta
		if _ai_crowd_timer >= 1.6:
			_ai_crowd_timer = 0.0
			_ai_avoid_target = _ai_target
			_ai_avoid_timer = 3.0
			_ai_pick_roam_point(arena)
	else:
		_ai_crowd_timer = maxf(0.0, _ai_crowd_timer - delta * 2.0)
	return out


func _ai_avoid_hazards_and_walls(arena: Arena3D, desired: Vector2) -> Vector2:
	var out := desired
	if arena != null and not has_power(GameConfig.PowerType.PIT_HOVER):
		for p in arena.pits:
			var pp: Vector3 = p["pos"]
			var pr := float(p["radius"]) + 9.5
			var away := Vector2(global_position.x - pp.x, global_position.z - pp.z)
			var dist := away.length()
			if dist < pr and dist > 0.05:
				var out_n := away / dist
				var tan_a := Vector2(-out_n.y, out_n.x)
				if tan_a.dot(desired) < 0.0:
					tan_a = -tan_a
				var urgency := (pr - dist) / pr
				out += out_n * (urgency * 3.2) + tan_a * (0.9 + urgency * 1.3)

	# Forward 3D wall/barrier raycasts (ignore drivable floor/ramp normals >= 0.45).
	var world := get_world_3d()
	var space := world.direct_space_state if world != null else null
	if space != null:
		var fwd3 := -global_transform.basis.z
		fwd3.y = 0.0
		if fwd3.length_squared() > 0.01:
			fwd3 = fwd3.normalized()
			var origin := global_position + Vector3(0.0, 1.05, 0.0)
			var right2 := Vector2(-fwd3.z, fwd3.x)
			var hit_l := _cast_wall_ray(space, origin, fwd3.rotated(Vector3.UP, 0.45), 11.5)
			var hit_r := _cast_wall_ray(space, origin, fwd3.rotated(Vector3.UP, -0.45), 11.5)
			var hit_c := _cast_wall_ray(space, origin, fwd3, 9.5)
			if hit_l > 0.0:
				out += right2 * hit_l * 2.8
			if hit_r > 0.0:
				out -= right2 * hit_r * 2.8
			if hit_c > 0.0:
				out += right2 * (_ai_flank_sign * hit_c * 3.1)

	var uses_custom_mesh := arena != null and (arena.antarctica_entry != null or arena.skate_entry != null or arena.volcano_entry != null or arena.snes_entry != null)
	if not uses_custom_mesh:
		if absf(global_position.x) > Arena3D.PILOT.half_w() - 18.0:
			out.x += -signf(global_position.x) * 2.6
		if absf(global_position.z) > Arena3D.PILOT.half_h() - 18.0:
			out.y += -signf(global_position.z) * 2.6
	return out


func _cast_wall_ray(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, reach: float) -> float:
	if _ai_ray_q == null:
		_ai_ray_q = PhysicsRayQueryParameters3D.new()
		_ai_ray_q.collision_mask = 1
	_ai_ray_q.exclude = [get_rid()]
	_ai_ray_q.from = origin
	_ai_ray_q.to = origin + dir * reach
	var hit := space.intersect_ray(_ai_ray_q)
	if hit.is_empty():
		return 0.0
	var nrm: Vector3 = hit["normal"]
	if nrm.y >= 0.45:
		return 0.0
	var hit_pos: Vector3 = hit["position"]
	var dist := origin.distance_to(hit_pos)
	return clampf((reach - dist) / reach, 0.0, 1.0)
