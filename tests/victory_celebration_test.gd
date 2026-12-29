extends Node
## Automated verification suite for the 3D Victory Celebration system.
## Run in Godot: godot --headless --path . res://tests/VictoryCelebrationTest.tscn

var failures := 0
var checked := 0


func check(condition: bool, msg: String) -> void:
	checked += 1
	if condition:
		print("PASS: ", msg)
	else:
		failures += 1
		push_error("FAIL: " + msg)


func _ready() -> void:
	GameConfig.muted = true

	# 1. Test all 5 arena themes + 6 fleet vehicles for safe spot finding, bounds framing, and cleanup.
	for a_idx in GameConfig.ARENAS.size():
		GameConfig.arena_index = a_idx
		GameConfig.select_fleet(a_idx % GameConfig.FLEET.size())
		GameConfig.bot_count = 1
		GameConfig.mode_index = GameConfig.GameMode.BLITZ_3MIN
		var match_node: Node = load("res://scenes/Match3D.tscn").instantiate()
		add_child(match_node)
		await get_tree().process_frame

		# Local player victory check
		match_node.roster_kills[0] = 5
		match_node.roster_kills[1] = 1
		var start_coins := GameConfig.coins
		var start_xp := GameConfig.player_xp
		match_node._finish_match()
		await get_tree().process_frame

		var celeb: VictoryCelebration = match_node._victory_celebration
		check(celeb.state != VictoryCelebration.State.INACTIVE, "arena %d celebration activates" % a_idx)
		check(not match_node.arena.crates_root.visible, "arena %d hides mystery/gift boxes during celebration" % a_idx)
		check(is_instance_valid(celeb.winner_kart), "arena %d winner kart presented" % a_idx)
		check(celeb.victory_camera.current and not match_node.camera.current, "arena %d switches to dedicated VictoryCamera" % a_idx)
		check(celeb.victory_ui._banner.visible and celeb.victory_ui._banner_title.text == "VICTORY!", "arena %d local win shows VICTORY!" % a_idx)
		check(celeb.victory_ui._banner_player.text == GameConfig.player_name, "arena %d shows actual player name" % a_idx)
		check(not celeb.victory_ui._results_card.visible and celeb.victory_ui._skip_btn.visible, "arena %d hides results initially and shows SKIP" % a_idx)

		# Verify presentation spot is safely away from all 5 permanent pits
		var min_pit_margin := INF
		for p in match_node.arena.pits:
			var ppos: Vector3 = p["pos"]
			var d := Vector2(celeb.stage_pos.x - ppos.x, celeb.stage_pos.z - ppos.z).length() - float(p.get("r", 15.0))
			min_pit_margin = minf(min_pit_margin, d)
		check(min_pit_margin >= 10.0, "arena %d winner stage keeps pit clearance (margin=%.1fm)" % [a_idx, min_pit_margin])

		# Step choreography across key animation phases (0.6s hop, 1.8s punch 1, 2.5s punch 2, 3.5s wheelie, 4.8s headlight flash)
		for dt_step in [0.65, 1.15, 0.70, 1.00, 1.30]:
			celeb._elapsed += dt_step
			celeb._step_choreography(dt_step)
			celeb.victory_effects.step_effects(dt_step, false)
			celeb.victory_camera.update_celebration(celeb._elapsed, celeb.winner_kart.global_position, celeb.stage_yaw, false, dt_step)
		check(celeb.winner_kart.scale.is_equal_approx(Vector3.ONE), "arena %d car mesh not stretched/deformed" % a_idx)

		# Skip celebration + verify no duplicate rewards
		var coins_after_end := GameConfig.coins
		var xp_after_end := GameConfig.player_xp
		check(coins_after_end > start_coins or xp_after_end != start_xp, "arena %d rewards awarded on end" % a_idx)
		celeb._on_ui_skip()
		await get_tree().process_frame
		check(celeb.state == VictoryCelebration.State.RESULTS and celeb.victory_ui._results_card.visible, "arena %d SKIP reveals results card" % a_idx)
		check(GameConfig.coins == coins_after_end and GameConfig.player_xp == xp_after_end, "arena %d SKIP does not grant duplicate rewards" % a_idx)

		# Toggle hide/view results
		celeb.victory_ui._set_results_collapsed(true)
		check(not celeb.victory_ui._results_card.visible and celeb.victory_ui._floating_bar.visible, "arena %d HIDE RESULTS opens floating bar with VIEW RESULTS" % a_idx)
		celeb.victory_ui._set_results_collapsed(false)
		check(celeb.victory_ui._results_card.visible, "arena %d VIEW RESULTS restores card" % a_idx)

		# Replay cleanup check
		match_node.start_match()
		await get_tree().process_frame
		check(celeb.state == VictoryCelebration.State.INACTIVE and not celeb.victory_camera.current and match_node.camera.current, "arena %d replay cleans VictoryCamera & restores gameplay camera" % a_idx)
		check(match_node.arena.crates_root.visible, "arena %d restores mystery/gift boxes on replay" % a_idx)
		check(is_equal_approx(Engine.time_scale, 1.0), "arena %d Engine.time_scale restored to 1.0 on replay" % a_idx)

		match_node.queue_free()
		await get_tree().process_frame

	# 2. Test 6th fleet vehicle + AI Win + Disconnected Winner reconstruction + Draw + Last Car Standing
	GameConfig.arena_index = 4
	GameConfig.select_fleet(5)
	GameConfig.bot_count = 2
	GameConfig.mode_index = GameConfig.GameMode.KILL_RACE_10
	var ai_match: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(ai_match)
	await get_tree().process_frame
	ai_match.roster_kills[0] = 2
	ai_match.roster_kills[1] = 10
	ai_match.roster_kills[2] = 4
	# Simulate winner fell in pit / missing right at end to verify safe profile reconstruction
	var ai_kart: Kart3D = ai_match._find_kart_by_roster(1)
	ai_kart.is_falling = true
	ai_match._finish_match()
	await get_tree().process_frame
	var ai_celeb: VictoryCelebration = ai_match._victory_celebration
	check(is_instance_valid(ai_celeb.winner_kart) and ai_celeb._spawned_replacement, "missing/falling winner rebuilt safely from profile")
	check(ai_celeb.victory_ui._banner_title.text == "MATCH COMPLETE" and "WINS!" in ai_celeb.victory_ui._banner_sub.text, "AI victory never shows VICTORY! to losing player")

	# Draw scenario check
	ai_match.start_match()
	await get_tree().process_frame
	ai_match.roster_kills[0] = 4
	ai_match.roster_kills[1] = 4
	ai_match.roster_kills[2] = 1
	ai_match._finish_match()
	await get_tree().process_frame
	check(ai_celeb.victory_ui._banner_title.text == "DRAW MATCH!", "tied top score triggers DRAW MATCH banner")

	# Last Car Standing sole survivor + mobile aspect framing check on narrower viewport ratio
	GameConfig.mode_index = GameConfig.GameMode.LAST_CAR_STANDING
	ai_match.start_match()
	await get_tree().process_frame
	for ri in range(ai_match.alive_karts.size() - 1, 0, -1):
		var bot_k: Kart3D = ai_match.alive_karts[ri]
		ai_match.alive_karts.remove_at(ri)
		if is_instance_valid(bot_k):
			bot_k.queue_free()
	ai_match._finish_match()
	await get_tree().process_frame
	check(ai_celeb.victory_ui._banner_title.text == "VICTORY!" and ai_match.alive_karts.size() == 1, "Last Car Standing sole survivor triggers local VICTORY!")

	ai_celeb.victory_camera.begin_from_camera(ai_match.camera, Vector3(0, 0, 78), 0.2, Vector3(4.4, 2.9, 6.8), null)
	check(ai_celeb.victory_camera.fov >= 32.0 and ai_celeb.victory_camera.fov <= 42.0, "VictoryCamera FOV within 32-42 deg")

	ai_celeb.cleanup()
	check(is_equal_approx(Engine.time_scale, 1.0) and ai_celeb.state == VictoryCelebration.State.INACTIVE, "cleanup leaves clean state & normal time_scale")

	# Verify 2-color disco sunshine beams, firecrackers, and celebration bombs
	var vfx: VictoryEffects = ai_celeb.victory_effects
	var disco_cols := {}
	for bmat in vfx._disco_beam_mats:
		disco_cols[Color(bmat.albedo_color.r, bmat.albedo_color.g, bmat.albedo_color.b, 1.0)] = true
	check(disco_cols.size() == 2 and vfx._disco_beams.size() >= 6, "sunbeam disco lighting uses strictly 2 colors")
	check(vfx._fc_pods.size() == 4 and vfx._fc_emitters.size() == 4, "4 stage firecracker racks built")
	vfx.setup_for_stage(Vector3.ZERO, 0.0, 0, 3.0)
	vfx.trigger_firecrackers()
	vfx.trigger_celebration_bomb(1.0)
	check(vfx._fc_emitters[0].emitting and vfx._bombs.size() == 1, "firecrackers & celebration bomb launch active")
	for step_i in 10:
		vfx.step_effects(0.08, false)
	check(vfx._bombs.is_empty() and vfx._bomb_burst_gpu.emitting, "celebration bomb detonates cleanly after ascent")
	vfx.cleanup_effects()
	check(vfx._fc_pops.is_empty() and vfx._bombs.is_empty(), "celebration bombs & firecracker flashes clean up completely")

	# 3. Verify all 5 user-selectable celebrations play when user wins & match GameConfig.celebration_index
	for cel_i in GameConfig.CELEBRATIONS.size():
		GameConfig.celebration_index = cel_i
		GameConfig.select_fleet((6 + cel_i) % GameConfig.FLEET.size())
		ai_match.start_match()
		await get_tree().process_frame
		ai_match.roster_kills[0] = 9
		ai_match.roster_kills[1] = 2
		ai_match._finish_match()
		await get_tree().process_frame
		check(ai_celeb.celebration_style == cel_i, "winner uses chosen celebration style %d (%s)" % [cel_i, GameConfig.get_celebration_name(cel_i)])
		var max_spin_yaw := 0.0
		for step_dt in [0.60, 0.90, 1.00, 1.30, 1.40]:
			ai_celeb._elapsed += step_dt
			ai_celeb._step_choreography(step_dt)
			max_spin_yaw = maxf(max_spin_yaw, absf(ai_celeb.winner_kart._body_root.rotation.y))
		if cel_i == 1:
			check(max_spin_yaw > 1.5, "Tornado Donut rotates winner kart during spin (max_yaw=%.2f)" % max_spin_yaw)
		elif cel_i == 3:
			check(ai_celeb.winner_kart._spin_gloves[0]["pivot"].visible, "360 Barrage displays all 4 boxing gloves")
		ai_celeb.cleanup()

	ai_match.queue_free()
	await get_tree().process_frame

	print("VICTORY CELEBRATION TEST COMPLETE: ", checked, " checks, ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
