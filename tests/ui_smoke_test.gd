extends Node
## Run without --fixed-fps: this exercises real asynchronous resource loading.
var failures := 0
var checked := 0
func check(condition: bool, msg: String) -> void:
	checked += 1
	if condition:
		print("PASS: ", msg)
	else:
		failures += 1
		push_error("FAIL: " + msg)

func press(lobby: Control, action: String) -> bool:
	var b := lobby._ui_root.find_child(action, true, false) as Button
	if b == null or b.disabled:
		check(false, "missing/disabled button: " + action)
		return false
	b.pressed.emit()
	await get_tree().process_frame
	return true

func wait_scene(scene_name: String) -> Node:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		var current := get_tree().current_scene
		if current != null and current.name == scene_name:
			await get_tree().process_frame
			return current
		await get_tree().process_frame
	return null

func _ready() -> void:
	# Persistent test runner survives scene changes requested by the menu.
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	get_tree().current_scene = null
	GameConfig.muted = true
	GameConfig.loading_target = "res://scenes/Lobby3D.tscn"
	get_tree().change_scene_to_file("res://scenes/Loading3D.tscn")
	var loading := await wait_scene("Loading3D")
	check(loading != null, "startup loading scene opens")
	var lobby := await wait_scene("Lobby3D") as Control
	check(lobby != null, "threaded startup transition reaches home lobby")
	if lobby == null:
		get_tree().quit(1)
		return
	check(lobby._page == 0 and lobby._ui_root.get_node_or_null("CustomizeButton") != null and lobby._ui_root.get_node_or_null("PlayButton") != null, "home lobby controls shown")
	check(lobby._garage_svc.visible and lobby._preview_kart != null, "live 3D preview on home lobby")
	var start_coins: int = GameConfig.coins
	await press(lobby, "DailyButton")
	check(lobby._ui_root.get_node_or_null("ClaimDailyButton") != null, "daily reward modal opens")
	await press(lobby, "ClaimDailyButton")
	check(GameConfig.coins == start_coins + 100 and GameConfig.daily_claimed, "daily coin reward claimed")
	await press(lobby, "CustomizeButton")
	check(lobby._page == 1 and lobby._garage_svc.visible and lobby._ui_root.get_node_or_null("BackToLobbyButton") != null, "customize redirects from home")
	var f_sc := lobby._ui_root.find_child("FleetScroll", true, false) as ScrollContainer
	var w_sc := lobby._ui_root.find_child("WheelScroll", true, false) as ScrollContainer
	check(f_sc != null and w_sc != null, "horizontal car & wheel scroll carousels built")
	await press(lobby, "FleetRight")
	await get_tree().create_timer(0.25).timeout
	check(lobby._fleet_scroll_x > 0.0, "fleet carousel scrolls left-to-right")
	await press(lobby, "WheelRight")
	await get_tree().create_timer(0.25).timeout
	check(lobby._wheel_scroll_x > 0.0, "wheel carousel scrolls left-to-right")
	for i in GameConfig.FLEET.size():
		await press(lobby, "Fleet%d" % i)
		check(GameConfig.fleet_index == i and lobby._preview_kart.body_idx == GameConfig.body_index, "fleet selection %d" % i)
	await press(lobby, "Paint4")
	check(GameConfig.paint_index == 4 and lobby._preview_kart.paint_idx == 4, "live paint")
	for wi in GameConfig.WHEELS.size():
		await press(lobby, "Wheel%d" % wi)
		check(GameConfig.wheel_index == wi and lobby._preview_kart.wheel_idx == wi, "live wheel %d" % wi)
	await press(lobby, "Wheel2")
	await press(lobby, "Glove3")
	check(GameConfig.glove_index == 3 and lobby._preview_kart.glove_idx == 3, "live glove")
	await press(lobby, "Trail2")
	check(GameConfig.trail_index == 2 and lobby._preview_kart.trail_idx == 2, "live trail")
	await press(lobby, "CelebrationButton")
	var all_celebs := true
	for ci in GameConfig.CELEBRATIONS.size():
		if lobby._ui_root.get_node_or_null("Celebrate%d" % ci) == null:
			all_celebs = false
	check(lobby._celebrate and all_celebs, "celebration button opens all 5 celebrations")
	await press(lobby, "Celebrate3")
	await get_tree().process_frame
	check(GameConfig.celebration_index == 3 and lobby._preview_kart._spin_gloves[0]["pivot"].visible, "360 barrage celebration equips & previews live")
	await press(lobby, "Celebrate1")
	check(GameConfig.celebration_index == 1, "tornado donut celebration equipped")
	await press(lobby, "CelebrationButton")
	check(not lobby._celebrate, "celebration parts button restores parts view")
	await press(lobby, "TuningButton")
	var old_speed := GameConfig.upg_speed
	await press(lobby, "Minusspeed")
	check(GameConfig.upg_speed == old_speed - 1 and GameConfig.get_remaining_upgrade_points() == 1, "tuning refunds point")
	await press(lobby, "Pluspunch")
	check(GameConfig.get_remaining_upgrade_points() == 0, "tuning spends point")
	await press(lobby, "NextButton")
	check(lobby._page == 0 and lobby._garage_svc.visible, "apply returns to home lobby")
	await press(lobby, "PlayButton")
	check(lobby._page == 2 and not lobby._garage_svc.visible, "match screen / garage viewport hidden")
	check(not lobby._garage_backdrop.visible, "garage art hidden on match setup")
	var title_art := lobby._ui_root.get_node_or_null("MatchTitleArt") as TextureRect
	check(title_art != null and title_art.texture == lobby.MATCH_HEADER,"approved match title artwork")
	var back_btn := lobby._ui_root.get_node_or_null("BackButton") as Button
	var back_skin: StyleBoxTexture = back_btn.get_theme_stylebox("normal") as StyleBoxTexture if back_btn != null else null
	check(back_skin != null and back_skin.texture == lobby.MATCH_BACK, "original graphic BackButton")
	var start_btn := lobby._ui_root.get_node_or_null("StartButton") as Button
	var start_skin: StyleBoxTexture = start_btn.get_theme_stylebox("normal") as StyleBoxTexture if start_btn != null else null
	check(start_skin != null and start_skin.texture != null, "gradient StartButton graphic")
	var dd_names := ["ModeDropdown", "BotsDropdown", "DifficultyDropdown", "CameraDropdown", "AutoDropdown", "PowersButton"]
	var dds_ok := true
	for dn in dd_names:
		dds_ok = dds_ok and (lobby._ui_root.get_node_or_null(dn) is Button)
	check(dds_ok and lobby._match_dropdown == "" and GameConfig.bot_difficulty == GameConfig.BotDifficulty.EASY, "match setup dropdowns including Easy default difficulty built")
	var all_cards := true
	var first_card := lobby._ui_root.find_child("Arena5", true, false) as Button
	var first_in_row := first_card != null and first_card.get_index() == 0
	check(GameConfig.arena_index == GameConfig.DEFAULT_ARENA_INDEX and String(GameConfig.ARENAS[GameConfig.arena_index]["id"]) == "skatepark" and first_in_row, "Skate Park is default arena and first in carousel")
	for i in GameConfig.ARENAS.size():
		var card := lobby._ui_root.find_child("Arena%d" % i, true, false) as Button
		var found := false
		if card != null:
			for child in card.get_children():
				if child is TextureRect and child.texture == lobby.ARENA_CARDS[i]:
					found = true
		all_cards = all_cards and found
	check(all_cards and GameConfig.ARENAS.size() == 8, "all eight arena card artworks")
	await press(lobby, "ArenaRight")
	check(lobby._arena_scroll_x > 0.0, "arena carousel scrolls left-to-right")
	await press(lobby, "ArenaLeft")
	var sized := true
	for tex in lobby.ARENA_IMAGES:
		sized = sized and tex.get_width()>=900 and tex.get_height()>=500
	check(sized,"large arena illustrations")
	var controls_fit := true
	var page_rect := Rect2(Vector2.ZERO,lobby._ui_root.size)
	for child in lobby._ui_root.get_children():
		if child is Button:
			controls_fit = controls_fit and page_rect.encloses(Rect2(child.position,child.size))
	check(controls_fit,"match button hitboxes fit canvas")
	var was_muted := GameConfig.muted
	await press(lobby,"SoundButton")
	check(GameConfig.muted!=was_muted,"match sound toggle")
	await press(lobby,"SoundButton")

	var textures: Array = []
	for i in GameConfig.ARENAS.size():
		await press(lobby, "Arena%d" % i)
		textures.append(lobby._arena_hero.texture)
		check(GameConfig.arena_index == i and lobby._arena_hero.texture == lobby.ARENA_IMAGES[i], "arena theme selection %d" % i)
	check(textures[0] != textures[1] and textures[1] != textures[2] and textures[2] != textures[3] and textures[3] != textures[4], "distinct arena art")
	await press(lobby, "ModeDropdown")
	check(lobby._match_dropdown == "mode" and lobby._ui_root.get_node_or_null("Mode0") != null and lobby._ui_root.get_node_or_null("Mode1") != null, "mode dropdown opens options")
	await press(lobby, "Mode1")
	check(GameConfig.mode_index == 1 and lobby._match_dropdown == "", "match mode selection closes dropdown")
	await press(lobby, "BotsDropdown")
	check(lobby._match_dropdown == "bots" and lobby._ui_root.get_node_or_null("Bot7") != null, "bots dropdown opens")
	await press(lobby, "Bot7")
	check(GameConfig.bot_count == 7 and lobby._match_dropdown == "", "bot count")
	await press(lobby, "DifficultyDropdown")
	var diff_open: bool = lobby._match_dropdown == "difficulty" and lobby._ui_root.get_node_or_null("Difficulty0") != null and lobby._ui_root.get_node_or_null("Difficulty1") != null and lobby._ui_root.get_node_or_null("Difficulty2") != null
	var d2_btn := lobby._ui_root.get_node_or_null("Difficulty2") as Button
	check(diff_open and d2_btn != null and page_rect.encloses(Rect2(d2_btn.position, d2_btn.size)), "difficulty dropdown opens Easy Medium Hard cleanly")
	await press(lobby, "Difficulty1")
	check(GameConfig.bot_difficulty == GameConfig.BotDifficulty.MEDIUM and lobby._match_dropdown == "", "difficulty selection Medium")
	await press(lobby, "CameraDropdown")
	check(lobby._match_dropdown == "camera" and lobby._ui_root.get_node_or_null("Camera2") != null, "camera dropdown opens")
	await press(lobby, "Camera2")
	check(GameConfig.camera_style == 2 and lobby._match_dropdown == "", "camera style")
	await press(lobby, "AutoDropdown")
	check(lobby._match_dropdown == "auto" and lobby._ui_root.get_node_or_null("AutoOff") != null, "auto-drive dropdown opens")
	await press(lobby, "AutoOff")
	check(not GameConfig.auto_accelerate and lobby._match_dropdown == "", "auto-drive toggle")
	await press(lobby, "PowersButton")
	var svc: Control = lobby.get("_garage_svc") as Control
	var powers_ok: bool = lobby.get("_page") == 4 and lobby._ui_root.name == "PowersPage" and svc != null and not svc.visible
	var dd_skin = lobby.MATCH_DD
	for i in GameConfig.POWER_ORDER.size():
		var card: Node = lobby._ui_root.get_node_or_null("PowerCard%d" % i)
		var p_type: int = GameConfig.POWER_ORDER[i]
		var exp_tex: Texture2D = dd_skin.GIFT_TEXTURES[p_type]
		var found_gift := false
		if card != null:
			for ch in card.get_children():
				if ch is TextureRect and (ch as TextureRect).texture == exp_tex:
					found_gift = true
		powers_ok = powers_ok and found_gift
	check(powers_ok, "powers page shows all 9 existing gift power artworks")
	await press(lobby, "ConfirmLoadoutButton")
	check(lobby._page == 2, "confirm loadout returns to match setup")
	await press(lobby, "PowersButton")
	await press(lobby, "BackToSetupButton")
	check(lobby._page == 2, "back to setup returns to match setup")
	await press(lobby, "BackButton")
	check(lobby._page == 0 and GameConfig.paint_index == 4 and GameConfig.glove_index == 3, "back returns home & preserves customization")
	await press(lobby, "CustomizeButton")
	check(lobby._page == 1, "customize button opens customize page")
	await press(lobby, "BackToLobbyButton")
	check(lobby._page == 0, "back to lobby returns home")
	await press(lobby, "ProfileButton")
	check(lobby._page == 3 and lobby._ui_root.name == "ProfilePage" and not lobby._garage_svc.visible, "profile button opens profile page")
	check(lobby._ui_root.find_child("ProfFleet9", true, false) != null and lobby._ui_root.get_node_or_null("ProfileCategoryDropdown") != null and lobby._ui_root.get_node_or_null("ProfTab4") != null and lobby._ui_root.get_node_or_null("LoadoutWheelsCard") != null, "profile tabbed collection & current equipped loadout built")
	await press(lobby, "ProfFleet9")
	check(GameConfig.fleet_index == 9, "profile equips new Punch Muscle fleet")
	await press(lobby, "ProfFleet8")
	check(GameConfig.fleet_index == 8, "profile equips Apex Horizon fleet")
	await press(lobby, "ProfFleet2")
	check(GameConfig.fleet_index == 2, "profile equips kart chassis")
	await press(lobby, "ProfTab1")
	check(lobby._ui_root.find_child("ProfWheel7", true, false) != null, "wheels category tab shows all 8 wheels")
	await press(lobby, "ProfWheel7")
	check(GameConfig.wheel_index == 7, "profile equips Titanium Spike wheels")
	await press(lobby, "ProfWheel2")
	check(GameConfig.wheel_index == 2, "profile equips wheels")
	await press(lobby, "ProfileCategoryDropdown")
	await press(lobby, "ProfileCatOpt3")
	check(lobby._ui_root.find_child("ProfTrail2", true, false) != null, "category dropdown switches to trails tab")
	await press(lobby, "ProfTrail2")
	check(GameConfig.trail_index == 2, "profile equips nitro trail")
	await press(lobby, "ProfTab4")
	check(lobby._ui_root.find_child("ProfPaint4", true, false) != null, "paints category tab shows paint collection")
	await press(lobby, "ProfPaint4")
	await press(lobby, "LoadoutGloveCard")
	check(lobby._ui_root.find_child("ProfGlove3", true, false) != null, "loadout punch slot jumps to gloves tab")
	await press(lobby, "ProfGlove3")
	check(GameConfig.paint_index == 4 and GameConfig.glove_index == 3, "profile equips paint and glove")
	await press(lobby, "ProfGlove1")
	check(lobby._home_modal == "unlock_part", "profile locked glove opens unlock modal")
	await press(lobby, "CloseHomeModal")
	await press(lobby, "ProfTab0")
	await press(lobby, "EditProfileButton")
	check(lobby._home_modal == "edit_profile", "edit profile modal opens")
	await press(lobby, "EditAvatar2")
	var pname_in := lobby._ui_root.get_node_or_null("EditProfileNameInput") as LineEdit
	if pname_in != null:
		pname_in.text = "TurboPunch"
	await press(lobby, "SaveProfileButton")
	check(lobby._home_modal == "" and GameConfig.avatar_index == 2 and GameConfig.player_name == "TurboPunch", "profile name and avatar saved")
	await press(lobby, "ProfileLeaderboardButton")
	check(lobby._home_modal == "leaderboard", "profile opens leaderboard")
	await press(lobby, "CloseHomeModal")
	await press(lobby, "BackToLobbyButton")
	check(lobby._page == 0, "back from profile returns home")
	await press(lobby, "ProfileTopButton")
	check(lobby._page == 3, "top-left badge opens profile page")
	await press(lobby, "BackToLobbyButton")
	await press(lobby, "HomeCelebrationButton")
	check(lobby._page == 1 and lobby._celebrate, "home celebration shortcut opens celebration selector")
	await press(lobby, "Celebrate2")
	check(GameConfig.celebration_index == 2, "rocket stunt celebration selected from shortcut")
	await press(lobby, "NextButton")
	await press(lobby, "PlayButton")
	check(lobby._page == 2 and GameConfig.arena_index == GameConfig.ARENAS.size() - 1 and GameConfig.mode_index == 1 and GameConfig.bot_difficulty == GameConfig.BotDifficulty.MEDIUM and GameConfig.camera_style == 2, "match preferences retained")
	GameConfig.bot_difficulty = GameConfig.BotDifficulty.EASY
	await press(lobby, "BotsDropdown")
	await press(lobby, "Bot0")
	lobby._page = 4
	lobby._rebuild_ui()
	lobby._handle_back_press()
	var back_from_powers: bool = lobby._page == 2
	lobby._handle_back_press()
	var back_from_match: bool = lobby._page == 0
	lobby._handle_back_press()
	var opened_exit: bool = lobby._home_modal == "exit_confirm" and lobby._ui_root.get_node_or_null("ExitConfirmButton") != null
	lobby._handle_back_press()
	var debounce_kept: bool = lobby._home_modal == "exit_confirm"
	await press(lobby, "CloseHomeModal")
	var stay_closed: bool = lobby._home_modal == ""
	check(back_from_powers and back_from_match and opened_exit and debounce_kept and stay_closed and not get_tree().is_quit_on_go_back(), "continuous Back steps cleanly to themed Exit Game popup without sudden shutdown")
	await press(lobby, "PlayButton")
	await press(lobby, "StartButton")
	var match_loader := await wait_scene("Loading3D")
	check(match_loader != null, "start match shows loading screen")
	var match_node := await wait_scene("Match3D")
	check(match_node != null, "threaded loader reaches actual match")
	if match_node != null:
		check(match_node.alive_karts.size() == 1, "selected zero bots applied")
		check(match_node.player_kart.paint_idx == 4 and match_node.player_kart.glove_idx == 3, "customized kart in match")
		match_node._handle_back_press()
		var returned_lobby := await wait_scene("Lobby3D")
		check(returned_lobby != null, "Back from match returns cleanly to Lobby instead of shutting down")
	print("UI SMOKE TEST COMPLETE: ", checked, " checks, ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
