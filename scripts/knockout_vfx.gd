class_name KnockoutVFX
extends RefCounted
## Builds and animates the 3-stage car knockout VFX:
## 1) Impact: directional spark streaks, metallic/paint shards & subtle shockwave
## 2) Airborne crash: physics car flipping, detached spinning wheels, flying body panels & trailing smoke
## 3) Final wreck: scorched damaged body, cracked windshield, bent glove spring, small flames, rising smoke & ground skids

static var _spark_streak_mesh: BoxMesh = null
static var _flash_mesh: SphereMesh = null
static var _shockwave_mesh: TorusMesh = null
static var _shard_mesh: ArrayMesh = null
static var _fender_mesh: ArrayMesh = null
static var _hood_panel_mesh: ArrayMesh = null
static var _flame_mesh: ArrayMesh = null
static var _crack_mesh: QuadMesh = null
static var _crack_tex: ImageTexture = null
static var _crack_mat: StandardMaterial3D = null
static var _smoke_quad_mesh: QuadMesh = null
static var _smoke_puff_tex: ImageTexture = null
static var _windshield_pose_cache: Dictionary = {}
static var _ray_q: PhysicsRayQueryParameters3D = null


static func get_smoke_quad_mesh() -> QuadMesh:
	_ensure_assets()
	return _smoke_quad_mesh


static func get_smoke_puff_tex() -> ImageTexture:
	_ensure_assets()
	return _smoke_puff_tex


static func _ensure_assets() -> void:
	if _spark_streak_mesh == null:
		_spark_streak_mesh = BoxMesh.new()
		_spark_streak_mesh.size = Vector3(0.125, 0.125, 1.38)
	if _flash_mesh == null:
		_flash_mesh = SphereMesh.new()
		_flash_mesh.radius = 0.85
		_flash_mesh.height = 1.70
		_flash_mesh.radial_segments = 10
		_flash_mesh.rings = 5
	if _shockwave_mesh == null:
		_shockwave_mesh = TorusMesh.new()
		_shockwave_mesh.inner_radius = 0.92
		_shockwave_mesh.outer_radius = 1.00
		_shockwave_mesh.rings = 28
		_shockwave_mesh.ring_segments = 6
	if _shard_mesh == null:
		_shard_mesh = _build_shard_mesh()
	if _fender_mesh == null:
		_fender_mesh = _build_fender_mesh()
	if _hood_panel_mesh == null:
		_hood_panel_mesh = _build_hood_panel_mesh()
	if _flame_mesh == null:
		_flame_mesh = _build_flame_mesh()
	if _crack_tex == null:
		_crack_tex = _build_windshield_crack_tex()
	if _crack_mat == null:
		var cm := StandardMaterial3D.new()
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cm.albedo_texture = _crack_tex
		cm.albedo_color = Color(0.98, 0.99, 1.0, 0.96)
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED
		cm.render_priority = 3
		_crack_mat = cm
	if _crack_mesh == null:
		_crack_mesh = QuadMesh.new()
		_crack_mesh.size = Vector2(1.4, 0.85)
	if _smoke_quad_mesh == null:
		_smoke_quad_mesh = QuadMesh.new()
		_smoke_quad_mesh.size = Vector2(2.2, 2.2)
	if _smoke_puff_tex == null:
		_smoke_puff_tex = _build_smoke_puff_tex()


static func _build_smoke_puff_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var lobes: Array[Vector3] = [
		Vector3(32.0, 32.0, 20.0),
		Vector3(24.0, 27.0, 15.0),
		Vector3(40.0, 28.0, 15.0),
		Vector3(27.0, 39.0, 14.0),
		Vector3(38.0, 38.0, 14.0),
	]
	for y in 64:
		for x in 64:
			var best := 0.0
			for lb in lobes:
				var dx: float = (float(x) - lb.x) / lb.z
				var dy: float = (float(y) - lb.y) / lb.z
				var d2: float = dx * dx + dy * dy
				var g := exp(-d2 * 1.45) * smoothstep(1.15, 0.55, sqrt(d2))
				best = maxf(best, g)
			var edge := smoothstep(31.5, 18.0, Vector2(float(x) - 31.5, float(y) - 31.5).length())
			var alpha := clampf(best * edge * 0.95, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _build_shard_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [
		Vector3(-0.22, 0.0, -0.26),
		Vector3(0.24, 0.03, -0.10),
		Vector3(0.14, -0.02, 0.28),
		Vector3(-0.18, 0.02, 0.16),
	]
	st.add_vertex(pts[0]); st.add_vertex(pts[1]); st.add_vertex(pts[2])
	st.add_vertex(pts[0]); st.add_vertex(pts[2]); st.add_vertex(pts[3])
	st.add_vertex(pts[0]); st.add_vertex(pts[2]); st.add_vertex(pts[1])
	st.add_vertex(pts[0]); st.add_vertex(pts[3]); st.add_vertex(pts[2])
	st.generate_normals()
	return st.commit()


static func _build_fender_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 6
	var r_out := 0.94
	var r_in := 0.72
	var half_w := 0.28
	var add_quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
	for i in segs:
		var a0 := lerpf(-0.15, PI + 0.15, float(i) / float(segs))
		var a1 := lerpf(-0.15, PI + 0.15, float(i + 1) / float(segs))
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var o0l := Vector3(-half_w, s0 * r_out, c0 * r_out)
		var o0r := Vector3(half_w, s0 * r_out, c0 * r_out)
		var o1l := Vector3(-half_w, s1 * r_out, c1 * r_out)
		var o1r := Vector3(half_w, s1 * r_out, c1 * r_out)
		var i0l := Vector3(-half_w, s0 * r_in, c0 * r_in)
		var i0r := Vector3(half_w, s0 * r_in, c0 * r_in)
		var i1l := Vector3(-half_w, s1 * r_in, c1 * r_in)
		var i1r := Vector3(half_w, s1 * r_in, c1 * r_in)
		add_quad.call(o0l, o1l, o1r, o0r)
		add_quad.call(i0r, i1r, i1l, i0l)
		add_quad.call(o0l, i0l, i1l, o1l)
		add_quad.call(o1r, i1r, i0r, o0r)
	st.generate_normals()
	return st.commit()


static func _build_hood_panel_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [
		Vector3(-0.46, 0.04, -0.34),
		Vector3(0.46, 0.02, -0.30),
		Vector3(0.40, 0.12, 0.34),
		Vector3(-0.42, 0.09, 0.36),
	]
	st.add_vertex(p[0]); st.add_vertex(p[1]); st.add_vertex(p[2])
	st.add_vertex(p[0]); st.add_vertex(p[2]); st.add_vertex(p[3])
	st.add_vertex(p[0]); st.add_vertex(p[2]); st.add_vertex(p[1])
	st.add_vertex(p[0]); st.add_vertex(p[3]); st.add_vertex(p[2])
	st.generate_normals()
	return st.commit()


static func _build_flame_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := [
		{"off": Vector3(0.0, 0.0, 0.0), "yaw": 0.0, "w": 0.42, "h": 1.15},
		{"off": Vector3(0.0, 0.0, 0.0), "yaw": PI * 0.5, "w": 0.40, "h": 1.10},
		{"off": Vector3(0.26, 0.0, 0.14), "yaw": 0.55, "w": 0.28, "h": 0.78},
		{"off": Vector3(-0.24, 0.0, -0.10), "yaw": -0.65, "w": 0.26, "h": 0.72},
	]
	var hot_core := Color("#fef08a")
	var mid_fire := Color("#f97316")
	var tip_fire := Color("#dc2626")
	for bl in blades:
		var o: Vector3 = bl["off"]
		var rot := Basis(Vector3.UP, float(bl["yaw"]))
		var hw := float(bl["w"])
		var hh := float(bl["h"])
		var b_l := o + rot * Vector3(-hw, 0.0, 0.0)
		var b_r := o + rot * Vector3(hw, 0.0, 0.0)
		var mid_l := o + rot * Vector3(-hw * 0.78, hh * 0.46, 0.0)
		var mid_r := o + rot * Vector3(hw * 0.78, hh * 0.46, 0.0)
		var tip := o + rot * Vector3(0.0, hh, 0.0)
		# Double-sided flame silhouette
		for flip in [false, true]:
			var l0 := b_r if flip else b_l
			var r0 := b_l if flip else b_r
			var ml := mid_r if flip else mid_l
			var mr := mid_l if flip else mid_r
			st.set_color(hot_core); st.add_vertex(l0)
			st.set_color(hot_core); st.add_vertex(r0)
			st.set_color(mid_fire); st.add_vertex(mr)
			st.set_color(hot_core); st.add_vertex(l0)
			st.set_color(mid_fire); st.add_vertex(mr)
			st.set_color(mid_fire); st.add_vertex(ml)
			st.set_color(mid_fire); st.add_vertex(ml)
			st.set_color(mid_fire); st.add_vertex(mr)
			st.set_color(tip_fire); st.add_vertex(tip)
	st.generate_normals()
	return st.commit()


static func _draw_line(img: Image, x0: float, y0: float, x1: float, y1: float, col: Color, thick: float = 1.0) -> void:
	var steps := maxi(int(ceilf(Vector2(x1 - x0, y1 - y0).length() * 1.4)), 2)
	var r_i := int(ceilf(thick))
	for s in steps + 1:
		var t := float(s) / float(steps)
		var px := int(roundf(lerpf(x0, x1, t)))
		var py := int(roundf(lerpf(y0, y1, t)))
		for dy in range(-r_i, r_i + 1):
			for dx in range(-r_i, r_i + 1):
				var ix := px + dx
				var iy := py + dy
				if ix < 0 or ix >= 128 or iy < 0 or iy >= 128:
					continue
				var dist := sqrt(float(dx * dx + dy * dy))
				if dist <= thick:
					var cur := img.get_pixel(ix, iy)
					var a := clampf(col.a * (1.0 - dist / (thick + 0.65)), 0.0, 1.0)
					if a > cur.a:
						img.set_pixel(ix, iy, Color(col.r, col.g, col.b, a))


static func _build_windshield_crack_tex() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 1.0, 1.0, 0.0))
	var cx := 64.0
	var cy := 68.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42077
	var arm_count := 12
	for i in arm_count:
		var ang := float(i) * TAU / float(arm_count) + rng.randf_range(-0.16, 0.16)
		var len_arm := rng.randf_range(38.0, 58.0)
		var segs := 4
		var px := cx
		var py := cy
		for s in segs:
			var frac := float(s + 1) / float(segs)
			var a_j := ang + rng.randf_range(-0.22, 0.22)
			var nx := cx + cos(a_j) * len_arm * frac
			var ny := cy + sin(a_j) * len_arm * frac
			_draw_line(img, px, py, nx, ny, Color(0.95, 0.98, 1.0, 0.88 - frac * 0.22), 1.45 - frac * 0.50)
			if s == 1 and i % 2 == 0:
				var bx := nx + cos(a_j + 0.55) * 16.0
				var by := ny + sin(a_j + 0.55) * 16.0
				_draw_line(img, nx, ny, bx, by, Color(0.90, 0.96, 1.0, 0.76), 0.95)
			px = nx
			py = ny
	# Concentric spiderweb fracture rings around the shatter core
	for r_web: float in [12.0, 24.0, 38.0]:
		var pts_r: Array[Vector2] = []
		for i in arm_count:
			var ang := float(i) * TAU / float(arm_count) + rng.randf_range(-0.08, 0.08)
			var rr := r_web * rng.randf_range(0.88, 1.12)
			pts_r.append(Vector2(cx + cos(ang) * rr, cy + sin(ang) * rr))
		for i in arm_count:
			var p0 := pts_r[i]
			var p1 := pts_r[(i + 1) % arm_count]
			_draw_line(img, p0.x, p0.y, p1.x, p1.y, Color(0.92, 0.96, 1.0, 0.78), 0.95)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _get_windshield_pose(wreck: Node3D, body_idx: int, is_muscle: bool) -> Dictionary:
	if _windshield_pose_cache.has(body_idx):
		return _windshield_pose_cache[body_idx]
	var c_sum := Vector3.ZERO
	var n_sum := Vector3.ZERO
	var cnt := 0
	var min_x := 999.0
	var max_x := -999.0
	var min_y := 999.0
	var max_y := -999.0
	var root_inv := wreck.global_transform.inverse()
	for ch in wreck.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := root_inv * mi.global_transform
		var n_xf := xf.basis.orthonormalized()
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s)
			var ov := mi.get_surface_override_material(s)
			var rname := base.resource_name.to_lower() if base != null else (ov.resource_name.to_lower() if ov != null else "")
			if rname != "glass":
				continue
			var arrays := mi.mesh.surface_get_arrays(s)
			if arrays.is_empty():
				continue
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			if verts.size() != norms.size():
				continue
			for i in verts.size():
				var nl := (n_xf * norms[i]).normalized()
				var vl := xf * verts[i]
				if nl.z < -0.25 and nl.y > 0.15 and vl.z < 0.25:
					c_sum += vl
					n_sum += nl
					cnt += 1
					min_x = minf(min_x, vl.x)
					max_x = maxf(max_x, vl.x)
					min_y = minf(min_y, vl.y)
					max_y = maxf(max_y, vl.y)
	var res: Dictionary
	if cnt > 0 and n_sum.length_squared() > 0.01:
		var avg_n := n_sum.normalized()
		var center := c_sum / float(cnt)
		var span_w := clampf((max_x - min_x) * 0.84, 1.25, 2.25)
		var slant_h := clampf(((max_y - min_y) / maxf(absf(avg_n.z), 0.35)) * 0.84, 0.72, 1.38)
		res = {"pos": center + avg_n * 0.10, "norm": avg_n, "size": Vector2(span_w, slant_h)}
	else:
		res = {
			"pos": Vector3(0.0, 2.05, -0.52) if is_muscle else Vector3(0.0, 1.80, -0.34),
			"norm": Vector3(0.0, 0.68, -0.73).normalized(),
			"size": Vector2(1.45, 0.85),
		}
	_windshield_pose_cache[body_idx] = res
	return res


static func _make_streak_spark(fx_root: Node3D, fx_items: Array[Dictionary], pos: Vector3, vel: Vector3, col: Color, energy: float, scale_xy: float, scale_len: float, ttl: float) -> void:
	_ensure_assets()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	var m := MeshInstance3D.new()
	m.mesh = _spark_streak_mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	m.material_override = mat
	var dir := vel.normalized() if vel.length_squared() > 0.01 else Vector3.UP
	var up_ref := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.94 else Vector3.UP
	m.basis = Basis.looking_at(dir, up_ref)
	m.scale = Vector3(scale_xy, scale_xy, scale_len)
	fx_root.add_child(m)
	fx_items.append({
		"type": "ko_spark",
		"node": m,
		"vel": vel,
		"sxy": scale_xy,
		"slen": scale_len,
		"ttl": ttl,
		"max_ttl": ttl,
	})


static func spawn_impact_burst(fx_root: Node3D, fx_items: Array[Dictionary], rng: RandomNumberGenerator, pos: Vector3, blow_dir: Vector3, paint_col: Color, is_ko: bool) -> void:
	if not is_instance_valid(fx_root):
		return
	_ensure_assets()
	var dir := Vector3(blow_dir.x, 0.0, blow_dir.z)
	dir = dir.normalized() if dir.length_squared() > 0.01 else Vector3.FORWARD
	var side := dir.cross(Vector3.UP).normalized()

	# Central blinding contact flash
	var flash_m := MeshInstance3D.new()
	flash_m.mesh = _flash_mesh
	flash_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash_m.position = pos
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.albedo_color = Color(1.0, 0.94, 0.72, 0.95)
	fmat.emission_enabled = true
	fmat.emission = Color("#fde047")
	fmat.emission_energy_multiplier = 3.2
	flash_m.material_override = fmat
	flash_m.scale = Vector3.ONE * (1.05 if is_ko else 0.82)
	fx_root.add_child(flash_m)
	fx_items.append({"type": "ko_flash", "node": flash_m, "mat": fmat, "s0": flash_m.scale.x, "ttl": 0.13, "max_ttl": 0.13})

	# Subtle tilted shockwave halo around impact vector
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(1.0, 0.88, 0.64, 0.72 if is_ko else 0.52)
	rmat.emission_enabled = true
	rmat.emission = Color("#fed7aa")
	rmat.emission_energy_multiplier = 2.2
	var ring_m := MeshInstance3D.new()
	ring_m.mesh = _shockwave_mesh
	ring_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_m.position = pos
	ring_m.material_override = rmat
	var up_ref := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.9 else Vector3.UP
	var ring_b := Basis.looking_at(dir, up_ref)
	ring_m.basis = ring_b * Basis(Vector3.RIGHT, PI * 0.5)
	fx_root.add_child(ring_m)
	fx_items.append({
		"type": "ko_ring",
		"node": ring_m,
		"mat": rmat,
		"base_a": rmat.albedo_color.a,
		"max_r": 4.4 if is_ko else 3.2,
		"ttl": 0.34,
		"max_ttl": 0.34,
	})

	# Bright directional spark streaks fanning outward cleanly around impact
	var spark_count := 24 if is_ko else 12
	for i in spark_count:
		var spread := dir * rng.randf_range(0.15, 1.45) + side * rng.randf_range(-1.35, 1.35) + Vector3(0.0, rng.randf_range(0.25, 1.15), 0.0)
		var spd := rng.randf_range(18.0, 34.0) if is_ko else rng.randf_range(12.0, 22.0)
		var is_hot := (i % 3 != 0)
		var scol := Color("#fef08a") if is_hot else Color("#fb923c")
		_make_streak_spark(
			fx_root, fx_items, pos + spread.normalized() * 0.45, spread.normalized() * spd, scol,
			3.6, rng.randf_range(1.0, 1.45), rng.randf_range(1.2, 1.95), rng.randf_range(0.32, 0.54)
		)

	# Metallic & painted impact shards
	var shard_count := 10 if is_ko else 5
	for i in shard_count:
		var is_metal := (i % 2 == 0)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color("#cbd5e1") if is_metal else paint_col
		smat.metallic = 0.88 if is_metal else 0.42
		smat.roughness = 0.22 if is_metal else 0.28
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var sm := MeshInstance3D.new()
		sm.mesh = _shard_mesh
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sm.position = pos + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.2, 0.4), rng.randf_range(-0.4, 0.4))
		sm.scale = Vector3.ONE * rng.randf_range(0.85, 1.45)
		sm.material_override = smat
		fx_root.add_child(sm)
		var sdir := dir * rng.randf_range(0.6, 1.2) + side * rng.randf_range(-1.1, 1.1) + Vector3(0.0, rng.randf_range(0.4, 1.1), 0.0)
		fx_items.append({
			"type": "ko_debris",
			"node": sm,
			"mat": smat,
			"vel": sdir.normalized() * rng.randf_range(11.0, 22.0),
			"ang_vel": Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0)),
			"radius": 0.14,
			"floor_y": 0.14,
			"ttl": rng.randf_range(0.75, 1.15),
			"max_ttl": 1.15,
		})


static func spawn_knockout_wreck(fx_root: Node3D, fx_items: Array[Dictionary], rng: RandomNumberGenerator, wdata: Dictionary, xform: Transform3D, killer_pos: Vector3, has_killer: bool, involves_player: bool, world_3d: World3D, body_idx: int) -> Node3D:
	var wreck: Node3D = wdata.get("wreck") as Node3D
	if not is_instance_valid(fx_root) or not is_instance_valid(wreck):
		return null
	_ensure_assets()
	if wreck.get_parent() != null:
		wreck.get_parent().remove_child(wreck)
	fx_root.add_child(wreck)
	wreck.global_transform = xform
	wreck.position.y += 0.65

	var paint_col: Color = wdata.get("paint_col", Color("#ef4444"))
	var is_muscle := bool(wdata.get("is_muscle", false))

	# Scorch paint & slightly warp spoiler/wing pieces for damaged body look
	for ch in wreck.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var ov := mi.material_override as StandardMaterial3D
		if ov != null and not ov.emission_enabled:
			var sc_ov := ov.duplicate() as StandardMaterial3D
			sc_ov.albedo_color = sc_ov.albedo_color * Color(0.72, 0.68, 0.66)
			sc_ov.roughness = minf(sc_ov.roughness + 0.18, 0.92)
			mi.material_override = sc_ov
		for s_i in mi.mesh.get_surface_count():
			var smat := mi.get_surface_override_material(s_i) as StandardMaterial3D
			if smat != null and not smat.emission_enabled:
				var sc_s := smat.duplicate() as StandardMaterial3D
				sc_s.albedo_color = sc_s.albedo_color * Color(0.72, 0.68, 0.66)
				sc_s.roughness = minf(sc_s.roughness + 0.18, 0.92)
				mi.set_surface_override_material(s_i, sc_s)

	# Attach spiderweb cracked windshield overlay flush on the car's front glass plane
	var wpose := _get_windshield_pose(wreck, body_idx, is_muscle)
	var crack_mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = wpose["size"]
	crack_mi.mesh = qm
	crack_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crack_mi.material_override = _crack_mat
	var wn: Vector3 = (wpose["norm"] as Vector3).normalized()
	var wz := wn
	var wx := Vector3.UP.cross(wz)
	if wx.length_squared() < 0.005:
		wx = Vector3.RIGHT
	wx = wx.normalized()
	var wy := wz.cross(wx).normalized()
	crack_mi.transform = Transform3D(Basis(wx, wy, wz), wpose["pos"])
	wreck.add_child(crack_mi)

	# Small flickering flame cluster tucked on engine/front-fender seam (activated upon landing)
	var flame_root := Node3D.new()
	flame_root.name = "WreckFlames"
	flame_root.position = Vector3(rng.randf_range(0.55, 0.95) * (-1.0 if rng.randf() < 0.5 else 1.0), 0.35, rng.randf_range(-1.35, -0.55))
	flame_root.visible = false
	var flame_m := MeshInstance3D.new()
	flame_m.mesh = _flame_mesh
	flame_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.vertex_color_use_as_albedo = true
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.albedo_color = Color(1.0, 0.95, 0.86, 0.94)
	flame_m.material_override = flame_mat
	flame_root.add_child(flame_m)
	var flame_m2 := MeshInstance3D.new()
	flame_m2.mesh = _flame_mesh
	flame_m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame_m2.material_override = flame_mat
	flame_m2.position = Vector3(0.32, -0.06, 0.24)
	flame_m2.rotation.y = 0.75
	flame_m2.scale = Vector3.ONE * 0.72
	flame_root.add_child(flame_m2)
	wreck.add_child(flame_root)

	var away := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
	if has_killer:
		var diff := Vector3(xform.origin.x - killer_pos.x, 0.0, xform.origin.z - killer_pos.z)
		if diff.length_squared() > 0.05:
			away = diff
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD
	var side := away.cross(Vector3.UP).normalized()

	# Detach 1-2 actual wheels into spinning airborne projectiles
	var wheels: Array = wdata.get("wheels", [])
	var detach_indices: Array = [0, 3] if rng.randf() < 0.5 else [1, 2]
	for wi in detach_indices:
		if wi >= wheels.size():
			continue
		var wnode: Node3D = wheels[wi] as Node3D
		if not is_instance_valid(wnode):
			continue
		var wxf := wnode.global_transform
		wnode.get_parent().remove_child(wnode)
		fx_root.add_child(wnode)
		wnode.global_transform = wxf
		var sgn := -1.0 if (wi == 0 or wi == 2) else 1.0
		var wvel := away * rng.randf_range(6.2, 10.2) + side * (sgn * rng.randf_range(3.2, 6.2)) + Vector3(0.0, rng.randf_range(9.5, 13.5), 0.0)
		fx_items.append({
			"type": "ko_wheel",
			"node": wnode,
			"base_scale": wnode.scale,
			"vel": wvel,
			"ang_vel": Vector3(rng.randf_range(16.0, 26.0), rng.randf_range(-5.0, 5.0), rng.randf_range(-6.0, 6.0)),
			"floor_y": 0.52,
			"ttl": 3.0,
			"max_ttl": 3.0,
		})

	# Spawn 2 sculpted painted body panels (curved wheel arch + bent hood panel) + extra paint shards
	var panel_meshes: Array[Mesh] = [_fender_mesh, _hood_panel_mesh]
	for pi in panel_meshes.size():
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = paint_col * Color(0.85, 0.82, 0.82)
		pmat.metallic = 0.55
		pmat.roughness = 0.28
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var pm := MeshInstance3D.new()
		pm.mesh = panel_meshes[pi]
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pm.position = xform.origin + Vector3(0.0, 1.35, 0.0)
		pm.scale = Vector3.ONE * rng.randf_range(0.95, 1.25)
		pm.material_override = pmat
		fx_root.add_child(pm)
		var side_sign := -1.0 if pi == 0 else 1.0
		var pvel := away * rng.randf_range(6.8, 10.8) + side * (side_sign * rng.randf_range(2.8, 5.8)) + Vector3(0.0, rng.randf_range(10.0, 14.5), 0.0)
		fx_items.append({
			"type": "ko_debris",
			"node": pm,
			"mat": pmat,
			"vel": pvel,
			"ang_vel": Vector3(rng.randf_range(-10.0, 10.0), rng.randf_range(-12.0, 12.0), rng.randf_range(-10.0, 10.0)),
			"radius": 0.16,
			"floor_y": 0.16,
			"ttl": 2.95,
			"max_ttl": 2.95,
		})

	var glove_pivot: Node3D = wdata.get("glove_pivot") as Node3D
	var glove_mesh: Node3D = wdata.get("glove_mesh") as Node3D
	var spring_coils: Array = wdata.get("spring_coils", [])
	var bend_side := 1.0 if rng.randf() < 0.5 else -1.0
	apply_bent_wreck_spring(glove_pivot, glove_mesh, spring_coils, 0.25, bend_side)

	var vel := away * rng.randf_range(11.5, 16.5) + Vector3(0.0, rng.randf_range(13.5, 17.5), 0.0)
	var ang_vel := Vector3(rng.randf_range(6.4, 9.6), rng.randf_range(-4.8, 4.8), rng.randf_range(6.8, 10.2))
	var roll_sign := 1.0 if bend_side > 0.0 else -1.0
	var settle_rot := Vector3(
		deg_to_rad(rng.randf_range(-18.0, -8.0)),
		xform.basis.get_euler().y + rng.randf_range(-0.9, 0.9),
		deg_to_rad(roll_sign * rng.randf_range(34.0, 50.0))
	)
	var floor_y := _sample_floor_height(world_3d, xform.origin + away * 10.0, 0.65)
	fx_items.append({
		"type": "wreck",
		"node": wreck,
		"flame_root": flame_root,
		"flame_mat": flame_mat,
		"glove_pivot": glove_pivot,
		"glove_mesh": glove_mesh,
		"spring_coils": spring_coils,
		"bend_side": bend_side,
		"bend_t": 0.25,
		"vel": vel,
		"ang_vel": ang_vel,
		"settle_rot": settle_rot,
		"floor_y": floor_y,
		"involves_player": involves_player,
		"hit_floor": false,
		"smoke_acc": 0.0,
		"ember_acc": 0.0,
		"last_skid_pos": xform.origin,
		"ttl": 3.0,
		"max_ttl": 3.0,
	})
	return wreck


static func apply_bent_wreck_spring(glove_pivot: Node3D, glove_mesh: Node3D, spring_coils: Array, bend_t: float, side_sign: float = 1.0) -> void:
	if not is_instance_valid(glove_pivot):
		return
	var local_down := Vector3(0.0, -1.0, 0.0)
	if glove_pivot.is_inside_tree():
		local_down = (glove_pivot.global_transform.basis.inverse() * Vector3.DOWN).normalized()
	var ext := lerpf(0.55, 2.05, clampf(bend_t, 0.0, 1.0))
	var pts: Array[Vector3] = []
	var count := 7
	for ci in spring_coils:
		var mmi := ci as MultiMeshInstance3D
		if not is_instance_valid(mmi) or mmi.multimesh == null:
			continue
		count = mmi.multimesh.instance_count
		break
	for i in count + 1:
		var frac := float(i + 1) / float(count + 1)
		var base_z := -(0.16 + (0.72 + ext) * frac)
		var swerve_x := side_sign * (sin(frac * PI * 0.9) * 0.42 + frac * frac * 0.78) * bend_t
		var p := Vector3(swerve_x, 0.0, base_z) + local_down * (frac * frac * 0.92 * bend_t)
		pts.append(p)
	for ci in spring_coils:
		var mmi := ci as MultiMeshInstance3D
		if not is_instance_valid(mmi) or mmi.multimesh == null:
			continue
		var mm := mmi.multimesh
		for i in mini(mm.instance_count, pts.size() - 1):
			var p_cur := pts[i]
			var p_next := pts[i + 1]
			var tan_dir := (p_next - p_cur).normalized() if p_next.distance_squared_to(p_cur) > 0.0001 else Vector3.FORWARD
			var up_ref := Vector3.RIGHT if absf(tan_dir.dot(Vector3.UP)) > 0.92 else Vector3.UP
			var b := Basis.looking_at(tan_dir, up_ref) * Basis(Vector3.RIGHT, PI * 0.5)
			mm.set_instance_transform(i, Transform3D(b, p_cur))
	if is_instance_valid(glove_mesh) and pts.size() >= 2:
		var tip := pts[pts.size() - 1]
		var prev := pts[pts.size() - 2]
		var g_dir := (tip - prev).normalized() if tip.distance_squared_to(prev) > 0.0001 else Vector3.FORWARD
		glove_mesh.position = tip + g_dir * 0.36
		var up_ref := Vector3.RIGHT if absf(g_dir.dot(Vector3.UP)) > 0.92 else Vector3.UP
		glove_mesh.basis = Basis.looking_at(g_dir, up_ref) * Basis(Vector3.FORWARD, side_sign * 0.65 * bend_t)


static func _sample_floor_height(world_3d: World3D, pos: Vector3, offset_y: float) -> float:
	if world_3d == null or world_3d.direct_space_state == null:
		return offset_y
	if _ray_q == null:
		_ray_q = PhysicsRayQueryParameters3D.new()
		_ray_q.collision_mask = 1
	_ray_q.from = Vector3(pos.x, maxf(pos.y + 4.0, 12.0), pos.z)
	_ray_q.to = Vector3(pos.x, -4.0, pos.z)
	var hit := world_3d.direct_space_state.intersect_ray(_ray_q)
	if not hit.is_empty():
		var hp: Vector3 = hit["position"] as Vector3
		var n: Vector3 = hit["normal"] as Vector3
		if n.y >= 0.45 and hp.y >= -1.5 and hp.y <= 14.0:
			return hp.y + offset_y
	return offset_y


static func step_ko_fx(fx: Dictionary, delta: float, fx_items: Array[Dictionary], fx_root: Node3D, rng: RandomNumberGenerator, world_3d: World3D, fog_cb: Callable, skid_cb: Callable, land_sfx_cb: Callable) -> void:
	var ftype := String(fx["type"])
	var node: Node3D = fx["node"]
	var frac := 1.0 - float(fx["ttl"]) / float(fx["max_ttl"])
	if ftype == "ko_flash":
		node.scale = Vector3.ONE * lerpf(float(fx["s0"]), 0.08, frac)
		var fmat: StandardMaterial3D = fx["mat"]
		fmat.albedo_color.a = clampf(1.0 - frac * 1.15, 0.0, 1.0)
	elif ftype == "ko_ring":
		var rs := lerpf(0.55, float(fx["max_r"]), frac)
		node.scale = Vector3(rs, 1.0, rs)
		var rmat: StandardMaterial3D = fx["mat"]
		rmat.albedo_color.a = float(fx["base_a"]) * clampf(1.0 - frac, 0.0, 1.0)
	elif ftype == "ko_spark":
		var vel: Vector3 = fx["vel"]
		vel.y -= 28.0 * delta
		fx["vel"] = vel
		node.position += vel * delta
		if vel.length_squared() > 0.05:
			var sdir := vel.normalized()
			var up_ref := Vector3.RIGHT if absf(sdir.dot(Vector3.UP)) > 0.94 else Vector3.UP
			node.basis = Basis.looking_at(sdir, up_ref)
		var shrink := clampf(1.0 - frac * 0.85, 0.05, 1.0)
		node.scale = Vector3(float(fx["sxy"]) * shrink, float(fx["sxy"]) * shrink, float(fx["slen"]) * clampf(1.15 - frac, 0.15, 1.15))
	elif ftype == "ko_debris" or ftype == "ko_wheel":
		var vel_d: Vector3 = fx["vel"]
		var ang_d: Vector3 = fx["ang_vel"]
		vel_d.y -= 34.0 * delta
		node.position += vel_d * delta
		node.rotation += ang_d * delta
		var fy := float(fx.get("floor_y", 0.18))
		if node.position.y <= fy:
			node.position.y = fy
			if vel_d.y < -2.2:
				vel_d.y = absf(vel_d.y) * 0.44
				vel_d.x *= 0.62
				vel_d.z *= 0.62
				ang_d *= 0.58
			else:
				vel_d.y = 0.0
				vel_d.x *= maxf(0.0, 1.0 - delta * 4.5)
				vel_d.z *= maxf(0.0, 1.0 - delta * 4.5)
				ang_d *= maxf(0.0, 1.0 - delta * 5.0)
		fx["vel"] = vel_d
		fx["ang_vel"] = ang_d
		if frac > 0.92:
			var fade_sc := clampf((1.0 - frac) / 0.08, 0.02, 1.0)
			if ftype == "ko_wheel":
				node.scale = (fx["base_scale"] as Vector3) * fade_sc
			else:
				var dmat: StandardMaterial3D = fx.get("mat") as StandardMaterial3D
				if dmat != null:
					dmat.albedo_color.a = fade_sc
	elif ftype == "wreck":
		var vel_w: Vector3 = fx["vel"]
		var ang_w: Vector3 = fx["ang_vel"]
		var has_hit_floor := bool(fx["hit_floor"])
		vel_w.y -= 36.0 * delta
		node.position += vel_w * delta
		node.rotation += ang_w * delta
		var fy_w := _sample_floor_height(world_3d, node.position, 0.65)
		fx["floor_y"] = fy_w
		if node.position.y <= fy_w:
			node.position.y = fy_w
			if not has_hit_floor:
				fx["hit_floor"] = true
				has_hit_floor = true
				fog_cb.call(Vector3(node.position.x, fy_w + 0.25, node.position.z), 8, 1.05, 0.30)
				land_sfx_cb.call(node.position, bool(fx.get("involves_player", false)))
				var fr: Node3D = fx.get("flame_root") as Node3D
				if is_instance_valid(fr):
					fr.visible = true
				var land_hvel := Vector3(vel_w.x, 0.0, vel_w.z)
				if land_hvel.length_squared() > 0.25:
					var ldir := land_hvel.normalized()
					var lside := ldir.cross(Vector3.UP).normalized()
					var lgp := Vector3(node.position.x, fy_w - 0.61, node.position.z)
					skid_cb.call(lgp - lside * 1.05, lgp + lside * 1.05, ldir, Vector3.UP, 1.0, true, true)
					fx["last_skid_pos"] = node.position
			if vel_w.y < -2.4:
				vel_w.y = absf(vel_w.y) * 0.30
				vel_w.x *= 0.56
				vel_w.z *= 0.56
				ang_w *= 0.38
				fog_cb.call(Vector3(node.position.x, fy_w + 0.2, node.position.z), 4, 0.82, 0.20)
			else:
				vel_w.y = 0.0
				vel_w.x *= maxf(0.0, 1.0 - delta * 3.1)
				vel_w.z *= maxf(0.0, 1.0 - delta * 3.1)
				ang_w *= maxf(0.0, 1.0 - delta * 8.0)
				var srot: Vector3 = fx["settle_rot"]
				node.rotation.x = lerp_angle(node.rotation.x, srot.x, minf(delta * 7.5, 1.0))
				node.rotation.y = lerp_angle(node.rotation.y, srot.y, minf(delta * 4.0, 1.0))
				node.rotation.z = lerp_angle(node.rotation.z, srot.z, minf(delta * 7.5, 1.0))
			# Ground scrape skid marks while sliding after floor impact
			var hvel := Vector3(vel_w.x, 0.0, vel_w.z)
			var last_skid: Vector3 = fx["last_skid_pos"]
			if hvel.length() > 1.4 and node.position.distance_squared_to(last_skid) >= 0.16:
				fx["last_skid_pos"] = node.position
				var sdir := hvel.normalized()
				var sside := sdir.cross(Vector3.UP).normalized()
				var ground_p := Vector3(node.position.x, fy_w - 0.61, node.position.z)
				skid_cb.call(ground_p - sside * 1.10, ground_p + sside * 1.10, sdir, Vector3.UP, 0.95, true, true)
		fx["vel"] = vel_w
		fx["ang_vel"] = ang_w

		# Animate bent glove spring smoothly toward ground rest
		var tgt_bend := 1.0 if has_hit_floor else clampf(frac * 2.2, 0.25, 0.75)
		var bt := lerpf(float(fx["bend_t"]), tgt_bend, minf(delta * 9.0, 1.0))
		fx["bend_t"] = bt
		apply_bent_wreck_spring(fx.get("glove_pivot") as Node3D, fx.get("glove_mesh") as Node3D, fx.get("spring_coils", []), bt, float(fx.get("bend_side", 1.0)))

		# Trailing smoke & spark streaks while airborne; small rising flames, smoke & embers once landed
		if not has_hit_floor:
			var air_s := float(fx["smoke_acc"]) + delta
			if air_s >= 0.035:
				fx["smoke_acc"] = 0.0
				fog_cb.call(node.position + Vector3(0.0, 0.25, 0.0), 3, 0.96, 0.16)
			else:
				fx["smoke_acc"] = air_s
			var air_e := float(fx["ember_acc"]) + delta
			if air_e >= 0.050 and is_instance_valid(fx_root):
				fx["ember_acc"] = 0.0
				var trail_v := -vel_w * 0.40 + Vector3(rng.randf_range(-4.5, 4.5), rng.randf_range(1.5, 6.5), rng.randf_range(-4.5, 4.5))
				_make_streak_spark(fx_root, fx_items, node.position + Vector3(rng.randf_range(-0.4, 0.4), 0.2, rng.randf_range(-0.4, 0.4)), trail_v, Color("#fb923c"), 2.8, 0.95, 1.30, 0.36)
			else:
				fx["ember_acc"] = air_e
		else:
			var fr2: Node3D = fx.get("flame_root") as Node3D
			var gp_n: Node3D = fx.get("glove_pivot") as Node3D
			if is_instance_valid(fr2) and fr2.visible and fr2.is_inside_tree():
				if is_instance_valid(gp_n):
					fr2.global_position = node.global_position.lerp(gp_n.global_position, 0.58) + Vector3(0.0, 0.24, 0.0)
				fr2.global_basis = Basis.IDENTITY
				if fr2.global_position.y < fy_w - 0.35:
					fr2.global_position.y = fy_w - 0.35
				var t_fl := float(fx["ttl"]) * 22.0
				var fl_sc := (0.62 + 0.16 * sin(t_fl)) * (clampf((1.0 - frac) / 0.12, 0.05, 1.0) if frac > 0.88 else 1.0)
				fr2.scale = Vector3(fl_sc * (0.95 + 0.12 * cos(t_fl * 1.4)), fl_sc * (1.10 + 0.22 * sin(t_fl * 1.7)), fl_sc)
			if frac < 0.92:
				var sacc := float(fx["smoke_acc"]) + delta
				if sacc >= 0.085:
					fx["smoke_acc"] = 0.0
					var smoke_o := (fr2.global_position if is_instance_valid(fr2) else node.position) + Vector3(0.0, 0.35, 0.0)
					fog_cb.call(smoke_o, 2, 0.85, 0.12 if frac < 0.68 else 0.02)
				else:
					fx["smoke_acc"] = sacc
				var eacc := float(fx["ember_acc"]) + delta
				if eacc >= 0.18 and is_instance_valid(fx_root):
					fx["ember_acc"] = 0.0
					var ep := (fr2.global_position if is_instance_valid(fr2) else node.position) + Vector3(rng.randf_range(-0.25, 0.25), 0.25, rng.randf_range(-0.25, 0.25))
					_make_streak_spark(fx_root, fx_items, ep, Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(5.0, 9.5), rng.randf_range(-1.8, 1.8)), Color("#fde047"), 2.4, 0.52, 0.62, 0.42)
				else:
					fx["ember_acc"] = eacc
		if frac > 0.92:
			node.scale = Vector3.ONE * clampf((1.0 - frac) / 0.08, 0.04, 1.0)
