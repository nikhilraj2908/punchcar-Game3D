extends Node3D
const Art = preload("res://scripts/arena_visuals.gd")
const WATER_SHADER := preload("res://assets/antarctica/antarctica_water.gdshader")
const SCALE := 0.62
const RAW_OFFSET := Vector3(-11.0, -154.6, -194.0)

var doors: Array[Node3D] = []
var door_timers: Array[float] = []
var lanes: Array[Node3D] = []
var entries: Array[Dictionary] = []
var elapsed := 0.0
var _handed_off := false
var steel := Art.material(Color("#122b45"), 0.44, 0.44)
var fascia := Art.material(Color("#2988c9"), 0.22, 0.40)
var glow := Art.material(Color("#38e5ff"), 0.1, 0.24, 1.55)
var amber := Art.material(Color("#ff920d"), 0.1, 0.4, 0.6)
var paint := Art.material(Color("#e8f7ff"), 0.12, 0.48)


func build(arena) -> void:
	var model := (load("res://assets/antarctica/arena.glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	for part in ["SceneReferences", "Colliders", "LightmapCube"]:
		var unused := model.find_child(part, true, false)
		if unused:
			unused.free()

	model.transform = Transform3D(Basis().scaled(Vector3.ONE * SCALE), -(RAW_OFFSET * SCALE)) * model.transform
	_style_antarctica_materials(model)

	var bowl := StaticBody3D.new()
	bowl.name = "IceBowl"
	bowl.collision_layer = 1
	bowl.collision_mask = 2
	add_child(bowl)

	var points := PackedVector3Array()
	var track := model.find_child("TrackModels", true, false) as Node3D
	assert(track != null, "Expected the Antarctica GLB TrackModels")
	for mi_n in track.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh != null:
			points.append_array(mi.global_transform * mi.mesh.get_faces())

	# Include lightweight safety guardrails in collision so cars stay on snow cliffs.
	var props := model.find_child("Props", true, false) as Node3D
	if props != null:
		for mi_n in props.find_children("*", "MeshInstance3D", true, false):
			var mi := mi_n as MeshInstance3D
			if mi.mesh != null and "Safety_rail" in mi.name:
				points.append_array(mi.global_transform * mi.mesh.get_faces())

	var collision := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(points)
	collision.shape = mesh
	bowl.add_child(collision)

	# Lightweight primitive colliders for major station legs, pumps, crates, and rocks.
	if props != null:
		_add_prop_colliders(bowl, props)

	# Outer ocean perimeter safety guards along open lake shores (allows ringouts only above low lip).
	_build_sea_guards(bowl)

	# Build 12 Blast Gates placed squarely on flat snow/ice courts with clear corridors.
	var gate_specs := [
		{"pos": Vector3(-148.0, 0.96, 22.0), "yaw": -PI * 0.5},
		{"pos": Vector3(-145.0, 1.38, 44.0), "yaw": -PI * 0.5},
		{"pos": Vector3(-128.0, 2.14, 62.0), "yaw": -PI * 0.5},
		{"pos": Vector3(-94.0, 0.02, -36.0), "yaw": -PI * 0.40},
		{"pos": Vector3(-58.0, 0.02, -96.0), "yaw": PI},
		{"pos": Vector3(-27.0, 0.02, -104.0), "yaw": PI},
		{"pos": Vector3(58.0, 0.02, -94.0), "yaw": PI},
		{"pos": Vector3(0.0, 0.02, -102.0), "yaw": PI}, # Index 7 (Gate 08): Player spawn overlooking Ice Lake!
		{"pos": Vector3(94.0, 0.02, -36.0), "yaw": PI * 0.40},
		{"pos": Vector3(148.0, 0.96, 22.0), "yaw": PI * 0.5},
		{"pos": Vector3(145.0, 1.38, 44.0), "yaw": PI * 0.5},
		{"pos": Vector3(128.0, 2.14, 62.0), "yaw": PI * 0.5},
	]
	for spec in gate_specs:
		var lane := Node3D.new()
		lane.name = "Gate%02d" % (lanes.size() + 1)
		add_child(lane)
		lane.position = spec["pos"]
		lane.rotation.y = float(spec["yaw"])
		lanes.append(lane)
		arena.gate_positions.append(lane.to_global(Vector3(0.0, 0.05, 6.0)))
		arena.gate_yaws.append(lane.rotation.y)
		_frame(lane, lanes.size())

	# Keep asset credit cleanly visible in the environment.
	var label := Label3D.new()
	label.text = "Boom Karts Antarctica Arena  /  CC BY 4.0  /  adapted"
	label.font_size = 42
	label.pixel_size = 0.018
	label.position = Vector3(0.0, 22.0, -118.0)
	label.rotation.y = 0.0
	label.modulate = Color("#dff5ff")
	add_child(label)


func _style_antarctica_materials(model: Node3D) -> void:
	var track_root := model.find_child("TrackModels", true, false)
	var floor_root := model.find_child("BattleAntarcticaFloor", true, false)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = WATER_SHADER
	var snow_tint: Dictionary = {}

	for mi_n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null:
			continue
		var in_track: bool = track_root != null and track_root.is_ancestor_of(mi)
		if not in_track:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif floor_root != null and floor_root.is_ancestor_of(mi):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as StandardMaterial3D
			if mat == null:
				continue
			var mname := String(mat.resource_name)
			if "Default_Material" in mname or "ShadowQuad" in mname or "FloatyPath" in mname:
				mi.visible = false
				break
			if "waterMaterial" in mname:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.set_surface_override_material(s, water_mat)
				continue
			if "fence_0" in mname or "wire" in mname:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.38
				continue
			if mname == "Snow" or mname == "SnowDarker":
				if not snow_tint.has(mname):
					var sm := mat.duplicate() as StandardMaterial3D
					sm.albedo_color = Color("#dceeff") if mname == "Snow" else Color("#b6d6f4")
					sm.roughness = 0.86
					snow_tint[mname] = sm
				mi.set_surface_override_material(s, snow_tint[mname])


func _add_prop_colliders(bowl: StaticBody3D, props: Node3D) -> void:
	for c in props.get_children():
		var nm := String(c.name)
		var gp := (c as Node3D).global_position
		if "station_legs" in nm or "Pump" in nm:
			_add_box_col(bowl, Vector3(gp.x, maxf(gp.y, 0.0) + 4.0, gp.z), Vector3(3.4, 8.5, 3.4))
		elif "woodencrate" in nm:
			_add_box_col(bowl, Vector3(gp.x, maxf(gp.y, 0.0) + 1.2, gp.z), Vector3(2.8, 2.8, 2.8))
		elif "snowRock_big" in nm:
			_add_box_col(bowl, Vector3(gp.x, maxf(gp.y, 0.0) + 3.0, gp.z), Vector3(7.5, 6.5, 7.5))


func _add_box_col(parent: StaticBody3D, at: Vector3, sz: Vector3, yaw: float = 0.0) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	col.position = at
	col.rotation.y = yaw
	parent.add_child(col)


func _build_sea_guards(bowl: StaticBody3D) -> void:
	# Gentle low perimeter guards behind North ice shore & open NW/NE lake curves.
	_add_box_col(bowl, Vector3(0.0, 2.5, -114.0), Vector3(132.0, 5.5, 2.5))
	_add_box_col(bowl, Vector3(-86.0, 2.5, -76.0), Vector3(54.0, 5.5, 2.5), 0.72)
	_add_box_col(bowl, Vector3(86.0, 2.5, -76.0), Vector3(54.0, 5.5, 2.5), -0.72)
	_add_box_col(bowl, Vector3(0.0, 2.5, 122.0), Vector3(210.0, 5.5, 2.5))
	for s in [-1.0, 1.0]:
		_add_box_col(bowl, Vector3(s * 166.0, 3.0, 26.0), Vector3(2.5, 7.0, 150.0))


func _frame(lane: Node3D, number: int) -> void:
	var posts := StaticBody3D.new()
	posts.collision_layer = 1
	posts.collision_mask = 2
	lane.add_child(posts)
	for s in [-1, 1]:
		var foot := Vector3(s * 7.5, 4.0, 0.0)
		_add_box_col(posts, foot, Vector3(1.4, 8.0, 2.0))
		Art.box(lane, "Post", foot, Vector3(1.4, 8.0, 2.0), steel)
		Art.box(lane, "Runner", Vector3(s * 6.72, 4.0, 0.0), Vector3(0.22, 8.0, 2.1), glow)
		Art.box(lane, "Bumper", Vector3(s * 7.5, 1.0, 0.0), Vector3(1.6, 2.0, 2.3), amber)
		Art.box(lane, "Stripe", Vector3(s * 5.7, 0.045, -1.5), Vector3(0.26, 0.07, 17.0), paint)
		for j in 3:
			Art.box(lane, "Chevron", Vector3(s * 1.65, 0.055, -3.0 - 3.0 * j), Vector3(3.9, 0.075, 0.62), amber, -s * 0.54)
	var crown := Node3D.new()
	crown.name = "Header"
	lane.add_child(crown)
	Art.box(crown, "Beam", Vector3(0.0, 8.7, 0.0), Vector3(16.6, 2.4, 2.6), steel)
	Art.box(crown, "Trim", Vector3(0.0, 7.55, 0.0), Vector3(16.65, 0.19, 2.7), glow)
	for s in [-1, 1]:
		var sign_label := Label3D.new()
		sign_label.text = "GATE  %02d" % number
		sign_label.position = Vector3(0.0, 8.78, 1.34 * s)
		sign_label.rotation.y = PI if s < 0 else 0.0
		sign_label.font_size = 64
		sign_label.pixel_size = 0.024
		sign_label.modulate = Color("#e3fcff")
		crown.add_child(sign_label)
		for j in 3:
			Art.box(crown, "Beacon", Vector3(s * (5.0 + j), 8.8, 0.0), Vector3(0.5, 0.94, 2.7), amber).rotation.z = -s * 0.3
	var shutter := Node3D.new()
	lane.add_child(shutter)
	doors.append(shutter)
	door_timers.append(0.0)
	for row in 9:
		Art.box(shutter, "Slat", Vector3(0.0, 0.42 + row * 0.84, 0.0), Vector3(13.3, 0.82, 0.46), fascia if row % 2 else steel)
	Art.box(shutter, "Sill", Vector3(0.0, 0.1, 0.0), Vector3(13.35, 0.2, 0.54), amber)


func pickups() -> Array[Vector3]:
	return [
		Vector3(0.0, 2.33, -78.0),
		Vector3(0.0, 2.33, -52.0),
		Vector3(-52.0, 2.33, -72.0),
		Vector3(52.0, 2.33, -72.0),
		Vector3(-92.0, 2.33, -32.0),
		Vector3(92.0, 2.33, -32.0),
		Vector3(-126.0, 3.95, 20.0),
		Vector3(126.0, 3.93, 20.0),
		Vector3(-90.0, 4.44, 56.0),
		Vector3(90.0, 4.46, 56.0),
		Vector3(-24.0, 3.32, 36.0),
		Vector3(24.0, 3.24, 36.0),
	]


func reset() -> void:
	elapsed = 0.0
	_handed_off = false
	entries.clear()
	for i in doors.size():
		var door: Node3D = doors[i]
		door.visible = true
		door.scale.y = 1.0
		door.position.y = 0.0
		if i < door_timers.size():
			door_timers[i] = 0.0


func enter(kart: Node3D, index: int, initial: bool) -> void:
	var lane := lanes[index]
	kart.rotation = lane.rotation
	if initial:
		entries.append({"car": kart, "slot": index})
	else:
		if index >= 0 and index < door_timers.size():
			door_timers[index] = 1.65


func _process(delta: float) -> void:
	var game := get_parent().get_parent()
	if not game or not ("camera" in game):
		return
	var cam: Camera3D = game.camera
	if not is_instance_valid(cam):
		return
	var arena := get_parent()
	var starting: bool = not arena.match_active and game.countdown_timer > 0 and elapsed < 3.2
	elapsed = minf(3.2, elapsed + delta) if starting else 3.2
	var lift := smoothstep(0.18, 1.12, elapsed)
	var drive := smoothstep(0.93, 2.92, elapsed)
	for i in doors.size():
		var door: Node3D = doors[i]
		var dlift := lift
		if not starting:
			var dt: float = door_timers[i] if i < door_timers.size() else 0.0
			if dt > 0.0:
				door_timers[i] = maxf(0.0, dt - delta)
				dlift = smoothstep(0.0, 0.28, 1.65 - door_timers[i]) if door_timers[i] > 0.4 else smoothstep(0.0, 0.4, door_timers[i])
			else:
				dlift = 0.0
		door.visible = dlift < 0.999
		door.scale.y = maxf(0.001, 1.0 - dlift)
		door.position.y = 7.57 * dlift
	for entry in entries:
		var k = entry.car
		if not is_instance_valid(k):
			continue
		var lane := lanes[entry.slot]
		k.global_position = lane.to_global(Vector3(0.0, 0.05, lerpf(6.0, -15.0, drive)))
		if k == game.player_kart and elapsed < 2.25:
			var eye := lane.to_global(Vector3(6.0, 4.5, -23.0))
			cam.look_at_from_position(eye, lane.to_global(Vector3(0.0, 3.5, -drive * 12.0)), Vector3.UP)
			game._camera_initialized = false
	if elapsed >= 2.25 and not _handed_off:
		_handed_off = true
		game._camera_initialized = true
	if elapsed >= 3.2:
		entries.clear()
	if not is_instance_valid(game.player_kart):
		return
	for lane in lanes:
		var a := lane.to_local(cam.global_position)
		var b := lane.to_local(game.player_kart.global_position) + Vector3.UP * 1.5
		lane.get_node("Header").visible = elapsed < 2.25 or AABB(Vector3(-8.5, 7.3, -1.6), Vector3(17.0, 3.0, 3.2)).intersects_segment(a, b) == null
