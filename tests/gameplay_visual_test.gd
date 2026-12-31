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
			check(arena.gate_positions.is_empty() and arena.mystery_boxes.size() == 12 and arena.pits.size() == 0 and arena.open_spawn_points.size() >= 12, "theme 1 SNES Battle Course 1 removes gates while keeping open spawns and pickups")
			arena.spawn_trap_circle(Vector3(37, 0, 0), 10)
			check(arena.pits.size() == 1 and arena.pits[0]["disc"].position.y > 0, "theme 1 tactical trap remains a temporary surface effect")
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
		var has_spoiler := false
		for ch in arena.mystery_boxes[0]["node"].find_children("*", "", true, false):
			if ch is Label3D or ch is Sprite3D:
				has_spoiler = true
		check(first_cube != null and first_cube.name == "SmashCube" and not has_spoiler, "theme %d mystery boxes are spoiler-free 3D Smash cubes" % i)
		arena.queue_free()
		await get_tree().process_frame
	GameConfig.arena_index=0
	GameConfig.bot_count=1
	var match_node: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(match_node)
	await get_tree().process_frame
	var hud = match_node.hud
	var player: Kart3D = match_node.player_kart
	check(hud.has_node("MatchScoreboard") and hud.has_node("CombatRadar") and hud.has_node("LeaderboardPanel"), "native new scoreboard, radar and leaderboard")
	check(HUD_ART.PUNCH.get_width()>0 and HUD_ART.POWER.get_width()>0 and HUD_ART.REVERSE.get_width()>0, "three original combat PNG icons loaded")
	check(hud._health_bar is ProgressBar, "live player HP bar exists")
	player.hp=22
	hud._process(0.016)
	check(hud._health_bar.value==22 and hud._health_lbl.text=="HP  22%", "player HP display follows actual damage")
	hud._controls_layer._on_down(9,hud._punch_center)
	check(hud.punch_held, "punch touch press")
	hud._controls_layer._on_up(9)
	check(not hud.punch_held, "punch touch release")
	hud._controls_layer._on_down(8,hud._rev_center)
	check(hud.reverse_held, "reverse touch press")
	hud._controls_layer._on_up(8)
	check(not hud.reverse_held, "reverse touch release")
	hud._controls_layer._on_down(7,hud._joy_center+Vector2(60,0))
	check(hud.steer_vector.x>0.5, "joystick steering")
	hud._controls_layer._on_up(7)
	check(hud.steer_vector==Vector2.ZERO, "joystick release resets")
	player.input_enabled=true
	match_node.playing = true
	match_node.countdown_timer = 0.0
	match_node.arena.mystery_collected.emit(player, GameConfig.PowerType.BULLDOZER)
	await get_tree().process_frame
	check(player.held_power == GameConfig.PowerType.BULLDOZER and hud._power_toast.visible and hud._power_toast_name.text == "BULLDOZER BLADE", "power pickup toast displays collected power name")
	hud._controls_layer._on_down(6,hud._power_center)
	check(player.held_power==GameConfig.PowerType.NONE and player.has_power(GameConfig.PowerType.BULLDOZER),"power button activates actual tactical power")
	check(hud._player_marker != null and is_instance_valid(player._locator_ring), "local player screen marker and world ring retained")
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
	var b_mesh: Mesh = match_node._get_bullet_mesh()
	check(b_mesh is ArrayMesh and b_mesh.get_surface_count() == 3, "machine gun bullet renders 3D copper-brass-tracer multi-surface ArrayMesh")
	match_node._spawn_bullet_fx(player, Vector3(0.0, 2.0, 0.0), Vector3(1.0, 0.0, -1.0).normalized())
	var spawned_b: Node3D = match_node._fx_items[match_node._fx_items.size() - 1]["node"]
	check(is_instance_valid(spawned_b) and (-spawned_b.global_transform.basis.z).dot(Vector3(1.0, 0.0, -1.0).normalized()) > 0.99, "machine gun bullet points nose-first along firing direction")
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
	print("GAMEPLAY VISUAL TEST COMPLETE: ",checked," checks, ",failures," failures")
	get_tree().quit(0 if failures==0 else 1)
