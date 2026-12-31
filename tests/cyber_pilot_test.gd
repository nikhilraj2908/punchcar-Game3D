extends Node
const P := preload("res://scripts/cyber_pilot.gd")
var checks := 0
var failures := 0
func check(ok: bool, msg: String) -> void:
	checks+=1
	if ok: print("PASS: ",msg)
	else:
		failures+=1
		push_error("FAIL: "+msg)
func named_mat(root: Node, key: String) -> StandardMaterial3D:
	for ch in root.find_children("*","MeshInstance3D",true,false):
		var mi := ch as MeshInstance3D
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				var base := mi.mesh.surface_get_material(i)
				if base != null and base.resource_name == key:
					return mi.get_active_material(i) as StandardMaterial3D
	return null
func _ready() -> void:
	GameConfig.muted=true
	GameConfig.arena_index=0
	var a := load("res://scenes/Arena3D.tscn").instantiate() as Arena3D
	add_child(a)
	check(P.half_w()==138 and P.half_h()==100,"Cyber playable bounds are 276 x 200")
	var mat := a.geometry_root.get_node("TexturedArenaFloor").material_override as ShaderMaterial
	check(mat.get_shader_parameter("polished_cyber") and mat.get_shader_parameter("cyber_normal")==P.FLOOR_NORMAL,"PBR floor uses new normal and roughness maps")
	check(a.get_node("ArenaVisuals").has_node("CyberRecessedArmor"),"new batched stadium architecture installed")
	check(a.pits.size()==5 and a.mystery_boxes.size()==12,"five hazards and 12 mystery pickups retained")
	var corner: Vector2 = mat.get_shader_parameter("corner_center")
	var p: Vector3 = a.pits[4]["pos"]
	check(is_equal_approx(absf(p.x),corner.x) and is_equal_approx(absf(p.z),corner.y),"floor openings and hazard positions agree")
	var crate: MeshInstance3D = a.mystery_boxes[0]["cube"]
	check(crate.mesh==P.gift_mesh() and crate.mesh.get_surface_count()==2,"pickup uses colorful Neon Turbo Cube mesh")
	var fixed: Array[Vector3] = []
	var valid := true
	for i in 12:
		var sp: Vector3 = a.get_random_spawn_transform(fixed)["pos"]
		valid = valid and absf(sp.x)<P.half_w()-10 and absf(sp.z)<P.half_h()-10
		for previous in fixed:
			valid = valid and sp.distance_to(previous)>=8
		fixed.append(sp)
	check(valid,"12 cars obtain spaced positions inside compact arena")
	for box in a.mystery_boxes:
		var b: Vector3 = box["pos"]
		valid = valid and absf(b.x)<P.half_w() and absf(b.z)<P.half_h()
	check(valid,"all pickups inside compact arena")
	a.queue_free()
	await get_tree().process_frame
	GameConfig.select_fleet(0)
	GameConfig.bot_count=0
	var match_node: Node = load("res://scenes/Match3D.tscn").instantiate()
	add_child(match_node)
	await get_tree().process_frame
	var k: Kart3D = match_node.player_kart
	check(k.body_idx==1,"Cyber Raptor selected")
	var paint := named_mat(k,"PaintPrimary")
	check(paint!=null and paint.normal_enabled and paint.normal_texture!=null and paint.roughness_texture!=null,"pilot body retains PBR maps after paint override")
	var glove := named_mat(k._glove_mesh,"GlovePaint")
	check(glove!=null and glove.normal_enabled and glove.normal_texture!=null,"pilot glove retains leather maps after customization")
	check(is_instance_valid(k._ground_contact),"contact shadow plane installed")
	check(k._wheel_meshes.size()==4,"four separate spinning wheels retained")
	check(match_node.hud._punch_center.x > 1100,"compact Cyber HUD layout active")
	match_node.queue_free()
	await get_tree().process_frame
	GameConfig.arena_index=1
	check(P.half_w()==175 and P.half_h()==120,"legacy arena bounds unchanged")
	var legacy := load("res://scenes/Kart3D.tscn").instantiate() as Kart3D
	add_child(legacy)
	legacy.setup_kart("TEST",true,0,0,0,0,0,0)
	var legacy_mat := named_mat(legacy,"PaintPrimary")
	check(legacy_mat!=null and legacy_mat.normal_texture==null,"other existing chassis geometry unchanged")
	legacy.queue_free()
	print("PILOT TEST COMPLETE: ",checks," checks, ",failures," failures")
	get_tree().quit(0 if failures==0 else 1)
