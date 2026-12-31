extends Node3D
const Art = preload("res://scripts/arena_visuals.gd")
const Upgrade=preload("res://scripts/arena_upgrade.gd")
const LAVA_SHADER := preload("res://assets/volcano/volcano_lava.gdshader")
const SURFACE_SHADER := preload("res://assets/volcano/volcano_surface.gdshader")
const FENCE_SHADER := preload("res://assets/volcano/volcano_fence.gdshader")

const SCALE := 0.68
const RAW_OFFSET := Vector3(-10.89, -474.265, 28.225)
const LAVA_FALL_Y := -1.55
const COL_BIN_PATH := "res://assets/volcano/volcano_bowl_col.bin"

var doors: Array[Node3D] = []
var door_timers: Array[float] = []
var lanes: Array[Node3D] = []
var entries: Array[Dictionary] = []
var elapsed := 0.0
var _handed_off := false
static var _cone_shader: Shader = null


func build(arena) -> void:
	var model := (load("res://assets/volcano/arena.glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	for part in ["SceneReferences", "Colliders", "LightmapCube"]:
		var unused := model.find_child(part, true, false)
		if unused:
			unused.free()

	model.transform = Transform3D(Basis().scaled(Vector3.ONE * SCALE), -(RAW_OFFSET * SCALE)) * model.transform
	_style_volcano_materials(model)
	_build_distant_caldera()

	var bowl := StaticBody3D.new()
	bowl.name = "VolcanoBowl"
	bowl.collision_layer = 1
	bowl.collision_mask = 2
	add_child(bowl)

	var col_pts := Art.load_vec3_bin(COL_BIN_PATH)
	if col_pts.is_empty():
		var points := PackedVector3Array()
		var track := model.find_child("TrackModels", true, false) as Node3D
		assert(track != null, "Expected the Volcano Bay GLB TrackModels")
		for mi_n in track.find_children("*", "MeshInstance3D", true, false):
			var mi := mi_n as MeshInstance3D
			if mi.mesh != null and not ("BattleFloatyForBaking" in mi.name):
				points.append_array(mi.global_transform * mi.mesh.get_faces())

		var props := model.find_child("Props", true, false) as Node3D
		if props != null:
			for mi_n in props.find_children("*", "MeshInstance3D", true, false):
				var mi := mi_n as MeshInstance3D
				if mi.mesh == null:
					continue
				if "BattleFloatyWall" in mi.name:
					points.append_array(mi.global_transform * mi.mesh.get_faces())
				elif "BattleFloatyRoof" in mi.name:
					# Collide only the ground support pillars so knockback arcs and camera rays stay clear above deck.
					var r_pts: PackedVector3Array = mi.global_transform * mi.mesh.get_faces()
					for i in range(0, r_pts.size() - 2, 3):
						var a := r_pts[i]
						var b := r_pts[i + 1]
						var c := r_pts[i + 2]
						if maxf(a.y, maxf(b.y, c.y)) < 9.5:
							points.append(a)
							points.append(b)
							points.append(c)

		for i in range(0, points.size() - 2, 3):
			var a := points[i]; var b := points[i + 1]; var c := points[i + 2]
			if minf(a.y, minf(b.y, c.y)) > 22.0:
				continue
			if (b - a).cross(c - a).length_squared() < 0.0025:
				continue
			col_pts.append(a); col_pts.append(b); col_pts.append(c)
	var collision := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = false
	mesh.set_faces(col_pts)
	collision.shape = mesh
	bowl.add_child(collision)

	_build_outer_guards(bowl)
	_merge_static_meshes(model)
	arena.gate_positions.clear()
	arena.gate_yaws.clear()
	arena.gate_shutters.clear()
	var pre_spawns := Art.load_spawn_bin("res://assets/volcano/volcano_spawns.bin")
	if not pre_spawns.is_empty():
		arena.open_spawn_points = pre_spawns
	else:
		arena.open_spawn_points = Art.collect_flat_open_spawns(col_pts, Rect2(-132.0, -104.0, 264.0, 208.0), -0.65, 7.5, pickups())

	var label := Label3D.new()
	label.text = "Volcano Bay Battle Arena  /  CC BY 4.0  /  adapted"
	label.font_size = 42
	label.pixel_size = 0.018
	label.position = Vector3(0.0, 24.0, -118.0)
	label.rotation.y = 0.0
	label.modulate = Color("#fed7aa")
	add_child(label)


func _style_volcano_materials(model: Node3D) -> void:
	var lava_mat := ShaderMaterial.new()
	lava_mat.shader = LAVA_SHADER
	var mat_cache: Dictionary = {}

	for mi_n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var is_dome := "BattleFloatyRoof" in mi.name

		var mname := ""
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as StandardMaterial3D
			if mat == null:
				continue
			mname = String(mat.resource_name)
			if "BattleFloatyForBaking" in mi.name or "Default_Material" in mname or "ShadowQuad" in mname or "LightmapCube" in mi.name:
				mi.visible = false
				mi.queue_free()
				break
			if "waterMaterial" in mname:
				mi.set_surface_override_material(s, lava_mat)
				continue

			var mode := 0
			var cut := 0.0
			if "FloatyPathOrange" in mname:
				mode = 1
			elif "WaterParkFence" in mname:
				mode = 2
				cut = 1.0

			var tex := mat.albedo_texture
			var key := "%s_%d_%d" % [mname, mode, 1 if is_dome else 0]
			if not mat_cache.has(key):
				var sm := ShaderMaterial.new()
				sm.shader = FENCE_SHADER if mode == 2 else SURFACE_SHADER
				if tex != null:
					sm.set_shader_parameter("albedo_tex", tex)
				if mode != 2:
					sm.set_shader_parameter("style_mode", mode)
					sm.set_shader_parameter("is_dome", 1.0 if is_dome else 0.0)
				var t:=Upgrade.maps(3)
				sm.set_shader_parameter("detail_color",t[0])
				sm.set_shader_parameter("detail_normal",t[1])
				sm.set_shader_parameter("detail_rough",t[2])
				mat_cache[key] = sm
			mi.set_surface_override_material(s, mat_cache[key])


func _merge_static_meshes(model: Node3D) -> void:
	var buckets := {}
	var originals: Array[MeshInstance3D] = []
	for mi_n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if not is_instance_valid(mi) or mi.is_queued_for_deletion() or not mi.visible or mi.mesh == null:
			continue
		originals.append(mi)
		var xf := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != model:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat := mi.get_active_material(s)
			if mat == null:
				continue
			var has_uv2 := 1 if (mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV2) != 0 else 0
			var aabb_c := xf * mi.mesh.get_aabb().get_center()
			var qx := 1 if aabb_c.x >= 0.0 else 0
			var qz := 1 if aabb_c.z >= 0.0 else 0
			var key := "%d_%d_%d_%d" % [mat.get_instance_id(), has_uv2, qx, qz]
			if not buckets.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var bname := "BattleFloaty_Merged"
				if "ChainWall" in mi.name or "Fence" in mi.name:
					bname = "BattleFloatyChainWall_Merged"
				elif "Water" in mi.name or "water" in mi.name:
					bname = "Water_Merged"
				buckets[key] = {"st": st, "mat": mat, "name": bname}
			var st_cur: SurfaceTool = buckets[key]["st"]
			st_cur.append_from(mi.mesh, s, xf)
	var idx := 0
	for key in buckets:
		var entry: Dictionary = buckets[key]
		var st: SurfaceTool = entry["st"]
		var merged_mesh: ArrayMesh = st.commit()
		if merged_mesh == null or merged_mesh.get_surface_count() == 0:
			continue
		var mmi := MeshInstance3D.new()
		mmi.name = "%s_%d" % [String(entry["name"]), idx]
		mmi.mesh = merged_mesh
		mmi.set_surface_override_material(0, entry["mat"])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(mmi)
		idx += 1
	for orig in originals:
		orig.visible = false
		orig.queue_free()


func _build_outer_guards(bowl: StaticBody3D) -> void:
	# Invisible safety catch perimeter well behind outer parapet walls.
	for s in [-1.0, 1.0]:
		_add_box_col(bowl, Vector3(0.0, 14.0, s * 124.0), Vector3(310.0, 36.0, 3.0))
		_add_box_col(bowl, Vector3(s * 150.0, 14.0, 0.0), Vector3(3.0, 36.0, 260.0))


func _add_box_col(parent: StaticBody3D, at: Vector3, sz: Vector3) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	col.position = at
	parent.add_child(col)


func _build_distant_caldera() -> void:
	var sc := Node3D.new()
	sc.name = "VolcanoScenery"
	add_child(sc)
	var basalt := Art.material(Color("#241b1e"), 0.08, 0.94)
	var crust := Art.material(Color("#47241e"), 0.06, 0.88)
	var lava := Art.material(Color("#ff4500"), 0.0, 0.72, 1.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40407
	var basalt_xforms: Array[Transform3D] = []
	var crust_xforms: Array[Transform3D] = []
	for i in 18:
		var angle := TAU * float(i) / 18.0
		var p := Vector3(cos(angle) * 285.0, -2.0, sin(angle) * 245.0)
		var ht := rng.randf_range(26.0, 72.0)
		var rad := rng.randf_range(20.0, 34.0)
		var yaw := rng.randf_range(0.0, TAU)
		var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(rad, ht, rad)), p + Vector3(0.0, ht * 0.34, 0.0))
		if i % 2 == 0:
			basalt_xforms.append(xf)
		else:
			crust_xforms.append(xf)
	var crag_mesh := CylinderMesh.new()
	crag_mesh.bottom_radius = 1.0
	crag_mesh.top_radius = 0.25
	crag_mesh.height = 1.0
	crag_mesh.radial_segments = 6
	crag_mesh.rings = 1
	Upgrade.batch_mesh(sc, "BasaltCragsEven", crag_mesh, basalt_xforms, false).material_override = basalt
	Upgrade.batch_mesh(sc, "BasaltCragsOdd", crag_mesh, crust_xforms, false).material_override = crust
	var cone_mat := ShaderMaterial.new()
	if _cone_shader == null:
		_cone_shader = Shader.new()
		_cone_shader.code = """
shader_type spatial;
varying vec3 lpos;
void vertex() { lpos = VERTEX; }
void fragment() {
	float a = atan(lpos.z, lpos.x);
	float h = clamp((lpos.y + 60.0) / 120.0, 0.0, 1.0);
	float flow_wave = abs(sin(a * 3.5 + sin(h * 7.5 + a) * 0.42));
	float river = smoothstep(0.16, 0.02, flow_wave) * smoothstep(0.06, 0.24, h);
	float rim_glow = smoothstep(0.91, 1.0, h);
	float heat = clamp(max(river, rim_glow * 0.92), 0.0, 1.0);
	vec3 rock = vec3(0.10, 0.072, 0.068);
	vec3 magma = mix(vec3(0.88, 0.18, 0.02), vec3(1.0, 0.65, 0.12), heat);
	ALBEDO = mix(rock, magma, heat);
	EMISSION = magma * heat * 1.35;
	ROUGHNESS = mix(0.94, 0.45, heat);
}
"""
	cone_mat.shader = _cone_shader
	var peak := Art.cylinder(sc, "DistantVolcano", Vector3(-115.0, 40.0, -320.0), 96.0, 24.0, 120.0, 20, cone_mat)
	peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var caldera := Art.cylinder(sc, "CalderaGlow", Vector3(-115.0, 100.0, -320.0), 23.0, 23.0, 1.2, 24, lava)
	caldera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var peak2 := Art.cylinder(sc, "EastVolcano", Vector3(165.0, 30.0, -310.0), 74.0, 18.0, 96.0, 18, cone_mat)
	peak2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cal2 := Art.cylinder(sc, "EastCaldera", Vector3(165.0, 78.0, -310.0), 17.5, 17.5, 1.0, 20, lava)
	cal2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func pickups() -> Array[Vector3]:
	# Transformed from symmetric GLB ItemBox positions, snapped to verified deck surfaces.
	return [
		Vector3(0.0, 2.04, 37.7),
		Vector3(0.0, 2.04, -37.7),
		Vector3(0.0, 4.35, 71.5),
		Vector3(0.0, 4.35, -71.5),
		Vector3(-51.3, 2.66, 26.2),
		Vector3(51.3, 2.66, 26.2),
		Vector3(-51.3, 2.66, -26.2),
		Vector3(51.3, 2.66, -26.2),
		Vector3(-123.6, 1.74, 33.2),
		Vector3(123.6, 1.74, 33.2),
		Vector3(-123.6, 1.74, -33.2),
		Vector3(123.6, 1.74, -33.2),
	]


func reset() -> void:
	elapsed = 0.0
	_handed_off = false
	entries.clear()


func enter(_kart: Node3D, _index: int, _initial: bool) -> void:
	pass
