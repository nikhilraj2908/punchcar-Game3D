extends Node
const U:=preload("res://scripts/arena_upgrade.gd")
const P:=preload("res://scripts/cyber_pilot.gd")
var passed:=0
var failed:=0
func check(ok:bool,message:String)->void:
	if ok:
		passed+=1
		print("PASS: ",message)
	else:
		failed+=1
		push_error("FAIL: "+message)

func _ready()->void:
	GameConfig.muted=true
	var expected_pits:=[5,0,0,0,5,0,4,4]
	var expected_collisions:=[65,21,33,17,75,18,55,116]
	var expected_spawns:=[0,116,75,93,0,119,60,56]
	for i in 8:
		GameConfig.arena_index=i
		var a:=load("res://scenes/Arena3D.tscn").instantiate() as Arena3D
		add_child(a)
		await get_tree().process_frame
		var tag:String=GameConfig.ARENAS[i]["name"]
		check(a.pits.size()==expected_pits[i] and a.mystery_boxes.size()==12,tag+": existing hazard and pickup counts preserved")
		check(a.find_children("*","CollisionShape3D",true,false).size()==expected_collisions[i],tag+": collision shape count identical to pilot baseline")
		check(a.open_spawn_points.size()==expected_spawns[i],tag+": existing open spawn grid preserved")
		var seen:Array[Vector3]=[]
		var unique:=true
		for j in 12:
			var sp:Vector3=a.get_random_spawn_transform(seen)["pos"]
			for prev in seen:
				if Vector2(sp.x-prev.x,sp.z-prev.z).length()<7.0: unique=false
			seen.append(sp)
		check(unique,tag+": twelve spaced spawn positions")
		var crate:MeshInstance3D=a.mystery_boxes[0]["cube"]
		check(crate.mesh==U.crate_mesh(i) and crate.mesh.get_surface_count()==5,tag+": detailed mystery crate GLB")
		if i==0:
			check(a.find_child("CyberRecessedArmor",true,false)!=null and P.half_w()==138,tag+": approved Cyber artwork and dimensions unchanged")
		elif i==1:
			check(a.snes_entry!=null and a.snes_entry.find_child("SnesBowl",true,false)!=null,tag+": SNES Battle Course 1 GLB arena loaded")
			check(a.find_child("PremiumArenaScenery",true,false)==null,tag+": no stray rooftop skyscraper scenery")
			var tint_ok:=false
			for k in crate.mesh.get_surface_count():
				var cm:=crate.mesh.surface_get_material(k) as StandardMaterial3D
				if cm!=null and cm.albedo_color.is_equal_approx(U.COLOR[i]):
					tint_ok=true
			check(tint_ok,tag+": arena-specific crate color")
		elif i==6:
			check(a.desert_entry!=null and a.desert_entry.find_child("DesertCompoundBody",true,false)!=null,tag+": Desert scrapyard arena loaded")
			var tint_ok:=false
			for k in crate.mesh.get_surface_count():
				var cm:=crate.mesh.surface_get_material(k) as StandardMaterial3D
				if cm!=null and cm.albedo_color.is_equal_approx(U.COLOR[i]):
					tint_ok=true
			check(tint_ok,tag+": arena-specific crate color")
		elif i==7:
			check(a.desert_new_entry!=null and a.desert_new_entry.find_child("DesertNewBowl",true,false)!=null,tag+": Desert New GLB arena loaded")
			var tint_ok:=false
			for k in crate.mesh.get_surface_count():
				var cm:=crate.mesh.surface_get_material(k) as StandardMaterial3D
				if cm!=null and cm.albedo_color.is_equal_approx(U.COLOR[i]):
					tint_ok=true
			check(tint_ok,tag+": arena-specific crate color")
		else:
			var root:=a.find_child("PremiumArenaScenery",true,false)
			var stage:=root.get_child(0) as MultiMeshInstance3D if root!=null and root.get_child_count()>0 else null
			check(stage!=null and stage.multimesh.mesh!=null and stage.multimesh.instance_count>=16,tag+": new batched GLB scenery")
			check(root!=null and root.find_children("*","CollisionShape3D",true,false).is_empty(),tag+": decorative scenery creates no collisions")
			var tint_ok:=false
			for k in crate.mesh.get_surface_count():
				var cm:=crate.mesh.surface_get_material(k) as StandardMaterial3D
				if cm!=null and cm.albedo_color.is_equal_approx(U.COLOR[i]):
					tint_ok=true
			check(tint_ok,tag+": arena-specific crate color")
			if i==4:
				var floor_mat:ShaderMaterial=a.geometry_root.get_node("TexturedArenaFloor").material_override
				check(floor_mat.get_shader_parameter("premium_surface") and floor_mat.get_shader_parameter("detail_normal")!=null,tag+": new PBR floor maps installed")
				check(a.find_child("PremiumPerimeterPanels",true,false)!=null,tag+": detailed wall panels")
			else:
				var imp:Node3D=a.antarctica_entry if i==2 else (a.volcano_entry if i==3 else a.skate_entry)
				var styled:=0
				for m in imp.find_children("*","MeshInstance3D",true,false):
					if m.mesh==null:continue
					for j in m.mesh.get_surface_count():
						var shader_mat:=m.get_active_material(j) as ShaderMaterial
						if shader_mat!=null and shader_mat.get_shader_parameter("detail_normal")!=null:styled+=1
				check(styled>0,tag+": existing authored track received new detail maps")
		a.queue_free()
		await get_tree().process_frame
	# Each remaining theme reaches a real match with the local kart, camera, HUD, and ground contact.
	for i in range(1,8):
		GameConfig.arena_index=i
		GameConfig.bot_count=0
		GameConfig.select_fleet(0)
		GameConfig.camera_style=GameConfig.CameraStyle.SMASH_3D
		var match_node:Node=load("res://scenes/Match3D.tscn").instantiate()
		add_child(match_node)
		await get_tree().process_frame
		await get_tree().physics_frame
		await get_tree().process_frame
		var tag:String=GameConfig.ARENAS[i]["name"]
		var kart:Kart3D=match_node.player_kart
		check(is_instance_valid(kart) and is_instance_valid(match_node.camera) and is_instance_valid(match_node.hud),tag+": real match starts with local kart, camera and HUD")
		check(is_instance_valid(kart._ground_contact) and match_node.hud._punch_center.x>1100,tag+": shared contact shadow and compact HUD")
		match_node.queue_free()
		await get_tree().process_frame
	print("ARENA UPGRADE TEST COMPLETE: ",passed," passes, ",failed," failures")
	get_tree().quit(0 if failed==0 else 1)
