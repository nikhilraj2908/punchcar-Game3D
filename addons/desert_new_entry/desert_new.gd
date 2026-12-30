extends Node3D
## Authoritative arena builder for Desert New (desert_arena_sharp.glb).
## Optimizes 118k-tri Ground into a 2-tri UV-matched quad and 90k-tri Concave mesh into
## fast localized per-prop Box/Convex/small-Concave colliders so 12-car matches stay smooth.

const GLB_SCENE := preload("res://assets/desert_new/desert_arena_sharp.glb")
const VORTEX_SHADER := preload("res://assets/desert/desert_pit_vortex.gdshader")
const ARENA_OFFSET := Vector3(-11.3, 0.0, 23.2)
const RING_SECTORS := 36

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
	"Container_BlueFront",
	"Container_BlueLeft",
	"Container_Orange",
	"Container_Red",
	"Container_Purple",
	"Crates",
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

	# Strip all 12 high-poly StaticBody3Ds baked inside the GLB (e.g. 118k-tri Ground/StaticBody3D & 45k-tri Tyres/StaticBody3D)
	for sb in model.find_children("*", "StaticBody3D", true, false):
		sb.get_parent().remove_child(sb)
		sb.queue_free()

	_build_horizon_skirt()
	var power_box_pts := _extract_mesh_clusters(model.find_child("PowerBoxes", true, false) as MeshInstance3D, model, 4.0)
	_simplify_flat_ground(model)
	_style_materials(model)

	var bowl := StaticBody3D.new()
	bowl.name = "DesertNewBowl"
	bowl.collision_layer = 1
	bowl.collision_mask = 2
	add_child(bowl)

	# 1. Single fast flat floor BoxShape3D (y = 0)
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(460.0, 2.0, 460.0)
	fcol.shape = fbox
	fcol.position = Vector3(0.0, -1.0, 0.0)
	bowl.add_child(fcol)

	# 2. Fast zero-triangle Box & Convex colliders for all containers, crates, ramps, barrels, and tyres
	_add_oriented_box_collider(bowl, model, "Container_Orange")
	_add_oriented_box_collider(bowl, model, "Container_Red")
	_add_tunnel_container_colliders(bowl, model, "Container_BlueFront")
	_add_tunnel_container_colliders(bowl, model, "Container_BlueLeft")
	_add_tunnel_container_colliders(bowl, model, "Container_Purple")
	_add_convex_cluster_colliders(bowl, model, "Ramps", 2.0)
	_add_clustered_box_colliders(bowl, model, "Crates", 0.55)
	_add_clustered_box_colliders(bowl, model, "Barrels", 0.85)
	_add_clustered_box_colliders(bowl, model, "Tyres", 2.2)

	# 4. Fast 24-segment perimeter walls directly around Barriers (zero barrier triangle mesh needed!)
	var barrier_mi := model.find_child("Barriers", true, false) as MeshInstance3D
	_build_interior_polygon(barrier_mi, model)
	_add_sector_barrier_walls(bowl, barrier_mi, model)

	var bmin := Vector3(-100.0, 0.0, -115.0)
	var bmax := Vector3(100.0, 2.0, 115.0)
	if barrier_mi != null and barrier_mi.mesh != null:
		var bclusters := _extract_mesh_clusters(barrier_mi, model, 260.0)
		if not bclusters.is_empty():
			bmin = bclusters[0].position
			bmax = bclusters[0].end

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


func _simplify_flat_ground(model: Node3D) -> void:
	# Replace the 118,640-triangle Ground mesh with a 2-triangle quad keeping exact UV corners.
	var gr := model.find_child("Ground", true, false) as MeshInstance3D
	if gr == null or gr.mesh == null or gr.mesh.get_surface_count() == 0:
		return
	var mat := gr.get_active_material(0)
	var arr := gr.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	if verts.is_empty():
		return
	var min_x := 1e9
	var max_x := -1e9
	var min_z := 1e9
	var max_z := -1e9
	for v in verts:
		min_x = minf(min_x, v.x)
		max_x = maxf(max_x, v.x)
		min_z = minf(min_z, v.z)
		max_z = maxf(max_z, v.z)
	var corners := [
		Vector3(min_x, 0.0, min_z),
		Vector3(max_x, 0.0, min_z),
		Vector3(max_x, 0.0, max_z),
		Vector3(min_x, 0.0, max_z),
	]
	var corner_uvs: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	if not uvs.is_empty():
		for ci in 4:
			var best_d := 1e18
			var target: Vector3 = corners[ci]
			for vi in verts.size():
				var vp := verts[vi]
				var d := (vp.x - target.x) * (vp.x - target.x) + (vp.z - target.z) * (vp.z - target.z)
				if d < best_d:
					best_d = d
					corner_uvs[ci] = uvs[vi]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.set_uv(corner_uvs[idx])
		st.add_vertex(corners[idx])
	var quad := st.commit()
	gr.mesh = quad
	if mat != null:
		gr.set_surface_override_material(0, mat)


func _add_clustered_box_colliders(bowl: StaticBody3D, model: Node3D, mesh_name: String, merge_gap: float) -> void:
	var mi := model.find_child(mesh_name, true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var clusters := _extract_mesh_clusters(mi, model, merge_gap)
	for ab in clusters:
		var sz := ab.size.max(Vector3(0.4, 0.4, 0.4))
		var col := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = sz
		col.shape = b
		col.position = ab.position + ab.size * 0.5
		bowl.add_child(col)


func _fit_oriented_rect(pts: PackedVector3Array) -> Dictionary:
	var best_yaw := 0.0
	var best_area := 1e18
	var best_min := Vector2.ZERO
	var best_max := Vector2.ZERO
	for deg in range(0, 90, 2):
		var a := deg_to_rad(float(deg))
		var ca := cos(a)
		var sa := sin(a)
		var mnx := 1e9
		var mxx := -1e9
		var mnz := 1e9
		var mxz := -1e9
		for p in pts:
			var rx := p.x * ca - p.z * sa
			var rz := p.x * sa + p.z * ca
			mnx = minf(mnx, rx)
			mxx = maxf(mxx, rx)
			mnz = minf(mnz, rz)
			mxz = maxf(mxz, rz)
		var area := (mxx - mnx) * (mxz - mnz)
		if area < best_area:
			best_area = area
			best_yaw = a
			best_min = Vector2(mnx, mnz)
			best_max = Vector2(mxx, mxz)
	return {"yaw": best_yaw, "min": best_min, "max": best_max}


func _collect_mesh_verts(model: Node3D, mesh_name: String, min_y: float = -1e9) -> PackedVector3Array:
	var mi := model.find_child(mesh_name, true, false) as MeshInstance3D
	var out := PackedVector3Array()
	if mi == null or mi.mesh == null:
		return out
	var xf := _rel_xform(model, mi)
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for v in verts:
			var p := xf * v
			if p.y >= min_y:
				out.append(p)
	return out


func _add_oriented_box_collider(bowl: StaticBody3D, model: Node3D, mesh_name: String) -> void:
	var pts := _collect_mesh_verts(model, mesh_name)
	if pts.is_empty():
		return
	var max_y := -1e9
	for p in pts:
		max_y = maxf(max_y, p.y)
	var fit := _fit_oriented_rect(pts)
	var mn: Vector2 = fit["min"]
	var mx: Vector2 = fit["max"]
	var yaw := float(fit["yaw"])
	var cen_rot := (mn + mx) * 0.5
	var ca := cos(-yaw)
	var sa := sin(-yaw)
	var world_cen := Vector3(cen_rot.x * ca - cen_rot.y * sa, maxf(max_y, 1.0) * 0.5, cen_rot.x * sa + cen_rot.y * ca)
	var col := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(maxf(mx.x - mn.x, 0.8), maxf(max_y, 1.0), maxf(mx.y - mn.y, 0.8))
	col.shape = b
	col.transform = Transform3D(Basis(Vector3.UP, -yaw), world_cen)
	bowl.add_child(col)


func _add_tunnel_container_colliders(bowl: StaticBody3D, model: Node3D, mesh_name: String) -> void:
	# Fit roof+upper body vertices (y > 5.0, avoiding flared open swing doors) so tunnel remains drivable inside.
	var top_pts := _collect_mesh_verts(model, mesh_name, 5.0)
	if top_pts.is_empty():
		_add_oriented_box_collider(bowl, model, mesh_name)
		return
	var max_y := 9.2
	for p in top_pts:
		max_y = maxf(max_y, p.y)
	var fit := _fit_oriented_rect(top_pts)
	var mn: Vector2 = fit["min"]
	var mx: Vector2 = fit["max"]
	var yaw := float(fit["yaw"])
	var sx := mx.x - mn.x
	var sz := mx.y - mn.y
	var along_z := sz >= sx
	var width := sx if along_z else sz
	var length := sz if along_z else sx
	var cen_rot := (mn + mx) * 0.5
	var ca := cos(-yaw)
	var sa := sin(-yaw)
	var world_cen := Vector3(cen_rot.x * ca - cen_rot.y * sa, 0.0, cen_rot.x * sa + cen_rot.y * ca)
	var basis_y := Basis(Vector3.UP, -yaw)
	if not along_z:
		basis_y = Basis(Vector3.UP, -yaw + PI * 0.5)
	var wall_t := 0.95
	var roof_t := 1.0
	for s: float in [-1.0, 1.0]:
		var wall := CollisionShape3D.new()
		var wb := BoxShape3D.new()
		wb.size = Vector3(wall_t, max_y, length)
		wall.shape = wb
		var local_p := Vector3(s * (width * 0.5 - wall_t * 0.5), max_y * 0.5, 0.0)
		wall.transform = Transform3D(basis_y, world_cen + basis_y * local_p)
		bowl.add_child(wall)
	var roof := CollisionShape3D.new()
	var rb := BoxShape3D.new()
	rb.size = Vector3(width, roof_t, length)
	roof.shape = rb
	roof.transform = Transform3D(basis_y, world_cen + basis_y * Vector3(0.0, max_y - roof_t * 0.5, 0.0))
	bowl.add_child(roof)


func _add_convex_cluster_colliders(bowl: StaticBody3D, model: Node3D, mesh_name: String, merge_gap: float) -> void:
	var mi := model.find_child(mesh_name, true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var clusters := _extract_mesh_clusters(mi, model, merge_gap)
	var all_pts := _collect_mesh_verts(model, mesh_name)
	for ab in clusters:
		var exp_ab := AABB(ab.position - Vector3.ONE * 0.25, ab.size + Vector3.ONE * 0.5)
		var sub := PackedVector3Array()
		for p in all_pts:
			if exp_ab.has_point(p):
				sub.append(p)
		if sub.size() < 4:
			continue
		var cshape := ConvexPolygonShape3D.new()
		cshape.points = sub
		var col := CollisionShape3D.new()
		col.shape = cshape
		bowl.add_child(col)


func _add_sector_barrier_walls(bowl: StaticBody3D, barrier_mi: MeshInstance3D, model: Node3D) -> void:
	if barrier_mi == null or barrier_mi.mesh == null:
		return
	const SEGS := 24
	var xf := _rel_xform(model, barrier_mi)
	var min_pts: Array[Vector3] = []
	var max_pts: Array[Vector3] = []
	var has_seg := PackedByteArray()
	min_pts.resize(SEGS)
	max_pts.resize(SEGS)
	has_seg.resize(SEGS)
	for s in barrier_mi.mesh.get_surface_count():
		var arr := barrier_mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for v in verts:
			var p := xf * v
			var r := Vector2(p.x, p.z).length()
			if r < 20.0:
				continue
			var ang := fposmod(atan2(p.z, p.x), TAU)
			var seg := clampi(int(floor(ang / TAU * SEGS)), 0, SEGS - 1)
			if has_seg[seg] == 0:
				has_seg[seg] = 1
				min_pts[seg] = p
				max_pts[seg] = p
			else:
				min_pts[seg] = min_pts[seg].min(p)
				max_pts[seg] = max_pts[seg].max(p)
	for i in SEGS:
		if has_seg[i] == 0:
			continue
		var mn := min_pts[i]
		var mx := max_pts[i]
		var col := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(maxf(mx.x - mn.x, 1.4), 16.0, maxf(mx.z - mn.z, 1.4))
		col.shape = b
		col.position = Vector3((mn.x + mx.x) * 0.5, 8.0, (mn.z + mx.z) * 0.5)
		bowl.add_child(col)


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
