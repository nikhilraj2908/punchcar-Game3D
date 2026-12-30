extends Node3D
## Authoritative arena builder for Desert New (desert_arena_sharp.glb).
## Centers the walled compound around origin, keeps full GLB visuals/ramps/containers,
## registers exact vortex pits, builds optimized ground + obstacle physics, and seats 12 pickups.

const GLB_SCENE := preload("res://assets/desert_new/desert_arena_sharp.glb")
const VORTEX_SHADER := preload("res://assets/desert/desert_pit_vortex.gdshader")
const ARENA_OFFSET := Vector3(-11.3, 0.0, 23.2)
const RING_SECTORS := 36

const COLLIDER_MESHES := [
	"Barriers",
	"Tyres",
	"Container_BlueFront",
	"Container_BlueLeft",
	"Container_Orange",
	"Container_Red",
	"Container_Purple",
	"Crates",
	"Ramps",
	"Barrels",
]

const OBSTACLE_CLUSTER_MESHES := [
	"Container_BlueFront",
	"Container_BlueLeft",
	"Container_Orange",
	"Container_Red",
	"Container_Purple",
	"Crates",
	"Ramps",
	"Barrels",
	"Tyres",
]

const SHADOW_CASTERS := [
	"Barriers",
	"Container_BlueFront",
	"Container_BlueLeft",
	"Container_Orange",
	"Container_Red",
	"Container_Purple",
	"Crates",
	"Barrels",
	"Towers",
	"Scenery_Rocks",
	"Scenery_Cacti",
]

var _pickup_spawns: Array[Vector3] = []
var _obstacle_aabbs: Array[AABB] = []
var _pit_centers: Array[Dictionary] = []
var _sector_radii: PackedFloat32Array = PackedFloat32Array()


func build(arena) -> void:
	var model := GLB_SCENE.instantiate() as Node3D
	model.name = "DesertNewModel"
	model.position = ARENA_OFFSET
	add_child(model)

	_build_horizon_skirt()
	var power_box_pts := _extract_mesh_clusters(model.find_child("PowerBoxes", true, false) as MeshInstance3D, model, 4.0)
	_style_materials(model)

	var bowl := StaticBody3D.new()
	bowl.name = "DesertNewBowl"
	bowl.collision_layer = 1
	bowl.collision_mask = 2
	add_child(bowl)

	# Flat ground collider (skips 118k Ground mesh triangles cleanly)
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(460.0, 2.0, 460.0)
	fcol.shape = fbox
	fcol.position = Vector3(0.0, -1.0, 0.0)
	bowl.add_child(fcol)

	# Exact playable obstacle & barrier concave mesh
	var points := PackedVector3Array()
	for cname in COLLIDER_MESHES:
		var mi := model.find_child(cname, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := _rel_xform(model, mi)
		var faces := mi.mesh.get_faces()
		for i in faces.size():
			points.append(xf * faces[i])

	if not points.is_empty():
		var col := CollisionShape3D.new()
		var mesh_col := ConcavePolygonShape3D.new()
		mesh_col.backface_collision = false
		mesh_col.set_faces(points)
		col.shape = mesh_col
		bowl.add_child(col)

	# Tall invisible outer guard walls along the Barriers perimeter
	var barrier_mi := model.find_child("Barriers", true, false) as MeshInstance3D
	var bmin := Vector3(-100.0, 0.0, -115.0)
	var bmax := Vector3(100.0, 2.0, 115.0)
	if barrier_mi != null and barrier_mi.mesh != null:
		var bclusters := _extract_mesh_clusters(barrier_mi, model, 260.0)
		if not bclusters.is_empty():
			bmin = bclusters[0].position
			bmax = bclusters[0].end
	_add_guard_wall(bowl, Vector3((bmin.x + bmax.x) * 0.5, 14.0, bmin.z - 1.5), Vector3(bmax.x - bmin.x + 12.0, 28.0, 3.5))
	_add_guard_wall(bowl, Vector3((bmin.x + bmax.x) * 0.5, 14.0, bmax.z + 1.5), Vector3(bmax.x - bmin.x + 12.0, 28.0, 3.5))
	_add_guard_wall(bowl, Vector3(bmin.x - 1.5, 14.0, (bmin.z + bmax.z) * 0.5), Vector3(3.5, 28.0, bmax.z - bmin.z + 12.0))
	_add_guard_wall(bowl, Vector3(bmax.x + 1.5, 14.0, (bmin.z + bmax.z) * 0.5), Vector3(3.5, 28.0, bmax.z - bmin.z + 12.0))

	_build_interior_polygon(barrier_mi, model)

	# Extract obstacle AABBs and register exact GLB vortex pits into arena.pits
	_obstacle_aabbs.clear()
	for oname in OBSTACLE_CLUSTER_MESHES:
		var omi := model.find_child(oname, true, false) as MeshInstance3D
		for ab in _extract_mesh_clusters(omi, model, 2.8):
			_obstacle_aabbs.append(ab)

	_register_pits(arena, model)
	_build_pickup_points(power_box_pts, bmin, bmax)

	arena.gate_positions.clear()
	arena.gate_yaws.clear()
	arena.gate_shutters.clear()
	arena.open_spawn_points = _compute_open_spawns(bmin, bmax)


func _rel_xform(model: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != model:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return Transform3D(Basis.IDENTITY, ARENA_OFFSET) * xf


func _extract_mesh_clusters(mi: MeshInstance3D, model: Node3D, merge_gap: float) -> Array[AABB]:
	var boxes: Array[AABB] = []
	if mi == null or mi.mesh == null:
		return boxes
	var xf := _rel_xform(model, mi)
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for v in verts:
			var p := xf * v
			var matched := -1
			for bi in boxes.size():
				var ab := boxes[bi]
				var exp_ab := AABB(ab.position - Vector3(merge_gap, 50.0, merge_gap), ab.size + Vector3(merge_gap * 2.0, 100.0, merge_gap * 2.0))
				if exp_ab.has_point(p):
					matched = bi
					break
			if matched < 0:
				boxes.append(AABB(p, Vector3.ZERO))
			else:
				boxes[matched] = boxes[matched].expand(p)
	var merged := true
	while merged:
		merged = false
		for i in range(boxes.size()):
			for j in range(i + 1, boxes.size()):
				var a := boxes[i]
				var b := boxes[j]
				var ga := AABB(a.position - Vector3(merge_gap * 0.5, 50.0, merge_gap * 0.5), a.size + Vector3(merge_gap, 100.0, merge_gap))
				if ga.intersects(b):
					boxes[i] = a.merge(b)
					boxes.remove_at(j)
					merged = true
					break
			if merged:
				break
	return boxes


func _style_materials(model: Node3D) -> void:
	var cache: Dictionary = {}
	for mi_n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null:
			continue
		var nm := String(mi.name)
		if nm == "PowerBoxes":
			mi.visible = false
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nm in SHADOW_CASTERS else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as StandardMaterial3D
			if mat == null:
				continue
			var key := "%s_%d_%s" % [nm, s, String(mat.resource_name)]
			if not cache.has(key):
				var dup := mat.duplicate() as StandardMaterial3D
				if nm == "Fence":
					dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					dup.alpha_scissor_threshold = 0.35
					dup.cull_mode = BaseMaterial3D.CULL_DISABLED
					dup.roughness = 0.72
				elif nm == "PitVortex":
					dup.cull_mode = BaseMaterial3D.CULL_DISABLED
					dup.emission_enabled = true
					dup.emission = Color("#8b5cf6")
					dup.emission_energy_multiplier = 0.38
					if dup.albedo_texture != null:
						dup.emission_texture = dup.albedo_texture
				elif nm == "Scenery_Grass":
					dup.cull_mode = BaseMaterial3D.CULL_DISABLED
				else:
					dup.cull_mode = BaseMaterial3D.CULL_BACK
					dup.roughness = clampf(dup.roughness, 0.45, 0.94)
				cache[key] = dup
			mi.set_surface_override_material(s, cache[key])


func _build_horizon_skirt() -> void:
	var skirt := MeshInstance3D.new()
	skirt.name = "DesertNewHorizonSkirt"
	var pm := PlaneMesh.new()
	pm.size = Vector2(980.0, 980.0)
	skirt.mesh = pm
	skirt.position = Vector3(0.0, -0.18, 0.0)
	skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#c89358")
	mat.roughness = 0.96
	mat.metallic = 0.0
	skirt.material_override = mat
	add_child(skirt)


func _add_guard_wall(parent: StaticBody3D, at: Vector3, sz: Vector3) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	col.position = at
	parent.add_child(col)


func _register_pits(arena, model: Node3D) -> void:
	_pit_centers.clear()
	var rim_mi := model.find_child("PitRims", true, false) as MeshInstance3D
	var pit_boxes := _extract_mesh_clusters(rim_mi, model, 5.5)
	if pit_boxes.is_empty():
		var vortex_mi := model.find_child("PitVortex", true, false) as MeshInstance3D
		pit_boxes = _extract_mesh_clusters(vortex_mi, model, 5.5)
	var vortex_mat := ShaderMaterial.new()
	vortex_mat.shader = VORTEX_SHADER
	for ab in pit_boxes:
		var cx := ab.position.x + ab.size.x * 0.5
		var cz := ab.position.z + ab.size.z * 0.5
		var rim_r := minf(ab.size.x, ab.size.z) * 0.5
		var rad := clampf(rim_r * 0.88, 5.6, 9.4)
		var pos := Vector3(cx, 0.0, cz)
		_pit_centers.append({"pos": pos, "radius": rad})
		var area := Area3D.new()
		area.position = pos
		area.collision_layer = 0
		area.collision_mask = 2
		arena.pits_root.add_child(area)

		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = clampf(rim_r - 0.55, 4.8, 8.6)
		cm.bottom_radius = cm.top_radius
		cm.height = 0.02
		cm.radial_segments = 28
		disc.mesh = cm
		disc.position = Vector3(0.0, 0.015, 0.0)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.material_override = vortex_mat
		area.add_child(disc)

		arena.pits.append({
			"node": area,
			"pos": pos,
			"radius": rad,
			"ttl": -1.0,
			"ring": null,
			"disc": disc,
			"owner_id": -1,
			"owner_roster": -1,
			"is_trap": false,
		})


func _build_interior_polygon(barrier_mi: MeshInstance3D, model: Node3D) -> void:
	_sector_radii.resize(RING_SECTORS)
	for i in RING_SECTORS:
		_sector_radii[i] = 95.0
	if barrier_mi == null or barrier_mi.mesh == null:
		return
	var xf := _rel_xform(model, barrier_mi)
	var first := PackedByteArray()
	first.resize(RING_SECTORS)
	for s in barrier_mi.mesh.get_surface_count():
		var arr := barrier_mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for v in verts:
			var p := xf * v
			var r := Vector2(p.x, p.z).length()
			if r < 20.0:
				continue
			var ang := fposmod(atan2(p.z, p.x), TAU)
			var sec := clampi(int(floor(ang / TAU * RING_SECTORS)), 0, RING_SECTORS - 1)
			if first[sec] == 0 or r < _sector_radii[sec]:
				_sector_radii[sec] = r
				first[sec] = 1


func _is_inside_arena(pt: Vector3, wall_margin: float) -> bool:
	var r := Vector2(pt.x, pt.z).length()
	if r < 12.0:
		return true
	var ang := fposmod(atan2(pt.z, pt.x), TAU)
	var sec := clampi(int(floor(ang / TAU * RING_SECTORS)), 0, RING_SECTORS - 1)
	return r <= _sector_radii[sec] - wall_margin


func _is_point_clear(pt: Vector3, obs_pad: float, pit_pad: float, wall_margin: float = 9.0) -> bool:
	if not _is_inside_arena(pt, wall_margin):
		return false
	for ab in _obstacle_aabbs:
		if pt.x >= ab.position.x - obs_pad and pt.x <= ab.end.x + obs_pad and pt.z >= ab.position.z - obs_pad and pt.z <= ab.end.z + obs_pad:
			return false
	for pd in _pit_centers:
		var pp: Vector3 = pd["pos"]
		if Vector2(pt.x - pp.x, pt.z - pp.z).length() < float(pd["radius"]) + pit_pad:
			return false
	return true


func _build_pickup_points(power_boxes: Array[AABB], bmin: Vector3, bmax: Vector3) -> void:
	_pickup_spawns.clear()
	for pb in power_boxes:
		if _pickup_spawns.size() >= 12:
			break
		var cand := Vector3(pb.position.x + pb.size.x * 0.5, 2.35, pb.position.z + pb.size.z * 0.5)
		if cand.x > bmin.x + 8.0 and cand.x < bmax.x - 8.0 and cand.z > bmin.z + 8.0 and cand.z < bmax.z - 8.0:
			var too_close := false
			for ex in _pickup_spawns:
				if Vector2(cand.x - ex.x, cand.z - ex.z).length() < 15.0:
					too_close = true
					break
			if not too_close and _is_point_clear(cand, 3.2, 4.5, 8.5):
				_pickup_spawns.append(cand)

	var candidates: Array[Vector3] = []
	var x0 := bmin.x + 14.0
	var x1 := bmax.x - 14.0
	var z0 := bmin.z + 14.0
	var z1 := bmax.z - 14.0
	var x := x0
	while x <= x1:
		var z := z0
		while z <= z1:
			var c := Vector3(x, 2.35, z)
			if _is_point_clear(c, 5.2, 6.2, 10.5):
				candidates.append(c)
			z += 14.0
		x += 14.0

	while _pickup_spawns.size() < 12 and not candidates.is_empty():
		var best_idx := -1
		var best_score := -1.0
		for ci in candidates.size():
			var c := candidates[ci]
			var min_d := 9999.0
			for ex in _pickup_spawns:
				min_d = minf(min_d, Vector2(c.x - ex.x, c.z - ex.z).length())
			if min_d > best_score:
				best_score = min_d
				best_idx = ci
		if best_idx < 0:
			break
		_pickup_spawns.append(candidates[best_idx])
		candidates.remove_at(best_idx)


func _compute_open_spawns(bmin: Vector3, bmax: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var x0 := bmin.x + 14.0
	var x1 := bmax.x - 14.0
	var z0 := bmin.z + 14.0
	var z1 := bmax.z - 14.0
	var x := x0
	while x <= x1:
		var z := z0
		while z <= z1:
			var c := Vector3(x, 0.0, z)
			if _is_point_clear(c, 6.5, 6.8, 11.5):
				var near_pick := false
				for pk in _pickup_spawns:
					if Vector2(c.x - pk.x, c.z - pk.z).length() < 5.5:
						near_pick = true
						break
				if not near_pick:
					pts.append(c)
			z += 12.0
		x += 12.0
	return pts


func pickups() -> Array[Vector3]:
	return _pickup_spawns.duplicate()


func check_boost_pads(_k: Node3D, _time_now: float) -> bool:
	return false


func reset() -> void:
	pass


func enter(_kart: Node3D, _index: int, _initial: bool) -> void:
	pass
