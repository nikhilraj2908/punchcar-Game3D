extends Node3D
## Lightweight Haunted Graveyard Arena (slot 7).
## Uses 1 procedural shader ground plane, MultiMesh-batched low-poly stonework, iron railings,
## arched stone gates, spooky trees, gravestones, glowing jack-o'-lanterns, and 4 purple vortex pits.

const FLOOR_SHADER := preload("res://assets/graveyard/graveyard_floor.gdshader")
const VORTEX_SHADER := preload("res://assets/desert/desert_pit_vortex.gdshader")

const HALF_X := 112.0
const HALF_Z := 84.0

var _pit_specs: Array[Dictionary] = []
var _obstacle_boxes: Array[Dictionary] = []


func build(arena) -> void:
	set_process(false)
	var col_body := StaticBody3D.new()
	col_body.name = "GraveyardCompoundBody"
	col_body.collision_layer = 1
	col_body.collision_mask = 2
	add_child(col_body)

	_build_ground_and_hills(col_body)
	_build_boundaries_and_fences(col_body)
	_build_gates()
	_build_graves_and_trees(col_body)
	_build_pumpkins_and_lanterns()
	_build_hazard_pits(arena)

	arena.gate_positions.clear()
	arena.gate_yaws.clear()
	arena.gate_shutters.clear()
	arena.open_spawn_points = _compute_open_spawns()


func _make_mat(col: Color, rough: float = 0.85, metal: float = 0.05, emit: Color = Color.BLACK, emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _build_ground_and_hills(col_body: StaticBody3D) -> void:
	var floor_col := CollisionShape3D.new()
	var floor_sh := BoxShape3D.new()
	floor_sh.size = Vector3(HALF_X * 2.0 + 20.0, 2.0, HALF_Z * 2.0 + 20.0)
	floor_col.shape = floor_sh
	floor_col.position = Vector3(0.0, -1.0, 0.0)
	col_body.add_child(floor_col)

	var ground := MeshInstance3D.new()
	ground.name = "GraveyardGround"
	var pm := PlaneMesh.new()
	pm.size = Vector2(760.0, 760.0)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	ground.mesh = pm
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var smat := ShaderMaterial.new()
	smat.shader = FLOOR_SHADER
	ground.material_override = smat
	add_child(ground)

	# Low-poly rolling misty hills around outside perimeter
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var segs := 32
	for r in rings:
		var t0 := float(r) / float(rings)
		var t1 := float(r + 1) / float(rings)
		var r0 := lerpf(152.0, 420.0, t0)
		var r1 := lerpf(152.0, 420.0, t1)
		for s in segs:
			var a0 := float(s) / float(segs) * TAU
			var a1 := float(s + 1) / float(segs) * TAU
			var p00 := _hill_pt(r0, a0, t0)
			var p10 := _hill_pt(r0, a1, t0)
			var p01 := _hill_pt(r1, a0, t1)
			var p11 := _hill_pt(r1, a1, t1)
			_tri(st, p10, p00, p01)
			_tri(st, p10, p01, p11)
	st.generate_normals()
	var hills := MeshInstance3D.new()
	hills.name = "GraveyardOuterHills"
	hills.mesh = st.commit()
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hills.material_override = _make_mat(Color("#24314a"), 0.96, 0.0)
	add_child(hills)


func _hill_pt(rad: float, a: float, t: float) -> Vector3:
	var h := t * (10.0 + 7.5 * sin(a * 4.0 + 0.6) + 4.5 * cos(a * 7.0 - 0.3))
	h = maxf(0.15, h)
	return Vector3(cos(a) * rad * 1.15, h, sin(a) * rad * 0.90)


func _build_boundaries_and_fences(col_body: StaticBody3D) -> void:
	# 4 Tall solid perimeter walls keeping karts strictly inside the cemetery walls
	_add_box_col(col_body, Vector3(0.0, 22.0, -HALF_Z - 2.5), Vector3(HALF_X * 2.0 + 18.0, 56.0, 5.0))
	_add_box_col(col_body, Vector3(0.0, 22.0, HALF_Z + 2.5), Vector3(HALF_X * 2.0 + 18.0, 56.0, 5.0))
	_add_box_col(col_body, Vector3(-HALF_X - 2.5, 22.0, 0.0), Vector3(5.0, 56.0, HALF_Z * 2.0 + 18.0))
	_add_box_col(col_body, Vector3(HALF_X + 2.5, 22.0, 0.0), Vector3(5.0, 56.0, HALF_Z * 2.0 + 18.0))

	# Procedural fence-bay meshes (12m bay: stone base + stone pillar + dark wrought-iron pickets)
	var stone_bay_st := SurfaceTool.new()
	stone_bay_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(stone_bay_st, Vector3(0.0, 0.62, 0.0), Vector3(12.0, 1.24, 1.35))
	_append_box(stone_bay_st, Vector3(-6.0, 2.2, 0.0), Vector3(1.85, 4.4, 1.85))
	_append_box(stone_bay_st, Vector3(-6.0, 4.55, 0.0), Vector3(2.15, 0.42, 2.15))
	stone_bay_st.generate_normals()

	var iron_bay_st := SurfaceTool.new()
	iron_bay_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(iron_bay_st, Vector3(0.0, 3.65, 0.0), Vector3(11.6, 0.24, 0.26))
	_append_box(iron_bay_st, Vector3(0.0, 1.80, 0.0), Vector3(11.6, 0.22, 0.24))
	for i in 7:
		var px := -4.5 + float(i) * 1.5
		_append_box(iron_bay_st, Vector3(px, 2.65, 0.0), Vector3(0.24, 3.1, 0.24))
	iron_bay_st.generate_normals()

	var stone_xforms: Array[Transform3D] = []
	var iron_xforms: Array[Transform3D] = []

	# Outer North & South fence bays (leave 20m center gate span clear)
	for sz: float in [-1.0, 1.0]:
		var wz := sz * (HALF_Z + 0.5)
		for bx: float in [-106.0, -94.0, -82.0, -70.0, -58.0, -46.0, -34.0, -22.0, 22.0, 34.0, 46.0, 58.0, 70.0, 82.0, 94.0, 106.0]:
			var xf := Transform3D(Basis(), Vector3(bx, 0.0, wz))
			stone_xforms.append(xf)
			iron_xforms.append(xf)

	# Outer West & East fence bays (leave 20m center gate span clear)
	for sx: float in [-1.0, 1.0]:
		var wx := sx * (HALF_X + 0.5)
		for bz: float in [-78.0, -66.0, -54.0, -42.0, -30.0, -18.0, 18.0, 30.0, 42.0, 54.0, 66.0, 78.0]:
			var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(wx, 0.0, bz))
			stone_xforms.append(xf)
			iron_xforms.append(xf)

	# Inner decorative quadrant corner fences flanking the grassy graveyard plots (leaving wide open paths!)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var x_pos := sx * 76.0
			var z_corner := sz * 55.0
			var bay_h := Transform3D(Basis(), Vector3(x_pos - sx * 6.0, 0.0, z_corner))
			stone_xforms.append(bay_h)
			iron_xforms.append(bay_h)
			_add_box_col(col_body, Vector3(x_pos - sx * 6.0, 1.8, z_corner), Vector3(13.2, 3.6, 1.8))
			_obstacle_boxes.append({"pos": Vector3(x_pos - sx * 6.0, 0.0, z_corner), "hx": 8.0, "hz": 2.4})

			var bay_v := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * 82.5, 0.0, sz * 48.0))
			stone_xforms.append(bay_v)
			iron_xforms.append(bay_v)
			_add_box_col(col_body, Vector3(sx * 82.5, 1.8, sz * 48.0), Vector3(1.8, 3.6, 13.2))
			_obstacle_boxes.append({"pos": Vector3(sx * 82.5, 0.0, sz * 48.0), "hx": 2.4, "hz": 8.0})

	var stone_mat := _make_mat(Color("#6b7691"), 0.84, 0.06)
	var iron_mat := _make_mat(Color("#1d2332"), 0.52, 0.45)
	_batch(self, "GraveyardFencesStone", stone_bay_st.commit(), stone_mat, stone_xforms, false)
	_batch(self, "GraveyardFencesIron", iron_bay_st.commit(), iron_mat, iron_xforms, false)


func _build_gates() -> void:
	# 4 grand stone arch gates at N, S, W, E perimeter centers with swung-open iron double doors
	var stone_st := SurfaceTool.new()
	stone_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-1.0, 1.0]:
		_append_box(stone_st, Vector3(sx * 10.6, 5.2, 0.0), Vector3(3.2, 10.4, 3.2))
		_append_box(stone_st, Vector3(sx * 10.6, 10.8, 0.0), Vector3(3.8, 0.9, 3.8))
	var segs := 10
	for i in segs:
		var t0 := float(i) / float(segs) * PI
		var t1 := float(i + 1) / float(segs) * PI
		var tm := (t0 + t1) * 0.5
		var pos := Vector3(-cos(tm) * 10.4, 9.6 + sin(tm) * 6.2, 0.0)
		var rot := Basis(Vector3.FORWARD, tm - PI * 0.5)
		_append_box_xform(stone_st, Transform3D(rot, pos), Vector3(2.9, 2.5, 2.9))
	_append_box(stone_st, Vector3(0.0, 16.2, 0.0), Vector3(3.2, 2.8, 3.2))
	stone_st.generate_normals()

	var iron_st := SurfaceTool.new()
	iron_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-1.0, 1.0]:
		# Swung back alongside stone pillars so gates frame the portal dramatically without blocking traffic
		var gate_b := Basis(Vector3.UP, sx * 0.32)
		var gx := sx * 8.4
		_append_box_xform(iron_st, Transform3D(gate_b, Vector3(gx, 4.4, sx * 1.4)), Vector3(4.2, 0.32, 0.32))
		_append_box_xform(iron_st, Transform3D(gate_b, Vector3(gx, 1.5, sx * 1.4)), Vector3(4.2, 0.28, 0.28))
		for p_i in 4:
			var bx := -1.5 + float(p_i) * 1.0
			_append_box_xform(iron_st, Transform3D(gate_b, Vector3(gx + bx, 3.2, sx * 1.4)), Vector3(0.24, 5.2, 0.24))
	iron_st.generate_normals()

	var gate_xforms: Array[Transform3D] = [
		Transform3D(Basis(), Vector3(0.0, 0.0, -HALF_Z - 0.5)),
		Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, HALF_Z + 0.5)),
		Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-HALF_X - 0.5, 0.0, 0.0)),
		Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(HALF_X + 0.5, 0.0, 0.0)),
	]
	_batch(self, "GraveyardGateStone", stone_st.commit(), _make_mat(Color("#77839e"), 0.80, 0.05), gate_xforms, true)
	_batch(self, "GraveyardGateIron", iron_st.commit(), _make_mat(Color("#19202e"), 0.50, 0.45), gate_xforms, false)


func _build_graves_and_trees(col_body: StaticBody3D) -> void:
	# Rounded tombstone slab mesh
	var tomb_st := SurfaceTool.new()
	tomb_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(tomb_st, Vector3(0.0, 0.32, 0.0), Vector3(2.5, 0.64, 1.35))
	_append_box(tomb_st, Vector3(0.0, 1.65, 0.0), Vector3(2.0, 2.2, 0.82))
	_append_box(tomb_st, Vector3(0.0, 2.85, 0.0), Vector3(1.5, 0.55, 0.78))
	tomb_st.generate_normals()

	# Stone cross marker mesh
	var cross_st := SurfaceTool.new()
	cross_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(cross_st, Vector3(0.0, 0.3, 0.0), Vector3(1.9, 0.6, 1.25))
	_append_box(cross_st, Vector3(0.0, 1.75, 0.0), Vector3(0.62, 2.9, 0.56))
	_append_box(cross_st, Vector3(0.0, 2.25, 0.0), Vector3(1.85, 0.55, 0.54))
	cross_st.generate_normals()

	# Gnarled spooky bare tree mesh (crooked trunk + 4 crooked limbs)
	var tree_st := SurfaceTool.new()
	tree_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cyl(tree_st, Vector3(0.0, 3.0, 0.0), 1.35, 0.92, 6.2, 7)
	var limb_specs := [
		[Vector3(-1.4, 7.2, 0.5), Vector3(0.0, 0.0, 0.55), 0.75, 0.32, 5.2],
		[Vector3(1.5, 7.6, -0.6), Vector3(0.18, 0.0, -0.58), 0.72, 0.28, 5.4],
		[Vector3(0.4, 8.2, 1.5), Vector3(0.55, 0.0, -0.15), 0.62, 0.22, 4.8],
		[Vector3(-0.6, 8.0, -1.6), Vector3(-0.52, 0.0, 0.22), 0.62, 0.22, 4.8],
		[Vector3(-2.8, 10.0, 0.8), Vector3(0.1, 0.0, 0.85), 0.34, 0.12, 3.2],
		[Vector3(2.9, 10.4, -0.9), Vector3(-0.15, 0.0, -0.82), 0.32, 0.12, 3.2],
	]
	for ls: Array in limb_specs:
		var pos: Vector3 = ls[0]
		var eul: Vector3 = ls[1]
		_append_cyl_xform(tree_st, Transform3D(Basis.from_euler(eul), pos), float(ls[2]), float(ls[3]), float(ls[4]), 5)
	tree_st.generate_normals()

	# Stylized dark hillside pine silhouette mesh
	var pine_st := SurfaceTool.new()
	pine_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cyl(pine_st, Vector3(0.0, 2.2, 0.0), 0.8, 0.6, 4.5, 6)
	_append_cyl(pine_st, Vector3(0.0, 6.2, 0.0), 4.2, 0.2, 8.5, 7)
	_append_cyl(pine_st, Vector3(0.0, 10.5, 0.0), 3.1, 0.15, 7.2, 7)
	pine_st.generate_normals()

	var tomb_xforms: Array[Transform3D] = []
	var cross_xforms: Array[Transform3D] = []
	var tree_xforms: Array[Transform3D] = []
	var pine_xforms: Array[Transform3D] = []

	# Playable inner quadrant gravestones (well clear of pits & spawns, with smooth capsule/cylinder colliders)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var gp1 := Vector3(sx * 28.0, 0.0, sz * 40.0)
			tomb_xforms.append(Transform3D(Basis(Vector3.UP, sz * 0.25) * Basis.from_scale(Vector3.ONE * 1.48), gp1))
			_add_cyl_col(col_body, gp1 + Vector3(0.0, 1.9, 0.0), 1.65, 3.8)
			_obstacle_boxes.append({"pos": gp1, "hx": 3.0, "hz": 3.0})

			var gp2 := Vector3(sx * 64.0, 0.0, sz * 19.0)
			cross_xforms.append(Transform3D(Basis(Vector3.UP, -sx * 0.3) * Basis.from_scale(Vector3.ONE * 1.42), gp2))
			_add_cyl_col(col_body, gp2 + Vector3(0.0, 1.9, 0.0), 1.5, 3.8)
			_obstacle_boxes.append({"pos": gp2, "hx": 2.8, "hz": 2.8})

			# 4 Inner framing bare spooky trees near quadrant outer corners
			var tp := Vector3(sx * 72.0, 0.0, sz * 47.0)
			tree_xforms.append(Transform3D(Basis(Vector3.UP, sx * 0.8 + sz * 0.5) * Basis.from_scale(Vector3.ONE * 1.55), tp))
			_add_cyl_col(col_body, tp + Vector3(0.0, 2.2, 0.0), 1.4, 4.4)
			_obstacle_boxes.append({"pos": tp, "hx": 3.0, "hz": 3.0})

	# Outer hillside cemetery tombstones, crosses, bare trees, & background pines (0 collision cost)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9421
	for i in 44:
		var side := i % 4
		var p := Vector3.ZERO
		var t_band := rng.randf_range(0.0, 1.0)
		if side == 0:
			p = Vector3(rng.randf_range(-132.0, 132.0), 0.0, -HALF_Z - 12.0 - t_band * 36.0)
		elif side == 1:
			p = Vector3(rng.randf_range(-132.0, 132.0), 0.0, HALF_Z + 12.0 + t_band * 36.0)
		elif side == 2:
			p = Vector3(-HALF_X - 12.0 - t_band * 36.0, 0.0, rng.randf_range(-102.0, 102.0))
		else:
			p = Vector3(HALF_X + 12.0 + t_band * 36.0, 0.0, rng.randf_range(-102.0, 102.0))
		var sc := rng.randf_range(1.15, 1.75)
		var b := Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)) * Basis.from_scale(Vector3.ONE * sc)
		if i % 3 == 0:
			cross_xforms.append(Transform3D(b, p))
		else:
			tomb_xforms.append(Transform3D(b, p))

	for i in 14:
		var a := float(i) / 14.0 * TAU + 0.18
		var dist := rng.randf_range(128.0, 162.0)
		var p := Vector3(cos(a) * dist * 1.12, 0.0, sin(a) * dist * 0.88)
		if absf(p.x) < 16.0 or absf(p.z) < 16.0:
			continue
		tree_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * rng.randf_range(1.4, 1.95)), p))

	for i in 18:
		var a := float(i) / 18.0 * TAU
		var dist := rng.randf_range(170.0, 235.0)
		var p := Vector3(cos(a) * dist * 1.14, 0.0, sin(a) * dist * 0.90)
		pine_xforms.append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * rng.randf_range(1.2, 1.85)), p))

	_batch(self, "GraveyardTombstones", tomb_st.commit(), _make_mat(Color("#6b7790"), 0.86, 0.04), tomb_xforms, false)
	_batch(self, "GraveyardCrosses", cross_st.commit(), _make_mat(Color("#5c6882"), 0.88, 0.04), cross_xforms, false)
	_batch(self, "GraveyardSpookyTrees", tree_st.commit(), _make_mat(Color("#362b2b"), 0.92, 0.02), tree_xforms, false)
	_batch(self, "GraveyardOuterPines", pine_st.commit(), _make_mat(Color("#1b2b3b"), 0.95, 0.0), pine_xforms, false)


func _build_pumpkins_and_lanterns() -> void:
	# Low-poly carved glowing Jack-o'-Lantern mesh + golden face emission mesh
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cyl(body_st, Vector3(0.0, 0.52, 0.0), 0.72, 0.62, 0.45, 8)
	_append_cyl(body_st, Vector3(0.0, 0.20, 0.0), 0.48, 0.72, 0.34, 8)
	_append_cyl(body_st, Vector3(0.0, 0.86, 0.0), 0.62, 0.32, 0.28, 8)
	body_st.generate_normals()

	var glow_st := SurfaceTool.new()
	glow_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Stem + glowing carved triangle eyes & grin on +Z side
	_append_box(glow_st, Vector3(-0.24, 0.68, 0.70), Vector3(0.18, 0.18, 0.08))
	_append_box(glow_st, Vector3(0.24, 0.68, 0.70), Vector3(0.18, 0.18, 0.08))
	_append_box(glow_st, Vector3(0.0, 0.40, 0.72), Vector3(0.56, 0.14, 0.08))
	glow_st.generate_normals()

	var p_xforms: Array[Transform3D] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for pts: Array in [
				[Vector3(sx * 16.0, 0.0, sz * (HALF_Z - 3.5)), 0.0],
				[Vector3(sx * (HALF_X - 3.5), 0.0, sz * 15.0), -sx * PI * 0.5],
				[Vector3(sx * 70.0, 0.0, sz * 50.0), 0.0 if sz < 0.0 else PI],
			]:
				p_xforms.append(Transform3D(Basis(Vector3.UP, float(pts[1])) * Basis.from_scale(Vector3.ONE * 1.85), pts[0]))

	_batch(self, "GraveyardPumpkins", body_st.commit(), _make_mat(Color("#ea6a18"), 0.55, 0.04), p_xforms, false)
	_batch(self, "GraveyardPumpkinFaces", glow_st.commit(), _make_mat(Color("#ffd13b"), 0.3, 0.0, Color("#ffb703"), 1.6), p_xforms, false)

	# 8 Shepherd-hook wrought-iron cemetery lantern posts with warm amber hanging lamps (no OmniLight3Ds)
	var post_st := SurfaceTool.new()
	post_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(post_st, Vector3(0.0, 4.5, 0.0), Vector3(0.32, 9.0, 0.32))
	_append_box(post_st, Vector3(0.0, 9.1, 0.9), Vector3(0.24, 0.24, 2.0))
	_append_box(post_st, Vector3(0.0, 8.6, 1.7), Vector3(0.14, 0.9, 0.14))
	_append_box(post_st, Vector3(0.0, 8.15, 1.7), Vector3(0.95, 0.28, 0.95))
	post_st.generate_normals()

	var lamp_st := SurfaceTool.new()
	lamp_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(lamp_st, Vector3(0.0, 7.55, 1.7), Vector3(0.74, 0.95, 0.74))
	lamp_st.generate_normals()

	var post_xforms: Array[Transform3D] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			post_xforms.append(Transform3D(Basis(Vector3.UP, atan2(-sx, -sz)), Vector3(sx * 107.0, 0.0, sz * 79.0)))
			post_xforms.append(Transform3D(Basis(Vector3.UP, atan2(-sx, -sz)), Vector3(sx * 31.0, 0.0, sz * 25.0)))

	_batch(self, "GraveyardLanternPosts", post_st.commit(), _make_mat(Color("#1e2433"), 0.5, 0.45), post_xforms, false)
	_batch(self, "GraveyardLanternGlows", lamp_st.commit(), _make_mat(Color("#ffe07d"), 0.25, 0.0, Color("#ffb703"), 1.9), post_xforms, false)


func _build_hazard_pits(arena) -> void:
	var pit_defs: Array[Dictionary] = [
		{"pos": Vector3(-52.0, 0.0, -34.0), "radius": 8.4},
		{"pos": Vector3(52.0, 0.0, -34.0), "radius": 8.4},
		{"pos": Vector3(-52.0, 0.0, 34.0), "radius": 8.4},
		{"pos": Vector3(52.0, 0.0, 34.0), "radius": 8.4},
	]
	_pit_specs = pit_defs

	var vortex_mat := ShaderMaterial.new()
	vortex_mat.shader = VORTEX_SHADER

	var collar_sh := Shader.new()
	collar_sh.code = """shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float s = step(0.5, fract(UV.x * 22.0 + UV.y * 0.85));
	ALBEDO = mix(vec3(0.05, 0.06, 0.09), vec3(0.96, 0.78, 0.12), s);
	ROUGHNESS = 0.50;
}"""
	var chevron_mat := ShaderMaterial.new()
	chevron_mat.shader = collar_sh

	for pd in pit_defs:
		var pos: Vector3 = pd["pos"]
		var rad: float = float(pd["radius"])
		var area := Area3D.new()
		area.position = pos
		area.collision_layer = 0
		area.collision_mask = 2
		arena.pits_root.add_child(area)

		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rad
		cm.bottom_radius = rad
		cm.height = 0.08
		cm.radial_segments = 28
		disc.mesh = cm
		disc.position = Vector3(0.0, 0.05, 0.0)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.material_override = vortex_mat
		area.add_child(disc)

		var collar := MeshInstance3D.new()
		collar.mesh = _build_annulus_mesh(rad - 0.35, rad + 2.25, 32, 0.12)
		collar.position = Vector3(0.0, 0.07, 0.0)
		collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		collar.material_override = chevron_mat
		area.add_child(collar)

		arena.pits.append({
			"node": area,
			"pos": pos,
			"radius": rad,
			"ttl": -1.0,
			"ring": collar,
			"disc": disc,
			"owner_id": -1,
			"owner_roster": -1,
			"is_trap": false,
		})


func _build_annulus_mesh(r_in: float, r_out: float, segs: int, lip_h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		_quad_uv(st, Vector3(c0 * r_in, lip_h, s0 * r_in), Vector3(c1 * r_in, lip_h, s1 * r_in), Vector3(c1 * r_out, 0.0, s1 * r_out), Vector3(c0 * r_out, 0.0, s0 * r_out), Vector3.UP, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0))
	return st.commit()


func _compute_open_spawns() -> Array[Vector3]:
	var spawns: Array[Vector3] = []
	var x := -96.0
	while x <= 96.0:
		var z := -70.0
		while z <= 70.0:
			var clear := true
			for pd in _pit_specs:
				var pp: Vector3 = pd["pos"]
				if Vector2(x - pp.x, z - pp.z).length() < float(pd["radius"]) + 7.0:
					clear = false
					break
			if clear:
				for ob in _obstacle_boxes:
					var op: Vector3 = ob["pos"]
					if absf(x - op.x) < float(ob["hx"]) + 3.2 and absf(z - op.z) < float(ob["hz"]) + 3.2:
						clear = false
						break
			if clear:
				spawns.append(Vector3(x, 0.35, z))
			z += 14.0
		x += 16.0
	return spawns


func pickups() -> Array[Vector3]:
	return [
		Vector3(-24.0, 2.3, 0.0),
		Vector3(24.0, 2.3, 0.0),
		Vector3(0.0, 2.3, -20.0),
		Vector3(0.0, 2.3, 20.0),
		Vector3(-34.0, 2.3, -34.0),
		Vector3(34.0, 2.3, -34.0),
		Vector3(-34.0, 2.3, 34.0),
		Vector3(34.0, 2.3, 34.0),
		Vector3(0.0, 2.3, -68.0),
		Vector3(0.0, 2.3, 68.0),
		Vector3(-96.0, 2.3, 0.0),
		Vector3(96.0, 2.3, 0.0),
	]


func reset() -> void:
	pass


func _add_box_col(col_body: StaticBody3D, pos: Vector3, sz: Vector3) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	col.position = pos
	col_body.add_child(col)


func _add_cyl_col(col_body: StaticBody3D, pos: Vector3, rad: float, h: float) -> void:
	var col := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = rad
	sh.height = h
	col.shape = sh
	col.position = pos
	col_body.add_child(col)


func _batch(parent: Node3D, label: String, mesh: Mesh, mat: Material, xforms: Array[Transform3D], shadow: bool) -> void:
	if xforms.is_empty():
		return
	var mmi := MultiMeshInstance3D.new()
	mmi.name = label
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.material_override = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	parent.add_child(mmi)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)


func _quad_uv(st: SurfaceTool, tl: Vector3, tr: Vector3, br: Vector3, bl: Vector3, nrm: Vector3, u0: Vector2, u1: Vector2, u2: Vector2, u3: Vector2) -> void:
	st.set_normal(nrm); st.set_uv(u0); st.add_vertex(tl)
	st.set_normal(nrm); st.set_uv(u1); st.add_vertex(tr)
	st.set_normal(nrm); st.set_uv(u2); st.add_vertex(br)
	st.set_normal(nrm); st.set_uv(u0); st.add_vertex(tl)
	st.set_normal(nrm); st.set_uv(u2); st.add_vertex(br)
	st.set_normal(nrm); st.set_uv(u3); st.add_vertex(bl)


func _append_box(st: SurfaceTool, pos: Vector3, sz: Vector3) -> void:
	_append_box_xform(st, Transform3D(Basis(), pos), sz)


func _append_box_xform(st: SurfaceTool, xf: Transform3D, sz: Vector3) -> void:
	var h := sz * 0.5
	var c := [
		xf * Vector3(-h.x, -h.y, -h.z), xf * Vector3(h.x, -h.y, -h.z),
		xf * Vector3(h.x, -h.y, h.z), xf * Vector3(-h.x, -h.y, h.z),
		xf * Vector3(-h.x, h.y, -h.z), xf * Vector3(h.x, h.y, -h.z),
		xf * Vector3(h.x, h.y, h.z), xf * Vector3(-h.x, h.y, h.z),
	]
	for face: Array in [[4, 5, 6, 7], [1, 0, 3, 2], [7, 6, 2, 3], [5, 4, 0, 1], [4, 7, 3, 0], [6, 5, 1, 2]]:
		_tri(st, c[face[0]], c[face[1]], c[face[2]])
		_tri(st, c[face[0]], c[face[2]], c[face[3]])


func _append_cyl(st: SurfaceTool, pos: Vector3, r_bot: float, r_top: float, h: float, segs: int) -> void:
	_append_cyl_xform(st, Transform3D(Basis(), pos), r_bot, r_top, h, segs)


func _append_cyl_xform(st: SurfaceTool, xf: Transform3D, r_bot: float, r_top: float, h: float, segs: int) -> void:
	var hh := h * 0.5
	var tc := xf * Vector3(0.0, hh, 0.0)
	for i in segs:
		var a0 := float(i) / float(segs) * TAU
		var a1 := float(i + 1) / float(segs) * TAU
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var b0 := xf * Vector3(c0 * r_bot, -hh, s0 * r_bot)
		var b1 := xf * Vector3(c1 * r_bot, -hh, s1 * r_bot)
		var t0 := xf * Vector3(c0 * r_top, hh, s0 * r_top)
		var t1 := xf * Vector3(c1 * r_top, hh, s1 * r_top)
		_tri(st, t1, t0, b0)
		_tri(st, t1, b0, b1)
		_tri(st, tc, t0, t1)
