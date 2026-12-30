extends Node3D
## Arena integration for Beach Smash Island (beach_smash_arena.glb).
const Art = preload("res://scripts/arena_visuals.gd")

const SCALE := 1.85
const ISLAND_HALF := 101.75

var _boost_cooldowns: Dictionary = {}


func build(arena) -> void:
	var model := (load("res://assets/beach_arena/beach_smash_arena.glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	model.scale = Vector3.ONE * SCALE
	_prepare_beach_model(model)
	_build_sea_and_berm(arena)

	var bowl := StaticBody3D.new()
	bowl.name = "BeachBowl"
	bowl.collision_layer = 1
	bowl.collision_mask = 2
	add_child(bowl)

	var points := PackedVector3Array()
	for mi_n in find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var nm := String(mi.name)
		if nm == "water" or nm == "TropicalSea" or (nm.begins_with("palm_") and not nm.ends_with("_0")):
			continue
		var xf: Transform3D = mi.global_transform
		var faces: PackedVector3Array = mi.mesh.get_faces()
		for i in faces.size():
			points.append(xf * faces[i])

	var col := CollisionShape3D.new()
	var mesh_col := ConcavePolygonShape3D.new()
	mesh_col.backface_collision = false
	mesh_col.set_faces(points)
	col.shape = mesh_col
	bowl.add_child(col)

	for s in [-1.0, 1.0]:
		_add_guard(bowl, Vector3(0.0, 14.0, s * (ISLAND_HALF + 1.0)), Vector3(212.0, 34.0, 3.0))
		_add_guard(bowl, Vector3(s * (ISLAND_HALF + 1.0), 14.0, 0.0), Vector3(3.0, 34.0, 212.0))

	arena.gate_positions.clear()
	arena.gate_yaws.clear()
	arena.gate_shutters.clear()
	var obs := pickups()
	for trunk_pt in _palm_positions():
		obs.append(trunk_pt)
	arena.open_spawn_points = Art.collect_flat_open_spawns(points, Rect2(-94.0, -94.0, 188.0, 188.0), -0.35, 14.0, obs)


func _prepare_beach_model(model: Node3D) -> void:
	# Author GLB exported cylinder primitives (center_raise, platforms, trunks) along Z instead of Y;
	# stand them upright around local AABB center and apply warm vertex-colored PBR surfaces.
	var sand_mat := _vtx_mat(Color("#c49a5b"), 0.90, 0.02)
	var deck_mat := _vtx_mat(Color("#cea264"), 0.84, 0.04)
	var ramp_mat := _vtx_mat(Color("#c78548"), 0.72, 0.08)
	var trim_mat := _vtx_mat(Color("#9e6234"), 0.68, 0.10)
	var rock_mat := _vtx_mat(Color("#a8a29e"), 0.92, 0.05)
	var bark_mat := _vtx_mat(Color("#8c562c"), 0.86, 0.02)
	var leaf_mat := _vtx_mat(Color("#54b856"), 0.78, 0.02)
	var water_mat := _vtx_mat(Color(0.24, 0.84, 0.96, 0.82), 0.14, 0.24)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for mi_n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null:
			continue
		var nm := String(mi.name)
		if nm == "water":
			mi.visible = false
			continue
		if nm.begins_with("boundary_"):
			mi.position.y -= 1.4
		var is_cyl := nm.begins_with("center_raise") or nm.begins_with("falling_circle") or nm.begins_with("circle_edge") or (nm.begins_with("palm_") and nm.ends_with("_0"))
		var am := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if is_cyl and not verts.is_empty():
				var aabb := mi.mesh.get_aabb()
				var center := aabb.position + aabb.size * 0.5
				for i in verts.size():
					var d := verts[i] - center
					verts[i] = center + Vector3(d.x, d.z, -d.y)
				arrays[Mesh.ARRAY_VERTEX] = verts
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var inds: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if inds.is_empty():
				for i in verts.size():
					if i < cols.size():
						st.set_color(cols[i])
					st.add_vertex(verts[i])
			else:
				for idx in inds:
					if idx < cols.size():
						st.set_color(cols[idx])
					st.add_vertex(verts[idx])
			st.generate_normals()
			st.commit(am)
		mi.mesh = am
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			if nm == "water":
				mi.set_surface_override_material(s, water_mat)
			elif nm.begins_with("falling_circle"):
				mi.set_surface_override_material(s, deck_mat)
			elif nm.begins_with("ramp_"):
				mi.set_surface_override_material(s, ramp_mat)
			elif nm.begins_with("circle_edge") or nm.begins_with("boundary_"):
				mi.set_surface_override_material(s, trim_mat)
			elif nm.begins_with("rock_"):
				mi.set_surface_override_material(s, rock_mat)
			elif nm.begins_with("palm_") and nm.ends_with("_0"):
				mi.set_surface_override_material(s, bark_mat)
			elif nm.begins_with("palm_"):
				mi.set_surface_override_material(s, leaf_mat)
			else:
				mi.set_surface_override_material(s, sand_mat)


func _build_sea_and_berm(_arena) -> void:
	# Expansive tropical ocean plane beyond the island shoreline.
	var sea := MeshInstance3D.new()
	sea.name = "TropicalSea"
	var sm := PlaneMesh.new()
	sm.size = Vector2(960.0, 960.0)
	sea.mesh = sm
	sea.position = Vector3(0.0, -2.05, 0.0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sea_mat := StandardMaterial3D.new()
	sea_mat.albedo_color = Color("#1fa8e0")
	sea_mat.roughness = 0.16
	sea_mat.metallic = 0.22
	sea.material_override = sea_mat
	add_child(sea)

	# Gentle 360-degree sand berm around center_raise so karts climb cleanly without z-fighting.
	var berm := MeshInstance3D.new()
	berm.name = "CenterSandBerm"
	var bm := CylinderMesh.new()
	bm.top_radius = 27.95 * SCALE
	bm.bottom_radius = 33.4 * SCALE
	bm.height = 1.19 * SCALE
	bm.radial_segments = 36
	bm.rings = 1
	bm.cap_top = false
	bm.cap_bottom = false
	berm.mesh = bm
	berm.position = Vector3(0.0, 0.595 * SCALE, 0.0)
	berm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var berm_mat := StandardMaterial3D.new()
	berm_mat.albedo_color = Color("#ae8448")
	berm_mat.roughness = 0.90
	berm_mat.metallic = 0.02
	berm.material_override = berm_mat
	add_child(berm)


func _vtx_mat(tint: Color, rough: float, metal: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = tint
	mat.roughness = rough
	mat.metallic = metal
	return mat


func _add_guard(parent: StaticBody3D, at: Vector3, sz: Vector3) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	col.position = at
	parent.add_child(col)


func _palm_positions() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for p in [
		Vector2(-42.0, -30.0), Vector2(40.0, -35.0), Vector2(-38.0, 35.0), Vector2(42.0, 32.0),
		Vector2(-48.0, 0.0), Vector2(48.0, 5.0), Vector2(0.0, -48.0), Vector2(5.0, 48.0),
		Vector2(-25.0, -40.0), Vector2(30.0, 42.0),
	]:
		pts.append(Vector3(p.x * SCALE, 0.0, p.y * SCALE))
	return pts


func pickups() -> Array[Vector3]:
	# 12 mystery crates spanning outer sandy shoreline, center terrace, and elevated circular platforms.
	return [
		Vector3(-76.0, 2.2, -76.0),
		Vector3(76.0, 2.2, -76.0),
		Vector3(-76.0, 2.2, 76.0),
		Vector3(76.0, 2.2, 76.0),
		Vector3(-42.0, 4.4, 0.0),
		Vector3(42.0, 4.4, 0.0),
		Vector3(0.0, 4.4, -42.0),
		Vector3(0.0, 4.4, 42.0),
		Vector3(-59.2, 9.5, -46.25),
		Vector3(55.5, 10.7, -51.8),
		Vector3(-64.75, 8.7, 40.7),
		Vector3(51.8, 10.1, 55.5),
	]


func check_boost_pads(_k: Node3D, _time_now: float) -> bool:
	return false


func reset() -> void:
	_boost_cooldowns.clear()


func enter(_kart: Node3D, _index: int, _initial: bool) -> void:
	pass
