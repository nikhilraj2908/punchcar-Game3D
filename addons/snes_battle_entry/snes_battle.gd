extends Node3D
## Authoritative setup for SNES Battle Course 1 (replaces the 2nd arena slot).
const Art = preload("res://scripts/arena_visuals.gd")

const SCALE := 0.058
const RAW_FLOOR_Y := 1900.0
const PLAYABLE_CLIP := 128.0
const ROOF_CLIP_Y := 5.7

const SOLID_MATS := {
	"bc1_AsphaltDark": true,
	"bc1_AsphaltLight": true,
	"bc1_RoadLine": true,
	"bc1_RoadParts": true,
	"bc1_WoodPlate": true,
	"bc1_BlueWood": true,
	"bc1_GreenWood": true,
	"bc1_RedWood": true,
	"bc1_YellowWood": true,
	"bc1_grass": true,
	"bc1_Pylon": true,
	"bc1_ColorBlock": true,
	"bc1_Cushion": true,
	"bc1_Cushion2": true,
	"bc1_OutsideFream": true,
	"bc1_SakuBlue": true,
	"bc1_SakuGreen": true,
	"bc1_SakuRed": true,
	"bc1_SakuYellow": true,
	"bc1_TireBase": true,
	"bc1_TireBlue": true,
	"bc1_TireGreen": true,
	"bc1_TireRed": true,
	"bc1_TireYellow": true,
	"bc1_miharidai": true,
	"bc1_PipeFrameBlue": true,
	"bc1_PipeFrameGreen": true,
	"bc1_PipeFrameRed": true,
	"bc1_PipeFrameYellow": true,
	"ef_dashboard": true,
	"ef_glideboard": true,
}

const ALPHA_KEYS := ["TreeB_leaf", "TreeB_FakeLeaf", "TreeB_plane"]
const BOOST_MATS := ["ef_dashboard", "ef_glideboard"]
const COL_BIN_PATH := "res://assets/snes_battle/snes_bowl_col.bin"

var _boost_cooldowns: Dictionary = {}


func build(arena) -> void:
	var model := (load("res://assets/snes_battle/arena.glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	model.transform = Transform3D(Basis().scaled(Vector3.ONE * SCALE), Vector3(0.0, -RAW_FLOOR_Y * SCALE, 0.0))
	_style_materials(model)

	var bowl := StaticBody3D.new()
	bowl.name = "SnesBowl"
	bowl.collision_layer = 1
	bowl.collision_mask = 2
	add_child(bowl)

	var points := _load_prebaked_col()
	if points.is_empty():
		points = _extract_col_from_model(model)

	var col := CollisionShape3D.new()
	var mesh_col := ConcavePolygonShape3D.new()
	mesh_col.backface_collision = false
	mesh_col.set_faces(points)
	col.shape = mesh_col
	bowl.add_child(col)

	_build_gazebo_pillars(bowl)
	_build_outer_guards(bowl)

	arena.gate_positions.clear()
	arena.gate_yaws.clear()
	arena.gate_shutters.clear()
	var obs := pickups()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			obs.append(Vector3(sx * 9.0, 0.0, sz * 9.0))
			obs.append(Vector3(sx * 50.0, 0.0, sz * 50.0))
	arena.open_spawn_points = Art.collect_flat_open_spawns(points, Rect2(-112.0, -112.0, 224.0, 224.0), -0.25, 2.2, obs)


func _load_prebaked_col() -> PackedVector3Array:
	if not FileAccess.file_exists(COL_BIN_PATH):
		return PackedVector3Array()
	var fa := FileAccess.open(COL_BIN_PATH, FileAccess.READ)
	if fa == null:
		return PackedVector3Array()
	var vcount := fa.get_32()
	if vcount <= 0:
		fa.close()
		return PackedVector3Array()
	var raw_bytes := fa.get_buffer(vcount * 12)
	fa.close()
	var floats := raw_bytes.to_float32_array()
	if floats.size() < vcount * 3:
		return PackedVector3Array()
	var out := PackedVector3Array()
	out.resize(vcount)
	for i in vcount:
		var base := i * 3
		out[i] = Vector3(floats[base], floats[base + 1], floats[base + 2])
	return out


func _extract_col_from_model(model: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	for mi_n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var xf: Transform3D = mi.global_transform
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			var mname: String = String(m.resource_name) if (m != null and not m.resource_name.is_empty()) else String(mi.name)
			if not SOLID_MATS.has(mname):
				continue
			var arrays := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if verts.is_empty():
				continue
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if indices.is_empty():
				for i in range(0, verts.size() - 2, 3):
					_append_tri_filtered(points, xf * verts[i], xf * verts[i + 1], xf * verts[i + 2])
			else:
				for i in range(0, indices.size() - 2, 3):
					_append_tri_filtered(points, xf * verts[indices[i]], xf * verts[indices[i + 1]], xf * verts[indices[i + 2]])
	return points


func _append_tri_filtered(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if maxf(maxf(absf(a.x), absf(b.x)), absf(c.x)) > PLAYABLE_CLIP:
		return
	if maxf(maxf(absf(a.z), absf(b.z)), absf(c.z)) > PLAYABLE_CLIP:
		return
	if minf(minf(a.y, b.y), c.y) > ROOF_CLIP_Y:
		return
	out.append(a)
	out.append(b)
	out.append(c)


func _style_materials(model: Node3D) -> void:
	var cache: Dictionary = {}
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
			if "StaticShadow" in mname:
				mi.visible = false
				break
			var key := "%d_%s" % [mat.get_rid().get_id(), mname]
			if not cache.has(key):
				var dup := mat.duplicate() as StandardMaterial3D
				var is_alpha := false
				for ak in ALPHA_KEYS:
					if ak in mname:
						is_alpha = true
						break
				if is_alpha:
					dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					dup.alpha_scissor_threshold = 0.35
					dup.cull_mode = BaseMaterial3D.CULL_DISABLED
					dup.roughness = 0.88
				elif mname in BOOST_MATS:
					dup.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					dup.cull_mode = BaseMaterial3D.CULL_BACK
					dup.emission_enabled = true
					dup.emission = Color("#fbbf24") if mname == "ef_dashboard" else Color("#38bdf8")
					dup.emission_energy_multiplier = 1.45
					dup.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					if dup.albedo_texture != null:
						dup.emission_texture = dup.albedo_texture
				else:
					dup.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					dup.cull_mode = BaseMaterial3D.CULL_BACK
					dup.roughness = clampf(dup.roughness, 0.72, 0.94)
				cache[key] = dup
			mi.set_surface_override_material(s, cache[key])


func _build_gazebo_pillars(bowl: StaticBody3D) -> void:
	# Center gazebo canopy posts around the central platform so cars cannot drive through beams.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_box_col(bowl, Vector3(sx * 8.9, 3.8, sz * 8.9), Vector3(1.6, 6.2, 1.6))


func _build_outer_guards(bowl: StaticBody3D) -> void:
	for s in [-1.0, 1.0]:
		_add_box_col(bowl, Vector3(0.0, 12.0, s * 130.0), Vector3(268.0, 32.0, 4.0))
		_add_box_col(bowl, Vector3(s * 130.0, 12.0, 0.0), Vector3(4.0, 32.0, 268.0))


func _add_box_col(parent: StaticBody3D, at: Vector3, sz: Vector3) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	col.position = at
	parent.add_child(col)


func pickups() -> Array[Vector3]:
	return [
		Vector3(0.0, 2.05, -37.0),
		Vector3(0.0, 2.05, 37.0),
		Vector3(-37.0, 2.05, 0.0),
		Vector3(37.0, 2.05, 0.0),
		Vector3(-75.0, 2.05, -75.0),
		Vector3(75.0, 2.05, -75.0),
		Vector3(-75.0, 2.05, 75.0),
		Vector3(75.0, 2.05, 75.0),
		Vector3(-103.0, 2.78, 0.0),
		Vector3(106.0, 5.15, 0.0),
		Vector3(0.0, 2.78, -103.0),
		Vector3(0.0, 2.78, 103.0),
	]


func check_boost_pads(k: Node3D, time_now: float) -> bool:
	var kid := k.get_instance_id()
	if time_now < float(_boost_cooldowns.get(kid, -1.0)):
		return false
	var kp := k.global_position
	for pad in [Vector3(-86.8, 2.1, 0.0), Vector3(86.8, 2.1, 0.0), Vector3(0.0, 2.1, -86.8), Vector3(0.0, 2.1, 86.8)]:
		if Vector2(kp.x - pad.x, kp.z - pad.z).length() < 5.2 and absf(kp.y - pad.y) < 1.8:
			_boost_cooldowns[kid] = time_now + 1.4
			return true
	return false


func reset() -> void:
	_boost_cooldowns.clear()


func enter(_kart: Node3D, _index: int, _initial: bool) -> void:
	pass
