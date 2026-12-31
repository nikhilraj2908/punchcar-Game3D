extends Node
## Run: godot --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
var failures := 0
func check(condition: bool, msg: String) -> void:
	if condition:
		print("PASS: ", msg)
	else:
		failures += 1
		push_error("FAIL: " + msg)

func find_override(node: Node, material_name: String) -> StandardMaterial3D:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var base := mi.mesh.surface_get_material(i)
				if base != null and base.resource_name == material_name:
					return mi.get_surface_override_material(i) as StandardMaterial3D
	for child in node.get_children():
		var mat := find_override(child, material_name)
		if mat != null:
			return mat
	return null

func _ready() -> void:
	GameConfig.muted = true
	var root3d := Node3D.new()
	add_child(root3d)
	for i in GameConfig.FLEET.size():
		GameConfig.select_fleet(i)
		var car := load("res://scenes/Kart3D.tscn").instantiate() as Kart3D
		root3d.add_child(car)
		car.set_physics_process(false)
		car.setup_kart("TEST", true, 0, GameConfig.body_index, GameConfig.paint_index, GameConfig.wheel_index, GameConfig.glove_index, GameConfig.trail_index)
		var mat := find_override(car, "PaintPrimary")
		check(mat != null and mat.albedo_color.is_equal_approx(GameConfig.PAINTS[GameConfig.paint_index]["primary"]), "fleet preset %d paint override" % i)
		check(car._wheel_meshes.size() == 4 and car._glove_mesh.get_child_count() > 0, "fleet preset %d wheels / glove assembled" % i)
		check(is_instance_valid(car._locator_ring), "player locator exists")
		car.queue_free()
		await get_tree().process_frame
	root3d.queue_free()
	check(String(GameConfig.ARENAS[GameConfig.arena_index]["id"]) == "skatepark", "default arena starts on Skate Park")
	GameConfig.arena_index = 0
	GameConfig.select_fleet(0)
	GameConfig.bot_count = 1
	GameConfig.mode_index = GameConfig.GameMode.BLITZ_3MIN
	GameConfig.auto_accelerate = false
	var match_node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(match_node)
	await get_tree().process_frame
	check(match_node.arena.gate_positions.is_empty(), "arena gates removed")
	check(match_node.arena.pits.size() == 5, "5 plasma pits")
	check(match_node.arena.mystery_boxes.size() == 12, "12 power boxes")
	var rolled_powers := {}
	for _r in 8:
		rolled_powers[match_node.arena._roll_random_power()] = true
	check(rolled_powers.size() >= 3, "mystery pickup powers randomize across drops (%d distinct)" % rolled_powers.size())
	check(match_node.alive_karts.size() == 2, "player + bot spawn")
	var player: Kart3D = match_node.player_kart
	var bot: Kart3D = match_node.alive_karts[1]
	check(absf(player.global_position.x) < Arena3D.HALF_W - 10.0 and absf(player.global_position.z) < Arena3D.HALF_H - 10.0 and player.global_position.distance_to(bot.global_position) >= 8.0, "cars spawn openly inside arena away from each other")
	check(not is_instance_valid(bot._locator_ring), "bot never gets local-player ring")
	await get_tree().create_timer(3.4).timeout
	check(match_node.arena.match_active, "countdown enables arena")
	player.input_enabled = false
	bot.input_enabled = false
	player.global_position = Vector3(30, .1, 65)
	bot.global_position = Vector3(30, .1, 58)
	player.rotation.y = 0
	player.spawn_shield_timer = 0
	bot.spawn_shield_timer = 0
	player.knockback_vel = Vector3.ZERO
	bot.knockback_vel = Vector3.ZERO
	player._trigger_punch_targets(false, false)
	check(bot.knockback_vel.z < -30 and bot.hp < 100.0, "front punch knockback / life damage")
	bot.knockback_vel = Vector3.ZERO
	bot.global_position = Vector3(30, .1, 72)
	player._trigger_punch_targets(false, false)
	check(bot.knockback_vel.length() == 0, "rear target not hit by directional punch")
	player._trigger_punch_targets(false, true)
	check(bot.knockback_vel.z > 30, "360-degree punch hits rear target")
	bot.global_position = Vector3(30,.1,58)
	bot.buff_timers[GameConfig.PowerType.IRON_SHIELD] = 10.0
	player.knockback_vel = Vector3.ZERO
	player._trigger_punch_targets(false, false)
	check(player.knockback_vel.z > 0, "shield rebounds attacker")
	bot.buff_timers.clear()
	player.input_enabled = true
	player.set_physics_process(false)
	for power in GameConfig.POWER_ORDER:
		player.held_power = power
		player.use_power_3d()
		check(player.held_power == GameConfig.PowerType.NONE, "power activated: " + GameConfig.get_power_name(power))
	check(match_node.arena.pits.size() == 6, "trap spawns temporary pit")
	check(player.buff_timers.size() == 9, "independent stacked power timers")
	check(bot.tyre_jam_timer > 0.0 and bot.punch_lock_timer > 0.0, "nearby debuffs")
	player.buff_timers[GameConfig.PowerType.PIT_HOVER] = 10.0
	player.fall_into_pit_3d(Vector3.ZERO)
	check(not player.is_falling, "hover protects from pit")
	player.buff_timers.clear()
	player.fall_into_pit_3d(Vector3.ZERO, player.get_instance_id())
	check(not player.is_falling, "own trap immune")
	match_node.roster_kills[0] = 2
	player.last_attacker = bot
	player.last_attack_time = Time.get_ticks_msec() / 1000.0
	player.fall_into_pit_3d(Vector3.ZERO)
	await get_tree().create_timer(0.6).timeout
	check(match_node.roster_kills[1] == 1, "ringout KO credited")
	check(match_node.roster_kills[0] == 2 and not ("-1" in match_node.hud._ko_banner_sub.text), "victim kills retained without decrement on death")
	await get_tree().create_timer(1.5).timeout
	check(not is_instance_valid(match_node.player_kart), "respawn pause holds before 3s")
	await get_tree().create_timer(1.75).timeout
	check(is_instance_valid(match_node.player_kart) and match_node.player_kart.kills == 2, "respawn after ringout preserves kills")
	match_node._finish_match()
	check(not match_node.arena.match_active and match_node.hud._results_panel.visible, "results freezes game")
	match_node.start_match()
	await get_tree().process_frame
	check(match_node.alive_karts.size() == 2 and match_node.arena.pits.size() == 5, "replay resets roster and trap")
	match_node.queue_free()
	await get_tree().process_frame

	# 12-car AI spread, engagement & anti-circling regression check
	GameConfig.bot_count = 11
	GameConfig.arena_index = 0
	var ai_match = load("res://scenes/Match3D.tscn").instantiate()
	add_child(ai_match)
	await get_tree().process_frame
	ai_match.countdown_timer = 0.0
	ai_match.playing = true
	ai_match.arena.match_active = true
	var ai_stats := {"punches": 0}
	for k in ai_match.alive_karts:
		k.input_enabled = true
		k.spawn_shield_timer = 0.0
		if not k.is_player:
			k.punch_fired_3d.connect(func(_s, _m, _c, _f): ai_stats["punches"] = int(ai_stats["punches"]) + 1)
	var max_cluster := 0
	var orbit_stalls := 0
	for step_i in 360:
		await get_tree().physics_frame
		if step_i % 30 == 0 and step_i >= 60:
			for a in ai_match.alive_karts:
				if not is_instance_valid(a) or not a.is_alive:
					continue
				var near := 0
				for b in ai_match.alive_karts:
					if is_instance_valid(b) and b.is_alive and a.global_position.distance_to(b.global_position) < 16.0:
						near += 1
				max_cluster = maxi(max_cluster, near)
				if not a.is_player and a._ai_orbit_accum > 4.6:
					orbit_stalls += 1
	var distinct_targets := {}
	for k in ai_match.alive_karts:
		if is_instance_valid(k) and not k.is_player and is_instance_valid(k._ai_target):
			distinct_targets[k._ai_target.get_instance_id()] = true
	var ai_punches: int = int(ai_stats["punches"])
	check(distinct_targets.size() >= 4, "bots spread targets across arena (count=%d)" % distinct_targets.size())
	check(max_cluster <= 6, "bots avoid single-spot mega-clustering (max_cluster=%d)" % max_cluster)
	check(ai_punches >= 4 and orbit_stalls == 0, "bots engage combats without circling loops (punches=%d orbit_stalls=%d)" % [ai_punches, orbit_stalls])
	ai_match.queue_free()
	await get_tree().process_frame

	print("SMOKE TEST COMPLETE: ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
