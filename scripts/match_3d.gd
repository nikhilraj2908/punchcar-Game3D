extends Node3D
## Root 3D Match Controller: spawns karts at 12 Blast Gates, handles 9 tactical powers,
## countdown, frenzy mode, survival shrinking ring, 3D particle FX, camera shake, and 3 game modes.

const KART_SCENE := preload("res://scenes/Kart3D.tscn")
const LOBBY_PATH := "res://scenes/Lobby3D.tscn"

const BOT_NAMES := [
	"CyberFang", "IronBrawler", "TurboViper", "NeonDrifter",
	"VoltCrusher", "PlasmaRex", "ApexKnight", "BlazeFist",
	"FrostBite", "TitanCore", "ShadowSpin"
]

var match_time := 0.0
var time_left := 180.0
var playing := false
var countdown_timer := 0.0
var _last_cd_num := -1
var _frenzy_announced := false
var survival_ring_radius := 210.0

var roster_kills: Array[int] = []
var roster_streaks: Array[int] = []
var roster_names: Array[String] = []
var roster_paints: Array[int] = []
var alive_karts: Array[Kart3D] = []
var player_kart: Kart3D = null

var _fx_items: Array[Dictionary] = []
var _cam_shake := 0.0
var _last_cam_target := Vector3.ZERO
var _last_cam_yaw := 0.0
var _rng := RandomNumberGenerator.new()
var _round_generation := 0
var _power_block_hint_at := -10.0
var _last_leaderboard := ""
var _camera_initialized := false
var _survival_player_rank := 0

@onready var arena: Arena3D = $Arena3D
@onready var karts_root: Node3D = $Karts
@onready var fx_root: Node3D = $FX
@onready var camera: Camera3D = $Camera3D
@onready var hud: CanvasLayer = $HUD3D


func _ready() -> void:
	_rng.randomize()
	arena.pit_entered.connect(_on_pit_entered)
	arena.mystery_collected.connect(_on_mystery_collected)
	arena.mystery_blocked.connect(_on_mystery_blocked)
	arena.boost_pad_hit.connect(_on_boost_pad_hit)
	arena.tire_bounced.connect(_on_tire_bounced)
	arena.crate_smashed.connect(_on_crate_smashed)
	arena.tire_jam_triggered.connect(_on_tire_jam_triggered)
	hud.exit_requested.connect(func(): get_tree().change_scene_to_file(LOBBY_PATH))
	hud.replay_requested.connect(start_match)
	hud.camera_cycle_requested.connect(_cycle_camera)
	start_match()


func start_match() -> void:
	_round_generation += 1
	_last_leaderboard = ""
	_camera_initialized = false
	_survival_player_rank = 0
	arena.reset_round()
	for c in karts_root.get_children():
		karts_root.remove_child(c)
		c.queue_free()
	for f in fx_root.get_children():
		fx_root.remove_child(f)
		f.queue_free()
	alive_karts.clear()
	_fx_items.clear()
	player_kart = null

	var mode_cfg: Dictionary = GameConfig.MODES[GameConfig.mode_index]
	match_time = 0.0
	time_left = float(mode_cfg["duration"])
	countdown_timer = 3.2
	_last_cd_num = 4
	_frenzy_announced = false
	arena.frenzy_mode = false
	survival_ring_radius = 210.0
	arena.set_survival_ring(survival_ring_radius, false)
	playing = true

	var total := 1 + GameConfig.bot_count
	roster_kills.clear()
	roster_streaks.clear()
	roster_names.clear()
	roster_paints.clear()
	for i in total:
		roster_kills.append(0)
		roster_streaks.append(0)
		if i == 0:
			roster_names.append("YOU")
			roster_paints.append(GameConfig.paint_index)
		else:
			roster_names.append(BOT_NAMES[(i - 1) % BOT_NAMES.size()])
			roster_paints.append((i + 2) % GameConfig.PAINTS.size())
		_spawn_kart(i)


func _spawn_kart(roster_idx: int) -> void:
	var k := KART_SCENE.instantiate() as Kart3D
	# Same south-centre Gate 07 slot as the web reference (index 7).
	var gate_idx := 7 if roster_idx == 0 else (roster_idx - 1 if roster_idx <= 7 else roster_idx)
	gate_idx %= maxi(1, arena.gate_positions.size())
	var pos: Vector3 = arena.gate_positions[gate_idx] if not arena.gate_positions.is_empty() else Vector3(0, 1, 20)
	arena.open_gate(gate_idx)
	karts_root.add_child(k)
	k.look_at_from_position(pos, Vector3.ZERO, Vector3.UP)

	if roster_idx == 0:
		k.setup_kart("YOU", true, 0, GameConfig.body_index, GameConfig.paint_index, GameConfig.wheel_index, GameConfig.glove_index, GameConfig.trail_index)
		player_kart = k
		_last_cam_target = pos
		_last_cam_yaw = k.rotation.y
		hud.bind_match(player_kart, arena)
	else:
		var b_name: String = roster_names[roster_idx]
		var b_paint: int = roster_paints[roster_idx]
		k.setup_kart(b_name, false, roster_idx, roster_idx % 4, b_paint, roster_idx % 4, roster_idx % 4, roster_idx % 3)

	k.kills = roster_kills[roster_idx]
	k.streak = roster_streaks[roster_idx]
	k.boost_timer = 0.65
	k.speed = 12.0
	k.input_enabled = countdown_timer <= 0.0
	k.set_physics_process(k.input_enabled)
	k.eliminated_3d.connect(_on_kart_eliminated)
	k.power_activated_3d.connect(_on_power_activated)
	k.hit_landed_3d.connect(_on_hit_landed)
	k.shockwave_3d.connect(_spawn_shockwave)
	k.gun_fired_3d.connect(_on_gun_fired)
	k.drone_bomb_requested.connect(_on_drone_bomb_requested)
	alive_karts.append(k)


func _process(delta: float) -> void:
	if is_instance_valid(player_kart):
		Sound3D.set_listener(player_kart.global_position, true)
	else:
		Sound3D.set_listener(_last_cam_target, _camera_initialized)
	_step_fx(delta)
	_update_camera(delta)
	if not playing:
		return

	if countdown_timer > 0.0:
		countdown_timer -= delta
		var num := ceili(countdown_timer)
		if num != _last_cd_num and num >= 1 and num <= 3:
			_last_cd_num = num
			Sound3D.play_countdown(false)
			hud.show_countdown(str(num))
		elif countdown_timer <= 0.0:
			Sound3D.play_countdown(true)
			arena.match_active = true
			hud.show_countdown("FIGHT!")
		for k in alive_karts:
			if is_instance_valid(k):
				k.set_physics_process(false)
		return
	else:
		for k in alive_karts:
			if is_instance_valid(k) and not k.is_physics_processing():
				k.input_enabled = true
				k.set_physics_process(true)

	match_time += delta
	time_left = maxf(0.0, time_left - delta)

	# Trap Circle Vortex Pull
	for p in arena.pits:
		if not p.get("is_trap", false):
			continue
		var p_pos: Vector3 = p["pos"]
		var owner_id: int = int(p.get("owner_id", -1))
		var owner_roster: int = int(p.get("owner_roster", -1))
		for k in alive_karts:
			if not is_instance_valid(k) or not k.is_alive or k.is_falling:
				continue
			if k.get_instance_id() == owner_id or (owner_roster >= 0 and k.roster_idx == owner_roster) or k.has_power(GameConfig.PowerType.PIT_HOVER):
				continue
			var diff := p_pos - k.global_position
			diff.y = 0.0
			var d := diff.length()
			if d < 16.5 and d > 0.2:
				var pull := ((16.5 - d) / 16.5) * 42.0 * delta
				k.knockback_vel += diff.normalized() * pull

	# Survival Shrinking Ring in LAST_CAR_STANDING
	var is_surv := GameConfig.mode_index == GameConfig.GameMode.LAST_CAR_STANDING
	if is_surv and time_left < 180.0:
		survival_ring_radius = maxf(68.0, survival_ring_radius - 0.8 * delta)
		arena.set_survival_ring(survival_ring_radius, true)
		for k in alive_karts:
			if not is_instance_valid(k) or not k.is_alive or k.is_falling:
				continue
			if k.has_power(GameConfig.PowerType.PIT_HOVER):
				continue
			var xz := Vector2(k.global_position.x, k.global_position.z)
			if xz.length() > survival_ring_radius:
				if xz.length() > survival_ring_radius + 3.0:
					k.fall_into_pit_3d(k.global_position)

	# Frenzy Mode in final 30s of 3-Min Blitz
	var is_blitz := GameConfig.mode_index == GameConfig.GameMode.BLITZ_3MIN
	if is_blitz and time_left <= 30.0 and not _frenzy_announced:
		_frenzy_announced = true
		arena.frenzy_mode = true
		hud.show_callout("⚡ FRENZY MODE! 2X POWER BOXES!", Color("#fb923c"))

	# Update Leader Crown
	var top_k := -1
	var top_val := 0
	for i in roster_kills.size():
		if roster_kills[i] > top_val:
			top_val = roster_kills[i]
			top_k = i
	for k in alive_karts:
		if is_instance_valid(k):
			k.is_leader = (top_val > 0 and k.roster_idx == top_k)

	var shown_time := time_left
	var p_kos := roster_kills[0] if not roster_kills.is_empty() else 0
	hud.update_match_hud(shown_time, alive_karts.size(), p_kos, arena.frenzy_mode)
	var board_key := str(roster_kills)
	if board_key != _last_leaderboard:
		_last_leaderboard = board_key
		hud.update_leaderboard(roster_names, roster_kills, roster_paints)

	if time_left <= 0.0:
		_finish_match()


func _update_camera(delta: float) -> void:
	if is_instance_valid(player_kart):
		_last_cam_target = player_kart.global_position
		_last_cam_yaw = lerp_angle(_last_cam_yaw, player_kart.rotation.y, minf(delta * 10.0, 1.0))
	elif GameConfig.mode_index == GameConfig.GameMode.LAST_CAR_STANDING and not alive_karts.is_empty():
		var spectator := alive_karts[0]
		if is_instance_valid(spectator):
			_last_cam_target = spectator.global_position
			_last_cam_yaw = spectator.rotation.y
	var target := _last_cam_target
	var yaw := _last_cam_yaw

	var offset := Vector3(0.0, 12.5, 22.0)
	var look_ahead := Vector3(0.0, 2.5, 0.0)
	if GameConfig.camera_style == GameConfig.CameraStyle.SMASH_3D:
		var back := Vector3(sin(yaw), 0.0, cos(yaw))
		offset = back * 20.5 + Vector3(0.0, 11.2, 0.0)
		look_ahead = -back * 9.5 + Vector3(0.0, 2.8, 0.0)
	elif GameConfig.camera_style == GameConfig.CameraStyle.ACTION:
		var back := Vector3(sin(yaw), 0.0, cos(yaw))
		offset = back * 14.5 + Vector3(0.0, 8.2, 0.0)
		look_ahead = -back * 6.5 + Vector3(0.0, 2.2, 0.0)
	elif GameConfig.camera_style == GameConfig.CameraStyle.ISO_25D:
		offset = Vector3(0.0, 48.0, 35.0)
		look_ahead = Vector3(0.0, 1.5, 0.0)

	var shake_vec := Vector3.ZERO
	if _cam_shake > 0.0:
		_cam_shake = maxf(0.0, _cam_shake - delta * 2.8)
		shake_vec = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * _cam_shake * 1.1

	if not _camera_initialized:
		camera.global_position = target + offset
		_camera_initialized = true
	else:
		camera.global_position = camera.global_position.lerp(target + offset, clampf(delta * 9.0, 0.0, 1.0)) + shake_vec
	camera.look_at(target + look_ahead, Vector3.UP)

	var spd := absf(player_kart.speed) if is_instance_valid(player_kart) else 0.0
	var target_fov := 50.0 if GameConfig.camera_style == GameConfig.CameraStyle.ISO_25D else clampf(56.0 + spd * 0.22, 56.0, 65.0)
	camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 5.0, 0.0, 1.0))


func _cycle_camera() -> void:
	GameConfig.camera_style = (GameConfig.camera_style + 1) % 3


func _on_pit_entered(kart: Node3D, pit_pos: Vector3, owner_id: int) -> void:
	if playing and countdown_timer <= 0.0 and kart is Kart3D:
		(kart as Kart3D).fall_into_pit_3d(pit_pos, owner_id)


func _on_mystery_collected(kart: Node3D, power_type: int) -> void:
	if playing and countdown_timer <= 0.0 and kart is Kart3D:
		var k := kart as Kart3D
		k.collect_power_3d(power_type)
		if k == player_kart:
			hud.show_callout(GameConfig.get_power_name(power_type) + " COLLECTED", GameConfig.get_power_color(power_type), 1.25, 22)
		_spawn_sparks(k.global_position + Vector3(0.0, 1.5, 0.0), GameConfig.get_power_color(power_type), 10)


func _on_mystery_blocked(kart: Node3D) -> void:
	if not playing or countdown_timer > 0.0 or kart != player_kart:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _power_block_hint_at >= 2.2:
		_power_block_hint_at = now
		hud.show_callout("USE HELD POWER [E] FIRST!", Color("#fb923c"), 1.2, 22)


func _on_boost_pad_hit(kart: Node3D) -> void:
	if playing and countdown_timer <= 0.0 and kart is Kart3D:
		var k := kart as Kart3D
		k.boost_timer = 1.5
		k.speed = maxf(k.speed, 28.0)
		Sound3D.play_boost_pad(Sound3D.gain_for_arena(k.global_position, true))
		_spawn_sparks(k.global_position + Vector3(0.0, 0.6, 0.0), Color("#34d399"), 8)


func _on_tire_bounced(kart: Node3D, away_dir: Vector3) -> void:
	if playing and countdown_timer <= 0.0 and kart is Kart3D:
		var k := kart as Kart3D
		k.knockback_vel += away_dir * 34.0
		k.wobble_timer = 0.45
		Sound3D.play_bounce(Sound3D.gain_for_arena(k.global_position, true))
		_spawn_sparks(k.global_position + Vector3(0.0, 1.0, 0.0), Color("#ef4444"), 8)


func _on_crate_smashed(kart: Node3D, crate_pos: Vector3) -> void:
	if playing and countdown_timer <= 0.0 and kart is Kart3D:
		var k := kart as Kart3D
		k.boost_timer = 1.2
		Sound3D.play_crate_smash(Sound3D.gain_for_arena(crate_pos, true))
		_spawn_sparks(crate_pos, Color("#fb923c"), 14)


func _on_hit_landed(attacker: Kart3D, victim: Kart3D, is_mega: bool, is_blocked: bool) -> void:
	if is_blocked:
		_spawn_shockwave(victim.global_position + Vector3(0.0, 1.2, 0.0), Color("#22d3ee"), 6.0)
		if attacker == player_kart or victim == player_kart:
			hud.trigger_hit_feedback(attacker == player_kart, is_mega, true)
	else:
		_spawn_sparks(victim.global_position + Vector3(0.0, 1.2, 0.0), Color("#fb923c") if is_mega else Color("#facc15"), 20 if is_mega else 12)
		if attacker == player_kart:
			_cam_shake = maxf(_cam_shake, 1.45 if is_mega else 0.85)
			camera.fov = maxf(camera.fov, 67.0 if is_mega else 62.5)
			hud.trigger_hit_feedback(true, is_mega, false)
		elif victim == player_kart:
			_cam_shake = maxf(_cam_shake, 1.35 if is_mega else 0.80)
			camera.fov = maxf(camera.fov, 64.5)
			hud.trigger_hit_feedback(false, is_mega, false)


func _on_power_activated(kart: Kart3D, p_type: int) -> void:
	if not playing:
		return
	var p_col := GameConfig.get_power_color(p_type)
	_spawn_shockwave(kart.global_position + Vector3(0.0, 0.8, 0.0), p_col, 7.5)
	if kart == player_kart:
		hud.show_callout("%s %s!" % [GameConfig.get_power_icon(p_type), GameConfig.get_power_name(p_type)], p_col)

	if p_type == GameConfig.PowerType.TRAP_CIRCLE:
		var back_dir := Vector3(kart.global_transform.basis.z.x, 0.0, kart.global_transform.basis.z.z)
		back_dir = back_dir.normalized() if back_dir.length() > 0.01 else Vector3.BACK
		arena.spawn_trap_circle(kart.global_position + back_dir * 11.5, GameConfig.POWER_DURATION, kart.get_instance_id(), kart.roster_idx)
	elif p_type == GameConfig.PowerType.TYRE_JAM:
		_spawn_shockwave(kart.global_position + Vector3(0.0, 0.8, 0.0), Color("#38bdf8"), 18.0)
		arena.spawn_tire_jam_elements(kart.global_position, -kart.global_transform.basis.z, GameConfig.POWER_DURATION, kart.get_instance_id())
		for other in alive_karts:
			if is_instance_valid(other) and other != kart and kart.global_position.distance_to(other.global_position) <= 10.0:
				other.tyre_jam_timer = GameConfig.POWER_DURATION
	elif p_type == GameConfig.PowerType.PUNCH_LOCK:
		_spawn_shockwave(kart.global_position + Vector3(0.0, 0.8, 0.0), Color("#f43f5e"), 28.0)
		for other in alive_karts:
			if is_instance_valid(other) and other != kart and kart.global_position.distance_to(other.global_position) <= 56.0:
				other.punch_lock_timer = GameConfig.POWER_DURATION


func _on_tire_jam_triggered(kart: Node3D, trap_pos: Vector3) -> void:
	if kart is Kart3D:
		var k := kart as Kart3D
		k.tyre_jam_timer = GameConfig.POWER_DURATION
		Sound3D.play_power(GameConfig.PowerType.TYRE_JAM, Sound3D.gain_for_car(k, k.is_player))
		_spawn_sparks(trap_pos + Vector3(0.0, 0.8, 0.0), Color("#38bdf8"), 12)
		if k == player_kart:
			hud.show_callout("🧊 TIRES JAMMED!", Color("#38bdf8"), 1.2, 22)


func _on_gun_fired(shooter: Kart3D, muzzle_pos: Vector3, fire_dir: Vector3) -> void:
	if not playing:
		return
	var b := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	b.mesh = sm
	b.position = muzzle_pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#34d399")
	mat.emission_enabled = true
	mat.emission = Color("#10b981")
	mat.emission_energy_multiplier = 2.6
	b.material_override = mat
	fx_root.add_child(b)
	_fx_items.append({
		"type": "bullet",
		"node": b,
		"vel": fire_dir.normalized() * 135.0,
		"shooter": shooter,
		"ttl": 0.65,
		"max_ttl": 0.65,
	})


func _on_drone_bomb_requested(shooter: Kart3D) -> void:
	if not playing or not is_instance_valid(shooter):
		return
	var target: Kart3D = null
	var best_d := 72.0
	for k in alive_karts:
		if not is_instance_valid(k) or k == shooter or not k.is_alive or k.is_falling or k.spawn_shield_timer > 0.0:
			continue
		var d := shooter.global_position.distance_to(k.global_position)
		if d < best_d:
			best_d = d
			target = k
	var fallback := shooter.global_position + (-shooter.global_transform.basis.z) * 22.0
	var drone := Node3D.new()
	drone.position = shooter.global_position + Vector3(0.0, 4.4, 0.0)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#ec4899")
	dmat.emission_enabled = true
	dmat.emission = Color("#ec4899")
	dmat.emission_energy_multiplier = 1.9
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.5, 0.45, 1.5)
	body.mesh = bm
	body.material_override = dmat
	drone.add_child(body)
	var bomb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	bomb.mesh = sm
	bomb.position.y = -0.55
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#facc15")
	bmat.emission_enabled = true
	bmat.emission = Color("#fb923c")
	bmat.emission_energy_multiplier = 2.4
	bomb.material_override = bmat
	drone.add_child(bomb)
	fx_root.add_child(drone)
	_fx_items.append({
		"type": "drone_bomb",
		"node": drone,
		"start": drone.position,
		"target": target,
		"fallback": fallback,
		"shooter": shooter,
		"ttl": 0.48,
		"max_ttl": 0.48,
	})


func _on_kart_eliminated(kart: Kart3D, killer: Kart3D) -> void:
	alive_karts.erase(kart)
	var r_idx := kart.roster_idx
	if r_idx < roster_streaks.size():
		roster_streaks[r_idx] = 0

	_spawn_sparks(kart.global_position + Vector3(0.0, 1.5, 0.0), Color("#f97316"), 20)
	_cam_shake = maxf(_cam_shake, 0.95)

	if is_instance_valid(killer) and killer.roster_idx < roster_kills.size():
		roster_kills[killer.roster_idx] += 1
		roster_streaks[killer.roster_idx] += 1
		killer.kills = roster_kills[killer.roster_idx]
		killer.streak = roster_streaks[killer.roster_idx]
		hud.add_feed("%s KO'd %s!" % [killer.kart_name, kart.kart_name])
		if killer == player_kart and killer.streak >= 2:
			hud.show_callout("🔥 %dx STREAK!" % killer.streak, Color("#facc15"))
		if GameConfig.mode_index == GameConfig.GameMode.KILL_RACE_10 and roster_kills[killer.roster_idx] >= 10:
			_finish_match()
			return
	else:
		hud.add_feed("%s Ring Out!" % kart.kart_name)

	if GameConfig.mode_index == GameConfig.GameMode.LAST_CAR_STANDING:
		if kart == player_kart:
			_survival_player_rank = alive_karts.size() + 1
		if alive_karts.size() <= 1:
			_finish_match()
		elif kart == player_kart:
			hud.show_callout("RING OUT — SPECTATING", Color("#fb923c"), 3.0, 25)
		return

	if kart == player_kart:
		hud.show_callout("RING OUT — RESPAWNING", Color("#fb923c"), 2.5, 25)
	var round_id := _round_generation
	var respawn_timer := Timer.new()
	respawn_timer.one_shot = true
	respawn_timer.wait_time = 2.5
	add_child(respawn_timer)
	respawn_timer.timeout.connect(func():
		if playing and round_id == _round_generation:
			_spawn_kart(r_idx)
		respawn_timer.queue_free()
	)
	respawn_timer.start()


func _spawn_sparks(pos: Vector3, col: Color, count: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0
	for _i in count:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.45, 0.45, 0.45)
		m.mesh = bm
		m.position = pos
		m.material_override = mat
		fx_root.add_child(m)
		var vel := Vector3(_rng.randf_range(-18.0, 18.0), _rng.randf_range(6.0, 22.0), _rng.randf_range(-18.0, 18.0))
		_fx_items.append({"type": "spark", "node": m, "vel": vel, "ttl": 0.55, "max_ttl": 0.55})


func _spawn_shockwave(pos: Vector3, col: Color, radius: float) -> void:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.8
	tm.outer_radius = 1.15
	m.mesh = tm
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	fx_root.add_child(m)
	_fx_items.append({"type": "ring", "node": m, "mat": mat, "max_r": radius, "ttl": 0.38, "max_ttl": 0.38})


func _step_fx(delta: float) -> void:
	for i in range(_fx_items.size() - 1, -1, -1):
		var fx: Dictionary = _fx_items[i]
		var node: Node3D = fx["node"]
		fx["ttl"] = float(fx["ttl"]) - delta
		if not is_instance_valid(node):
			_fx_items.remove_at(i)
			continue
		if fx["type"] == "bullet":
			var vel: Vector3 = fx["vel"]
			node.position += vel * delta
			var shooter: Kart3D = fx["shooter"] if is_instance_valid(fx["shooter"]) else null
			var hit_target: Kart3D = null
			for k in alive_karts:
				if not is_instance_valid(k) or k == shooter or not k.is_alive or k.is_falling or k.spawn_shield_timer > 0.0:
					continue
				if node.global_position.distance_to(k.global_position + Vector3(0.0, 1.0, 0.0)) < 2.8:
					hit_target = k
					break
			var out_of_bounds := absf(node.position.x) > Arena3D.HALF_W or absf(node.position.z) > Arena3D.HALF_H
			if hit_target != null or out_of_bounds or float(fx["ttl"]) <= 0.0:
				if hit_target != null:
					var dir := Vector3(vel.x, 0.0, vel.z).normalized()
					hit_target.apply_hit_3d(shooter, dir * 18.0 + Vector3(0.0, 3.0, 0.0), 8.0, false, false)
					_spawn_sparks(node.position, Color("#10b981"), 6)
					if shooter == player_kart:
						_cam_shake = maxf(_cam_shake, 0.45)
						hud.trigger_hit_feedback(true, false, false)
					elif hit_target == player_kart:
						_cam_shake = maxf(_cam_shake, 0.55)
						hud.trigger_hit_feedback(false, false, false)
				node.queue_free()
				_fx_items.remove_at(i)
			continue
		if fx["type"] == "drone_bomb":
			var frac_d := clampf(1.0 - float(fx["ttl"]) / float(fx["max_ttl"]), 0.0, 1.0)
			var tgt: Kart3D = fx["target"] if is_instance_valid(fx["target"]) else null
			var dest: Vector3 = (tgt.global_position + Vector3(0.0, 2.2, 0.0)) if (tgt != null and tgt.is_alive and not tgt.is_falling) else (fx["fallback"] + Vector3(0.0, 1.8, 0.0))
			var start_d: Vector3 = fx["start"]
			var cur_pos := start_d.lerp(dest, frac_d)
			cur_pos.y += sin(frac_d * PI) * 5.0
			node.position = cur_pos
			node.rotation.y += delta * 9.0
			if float(fx["ttl"]) <= 0.0 or cur_pos.distance_to(dest) < 2.4:
				_detonate_drone_bomb(dest, fx["shooter"] if is_instance_valid(fx["shooter"]) else null)
				node.queue_free()
				_fx_items.remove_at(i)
			continue
		if float(fx["ttl"]) <= 0.0:
			node.queue_free()
			_fx_items.remove_at(i)
			continue
		var frac := 1.0 - float(fx["ttl"]) / float(fx["max_ttl"])
		if fx["type"] == "spark":
			var vel: Vector3 = fx["vel"]
			vel.y -= 36.0 * delta
			fx["vel"] = vel
			node.position += vel * delta
			node.scale = Vector3.ONE * (1.0 - frac * 0.8)
		elif fx["type"] == "ring":
			var s := lerpf(0.6, float(fx["max_r"]), frac)
			node.scale = Vector3(s, 1.0, s)
			var mat: StandardMaterial3D = fx["mat"]
			mat.albedo_color.a = 1.0 - frac


func _detonate_drone_bomb(blast_pos: Vector3, shooter: Kart3D) -> void:
	var exp_gain := Sound3D.GAIN_PLAYER if (is_instance_valid(shooter) and shooter.is_player) else Sound3D.gain_for_arena(blast_pos, true)
	if not (is_instance_valid(shooter) and shooter.is_player) and Sound3D.listener_valid:
		var d := Sound3D.listener_pos.distance_to(blast_pos)
		var t := 1.0 - clampf((d - 14.0) / 81.0, 0.0, 1.0)
		exp_gain = 0.0 if d >= 135.0 else lerpf(Sound3D.GAIN_OTHER_MIN, Sound3D.GAIN_OTHER_MAX, t)
	Sound3D.play_explosion(exp_gain)
	_spawn_shockwave(Vector3(blast_pos.x, 0.8, blast_pos.z), Color("#ec4899"), 16.0)
	_spawn_shockwave(Vector3(blast_pos.x, 0.9, blast_pos.z), Color("#fb923c"), 10.5)
	_spawn_sparks(blast_pos, Color("#facc15"), 22)
	if is_instance_valid(player_kart) and player_kart.global_position.distance_to(blast_pos) <= 35.0:
		_cam_shake = maxf(_cam_shake, 0.85)
	for k in alive_karts:
		if not is_instance_valid(k) or k == shooter or not k.is_alive or k.is_falling or k.spawn_shield_timer > 0.0:
			continue
		var diff := k.global_position - blast_pos
		diff.y = 0.0
		var dist := diff.length()
		if dist <= 16.0:
			var dir := diff.normalized() if dist > 0.05 else Vector3.FORWARD
			k.apply_hit_3d(shooter, dir * 64.0 + Vector3(0.0, 13.0, 0.0), 19.0, true, false)
			if shooter == player_kart:
				_cam_shake = maxf(_cam_shake, 1.35)
				hud.trigger_hit_feedback(true, true, false)
			elif k == player_kart:
				_cam_shake = maxf(_cam_shake, 1.35)
				hud.trigger_hit_feedback(false, true, false)


func _finish_match() -> void:
	if not playing:
		return
	playing = false
	arena.match_active = false
	for k in alive_karts:
		if is_instance_valid(k):
			k.input_enabled = false
			k.set_physics_process(false)
	var p_kos := roster_kills[0] if not roster_kills.is_empty() else 0
	var rank := 1
	if GameConfig.mode_index == GameConfig.GameMode.LAST_CAR_STANDING:
		if is_instance_valid(player_kart) and player_kart.is_alive and not player_kart.is_falling:
			rank = 1
		else:
			rank = maxi(2, _survival_player_rank)
	else:
		for i in range(1, roster_kills.size()):
			if roster_kills[i] > p_kos:
				rank += 1
	if rank == 1:
		Sound3D.play_victory()
	GameConfig.coins += (40 if rank == 1 else 20) + p_kos * 15
	GameConfig.player_xp += (220 if rank == 1 else 100) + p_kos * 45
	while GameConfig.player_xp >= GameConfig.player_xp_max:
		GameConfig.player_xp -= GameConfig.player_xp_max
		GameConfig.player_level += 1
		GameConfig.player_xp_max += 250
	hud.show_results(rank == 1, rank, roster_kills.size(), p_kos, roster_names, roster_kills)
