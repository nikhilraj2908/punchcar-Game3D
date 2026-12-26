extends Node3D
class_name VictoryCelebration
## Orchestrates the real-time 3D match victory celebration inside the active arena:
## safe flat location discovery via raycasts, winner car choreography, camera orbit,
## 3D particles/crown effects, winner UI banner, sound effects, and clean teardown.

enum State {
	INACTIVE,
	MATCH_END,
	VICTORY_INTRO,
	VICTORY_ANIMATION,
	VICTORY_IDLE,
	RESULTS,
}

signal skip_pressed
signal replay_pressed
signal lobby_pressed

@onready var victory_camera: VictoryCamera = $VictoryCamera
@onready var victory_effects: VictoryEffects = $VictoryEffects
@onready var victory_ui: VictoryUI = $VictoryUI

var state: int = State.INACTIVE
var winner_kart: Kart3D = null
var stage_pos := Vector3.ZERO
var stage_yaw := 0.0

var _elapsed := 0.0
var _idle_burst_timer := 0.0
var _summary: Dictionary = {}
var _arena: Arena3D = null
var _gameplay_cam: Camera3D = null
var _spawned_replacement := false
var _results_revealed := false

var _did_intro_sfx := false
var _did_hop_up := false
var _did_hop_land := false
var _did_punch1 := false
var _did_punch1_spark := false
var _did_fw1 := false
var _did_punch2 := false
var _did_punch2_spark := false
var _did_fw2 := false
var _did_wheelie_rev := false
var _did_wheelie_land := false
var _did_flash1 := false
var _did_flash2 := false
var _prev_headlight := 0.0


func _ready() -> void:
	set_process(false)
	victory_ui.skip_requested.connect(_on_ui_skip)
	victory_ui.replay_requested.connect(func(): replay_pressed.emit())
	victory_ui.lobby_requested.connect(func(): lobby_pressed.emit())


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func begin_celebration(p_arena: Arena3D, p_gameplay_cam: Camera3D, p_winner_kart: Kart3D, p_winner_profile: Dictionary, p_summary: Dictionary, p_other_karts: Array, p_surv_radius: float) -> void:
	cleanup()
	_arena = p_arena
	_gameplay_cam = p_gameplay_cam
	_summary = p_summary.duplicate(true)
	state = State.MATCH_END
	_elapsed = 0.0
	_idle_burst_timer = 0.0
	_results_revealed = false
	_reset_milestones()

	# Clear temporary match hazards & hide non-winning karts out of showcase range.
	if is_instance_valid(_arena):
		_arena.match_active = false
		_arena.frenzy_mode = false
		for h in _arena.tire_jam_hazards:
			var hn: Node = h.get("node")
			if is_instance_valid(hn):
				hn.queue_free()
		_arena.tire_jam_hazards.clear()

	# Pick safe flat presentation location with obstacle & raycast clearance.
	var placement := _find_safe_presentation_transform(_arena, p_winner_kart, p_surv_radius)
	stage_pos = placement["pos"]
	stage_yaw = float(placement["yaw"])

	for k in p_other_karts:
		if is_instance_valid(k) and k != p_winner_kart and k is Kart3D:
			var ok := k as Kart3D
			ok.set_physics_process(false)
			ok.input_enabled = false
			ok.collision_layer = 0
			ok.collision_mask = 0
			ok.visible = false

	# Reuse actual winning kart with its equipped customization, or reconstruct safely if fallen/disconnected.
	if is_instance_valid(p_winner_kart) and not p_winner_kart.is_falling:
		winner_kart = p_winner_kart
		_spawned_replacement = false
	else:
		var kart_scene := load("res://scenes/Kart3D.tscn") as PackedScene
		winner_kart = kart_scene.instantiate() as Kart3D
		get_parent().add_child(winner_kart)
		winner_kart.setup_kart(
			String(p_winner_profile.get("name", "Winner")),
			bool(p_summary.get("is_local_winner", false)),
			int(p_summary.get("winner_idx", 0)),
			int(p_winner_profile.get("body", 1)),
			int(p_winner_profile.get("paint", 1)),
			int(p_winner_profile.get("wheel", 1)),
			int(p_winner_profile.get("glove", 0)),
			int(p_winner_profile.get("trail", 0))
		)
		_spawned_replacement = true

	winner_kart.prepare_for_victory_celebration()
	winner_kart.visible = true
	winner_kart.global_position = stage_pos
	winner_kart.rotation = Vector3(0.0, stage_yaw, 0.0)

	var extent := winner_kart.get_celebration_bounds_extent()
	var space_state: PhysicsDirectSpaceState3D = _arena.get_world_3d().direct_space_state if is_instance_valid(_arena) and _arena.get_world_3d() != null else null
	victory_effects.setup_for_stage(stage_pos, stage_yaw, GameConfig.arena_index, extent.y + 0.55)
	victory_camera.begin_from_camera(_gameplay_cam, stage_pos, stage_yaw, extent, space_state)
	victory_ui.show_banner(_summary)

	Engine.time_scale = 0.55
	state = State.VICTORY_INTRO
	set_process(true)


func skip_to_results() -> void:
	if state == State.INACTIVE or _results_revealed:
		return
	Engine.time_scale = 1.0
	_elapsed = maxf(_elapsed, 6.0)
	_did_intro_sfx = true
	_did_hop_up = true
	_did_hop_land = true
	_did_punch1 = true
	_did_punch1_spark = true
	_did_fw1 = true
	_did_punch2 = true
	_did_punch2_spark = true
	_did_fw2 = true
	_did_wheelie_rev = true
	_did_wheelie_land = true
	_did_flash1 = true
	_did_flash2 = true
	if is_instance_valid(winner_kart):
		winner_kart.set_celebration_pose(0.0, 0.0, 0.0, 0.0, 0.0, 0.20, 0.0, 0.0, 0.28, 0.0, 0.32, 0.0, 0.0, 0.016)
	_reveal_results()


func cleanup() -> void:
	set_process(false)
	Engine.time_scale = 1.0
	state = State.INACTIVE
	_results_revealed = false
	if is_instance_valid(victory_camera):
		victory_camera.current = false
	if is_instance_valid(_gameplay_cam):
		_gameplay_cam.current = true
	if is_instance_valid(victory_effects):
		victory_effects.cleanup_effects()
	if is_instance_valid(victory_ui):
		victory_ui.hide_all()
	if _spawned_replacement and is_instance_valid(winner_kart):
		winner_kart.queue_free()
	winner_kart = null
	_spawned_replacement = false
	_arena = null
	_gameplay_cam = null


func _process(delta: float) -> void:
	if state == State.INACTIVE:
		return
	# Compensate delta if slow-mo time scale is ramping so timing matches wall clock closely.
	var real_dt := delta / maxf(0.15, Engine.time_scale)
	_elapsed += real_dt

	if _elapsed < 0.50:
		Engine.time_scale = lerpf(0.55, 1.0, clampf(_elapsed / 0.45, 0.0, 1.0))
		state = State.VICTORY_INTRO
	else:
		Engine.time_scale = 1.0
		if not _results_revealed and _elapsed >= 6.0:
			_reveal_results()
		elif not _results_revealed:
			state = State.VICTORY_ANIMATION

	_step_choreography(real_dt)
	victory_effects.step_effects(real_dt, state == State.VICTORY_IDLE or state == State.RESULTS)
	if is_instance_valid(winner_kart):
		victory_camera.update_celebration(_elapsed, winner_kart.global_position, stage_yaw, state == State.VICTORY_IDLE or state == State.RESULTS, real_dt)


func _step_choreography(dt: float) -> void:
	if not is_instance_valid(winner_kart):
		return
	var pending_spark := false
	var t := _elapsed

	if t >= 0.05 and not _did_intro_sfx:
		_did_intro_sfx = true
		Sound3D.play_victory_fanfare(Sound3D.GAIN_PLAYER)
		Sound3D.play_crowd_cheer(0.55)

	var body_y := 0.0
	var pitch := 0.0
	var roll := 0.0
	var fl_lift := 0.0
	var fr_lift := 0.0
	var steer := 0.0
	var rear_spin := 0.0
	var front_spin := 0.0
	var glove_pitch := 0.0
	var glove_yaw := 0.0
	var glove_ext := 0.0
	var headlight := 0.0
	var nitro := 0.0

	if t < 0.50:
		# 0.0 - 0.5s: Settle into spotlight
		var s := clampf(t / 0.50, 0.0, 1.0)
		glove_pitch = lerpf(0.0, 0.14, s)
	elif t < 1.50:
		# 0.5 - 1.5s: Front suspension compress -> bounce -> front wheels lift -> soft landing dust
		if t < 0.72:
			var f := sin(clampf((t - 0.50) / 0.22, 0.0, 1.0) * PI * 0.5)
			body_y = -0.11 * f
			pitch = -0.055 * f
			fl_lift = 0.06 * f
			fr_lift = 0.06 * f
			glove_pitch = lerpf(0.14, 0.06, f)
		elif t < 1.28:
			if not _did_hop_up:
				_did_hop_up = true
				Sound3D.play_glove_extend(0.45)
			var u := clampf((t - 0.72) / 0.56, 0.0, 1.0)
			var arc := sin(u * PI)
			body_y = arc * 0.94
			pitch = 0.16 * arc
			fl_lift = -0.10 * arc
			fr_lift = -0.10 * arc
			glove_pitch = 0.14 + 0.18 * arc
			rear_spin = 6.0 * dt
			front_spin = 6.0 * dt
		else:
			if not _did_hop_land:
				_did_hop_land = true
				Sound3D.play_car_land(Sound3D.GAIN_PLAYER)
				victory_effects.trigger_landing_dust(winner_kart.global_position)
			var u := clampf((t - 1.28) / 0.22, 0.0, 1.0)
			var dip := sin(u * PI)
			body_y = -0.10 * dip
			pitch = -0.045 * dip
			fl_lift = 0.06 * dip
			fr_lift = 0.06 * dip
			glove_pitch = lerpf(0.14, 0.44, u)
	elif t < 3.00:
		# 1.5 - 3.0s: Boxing glove raises and throws TWO celebratory uppercuts with golden sparks
		if t < 2.24:
			if not _did_punch1 and t >= 1.55:
				_did_punch1 = true
				Sound3D.play_glove_extend(Sound3D.GAIN_PLAYER)
				Sound3D.play_punch_whoosh(true, Sound3D.GAIN_PLAYER)
			if not _did_fw1 and t >= 1.66:
				_did_fw1 = true
				victory_effects.trigger_fireworks()
			var u := clampf((t - 1.56) / 0.64, 0.0, 1.0)
			var p := sin(u * PI)
			glove_pitch = lerpf(0.42, 0.52, p)
			glove_yaw = -0.14 * p
			glove_ext = p * 4.3
			pitch = -0.065 * p
			roll = 0.04 * p
			body_y = -0.04 * p
			if u >= 0.45 and not _did_punch1_spark:
				_did_punch1_spark = true
				pending_spark = true
		else:
			if not _did_punch2 and t >= 2.26:
				_did_punch2 = true
				Sound3D.play_glove_extend(Sound3D.GAIN_PLAYER)
				Sound3D.play_punch_whoosh(true, Sound3D.GAIN_PLAYER)
			if not _did_fw2 and t >= 2.45:
				_did_fw2 = true
				victory_effects.trigger_fireworks()
			var u := clampf((t - 2.26) / 0.68, 0.0, 1.0)
			var p := sin(u * PI)
			glove_pitch = lerpf(0.42, 0.58, p)
			glove_yaw = 0.16 * p
			glove_ext = p * 4.9
			pitch = -0.08 * p
			roll = -0.045 * p
			body_y = -0.05 * p
			if u >= 0.45 and not _did_punch2_spark:
				_did_punch2_spark = true
				pending_spark = true
	elif t < 4.50:
		# 3.0 - 4.5s: Controlled celebratory wheelie, spinning rear wheels, equipped nitro burst, realistic landing
		if t < 4.08:
			if not _did_wheelie_rev:
				_did_wheelie_rev = true
				Sound3D.play_engine_rev(Sound3D.GAIN_PLAYER)
			var u := clampf((t - 3.00) / 1.08, 0.0, 1.0)
			var w_curve := sin(u * PI)
			var w_ang := 0.27 * pow(maxf(0.0, w_curve), 0.72)
			pitch = w_ang
			# Pivot cleanly around rear axle (+1.52 Z) so rear tires stay grounded while front wheels lift.
			body_y = 1.52 * sin(w_ang)
			fl_lift = -0.08 * w_curve
			fr_lift = -0.08 * w_curve
			rear_spin = 20.0 * dt
			glove_pitch = 0.34 + 0.12 * w_curve
			glove_ext = 0.30 * w_curve
			nitro = 0.95
		else:
			if not _did_wheelie_land:
				_did_wheelie_land = true
				Sound3D.play_car_land(Sound3D.GAIN_PLAYER)
				victory_effects.trigger_landing_dust(winner_kart.global_position)
			var u := clampf((t - 4.08) / 0.42, 0.0, 1.0)
			var dip := sin(u * PI)
			body_y = -0.09 * dip
			pitch = -0.04 * dip
			fl_lift = 0.06 * dip
			fr_lift = 0.06 * dip
			glove_pitch = lerpf(0.34, 0.28, u)
			glove_ext = 0.25
			steer = lerpf(0.0, 0.20, u)
	elif t < 6.00:
		# 4.5 - 6.0s: Settles into heroic front 3/4 pose + double headlight flash
		var f := clampf((t - 4.50) / 0.50, 0.0, 1.0)
		steer = 0.20
		glove_pitch = lerpf(0.28, 0.26, f)
		glove_ext = 0.30
		body_y = sin((t - 4.50) * 3.0) * 0.015
		if (t >= 4.66 and t <= 4.86) or (t >= 5.08 and t <= 5.28):
			headlight = 5.4
			if t < 4.95 and not _did_flash1:
				_did_flash1 = true
				Sound3D.play_pickup(0.35)
			elif t >= 5.08 and not _did_flash2:
				_did_flash2 = true
				Sound3D.play_pickup(0.35)
	else:
		# 6.0s+: Subtle looping victory idle
		var idle_t := t - 6.00
		steer = 0.20 + sin(idle_t * 1.1) * 0.06
		body_y = sin(idle_t * 2.8) * 0.025
		pitch = sin(idle_t * 2.8 - 0.5) * 0.014
		glove_pitch = 0.26 + sin(idle_t * 2.2) * 0.06
		glove_ext = 0.28 + maxf(0.0, sin(idle_t * 1.6)) * 0.32
		rear_spin = 1.4 * dt
		front_spin = 1.4 * dt
		if fmod(idle_t, 4.2) < 0.16:
			headlight = 4.2
		_idle_burst_timer += dt
		if _idle_burst_timer >= 3.4:
			_idle_burst_timer = 0.0
			victory_effects.trigger_fireworks()

	winner_kart.set_celebration_pose(
		body_y, pitch, roll, fl_lift, fr_lift, steer,
		rear_spin, front_spin, glove_pitch, glove_yaw, glove_ext,
		headlight, nitro, dt
	)
	if pending_spark:
		victory_effects.trigger_punch_sparks(winner_kart.get_celebration_glove_tip_world())
	_prev_headlight = headlight


func _reveal_results() -> void:
	if _results_revealed:
		return
	_results_revealed = true
	state = State.RESULTS
	victory_ui.show_results(_summary)
	Sound3D.play_reward_chime(Sound3D.GAIN_PLAYER)


func _on_ui_skip() -> void:
	skip_to_results()
	skip_pressed.emit()


func _reset_milestones() -> void:
	_did_intro_sfx = false
	_did_hop_up = false
	_did_hop_land = false
	_did_punch1 = false
	_did_punch1_spark = false
	_did_fw1 = false
	_did_punch2 = false
	_did_punch2_spark = false
	_did_fw2 = false
	_did_wheelie_rev = false
	_did_wheelie_land = false
	_did_flash1 = false
	_did_flash2 = false
	_prev_headlight = 0.0


func _find_safe_presentation_transform(arena: Arena3D, kart: Kart3D, surv_radius: float) -> Dictionary:
	var fallback_pos := Vector3(0.0, 0.05, 78.0)
	var fallback_yaw := 0.25
	if not is_instance_valid(arena):
		return {"pos": fallback_pos, "yaw": fallback_yaw}

	var candidates: Array[Vector3] = [
		Vector3(0.0, 0.0, 78.0),
		Vector3(0.0, 0.0, -78.0),
		Vector3(-118.0, 0.0, 0.0),
		Vector3(118.0, 0.0, 0.0),
		Vector3(-56.0, 0.0, 82.0),
		Vector3(56.0, 0.0, 82.0),
		Vector3(-56.0, 0.0, -82.0),
		Vector3(56.0, 0.0, -82.0),
	]
	if GameConfig.arena_index == 2:
		candidates.insert(0, Vector3(0.0, 0.0, -68.0))
		candidates.insert(1, Vector3(-125.0, 0.0, 24.0))
		candidates.insert(2, Vector3(125.0, 0.0, 24.0))
	elif GameConfig.arena_index == 5:
		candidates.insert(0, Vector3(0.0, 0.0, 0.0))
		candidates.insert(1, Vector3(-42.0, 0.0, 38.0))
		candidates.insert(2, Vector3(42.0, 0.0, 38.0))
	if is_instance_valid(kart) and not kart.is_falling:
		candidates.insert(0, Vector3(kart.global_position.x, 0.0, kart.global_position.z))
	# Dense grid ring backup in case survival ring shrank heavily.
	for r in [46.0, 62.0, 78.0, 96.0]:
		for a_deg in range(0, 360, 30):
			var a := deg_to_rad(float(a_deg))
			candidates.append(Vector3(cos(a) * r, 0.0, sin(a) * r))

	var space_state: PhysicsDirectSpaceState3D = arena.get_world_3d().direct_space_state if arena.get_world_3d() != null else null
	var best_score := -INF
	var best_pos := fallback_pos
	var best_yaw := fallback_yaw

	for c in candidates:
		if not _is_spot_hazard_free(arena, c, surv_radius):
			continue
		var ground_check := _raycast_flat_floor(space_state, c)
		if not bool(ground_check["ok"]):
			continue
		var gpos := Vector3(c.x, float(ground_check["y"]) + 0.04, c.z)
		var yaw_res := _best_open_facing_yaw(space_state, arena, gpos, surv_radius)
		var front_clear := float(yaw_res["clear"])
		if front_clear < 19.5:
			continue
		# Prefer scenic well-centered spots with maximum open arena panorama.
		var score := float(yaw_res.get("score", front_clear)) - absf(c.x) * 0.05 - absf(c.z) * 0.03
		if score > best_score:
			best_score = score
			best_pos = gpos
			best_yaw = float(yaw_res["yaw"])
			if best_score > 26.0 and candidates.find(c) > 0:
				break

	return {"pos": best_pos, "yaw": best_yaw}


func _is_spot_hazard_free(arena: Arena3D, pos: Vector3, surv_radius: float) -> bool:
	var max_x := Arena3D.HALF_W - 22.0
	var max_z := Arena3D.HALF_H - 20.0
	if absf(pos.x) > max_x or absf(pos.z) > max_z:
		return false
	if Vector2(pos.x, pos.z).length() > surv_radius - 13.5:
		return false

	# Clear of all permanent plasma pits and temporary black holes.
	for p in arena.pits:
		var ppos: Vector3 = p["pos"]
		var prad := float(p.get("r", 15.0))
		if Vector2(pos.x - ppos.x, pos.z - ppos.z).length() < prad + 12.0:
			return false

	# Clear of diagonal overpass bridge & ramps (avoid sitting under or on ramps).
	var cos_b := cos(-Arena3D.BRIDGE_ANGLE)
	var sin_b := sin(-Arena3D.BRIDGE_ANGLE)
	var bx := pos.x * cos_b - pos.z * sin_b
	var bz := pos.x * sin_b + pos.z * cos_b
	if absf(bx) < Arena3D.BRIDGE_HALF_W + 6.5 and absf(bz) < Arena3D.BRIDGE_DECK_HALF_L + Arena3D.BRIDGE_RAMP_LEN + 6.0:
		return false

	# Clear of L-barriers at (+-38, +-34).
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			if Vector2(pos.x - sx * 38.0, pos.z - sz * 34.0).length() < 20.5:
				return false

	# Clear of Sky Deck twin-level crossings at (+-143, z in -60..60).
	if GameConfig.arena_index == 4 and absf(absf(pos.x) - 143.0) < 22.0 and absf(pos.z) < 68.0:
		return false

	# Clear of tire stacks, active crates & mystery boxes.
	for tc in [Vector2(-140, -86), Vector2(140, -86), Vector2(-140, 86), Vector2(140, 86), Vector2(-52, -92), Vector2(52, 92)]:
		if Vector2(pos.x, pos.z).distance_to(tc) < 13.0:
			return false
	for cr in arena.breakable_crates:
		if cr.get("active", false):
			var cpos: Vector3 = cr["pos"]
			if Vector2(pos.x - cpos.x, pos.z - cpos.z).length() < 9.5:
				return false
	for mb in arena.mystery_boxes:
		if mb.get("active", false):
			var mpos: Vector3 = mb["pos"]
			if Vector2(pos.x - mpos.x, pos.z - mpos.z).length() < 12.5:
				return false

	return true


func _raycast_flat_floor(space_state: PhysicsDirectSpaceState3D, center: Vector3) -> Dictionary:
	if space_state == null:
		return {"ok": true, "y": 0.0}
	var sum_y := 0.0
	var offsets := [Vector2.ZERO, Vector2(3.2, 0.0), Vector2(-3.2, 0.0), Vector2(0.0, 3.2), Vector2(0.0, -3.2)]
	for off in offsets:
		var from := Vector3(center.x + off.x, 18.0, center.z + off.y)
		var to := Vector3(center.x + off.x, -4.0, center.z + off.y)
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		var hit := space_state.intersect_ray(q)
		if hit.is_empty():
			return {"ok": false, "y": 0.0}
		var hy: float = float((hit["position"] as Vector3).y)
		var hn: Vector3 = hit["normal"]
		if absf(hy) > 0.25 or hn.y < 0.98:
			return {"ok": false, "y": 0.0}
		sum_y += hy
	return {"ok": true, "y": sum_y / float(offsets.size())}


func _best_open_facing_yaw(space_state: PhysicsDirectSpaceState3D, arena: Arena3D, gpos: Vector3, surv_radius: float) -> Dictionary:
	var best_clear := 26.0
	var best_yaw := atan2(gpos.x, gpos.z)
	if gpos.length() < 1.0:
		best_yaw = PI
	if space_state == null:
		return {"yaw": best_yaw, "clear": best_clear, "score": best_clear}

	var max_score := -INF
	for k in 12:
		var yaw := float(k) * TAU / 12.0
		var front_clear := INF
		for deg in [-35.0, 0.0, 35.0]:
			var ray_ang := yaw + PI + deg_to_rad(deg)
			var dir := Vector3(sin(ray_ang), 0.0, cos(ray_ang))
			var start_p := gpos + Vector3(0.0, 2.0, 0.0)
			var end_p := start_p + dir * 26.0
			var hit := space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start_p, end_p, 1))
			var d := 26.0 if hit.is_empty() else start_p.distance_to(hit["position"] as Vector3)
			front_clear = minf(front_clear, d)
			var cam_probe := gpos + dir * 18.0
			if absf(cam_probe.x) > Arena3D.HALF_W - 6.0 or absf(cam_probe.z) > Arena3D.HALF_H - 6.0 or Vector2(cam_probe.x, cam_probe.z).length() > surv_radius - 2.5:
				front_clear = minf(front_clear, 8.0)
			for p in arena.pits:
				var pit_pos: Vector3 = p["pos"]
				if Vector2(cam_probe.x - pit_pos.x, cam_probe.z - pit_pos.z).length() < float(p.get("r", 14.0)) + 2.5:
					front_clear = minf(front_clear, 11.0)
		# Point the kart's rear (+Z) toward arena center so the camera looks across the whole arena behind the car.
		var arena_backdrop_bonus := Vector2(sin(yaw), cos(yaw)).dot(Vector2(-gpos.x, -gpos.z).normalized()) * 5.0 if gpos.length() > 1.0 else 0.0
		if front_clear + arena_backdrop_bonus > max_score:
			max_score = front_clear + arena_backdrop_bonus
			best_clear = front_clear
			best_yaw = yaw
	return {"yaw": best_yaw, "clear": best_clear, "score": max_score}
