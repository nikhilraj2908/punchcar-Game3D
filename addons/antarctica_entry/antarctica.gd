extends Node3D
const Art = preload("res://scripts/arena_visuals.gd")
const Upgrade=preload("res://scripts/arena_upgrade.gd")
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

	var col_pts := PackedVector3Array()
	for i in range(0, points.size() - 2, 3):
		var a := points[i]; var b := points[i + 1]; var c := points[i + 2]
		if minf(a.y, minf(b.y, c.y)) > 10.0:
			continue
		if (b - a).cross(c - a).length_squared() < 0.0025:
			continue
		col_pts.append(a); col_pts.append(b); col_pts.append(c)
	var collision := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(col_pts)
	collision.shape = mesh
	bowl.add_child(collision)

	# Lightweight primitive colliders for major station legs, pumps, crates, and rocks.
	if props != null:
		_add_prop_colliders(bowl, props)

	# Outer ocean perimeter safety guards along open lake shores (allows ringouts only above low lip).
	_build_sea_guards(bowl)
	arena.gate_positions.clear()
	arena.gate_yaws.clear()
	arena.gate_shutters.clear()
	var obs_pts: Array = []
	for pp in pickups():
		obs_pts.append(pp)
	if props != null:
		for c in props.get_children():
			var nm := String(c.name)
			if "station_legs" in nm or "Pump" in nm or "woodencrate" in nm or "snowRock_big" in nm:
				obs_pts.append((c as Node3D).global_position)
	arena.open_spawn_points = Art.collect_flat_open_spawns(points, Rect2(-148.0, -106.0, 296.0, 180.0), -0.35, 3.0, obs_pts)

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
	var water_mat := ShaderMaterial.new()
	water_mat.shader = WATER_SHADER
	var snow_tint: Dictionary = {}

	for mi_n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null:
			continue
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
			if mname in ["Snow","SnowDarker","Snow_powder","Ice_mat","Ice_Lake","Ice_pillar","icePiece","cliff_arctic","stalactites","snowRock_big_1"]:
				if not snow_tint.has(mname):
					var frozen := "Ice" in mname or "ice" in mname
					var tint := Color("#e2f1ff") if frozen else Color("#f1f7ff")
					var rough := .32 if frozen else .81
					snow_tint[mname]=Upgrade.pbr_track(mat,2,tint,rough,.72 if frozen else .46,11.0)
				mi.set_surface_override_material(s,snow_tint[mname])
				if mname in ["snowRock_big_1"]:
					mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON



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
	# Tall, thick seamless perimeter sea/cliff guards preventing airborne or diagonal escapes.
	_add_box_col(bowl, Vector3(0.0, 20.0, -117.0), Vector3(160.0, 56.0, 8.0))
	_add_box_col(bowl, Vector3(-117.6, 20.0, -82.7), Vector3(136.0, 56.0, 8.0), 0.595)
	_add_box_col(bowl, Vector3(117.6, 20.0, -82.7), Vector3(136.0, 56.0, 8.0), -0.595)
	_add_box_col(bowl, Vector3(0.0, 20.0, 125.0), Vector3(350.0, 56.0, 8.0))
	for s in [-1.0, 1.0]:
		_add_box_col(bowl, Vector3(s * 169.0, 20.0, 42.0), Vector3(8.0, 56.0, 186.0))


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


func enter(_kart: Node3D, _index: int, _initial: bool) -> void:
	pass


func _process(_delta: float) -> void:
	pass
