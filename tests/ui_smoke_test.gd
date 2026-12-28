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
	var b := lobby._ui_root.get_node_or_null(NodePath(action)) as Button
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
	for i in GameConfig.FLEET.size():
		await press(lobby, "Fleet%d" % i)
		check(GameConfig.fleet_index == i and lobby._preview_kart.body_idx == GameConfig.body_index, "fleet selection %d" % i)
	await press(lobby, "Paint4")
	check(GameConfig.paint_index == 4 and lobby._preview_kart.paint_idx == 4, "live paint")
	await press(lobby, "Wheel2")
	check(GameConfig.wheel_index == 2 and lobby._preview_kart.wheel_idx == 2, "live wheels")
	await press(lobby, "Glove3")
	check(GameConfig.glove_index == 3 and lobby._preview_kart.glove_idx == 3, "live glove")
	await press(lobby, "Trail2")
	check(GameConfig.trail_index == 2 and lobby._preview_kart.trail_idx == 2, "live trail")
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
	var art_buttons := {"BackButton":lobby.MATCH_BACK,"PowersButton":lobby.MATCH_POWERS,"StartButton":lobby.MATCH_START}
	for name in art_buttons:
		var b := lobby._ui_root.get_node_or_null(name) as Button
		var skin: StyleBoxTexture = b.get_theme_stylebox("normal") as StyleBoxTexture if b != null else null
		check(skin!=null and skin.texture==art_buttons[name],"original graphic "+name)
	var all_cards := true
	for i in GameConfig.ARENAS.size():
		var card := lobby._ui_root.get_node_or_null("Arena%d"%i) as Button
		var found := false
		if card!=null:
			for child in card.get_children():
				if child is TextureRect and child.texture == lobby.ARENA_CARDS[i]:
					found = true
		all_cards = all_cards and found
	check(all_cards,"all four original arena card artworks")
	var sized := true
	for tex in lobby.ARENA_IMAGES:
		sized = sized and tex.get_width()>=900 and tex.get_height()>=500
	check(sized,"four large arena illustrations")
	var controls_fit := true
	var page_rect := Rect2(Vector2.ZERO,lobby._ui_root.size)
	for child in lobby._ui_root.get_children():
		if child is Button:
			controls_fit = controls_fit and page_rect.encloses(Rect2(child.position,child.size))
	check(controls_fit,"match button hitboxes fit canvas")
	var active_style := (lobby._ui_root.get_node("Mode0") as Button).get_theme_stylebox("normal") as StyleBoxTexture
	var inactive_style := (lobby._ui_root.get_node("Mode1") as Button).get_theme_stylebox("normal") as StyleBoxTexture
	check(active_style!=null and inactive_style!=null and active_style.texture!=inactive_style.texture,"selected and inactive mode textures differ")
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
	await press(lobby, "Mode1")
	check(GameConfig.mode_index == 1, "match mode")
	var selected_now := (lobby._ui_root.get_node("Mode1") as Button).get_theme_stylebox("normal") as StyleBoxTexture
	var unselected_now := (lobby._ui_root.get_node("Mode0") as Button).get_theme_stylebox("normal") as StyleBoxTexture
	check(selected_now!=null and unselected_now!=null and selected_now.texture==active_style.texture and unselected_now.texture==inactive_style.texture,"neon match-mode selection moves with user input")
	await press(lobby, "Bot7")
	check(GameConfig.bot_count == 7, "bot count")
	await press(lobby, "Camera2")
	check(GameConfig.camera_style == 2, "camera style")
	await press(lobby, "AutoOff")
	check(not GameConfig.auto_accelerate, "auto-drive toggle")
	await press(lobby, "PowersButton")
	check(lobby._powers_modal_open and (lobby._ui_root.get_node("StartButton") as Button).disabled, "powers modal blocks background buttons")
	await press(lobby, "ClosePowers")
	check(not lobby._powers_modal_open, "powers modal closes")
	await press(lobby, "BackButton")
	check(lobby._page == 0 and GameConfig.paint_index == 4 and GameConfig.glove_index == 3, "back returns home & preserves customization")
	await press(lobby, "CustomizeButton")
	check(lobby._page == 1, "customize button opens customize page")
	await press(lobby, "BackToLobbyButton")
	check(lobby._page == 0, "back to lobby returns home")
	await press(lobby, "ProfileButton")
	check(lobby._page == 3 and lobby._ui_root.name == "ProfilePage" and not lobby._garage_svc.visible, "profile button opens profile page")
	check(lobby._ui_root.get_node_or_null("ProfFleet0") != null and lobby._ui_root.get_node_or_null("ProfWheel0") != null and lobby._ui_root.get_node_or_null("ProfGlove0") != null and lobby._ui_root.get_node_or_null("ProfTrail0") != null, "profile collection item cards built")
	await press(lobby, "ProfFleet2")
	check(GameConfig.fleet_index == 2, "profile equips kart chassis")
	await press(lobby, "ProfWheel2")
	check(GameConfig.wheel_index == 2, "profile equips wheels")
	await press(lobby, "ProfTrail2")
	check(GameConfig.trail_index == 2, "profile equips nitro trail")
	await press(lobby, "ProfPaint4")
	await press(lobby, "ProfGlove3")
	check(GameConfig.paint_index == 4 and GameConfig.glove_index == 3, "profile equips paint and glove")
	await press(lobby, "ProfGlove1")
	check(lobby._home_modal == "unlock_part", "profile locked glove opens unlock modal")
	await press(lobby, "CloseHomeModal")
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
	await press(lobby, "PlayButton")
	check(lobby._page == 2 and GameConfig.arena_index == GameConfig.ARENAS.size() - 1 and GameConfig.mode_index == 1 and GameConfig.camera_style == 2, "match preferences retained")
	await press(lobby, "Bot0")
	await press(lobby, "StartButton")
	var match_loader := await wait_scene("Loading3D")
	check(match_loader != null, "start match shows loading screen")
	var match_node := await wait_scene("Match3D")
	check(match_node != null, "threaded loader reaches actual match")
	if match_node != null:
		check(match_node.alive_karts.size() == 1, "selected zero bots applied")
		check(match_node.player_kart.paint_idx == 4 and match_node.player_kart.glove_idx == 3, "customized kart in match")
	print("UI SMOKE TEST COMPLETE: ", checked, " checks, ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
