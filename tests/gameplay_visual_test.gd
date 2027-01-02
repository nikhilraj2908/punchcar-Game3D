extends Node
## Integration checks for runtime visuals and HUD — not screenshot/GPU tests.
const ART := preload("res://scripts/arena_visuals.gd")
const HUD_ART := preload("res://scripts/gameplay_hud_skin.gd")
var failures := 0
var checked := 0

func check(ok: bool, message: String) -> void:
	checked += 1
	if ok:
		print("PASS: ",message)
	else:
		failures += 1
		push_error("FAIL: "+message)

func _ready() -> void:
	GameConfig.muted = true
	for i in 4:
		GameConfig.arena_index = i
		var arena := load("res://scenes/Arena3D.tscn").instantiate() as Arena3D
		add_child(arena)
		var stage := arena.get_node_or_null("ArenaVisuals")
		if i == 1:
			check(arena.snes_entry != null and arena.snes_entry.find_child("SnesBowl", true, false) != null, "theme 1 SNES Battle Course 1 GLB arena and SnesBowl collision loaded")
			check(arena.gate_positions.is_empty() and arena.mystery_boxes.size() == 12 and arena.pits.size() == 1 and Vector2(arena.pits[0]["pos"].x, arena.pits[0]["pos"].z).length() < 0.5 and arena.pits[0]["pos"].y >= 0.8 and arena.open_spawn_points.size() >= 12, "theme 1 SNES Battle Course 1 has center black hole while keeping open spawns and pickups")
			arena.spawn_trap_circle(Vector3(37, 0, 0), 10)
			check(arena.pits.size() == 2 and arena.pits[1]["disc"].position.y > 0, "theme 1 tactical trap remains a temporary surface effect")
		elif i == 2:
			check(arena.antarctica_entry != null and arena.antarctica_entry.find_child("IceBowl", true, false) != null, "theme 2 Antarctica GLB arena and IceBowl collision loaded")
			check(arena.gate_positions.is_empty() and arena.mystery_boxes.size() == 12 and arena.pits.size() == 0, "theme 2 Antarctica removes gates while keeping open spawns and pickups")
			arena.spawn_trap_circle(Vector3(50, 0, 50), 10)
			check(arena.pits.size() == 1 and arena.pits[0]["disc"].position.y > 0, "theme 2 tactical trap remains a temporary surface effect")
		elif i == 3:
			check(arena.volcano_entry != null and arena.volcano_entry.find_child("VolcanoBowl", true, false) != null, "theme 3 Volcano Bay GLB arena and VolcanoBowl collision loaded")
			check(arena.gate_positions.is_empty() and arena.mystery_boxes.size() == 12 and arena.pits.size() == 0 and arena.open_spawn_points.size() >= 12, "theme 3 Volcano Bay removes gates while keeping open spawns and pickups")
			arena.spawn_trap_circle(Vector3(50, 0, 50), 10)
			check(arena.pits.size() == 1 and arena.pits[0]["disc"].position.y > 0, "theme 3 tactical trap remains a temporary surface effect")
		else:
			var stage_name: String = ["StadiumTerrace","CityTower","GlacierCrystal","DistantVolcano"][i]
			check(stage != null and stage.has_node(stage_name), "theme %d real 3D scenery: %s" % [i,stage_name])
			check(stage != null and stage.get_node_or_null("ArmoredWallPanels") is MultiMeshInstance3D, "theme %d batched armor geometry" % i)
			var floor_mesh := arena.geometry_root.get_node_or_null("TexturedArenaFloor") as MeshInstance3D
			var mat: ShaderMaterial = floor_mesh.material_override as ShaderMaterial if floor_mesh else null
			check(mat != null and mat.shader == ART.FLOOR_SHADER and mat.get_shader_parameter("surface_texture") == ART.SURFACES[i], "theme %d loads its own real floor texture" % i)
			var pit_count := 0
			for pit in arena.pits:
				var disc: MeshInstance3D = pit["disc"]
				if disc.position.y < -4.0 and disc.material_override is ShaderMaterial and pit["node"].has_node("RecessedShaft"):
					pit_count += 1
			check(pit_count == 5, "theme %d five recessed plasma pits" % i)
			check(arena.gate_positions.is_empty() and arena.mystery_boxes.size()==12 and arena.pits.size()==5, "theme %d removes gates while keeping pickups and pits" % i)
			check(arena.geometry_root.find_child("BridgeCyanEdge",true,false)!=null, "theme %d bridge has 3D cyan trim" % i)
			arena.spawn_trap_circle(Vector3(50,0,50),10)
			check(arena.pits.size()==6 and arena.pits[5]["disc"].position.y>0, "theme %d tactical trap remains a temporary surface effect" % i)
		var first_cube := arena.mystery_boxes[0]["cube"] as MeshInstance3D if not arena.mystery_boxes.is_empty() else null
		var first_visual := arena.mystery_boxes[0]["visual"] as Node3D if not arena.mystery_boxes.is_empty() else null
		var first_ring := arena.mystery_boxes[0]["ring"] as Node3D if not arena.mystery_boxes.is_empty() else null
		var has_spoiler := false
		for ch in arena.mystery_boxes[0]["node"].find_children("*", "", true, false):
			if ch is Label3D or ch is Sprite3D:
				has_spoiler = true
		check(first_cube != null and first_cube.name == "SmashCube" and not has_spoiler and first_cube.mesh.get_surface_count() == 2 and first_visual.position.y >= 0.5 and first_ring != null and first_ring.get_child_count() == 1, "theme %d mystery boxes are floating Neon Turbo Cubes with floor shadow" % i)
		arena.queue_free()
		await get_tree().process_frame
	GameConfig.arena_index=0
	GameConfig.bot_count=1
	var match_node: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(match_node)
	await get_tree().process_frame
	var hud = match_node.hud
	var player: Kart3D = match_node.player_kart
	check(hud.has_node("MatchScoreboard") and hud.has_node("CombatRadar") and hud.has_node("LeaderboardPanel") and hud._lb_view != null and hud._lb_view.needed_height() <= 160.0, "native new scoreboard, radar and compact leaderboard")
	check(HUD_ART.PUNCH.get_width()>0 and HUD_ART.POWER.get_width()>0 and HUD_ART.REVERSE.get_width()>0 and HUD_ART.TROPHY_GOLD.get_width()>0 and HUD_ART.RANK_COIN.get_width()>0 and HUD_ART.HUD_SOUND.get_width()>0 and HUD_ART.HUD_EXIT.get_width()>0, "combat and golden top-right HUD PNG icons loaded")
	check(hud._health_bar is ProgressBar, "live player HP bar exists")
	player.hp=22
	hud._process(0.016)
	check(hud._health_bar.value==22 and hud._health_lbl.text=="22%", "player life display follows actual damage")
	hud._controls_layer._on_down(9,hud._punch_center)
	check(hud.punch_held, "punch touch press")
	hud._controls_layer._on_up(9)
	check(not hud.punch_held, "punch touch release")
	hud._controls_layer._on_down(8,hud._rev_center)
	check(hud.reverse_held, "reverse touch press")
	hud._controls_layer._on_up(8)
	check(not hud.reverse_held, "reverse touch release")
	var prev_auto := GameConfig.auto_accelerate
	GameConfig.auto_accelerate = true
	hud._process(0.016)
	hud._controls_layer._on_down(7, hud._left_center)
	check(hud.steer_vector.x < -0.5, "auto-drive left button steering")
	var drag_r := InputEventScreenDrag.new()
	drag_r.index = 7
	drag_r.position = hud._right_center
	hud._controls_layer._input(drag_r)
	check(hud.steer_vector.x > 0.5, "auto-drive slide to right button steering")
	hud._controls_layer._on_up(7)
	check(hud.steer_vector == Vector2.ZERO, "auto-drive steer release resets")
	var ad_cfg := AdManager.get_ad_config()
	check(String(ad_cfg.get("app_id", "")) == "ca-app-pub-5683099395557674~7519608657" and String(ad_cfg.get("banner", "")) == "ca-app-pub-5683099395557674/2814222670" and String(ad_cfg.get("interstitial", "")) == "ca-app-pub-5683099395557674/5479914465" and String(ad_cfg.get("rewarded", "")) == "ca-app-pub-5683099395557674/1209496961" and String(ad_cfg.get("rewarded_interstitial", "")) == "ca-app-pub-5683099395557674/1129605916" and String(ad_cfg.get("native_advanced", "")) == "ca-app-pub-5683099395557674/1306176218", "AdManager holds all 6 AdMob IDs and clears bottom-center banner strip")
	GameConfig.auto_accelerate = false
	hud._process(0.016)
	hud._controls_layer._on_down(7,hud._joy_center+Vector2(60,0))
	check(hud.steer_vector.x>0.5, "joystick steering")
	hud._controls_layer._on_up(7)
	check(hud.steer_vector==Vector2.ZERO, "joystick release resets")
	GameConfig.auto_accelerate = prev_auto
	hud._process(0.016)
	var all_stickers_ok: bool = VictoryEffects.COMIC_STICKERS.size() == 8 and not VictoryEffects.COMIC_STICKERS.has("pow") and not VictoryEffects.COMIC_STICKERS.has("bang") and not VictoryEffects.COMIC_STICKERS.has("fist")
	for sk_k in ["ko", "smash", "boom", "punch", "crash", "turbo", "double_smash", "victory"]:
		var tex_sk := VictoryEffects.COMIC_STICKERS.get(sk_k, null) as Texture2D
		var p_sk := "res://assets/ui/stickers/sticker_%s.png" % sk_k
		var fa := FileAccess.open(p_sk, FileAccess.READ)
		var fsize := fa.get_length() if fa != null else 999999
		if fa != null:
			fa.close()
		if tex_sk == null or tex_sk.get_width() <= 0 or fsize >= 85000:
			all_stickers_ok = false
	check(all_stickers_ok, "all 8 lightweight combat/victory stickers loaded cleanly and replace legacy set")
	player.input_enabled=true
	match_node.playing = true
	match_node.countdown_timer = 0.0
	player.held_power = GameConfig.PowerType.NONE
	hud._controls_layer._on_down(6, hud._power_center)
	var icons_distinct := HUD_ART.power_icon(GameConfig.PowerType.SPIN_360) != HUD_ART.power_icon(GameConfig.PowerType.DRONE_PUNCH) and HUD_ART.power_icon(GameConfig.PowerType.MACHINE_GUN) == HUD_ART.MACHINE_GUN
	for pt_chk in GameConfig.POWER_ORDER:
		if HUD_ART.power_icon(int(pt_chk)) == null:
			icons_distinct = false
	check(player.active_power == GameConfig.PowerType.NONE and icons_distinct, "power button ignores empty clicks and provides distinct icon per gift power")
	match_node.arena.mystery_collected.emit(player, GameConfig.PowerType.BULLDOZER)
	await get_tree().process_frame
	check(player.held_power == GameConfig.PowerType.BULLDOZER and hud._power_toast.visible and hud._power_toast_name.text == "BULLDOZER BLADE", "power pickup toast displays collected power name")
	hud._controls_layer._on_down(6,hud._power_center)
	check(player.held_power==GameConfig.PowerType.NONE and player.has_power(GameConfig.PowerType.BULLDOZER),"power button activates actual tactical power")
	check(hud._player_marker != null and is_instance_valid(player._locator_ring) and not player._locator_ring.visible and not player._locator_pulse.visible and not hud._speed_panel.visible, "ground circle and speedometer panel removed while overhead marker remains active")
	check(is_instance_valid(player._drone_node) and is_instance_valid(player._drone_missile) and player._drone_rotors.size() == 4, "FPV strike drone assembled with detachable missile and 4 rotors")
	check(is_zero_approx(player._drone_node.position.x) and player._drone_node.position.y >= 2.5, "FPV drone mounted centered upon car roof")
	player.buff_timers.clear()
	player.held_power = GameConfig.PowerType.DRONE_PUNCH
	player.use_power_3d()
	check(player._drone_node.visible and player._drone_missile.visible, "drone hovers upon car with missile armed before launch")
	match_node._fx_items.clear()
	player._tick_powers(0.25)
	var found_rpg := false
	for fx_i in match_node._fx_items:
		if fx_i.get("type") == "drone_bomb":
			found_rpg = true
			break
	check(found_rpg and not player._drone_missile.visible, "drone launches attached RPG missile and enters reload state")
	var mg_clip := load(Sound3D.MG_SFX_PATH) as AudioStream
	check(mg_clip != null and mg_clip.get_length() > 1.0, "machine gun burst MP3 audio asset loaded")
	var cd_clip := load(Sound3D.COUNTDOWN_SFX_PATH) as AudioStream
	check(cd_clip != null and cd_clip is AudioStreamMP3 and cd_clip.get_length() > 3.5, "starting 3-2-1 fight MP3 audio asset loaded")
	var crash_clip := load(Sound3D.CRASH_SFX_PATH) as AudioStream
	check(crash_clip != null and crash_clip is AudioStreamMP3 and crash_clip.get_length() > 0.9, "car crash MP3 audio asset loaded")
	Sound3D.set_listener(Vector3.ZERO, true)
	check(is_equal_approx(Sound3D.gain_for_crash(Vector3(60, 0, 0), true), 1.0), "player kill/victim crash gain stays at 100%")
	check(Sound3D.gain_for_crash(Vector3(5, 0, 0), false) <= 0.201 and Sound3D.gain_for_crash(Vector3(90, 0, 0), false) == 0.0, "non-player kart crash gain capped at 20% and silent when distant")
	Sound3D.play_countdown(false, Sound3D.GAIN_PLAYER, 3)
	Sound3D.play_countdown(true, Sound3D.GAIN_PLAYER, 0)
	Sound3D.stop_countdown()
	Sound3D.play_car_crash(Sound3D.GAIN_FULL, false, true)
	Sound3D.play_car_crash(Sound3D.GAIN_FULL, true, true)
	Sound3D.play_car_crash(0.20, true, false)
	var b_mesh: Mesh = match_node._get_bullet_mesh()
	check(b_mesh is ArrayMesh and b_mesh.get_surface_count() == 3, "machine gun bullet renders 3D copper-brass-tracer multi-surface ArrayMesh")
	match_node._spawn_bullet_fx(player, Vector3(0.0, 2.0, 0.0), Vector3(1.0, 0.0, -1.0).normalized())
	var spawned_b: Node3D = match_node._fx_items[match_node._fx_items.size() - 1]["node"]
	check(is_instance_valid(spawned_b) and (-spawned_b.global_transform.basis.z).dot(Vector3(1.0, 0.0, -1.0).normalized()) > 0.99, "machine gun bullet points nose-first along firing direction")
	# New minigun turret GLB replacement & muzzle/spin check
	var mg_fa := FileAccess.open("res://assets/models/minigun_turret.glb", FileAccess.READ)
	check(mg_fa != null and mg_fa.get_length() > 10000 and mg_fa.get_length() < 450000, "compressed minigun_turret.glb exists and stays compact")
	check(is_instance_valid(player._machine_gun_node) and is_instance_valid(player._gun_barrels) and player._gun_barrels.name == "Barrel bone_03" and is_instance_valid(player._gun_muzzle), "minigun GLB assembled with Barrel bone_03 spin node and muzzle marker")
	player.buff_timers.clear()
	player.held_power = GameConfig.PowerType.MACHINE_GUN
	player.use_power_3d()
	player._process(0.016)
	var bar_node: MeshInstance3D = player._gun_barrels.find_child("Barrels_Textures_0", true, false) as MeshInstance3D
	var body_node: MeshInstance3D = player._machine_gun_node.find_child("Main_body_Textures_0", true, false) as MeshInstance3D
	check(player._machine_gun_node.visible and player._gun_top_y > 3.4 and player._hp_bar_bg.position.y > player._gun_top_y and bar_node != null and body_node != null and bar_node.material_override != body_node.material_override, "colorful scaled minigun turret visible with distinct part materials and HP bar clearing top")
	match_node._fx_items.clear()
	var barrel_before := player._gun_barrels.rotation
	player.punch_held = true
	player._step_machine_gun(0.05)
	player.punch_held = false
	var bullet_from_muzzle := false
	var fast_bullet := false
	for fx_i in match_node._fx_items:
		if fx_i.get("type") == "bullet":
			var bpos: Vector3 = (fx_i["node"] as Node3D).global_position
			bullet_from_muzzle = bpos.distance_to(player._gun_muzzle.global_position) < 0.05
			fast_bullet = (fx_i["vel"] as Vector3).length() >= 170.0
			break
	check(absf(player._gun_barrels.rotation.y - barrel_before.y) > 0.5 and bullet_from_muzzle and fast_bullet, "minigun barrels spin around barrel axis and emit faster bullets from GLB muzzle")
	player.buff_timers.clear()
	player._update_buff_meshes()
	# Multi-ring spring coil check: unstretched MultiMesh rings space cleanly without Z-scaling pipe distortion
	var spring_mmi: MultiMeshInstance3D = player._spring_coils[0] if not player._spring_coils.is_empty() else null
	player._glove_ext = 3.2
	player._apply_glove_visual_pose()
	check(spring_mmi != null and spring_mmi.multimesh != null and spring_mmi.multimesh.instance_count == Kart3D.SPRING_COIL_COUNT and is_equal_approx(spring_mmi.scale.z, 1.0) and is_equal_approx(player._front_coil_ext, 3.2) and player._glove_mesh.position.z < -4.0, "car spring renders 7 unstretched MultiMesh coil rings spanning extended glove reach")
	player._glove_ext = 0.0
	player._apply_glove_visual_pose()
	# Immunity dome visual & full combat protection (except pits/black holes)
	var bot: Kart3D = match_node.alive_karts[1] if match_node.alive_karts.size() > 1 else null
	player.buff_timers.clear()
	player.hp = 100.0
	player.knockback_vel = Vector3.ZERO
	player.spawn_shield_timer = 0.0
	player.tyre_jam_timer = 2.0
	player.punch_lock_timer = 2.0
	player.held_power = GameConfig.PowerType.IRON_SHIELD
	player.use_power_3d()
	check(is_instance_valid(player._iron_shield_mesh) and player._iron_shield_mesh.visible and player._iron_shield_mesh.material_override is ShaderMaterial, "immunity renders lightweight hex ShaderMaterial energy dome")
	check(player.tyre_jam_timer == 0.0 and player.punch_lock_timer == 0.0, "activating immunity clears active debuffs")
	player.apply_hit_3d(bot, Vector3(45, 8, 0), 25.0, true, true)
	player.apply_hit_3d(bot, Vector3(18, 3, 0), 8.0, false, false)
	player.apply_hit_3d(bot, Vector3(64, 13, 0), 19.0, true, false)
	match_node._on_tire_jam_triggered(player, player.global_position)
	check(player.hp == 100.0 and player.knockback_vel == Vector3.ZERO and player.tyre_jam_timer == 0.0, "immunity blocks punches, machine gun bullets, drone bombs, and tire jam")
	player.fall_into_pit_3d(Vector3.ZERO)
	check(player.is_falling, "immunity still vulnerable to sink holes and black holes")
	match_node.queue_free()
	await get_tree().process_frame
	# Battle Course 1 red ramp/corner anti-stick regression check
	GameConfig.arena_index = 1
	GameConfig.bot_count = 1
	var bc_match: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(bc_match)
	await get_tree().process_frame
	bc_match.countdown_timer = 0.0
	bc_match.playing = true
	bc_match.arena.match_active = true
	var bc_player: Kart3D = bc_match.player_kart
	bc_player.spawn_shield_timer = 0.0
	bc_player.input_enabled = true
	bc_player.global_position = Vector3(-74.0, 0.2, -14.0)
	bc_player.rotation.y = PI * 0.5
	bc_player.speed = 25.0
	bc_player._drive_vel = Vector3(-25.0, 0.0, 0.0)
	var prev_bc_auto := GameConfig.auto_accelerate
	GameConfig.auto_accelerate = false
	bc_match.hud._process(0.016)
	bc_match.hud._controls_layer._on_down(7, bc_match.hud._joy_center + Vector2(0, -80))
	for _s in 40:
		await get_tree().physics_frame
	bc_match.hud._controls_layer._on_up(7)
	check(bc_player.global_position.x < -86.0 and not bc_player.is_on_ceiling(), "Battle Course 1 crosses x=-82 lane beside red corner without ceiling pinch")
	bc_player.global_position = Vector3(-78.0, 0.2, -4.0)
	bc_player.rotation.y = PI * 0.5
	bc_player.speed = 25.0
	bc_player._drive_vel = Vector3(-25.0, 0.0, 0.0)
	for _s in 20:
		await get_tree().physics_frame
	var hit_p := bc_player.global_position
	bc_match.hud._controls_layer._on_down(7, bc_match.hud._joy_center + Vector2(-80, -30))
	for _s in 55:
		await get_tree().physics_frame
	bc_match.hud._controls_layer._on_up(7)
	check(bc_player.global_position.distance_to(hit_p) > 8.0 and not bc_player.is_on_ceiling(), "Battle Course 1 slides cleanly off red corner wall when steering")
	GameConfig.auto_accelerate = prev_bc_auto
	bc_match.queue_free()
	await get_tree().process_frame

	# Regression: Skate Park curved walls block wall-entry above y=14.5 and behind curves.
	GameConfig.arena_index = 5
	var sp_arena := (load("res://scenes/Arena3D.tscn") as PackedScene).instantiate() as Arena3D
	add_child(sp_arena)
	await get_tree().process_frame
	var sp_bowl := sp_arena.skate_entry.find_child("Bowl", true, false) as StaticBody3D
	var sp_concave: ConcavePolygonShape3D = null
	for ch in sp_bowl.get_children():
		if ch is CollisionShape3D and (ch as CollisionShape3D).shape is ConcavePolygonShape3D:
			sp_concave = (ch as CollisionShape3D).shape as ConcavePolygonShape3D
	check(sp_concave != null and sp_concave.backface_collision and sp_concave.get_faces().size() / 3 > 5000, "Skate Park keeps upper track faces and solid backface collision")
	var sp_kart: Kart3D = load("res://scenes/Kart3D.tscn").instantiate() as Kart3D
	sp_arena.add_child(sp_kart)
	sp_kart.setup_kart("Probe", false, 0, 3, 0, 0, 0, 0)
	sp_kart.is_human_remote = true
	sp_kart.input_enabled = true
	sp_kart.global_position = Vector3(38.0, 0.5, 76.0)
	sp_kart.rotation = Vector3(0.0, PI, 0.0)
	sp_kart.speed = 30.0
	sp_kart._drive_vel = Vector3(0.0, 0.0, 30.0)
	sp_kart._drive_vel_ready = true
	sp_kart.apply_remote_input(1.5, 0.0, false, false, Vector2.ZERO, false)
	for _s in 95:
		await get_tree().physics_frame
	var sp_space := sp_arena.get_world_3d().direct_space_state
	var sp_up := sp_space.intersect_ray(PhysicsRayQueryParameters3D.create(sp_kart.global_position + Vector3(0, 0.8, 0), sp_kart.global_position + Vector3(0, 25.0, 0), 1))
	check(sp_kart.global_position.y > 14.5 and sp_up.is_empty() and absf(sp_kart.global_position.x) <= 150.5 and absf(sp_kart.global_position.z) <= 126.5, "Skate Park kart climbs graffiti wall without entering underneath or outside")
	var tall_wall_kart: Kart3D = (load("res://scenes/Kart3D.tscn") as PackedScene).instantiate() as Kart3D
	sp_arena.add_child(tall_wall_kart)
	tall_wall_kart.setup_kart("WallGravity", false, 0, 0, 0, 0, 0, 0)
	tall_wall_kart.is_human_remote = true
	tall_wall_kart.input_enabled = true
	tall_wall_kart.global_position = Vector3(70.0, 0.5, -45.0)
	tall_wall_kart.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	tall_wall_kart.speed = 23.5
	tall_wall_kart._drive_vel = Vector3(23.5, 0.0, 0.0)
	tall_wall_kart._drive_vel_ready = true
	tall_wall_kart.apply_remote_input(1.0, 0.0, false, false, Vector2.ZERO, false)
	var wall_peak_y := 0.0
	var wall_min_after := 999.0
	var wall_stuck := 0
	for ws in 200:
		await get_tree().physics_frame
		wall_peak_y = maxf(wall_peak_y, tall_wall_kart.global_position.y)
		if ws > 90:
			wall_min_after = minf(wall_min_after, tall_wall_kart.global_position.y)
			if tall_wall_kart.global_position.y > 3.5 and absf(tall_wall_kart.velocity.y) < 1.5 and tall_wall_kart.is_on_floor() and tall_wall_kart.get_floor_normal().y < 0.7:
				wall_stuck += 1
	check(wall_peak_y > 3.5 and wall_min_after < 1.2 and wall_stuck <= 3, "Skate Park tall vertical wall pulls stalled normal-speed kart back down via gravity")
	tall_wall_kart.queue_free()
	var has_punch_car_tag := false
	var has_alogic_tag := false
	for g_n in sp_arena.skate_entry.find_children("*", "MeshInstance3D", true, false):
		var g_mi := g_n as MeshInstance3D
		if g_mi.mesh == null:
			continue
		for s in g_mi.mesh.get_surface_count():
			var sm := g_mi.get_surface_override_material(s) as ShaderMaterial
			if sm == null:
				continue
			var dt: Texture2D = sm.get_shader_parameter("decal_tex") as Texture2D
			if dt == sp_arena.skate_entry.GRAFFITI_PUNCH_CAR and sm.get_shader_parameter("uv_flip") == Vector2(1.0, -1.0):
				has_punch_car_tag = true
			elif dt == sp_arena.skate_entry.GRAFFITI_ALOGICDATA and sm.get_shader_parameter("uv_flip") == Vector2(1.0, -1.0):
				has_alogic_tag = true
	check(has_punch_car_tag and has_alogic_tag, "Skate Park curved walls display PUNCH CAR and A LOGIC DATA graffiti decals")
	sp_arena.queue_free()
	await get_tree().process_frame

	# Regression: All 8 arenas contain high-speed airborne knockbacks inside outer boundaries.
	var outer_limits := [Vector2(138.0, 100.0), Vector2(126.0, 120.0), Vector2(166.0, 122.0), Vector2(148.0, 122.0), Vector2(175.0, 120.0), Vector2(152.0, 128.0), Vector2(116.0, 86.0), Vector2(112.0, 84.0)]
	for ai in 8:
		GameConfig.arena_index = ai
		var ar := (load("res://scenes/Arena3D.tscn") as PackedScene).instantiate() as Arena3D
		add_child(ar)
		await get_tree().process_frame
		var tk: Kart3D = load("res://scenes/Kart3D.tscn").instantiate() as Kart3D
		ar.add_child(tk)
		tk.setup_kart("BoundProbe", false, 0, 0, 0, 0, 0, 0)
		tk.is_human_remote = true
		tk.input_enabled = true
		var lim: Vector2 = outer_limits[ai]
		var contained := true
		for dir in [Vector3(1, 0, 0), Vector3(0.707, 0, 0.707), Vector3(0, 0, -1)]:
			tk.global_position = Vector3(dir.x * (lim.x * 0.72), 6.0, dir.z * (lim.y * 0.72))
			tk.velocity = Vector3.ZERO
			tk.knockback_vel = dir * 90.0 + Vector3(0.0, 18.0, 0.0)
			tk.speed = 28.0
			tk._drive_vel = dir * 28.0
			tk._drive_vel_ready = true
			for _s in 36:
				await get_tree().physics_frame
			var kp := tk.global_position
			if absf(kp.x) > lim.x or absf(kp.z) > lim.y or (ai == 6 and absf(kp.x) + absf(kp.z) > 171.5):
				contained = false
		check(contained, GameConfig.ARENAS[ai]["name"] + ": airborne knockback stays within outer boundary")
		ar.queue_free()
		await get_tree().process_frame

	# Verify realistic narrow tire marks and fast fade clearing in Match3D
	var prev_arena := GameConfig.arena_index
	GameConfig.arena_index = GameConfig.DEFAULT_ARENA_INDEX
	var m_skid := (load("res://scenes/Match3D.tscn") as PackedScene).instantiate() as Node3D
	add_child(m_skid)
	m_skid.countdown_timer = 0.0
	await get_tree().process_frame
	for k in m_skid.alive_karts:
		if is_instance_valid(k):
			k.set_physics_process(false)
	m_skid._clear_skid_marks()
	m_skid._on_skid_mark(Vector3(-1.1, 0.2, 0.0), Vector3(1.1, 0.2, 0.0), Vector3.FORWARD, Vector3.UP, 0.9, false, false)
	var straight_col: Color = m_skid._skid_marks[0]["col"]
	m_skid._on_skid_mark(Vector3(-1.1, 0.2, -1.0), Vector3(1.1, 0.2, -1.0), Vector3.FORWARD, Vector3.UP, 0.9, false, true)
	var turn_col: Color = m_skid._skid_marks[2]["col"]
	check(m_skid._skid_mesh is PlaneMesh and (m_skid._skid_mesh as PlaneMesh).size.x <= 0.32, "Skid mark mesh uses narrow realistic tire PlaneMesh")
	check(m_skid._skid_tread_tex != null, "Skid mark tread texture is initialized")
	check(turn_col.a > straight_col.a + 0.15 and turn_col.r < straight_col.r, "Turning tire marks are noticeably darker than straight-run marks")
	check(m_skid._skid_marks.size() == 4 and float(m_skid._skid_marks[0]["max_ttl"]) <= 2.2, "Skid marks use fast clear lifetime (<= 2.2s)")
	for _t in 10:
		m_skid._process(0.22)
	check(m_skid._skid_marks.is_empty(), "Skid marks clear completely within 2.2s")

	# Verify 3-stage knockout animation (impact sparks/shards/ring, airborne wheels/panels/smoke, settled cracked/flaming wreck & skids)
	if m_skid.alive_karts.size() >= 2:
		var atk: Kart3D = m_skid.player_kart
		var vic: Kart3D = null
		for ak in m_skid.alive_karts:
			if is_instance_valid(ak) and ak != atk:
				vic = ak
				break
		if is_instance_valid(atk) and is_instance_valid(vic):
			vic.spawn_shield_timer = 0.0
			vic.hp = 5.0
			vic.global_position = Vector3(4.0, 0.2, 4.0)
			atk.global_position = Vector3(0.0, 0.2, 4.0)
			vic.apply_hit_3d(atk, Vector3.RIGHT * 55.0, 25.0, true, true)
			var saw_flash := false
			var saw_ring := false
			var saw_spark := false
			var saw_debris := false
			var saw_wheel := false
			var wreck_fx: Dictionary = {}
			for fx in m_skid._fx_items:
				var ft := String(fx.get("type", ""))
				if ft == "ko_flash": saw_flash = true
				elif ft == "ko_ring": saw_ring = true
				elif ft == "ko_spark": saw_spark = true
				elif ft == "ko_debris": saw_debris = true
				elif ft == "ko_wheel": saw_wheel = true
				elif ft == "wreck": wreck_fx = fx
			check(saw_flash and saw_ring and saw_spark, "Knockout impact emits flash, subtle shockwave, and directional sparks")
			check(saw_debris and saw_wheel, "Airborne crash detaches spinning wheels and launches body panels/shards")
			var wnode: Node3D = wreck_fx.get("node") as Node3D
			var has_crack_quad := false
			if is_instance_valid(wnode):
				for ch in wnode.get_children():
					if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is QuadMesh:
						has_crack_quad = true
			check(is_instance_valid(wnode) and has_crack_quad and is_instance_valid(wreck_fx.get("flame_root")), "KO wreck has cracked windshield overlay and engine flame cluster")
			for _f in 4:
				m_skid._process(0.05)
			var saw_air_smoke := false
			for fx in m_skid._fx_items:
				if String(fx.get("type", "")) == "fog":
					saw_air_smoke = true
					break
			check(saw_air_smoke, "Airborne flipping wreck trails soft smoke plumes")
			for _s in 34:
				m_skid._process(0.05)
			var fr_node: Node3D = wreck_fx.get("flame_root") as Node3D
			check(bool(wreck_fx.get("hit_floor", false)) and is_instance_valid(fr_node) and fr_node.visible, "Final wreck lands on arena floor with small flames active")
			check(not m_skid._skid_marks.is_empty(), "Final sliding wreck leaves ground skid marks")

	m_skid.queue_free()
	await get_tree().process_frame

	# Sky Deck pink loop road shader & clear player life bar checks
	GameConfig.arena_index = 4
	GameConfig.bot_count = 1
	var m_sky: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(m_sky)
	await get_tree().process_frame
	var sky_floor := m_sky.arena.geometry_root.get_node_or_null("TexturedArenaFloor") as MeshInstance3D
	var sky_mat := sky_floor.material_override as ShaderMaterial if sky_floor != null else null
	check(sky_mat != null and bool(sky_mat.get_shader_parameter("has_road_decal")) and sky_mat.get_shader_parameter("road_decal") != null and bool(sky_mat.get_shader_parameter("premium_surface")), "Sky Deck pink road shader loads PUNCH road decal and keeps premium surface uniforms")
	var sky_p: Kart3D = m_sky.player_kart
	var sky_hud: CanvasLayer = m_sky.hud
	check(not sky_p._hp_bar_bg.visible and sky_hud._player_marker != null, "Local player hides 3D quad HP bar in favor of screen-space overhead marker")
	sky_p.hp = 100.0
	sky_hud._process(0.016)
	var fill_full := sky_hud._health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	check(fill_full.bg_color == Color("#22c55e"), "Player HUD HP bar uses high-contrast emerald green at full health")
	var sig_before: String = sky_hud._prev_marker_sig
	sky_p.hp = 42.0
	sky_hud._process(0.016)
	var fill_mid := sky_hud._health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	check(fill_mid.bg_color == Color("#f59e0b") and sky_hud._prev_marker_sig != sig_before, "Damaged player transitions HUD HP bar to amber and invalidates overhead marker signature")
	sky_p.hp = 18.0
	sky_hud._process(0.016)
	var fill_low := sky_hud._health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	check(fill_low.bg_color == Color("#ef4444"), "Critical player HP transitions HUD HP bar to red")
	var sky_bot: Kart3D = m_sky.alive_karts[1] if m_sky.alive_karts.size() > 1 else null
	check(sky_bot != null and not sky_bot._hp_bar_bg.visible and not sky_bot._name_label.visible and sky_bot.hud_marker_height() >= 3.5, "Rival kart hides blurry 3D HP bar/nameplate in favor of crisp screen-space HUD badge")
	var bot_sig_before: String = sky_hud._prev_marker_sig
	if sky_bot != null:
		sky_bot.hp = 16.0
	sky_hud._process(0.016)
	check(sky_hud._prev_marker_sig != bot_sig_before and sky_hud._hp_tier(0.16) == 0, "Rival critical HP updates screen-space badge signature and triggers low-HP danger tier")
	var sky_ar: Arena3D = m_sky.arena
	var no_overlap_barriers := sky_ar.geometry_root.find_child("LBarrier_1_1", true, false) == null and sky_ar.geometry_root.find_child("LBarrier_-1_-1", true, false) == null
	var keep_clear_barriers := sky_ar.geometry_root.find_child("LBarrier_-1_1", true, false) != null and sky_ar.geometry_root.find_child("LBarrier_1_-1", true, false) != null
	var sky_space := sky_ar.get_world_3d().direct_space_state
	var clear_pos_hit := sky_space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(44.0, 10.0, 34.0), Vector3(44.0, -2.0, 34.0), 1))
	var clear_neg_hit := sky_space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-44.0, 10.0, -34.0), Vector3(-44.0, -2.0, -34.0), 1))
	check(no_overlap_barriers and keep_clear_barriers and absf(float(clear_pos_hit["position"].y)) < 0.25 and absf(float(clear_neg_hit["position"].y)) < 0.25, "Sky Deck removes L-barriers overlapping diagonal bridge ramps while keeping clear side barriers")
	m_sky.queue_free()
	await get_tree().process_frame

	# Desert compressed industrial_stunt_ramp.glb replacement & ramp climb physics checks
	var ramp_glb := FileAccess.open("res://assets/models/industrial_stunt_ramp.glb", FileAccess.READ)
	var ramp_bytes := ramp_glb.get_length() if ramp_glb != null else 0
	check(ramp_bytes > 0 and ramp_bytes < 260000, "Compressed industrial_stunt_ramp.glb is compact (<260 KB)")
	GameConfig.arena_index = 6
	var ar_des := (load("res://scenes/Arena3D.tscn") as PackedScene).instantiate() as Arena3D
	add_child(ar_des)
	await get_tree().process_frame
	var des_ramps: Array[Node] = ar_des.desert_entry.find_children("IndustrialStuntRamp*", "Node3D", false, false)
	var des_wood: Array[Node] = ar_des.desert_entry.find_children("WoodRamp*", "Node3D", false, false)
	check(des_ramps.size() == 2 and des_wood.is_empty(), "Desert arena uses 2 IndustrialStuntRamp instances instead of WoodRamp")
	var des_kart: Kart3D = (load("res://scenes/Kart3D.tscn") as PackedScene).instantiate() as Kart3D
	ar_des.add_child(des_kart)
	des_kart.setup_kart("RampProbe", false, 0, 0, 0, 0, 0, 0)
	des_kart.is_human_remote = true
	des_kart.input_enabled = true
	des_kart.global_position = Vector3(22.0, 0.35, -12.0)
	des_kart.rotation = Vector3.ZERO
	des_kart.speed = 34.0
	des_kart._drive_vel = Vector3(0.0, 0.0, -34.0)
	des_kart._drive_vel_ready = true
	des_kart.apply_remote_input(1.6, 0.0, false, false, Vector2.ZERO, false)
	var ramp_max_y := 0.0
	for _rstep in 52:
		await get_tree().physics_frame
		ramp_max_y = maxf(ramp_max_y, des_kart.global_position.y)
	check(ramp_max_y >= 2.8, "Kart smoothly drives up Desert curved industrial stunt ramp")
	ar_des.queue_free()
	await get_tree().process_frame

	# Haunted Graveyard lightweight MultiMesh arena checks
	GameConfig.arena_index = 7
	var ar_grave := (load("res://scenes/Arena3D.tscn") as PackedScene).instantiate() as Arena3D
	add_child(ar_grave)
	await get_tree().process_frame
	var grave_mmis: Array = ar_grave.graveyard_entry.find_children("*", "MultiMeshInstance3D", false, false) if ar_grave.graveyard_entry != null else []
	var grave_omni: Array = ar_grave.find_children("*", "OmniLight3D", true, false)
	var has_trimesh := false
	for col_n in ar_grave.find_children("*", "CollisionShape3D", true, false):
		var cs := col_n as CollisionShape3D
		if cs.shape is ConcavePolygonShape3D:
			has_trimesh = true
	check(ar_grave.graveyard_entry != null and grave_mmis.size() >= 10 and grave_omni.is_empty() and not has_trimesh and ar_grave.pits.size() == 4 and ar_grave.open_spawn_points.size() >= 60, "Graveyard arena builds cleanly with MultiMesh batching, zero OmniLights, primitive colliders, and 4 vortex pits")
	ar_grave.queue_free()
	await get_tree().process_frame

	# Antarctica cool-blue textured snow & GPU snowfall + inside bluish glacier texture + frigid lake slip checks
	GameConfig.arena_index = 2
	var ar_ant := (load("res://scenes/Arena3D.tscn") as PackedScene).instantiate() as Arena3D
	add_child(ar_ant)
	await get_tree().process_frame
	var snow_mmi := ar_ant.antarctica_entry.find_child("AntarcticaSnowfall", true, false) as MultiMeshInstance3D
	var ant_snow_styled := false
	var glacier_ice_detail := false
	for mi_n in ar_ant.antarctica_entry.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null: continue
		for s in mi.mesh.get_surface_count():
			var base_m := mi.mesh.surface_get_material(s)
			var mname := String(base_m.resource_name) if base_m != null else ""
			var sm := mi.get_active_material(s) as ShaderMaterial
			if sm != null and sm.shader == ar_ant.antarctica_entry.SNOW_SHADER and mname in ["Snow", "SnowDarker", "Snow_powder", "snowRock_big_1"]:
				ant_snow_styled = true
			elif sm != null and sm.shader == ar_ant.UPGRADE.DETAIL and mname in ["Ice_mat", "Ice_Lake", "Ice_pillar", "cliff_arctic"]:
				glacier_ice_detail = true
	var ice_spot_ok: bool = ar_ant.antarctica_entry.is_on_ice(Vector3(0.0, 0.0, -50.0)) and Arena3D.is_position_on_ice(Vector3(0.0, 0.0, -50.0), ar_ant) and not ar_ant.antarctica_entry.is_on_ice(Vector3(0.0, 0.0, 50.0))
	check(snow_mmi != null and snow_mmi.multimesh != null and snow_mmi.multimesh.instance_count >= 240 and ant_snow_styled and glacier_ice_detail and ice_spot_ok, "Antarctica preserves outer snow/snowfall, restores inside bluish glacier detail shader, and detects Ice_Lake")
	ar_ant.queue_free()
	await get_tree().process_frame

	var prev_bots := GameConfig.bot_count
	GameConfig.bot_count = 0
	var m_ice: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(m_ice)
	await get_tree().process_frame
	m_ice.countdown_timer = 0.0
	var k_ice: Kart3D = m_ice.player_kart
	var ar_ice: Arena3D = m_ice.arena
	k_ice.is_player = false
	k_ice.is_human_remote = true
	k_ice.input_enabled = true
	k_ice.is_alive = true
	k_ice.set_physics_process(true)
	var snow_pt := Vector3(0.0, 2.0, 38.0)
	for sp in ar_ice.open_spawn_points:
		if not Arena3D.is_position_on_ice(sp, ar_ice) and sp.z > 25.0:
			snow_pt = sp + Vector3(0.0, 0.3, 0.0)
			break
	var slip_results := []
	for start_p in [Vector3(0.0, 0.25, -55.0), snow_pt]:
		k_ice.global_position = start_p
		k_ice.rotation = Vector3.ZERO
		k_ice.speed = 20.0
		k_ice.velocity = Vector3(0.0, -2.0, -20.0)
		k_ice._drive_vel = Vector3(0.0, 0.0, -20.0)
		k_ice._drive_vel_ready = true
		k_ice.throttle_input = 1.0
		k_ice.turn_axis = 0.0
		k_ice.steer_input = Vector2.ZERO
		k_ice._smooth_turn = 0.0
		for _f in 20:
			await get_tree().physics_frame
			k_ice.rotation = Vector3.ZERO
			k_ice.speed = 20.0
			k_ice._drive_vel = Vector3(0.0, 0.0, -20.0)
			if k_ice.is_on_floor():
				break
		k_ice.turn_axis = -1.0
		for _f in 18:
			await get_tree().physics_frame
		var fwd_ice := -k_ice.transform.basis.z
		fwd_ice.y = 0.0
		fwd_ice = fwd_ice.normalized()
		var v_ice := Vector3(k_ice.velocity.x, 0.0, k_ice.velocity.z)
		slip_results.append(rad_to_deg(v_ice.normalized().angle_to(fwd_ice)))
	check(slip_results.size() == 2 and slip_results[0] > slip_results[1] + 3.0, "Kart driving on Antarctica frigid Ice_Lake slips slightly more while turning than on snow")
	m_ice.queue_free()
	GameConfig.bot_count = prev_bots
	await get_tree().process_frame

	# Bot difficulty preset durability & outgoing damage scaling checks (Easy default vs Hard)
	var prev_diff := GameConfig.bot_difficulty
	GameConfig.arena_index = GameConfig.DEFAULT_ARENA_INDEX
	GameConfig.bot_count = 1
	GameConfig.bot_difficulty = GameConfig.BotDifficulty.EASY
	var m_easy: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(m_easy)
	await get_tree().process_frame
	var easy_p: Kart3D = m_easy.player_kart
	var easy_b: Kart3D = m_easy.alive_karts[1] if m_easy.alive_karts.size() > 1 else null
	var easy_hp_before: float = easy_p.hp
	if easy_b != null:
		easy_p.spawn_shield_timer = 0.0
		easy_p.apply_hit_3d(easy_b, Vector3.RIGHT * 40.0, 20.0, false, true)
	var easy_dmg_taken: float = easy_hp_before - easy_p.hp
	check(GameConfig.BotDifficulty.EASY == 0 and easy_b != null and is_equal_approx(easy_b.max_hp, 65.0) and absf(easy_dmg_taken - 11.0) < 0.1, "Easy bots spawn with lower HP (65) and reduced outgoing damage (0.55x)")
	m_easy.queue_free()
	await get_tree().process_frame

	GameConfig.bot_difficulty = GameConfig.BotDifficulty.HARD
	var m_hard: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(m_hard)
	await get_tree().process_frame
	var hard_p: Kart3D = m_hard.player_kart
	var hard_b: Kart3D = m_hard.alive_karts[1] if m_hard.alive_karts.size() > 1 else null
	var hard_hp_before: float = hard_p.hp
	if hard_b != null:
		hard_p.spawn_shield_timer = 0.0
		hard_p.apply_hit_3d(hard_b, Vector3.RIGHT * 40.0, 20.0, false, true)
	var hard_dmg_taken: float = hard_hp_before - hard_p.hp
	check(hard_b != null and is_equal_approx(hard_b.max_hp, 115.0) and absf(hard_dmg_taken - 22.4) < 0.1, "Hard bots spawn tougher (115 HP) and deal higher outgoing damage (1.12x)")
	m_hard.queue_free()
	GameConfig.bot_difficulty = prev_diff
	GameConfig.arena_index = prev_arena
	await get_tree().process_frame

	print("GAMEPLAY VISUAL TEST COMPLETE: ",checked," checks, ",failures," failures")
	get_tree().quit(0 if failures==0 else 1)
