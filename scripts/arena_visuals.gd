extends Node3D
## Real-time visual-only stage dressing. No colliders are created here.
const FLOOR_SHADER := preload("res://assets/gameplay/arena/arena_floor.gdshader")
const CORE_SHADER := preload("res://assets/gameplay/arena/plasma_core.gdshader")
const SURFACES := [
	preload("res://assets/gameplay/arena/floor_cyber.png"),
	preload("res://assets/gameplay/arena/floor_rooftop.png"),
	preload("res://assets/gameplay/arena/floor_glacier.png"),
	preload("res://assets/gameplay/arena/floor_volcano.png"),
	preload("res://assets/gameplay/arena/floor_skydeck.svg"),
]
const PILOT := preload("res://scripts/cyber_pilot.gd")
const UPGRADE := preload("res://scripts/arena_upgrade.gd")
var W := 175.0
var H := 120.0
var accent := Color("#25e9ff")
var amber := Color("#ff9e34")
var metal: StandardMaterial3D
var armor: StandardMaterial3D
var neon: StandardMaterial3D
var warning: StandardMaterial3D
var rng := RandomNumberGenerator.new()

static func sky_road_decal_texture() -> ImageTexture:
	if _sky_road_decal_tex != null:
		return _sky_road_decal_tex
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="256" viewBox="0 0 1024 256">'
	svg += '<g transform="translate(86, 28) skewX(-14)" fill="#ffffff" fill-rule="evenodd">'
	svg += '<path d="M0,0 H96 C128,0 144,18 144,58 C144,98 128,118 96,118 H40 V200 H0 Z M40,34 H88 C102,34 106,42 106,58 C106,76 102,84 88,84 H40 Z"/>'
	svg += '<path d="M180,0 H220 V142 C220,158 228,166 252,166 C276,166 284,158 284,142 V0 H324 V142 C324,184 298,204 252,204 C206,204 180,184 180,142 Z"/>'
	svg += '<path d="M364,0 H408 L474,126 V0 H514 V200 H470 L404,74 V200 H364 Z"/>'
	svg += '<path d="M696,52 L658,66 C654,42 642,34 624,34 C600,34 592,50 592,100 C592,150 600,166 624,166 C644,166 655,156 659,134 L697,148 C688,188 664,204 624,204 C576,204 552,174 552,100 C552,26 576,-4 624,-4 C664,-4 688,14 696,52 Z"/>'
	svg += '<path d="M736,0 H776 V80 H842 V0 H882 V200 H842 V116 H776 V200 H736 Z"/>'
	svg += '</g></svg>'
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	img.generate_mipmaps()
	_sky_road_decal_tex = ImageTexture.create_from_image(img)
	return _sky_road_decal_tex


static var _sky_road_decal_tex: ImageTexture = null


static func floor_material(index: int) -> ShaderMaterial:
	var idx := clampi(index, 0, SURFACES.size()-1)
	var m := ShaderMaterial.new()
	if idx == 4:
		m.shader = preload("res://assets/gameplay/arena/sky_road.gdshader")
		UPGRADE.set_floor(m,4)
		m.set_shader_parameter("road_decal", sky_road_decal_texture())
		m.set_shader_parameter("has_road_decal", true)
		return m
	m.shader = FLOOR_SHADER
	m.set_shader_parameter("surface_texture", SURFACES[idx])
	m.set_shader_parameter("tile_size", [32.0, 36.0, 50.0, 45.0, 24.0][idx])
	m.set_shader_parameter("surface_metallic", [0.42, 0.13, 0.08, 0.05, 0.0][idx])
	m.set_shader_parameter("surface_roughness", [0.55, 0.82, 0.32, 0.91, 0.82][idx])
	if idx == 0:
		m.set_shader_parameter("polished_cyber",true)
		m.set_shader_parameter("cyber_color",PILOT.FLOOR_COLOR)
		m.set_shader_parameter("cyber_normal",PILOT.FLOOR_NORMAL)
		m.set_shader_parameter("cyber_rough",PILOT.FLOOR_ROUGH)
		m.set_shader_parameter("corner_center",Vector2(92.0*PILOT.CYBER_W/175.0,60.0*PILOT.CYBER_H/120.0))
	elif idx==1:
		UPGRADE.set_floor(m,1)
	return m

static func material(c: Color, metallic: float = 0.0, roughness: float = 0.6, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m

static func _disable_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_disable_shadows(c)

static func box(parent: Node3D, label: String, loc: Vector3, dims: Vector3, mat: Material, yaw: float = 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var mesh := BoxMesh.new()
	mesh.size = dims
	n.mesh = mesh
	n.material_override = mat
	n.position = loc
	n.rotation.y = yaw
	parent.add_child(n)
	return n

static func cylinder(parent: Node3D, label: String, loc: Vector3, bottom: float, top: float, height: float, sides: int, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	n.mesh = mesh
	n.material_override = mat
	n.position = loc
	parent.add_child(n)
	return n

static func ring(parent: Node3D, label: String, radius: float, width: float, y: float, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - width * 0.5
	mesh.outer_radius = radius + width * 0.5
	mesh.rings = 48
	mesh.ring_segments = 10
	n.mesh = mesh
	n.position.y = y
	n.material_override = mat
	parent.add_child(n)
	return n

static func batch(parent: Node3D, label: String, dims: Vector3, mat: Material, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var n := MultiMeshInstance3D.new()
	n.name = label
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var mesh := BoxMesh.new()
	mesh.size = dims
	mesh.material = mat
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
	n.multimesh = multi
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)

func build(index: int) -> void:
	name = "ArenaVisuals"
	W = PILOT.half_w()
	H = PILOT.half_h()
	rng.seed = 91273 + index
	accent = GameConfig.ARENAS[index]["accent"]
	metal = material(Color("#16212c"), 0.55, 0.5)
	armor = material(Color("#384957"), 0.65, 0.4)
	neon = material(accent, 0.25, 0.3, 0.95 if index==1 else 1.8)
	warning = material(amber, 0.15, 0.4, 1.3)
	if index == 4:
		metal = material(Color("#bad4ea"))
		armor = material(Color("#0f65ab"))
		neon = material(accent, 0.1, 0.35, 0.6)
		warning = material(Color("#ff8508"), 0.1, 0.4, 0.4)
	_build_perimeter()
	match index:
		0:
			_stadium()
			_cyber_polish()
		1:
			_rooftop()
			_upgraded_perimeter(1)
			UPGRADE.scenery(self,1)
		2: _glacier()
		3: _volcano()
		4:
			_sky_deck()
			_upgraded_perimeter(4)
			UPGRADE.scenery(self,4)
			for child_n in find_children("*", "GeometryInstance3D", true, false):
				if child_n.name != "ArmoredWallPanels":
					(child_n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			return
	_floodlights()
	for child_n in find_children("*", "GeometryInstance3D", true, false):
		if child_n.name != "ArmoredWallPanels":
			(child_n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_perimeter() -> void:
	var panels: Array[Transform3D] = []
	var rails: Array[Transform3D] = []
	var hazard: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	for side in 4:
		var along_x := side < 2
		var sign_dir := -1.0 if side % 2 == 0 else 1.0
		var extent := W if along_x else H
		var yaw := 0.0 if along_x else PI * 0.5
		var basis := Basis(Vector3.UP, yaw)
		var count := int(extent * 2.0 / 12.0)
		for i in count:
			var u := -extent + (i + 0.5) * extent * 2.0 / count
			var p := Vector3(u, 4.3, sign_dir * (H + 0.7)) if along_x else Vector3(sign_dir * (W + 0.7), 4.3, u)
			panels.append(Transform3D(basis, p))
			posts.append(Transform3D(basis, p + Vector3(0, 0.3, 0) + basis.x * 5.6))
			rails.append(Transform3D(basis, Vector3(p.x, 7.2, p.z)))
			hazard.append(Transform3D(basis, Vector3(p.x, 1.1, p.z)))
	batch(self, "ArmoredWallPanels", Vector3(10.8, 5.0, 1.8), armor, panels)
	batch(self, "ArmoredWallRibs", Vector3(1.0, 8.6, 2.1), metal, posts)
	batch(self, "PerimeterNeon", Vector3(9.8, 0.5, 1.95), neon, rails)
	batch(self, "HazardLightSegments", Vector3(4.3, 0.44, 2.0), warning, hazard)
	if GameConfig.arena_index == 4:
		return
	# Four apron strips leave the recessed pits unobstructed.
	for s in [-1.0, 1.0]:
		box(self, "OuterApron", Vector3(0,-1.5,s*(H+180)), Vector3(900, 2, 350), metal)
		box(self, "OuterApron", Vector3(s*(W+135),-1.5,0), Vector3(260,2,H*2+10), metal)


func _upgraded_perimeter(index: int) -> void:
	var mesh := PILOT.wall_mesh().duplicate() as ArrayMesh
	var tint := Color("#db5aa4") if index==1 else Color("#178cd2")
	for i in mesh.get_surface_count():
		var original := mesh.surface_get_material(i) as StandardMaterial3D
		if original==null: continue
		var m:=original.duplicate() as StandardMaterial3D
		match String(original.resource_name):
			"WallGlow":
				m.albedo_color=tint
				m.emission=tint
				m.emission_energy_multiplier=.9 if index==1 else .48
			"WallAmber":
				m.albedo_color=Color("#ed943d") if index==1 else Color("#fa8730")
				m.emission_energy_multiplier=.6
			"Armor":
				m.albedo_color=Color("#8b99a8") if index==4 else Color("#465066")
			"Dark":
				m.albedo_color=Color("#314d68") if index==4 else Color("#222838")
		mesh.surface_set_material(i,m)
	var transforms:Array[Transform3D]=[]
	var edge_stripes:Array[Transform3D]=[]
	for side in 4:
		var along:=side<2
		var sign_dir:float=-1.0 if side%2==0 else 1.0
		var extent:=W if along else H
		var half:=H if along else W
		var count:=int(extent*2.0/17.0)
		var rot:float=0.0 if side==1 else (PI if side==0 else (-PI/2.0 if side==2 else PI/2.0))
		for j in count:
			var u:float=-extent+(j+.5)*extent*2.0/count
			var p:=Vector3(u,4.35,sign_dir*(half+.35)) if along else Vector3(sign_dir*(half+.35),4.35,u)
			transforms.append(Transform3D(Basis(Vector3.UP,rot),p))
			if j%2==0:
				var q:=Vector3(u,.055,sign_dir*(half-5.9)) if along else Vector3(sign_dir*(half-5.9),.055,u)
				edge_stripes.append(Transform3D(Basis(Vector3.UP,0.0 if along else PI/2.0),q))
	UPGRADE.batch_mesh(self,"PremiumPerimeterPanels",mesh,transforms)
	batch(self,"PremiumCurbStripes",Vector3(6.0,.03,1.4),material(Color("#f5b04a") if index==1 else Color("#e98728"),.05,.75),edge_stripes)

func _stadium() -> void:
	var seat_mat := material(Color("#25374d"), 0.25, 0.64)
	var seats: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	for side in 4:
		var along_x := side < 2
		var s := -1.0 if side % 2 == 0 else 1.0
		var extent := W if along_x else H
		var half := H if along_x else W
		var yaw := 0.0 if along_x else PI / 2.0
		for tier in 6:
			var depth := half + 13.0 + tier * 7.0
			var y := 3.0 + tier * 4.1
			var pos := Vector3(0,y,s*depth) if along_x else Vector3(s*depth,y,0)
			box(self, "StadiumTerrace", pos, Vector3(extent * 2.0, 4.0, 7.5), metal, yaw)
			box(self, "TerraceLight", pos + Vector3(0,2.2,0), Vector3(extent*2.0,0.35,0.5), neon, yaw)
			for j in int(extent / 3.5):
				var u := -extent + 4.0 + j*7.0
				var p := Vector3(u,y+3,s*depth) if along_x else Vector3(s*depth,y+3,u)
				seats.append(Transform3D(Basis(Vector3.UP,yaw), p))
				if j % 3 == 0:
					lamps.append(Transform3D(Basis(),p+Vector3(0,1.3,0)))
	batch(self, "StadiumSeatBlocks", Vector3(4.5, 2.0, 3.4), seat_mat, seats)
	batch(self, "CrowdLights", Vector3(0.7, 0.7, 0.7), warning, lamps)
	# Large, physical electronic display beyond the far wall.
	box(self, "JumbotronHousing", Vector3(0,35,-H-44), Vector3(68, 28, 5), armor)
	box(self, "JumbotronDisplay", Vector3(0,35,-H-40.8), Vector3(63, 23, 0.8), metal)
	for i in 3:
		var bar := box(self, "JumbotronSlash", Vector3(-13+13*i,35,-H-40.15), Vector3(8,16,0.55), neon)
		bar.rotation.z = -0.36

func _cyber_polish() -> void:
	var deep := material(Color("#1b2935"),0.55,0.52)
	var steel := material(Color("#526679"),0.66,0.40)
	var gold := material(Color("#c17c23"),0.25,0.53)
	var cool := material(Color("#44d6f4"),0.18,0.46,1.10)
	var warm := material(Color("#ff9a40"),0.10,0.49,1.0)
	var transforms: Array[Transform3D] = []
	var large_panels: Array[Transform3D] = []
	var edge_segments: Array[Transform3D] = []
	var seams: Array[Transform3D] = []
	for side in 4:
		var along := side < 2
		var sign_dir := -1.0 if side%2==0 else 1.0
		var extent := W if along else H
		var half := H if along else W
		var yaw := 0.0 if along else PI/2.0
		var b := Basis(Vector3.UP,yaw)
		var count := int(extent*2.0/17.0)
		for j in count:
			var u := -extent+(j+0.5)*extent*2.0/count
			var p := Vector3(u,4.35,sign_dir*(half+0.35)) if along else Vector3(sign_dir*(half+0.35),4.35,u)
			var wall_yaw := PI if side==0 else (0.0 if side==1 else (-PI/2.0 if side==2 else PI/2.0))
			transforms.append(Transform3D(Basis(Vector3.UP,wall_yaw),p))
			large_panels.append(Transform3D(b,p+Vector3(0,2.0,0)))
			edge_segments.append(Transform3D(b,p+Vector3(0,4.3,0)))
			# restrained painted hazard hatching, just inside the perimeter.
			var floor_p := Vector3(u,0.035,sign_dir*(half-5.2)) if along else Vector3(sign_dir*(half-5.2),0.035,u)
			for k in 3:
				seams.append(Transform3D(Basis(Vector3.UP,yaw+0.48),floor_p+b.x*(k-1)*2.2))
		# elevated exterior canopy creates a readable arena silhouette.
		var roof_p := Vector3(0,28,sign_dir*(half+38)) if along else Vector3(sign_dir*(half+38),28,0)
		box(self,"CyberTerraceRoof",roof_p,Vector3(extent*2,1.1,6),deep,yaw)
		box(self,"CanopyLight",roof_p+Vector3(0,-.7,0),Vector3(extent*1.85,.22,.35),cool,yaw)
		for j in 4:
			var u := (-.80+j*.53)*extent
			var p := Vector3(u,13,sign_dir*(half+44)) if along else Vector3(sign_dir*(half+44),13,u)
			box(self,"CyberButtress",p,Vector3(4.2,26,5.3),steel,yaw)
			box(self,"PillarAmber",p+Vector3(0,2,0),Vector3(.42,10,5.42),warm,yaw)
	var wall_inst := MultiMeshInstance3D.new()
	wall_inst.name = "CyberRecessedArmor"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = PILOT.wall_mesh()
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
	wall_inst.multimesh = mm
	wall_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(wall_inst)
	batch(self,"CyberArmorUpper",Vector3(8.7,.8,1.3),steel,large_panels)
	batch(self,"CyberRailSegments",Vector3(8.5,.16,1.42),cool,edge_segments)
	batch(self,"CyberFloorHatches",Vector3(.65,.025,2.6),gold,seams)
	# Jumbotron housing has a separate brand display instead of a flat wall of neon.
	var screen := Label3D.new()
	screen.text = "CYBER COLOSSEUM"
	screen.font_size = 80
	screen.pixel_size = .13
	screen.modulate = Color("#88e4fa")
	screen.position = Vector3(0,43,-H-39.85)
	add_child(screen)
	# Top-down player reads quadrant landmarks without adding collision blockers.
	var lanes: Array[Transform3D] = []
	for side in [-1.0,1.0]:
		for j in 7:
			var z := -64.0+j*21.0
			# remain away from all five pit rims and existing pickup centerline.
			lanes.append(Transform3D(Basis(),Vector3(side*101.0,.027,z)))
	batch(self,"CyberLaneMarkers",Vector3(.32,.025,5.3),gold,lanes)

func _rooftop() -> void:
	var windows: Array[Transform3D] = []
	var pink_windows: Array[Transform3D] = []
	for side in 4:
		var along_x := side < 2
		var s := -1.0 if side % 2 == 0 else 1.0
		for i in 10:
			var u := (i - 4.5)*43.0
			var d := (H if along_x else W) + rng.randf_range(55,120)
			var h := rng.randf_range(32,97)
			var p := Vector3(u,h*0.15,s*d) if along_x else Vector3(s*d,h*0.15,u)
			var yaw := 0.0 if along_x else PI/2
			box(self, "CityTower", p, Vector3(31,h,32), metal,yaw)
			box(self, "RoofCrown", p+Vector3(0,h*0.5,0),Vector3(34,3,35),armor,yaw)
			var b := Basis(Vector3.UP,yaw)
			for row in int(h/8):
				for col in 4:
					if rng.randf() < 0.22: continue
					var face := Vector3(0,0,-s*16.2) if along_x else Vector3(-s*16.2,0,0)
					var wp := p + face + b.x * (-10.5+7*col) + Vector3(0,-h*0.5+5+row*8,0)
					var t := Transform3D(b,wp)
					if (row+col)%5==0: pink_windows.append(t)
					else: windows.append(t)
	batch(self, "TowerWindowLights", Vector3(4.0,3.0,0.4), material(Color("#70d9ff"),0,0.5,1.0), windows)
	batch(self, "TowerMagentaLights", Vector3(4.0,3.0,0.4), neon, pink_windows)

func _glacier() -> void:
	var ice := material(Color("#61b2cf"),0.1,0.3)
	var pale := material(Color("#c7ecfa"),0.0,0.35)
	for side in 4:
		var along_x := side < 2
		var s := -1.0 if side%2==0 else 1.0
		for i in 14:
			var u := (i-6.5)*31.0
			var depth := (H if along_x else W)+rng.randf_range(38,100)
			var height := rng.randf_range(23,71)
			var p := Vector3(u,height*0.32,s*depth) if along_x else Vector3(s*depth,height*0.32,u)
			var shard := cylinder(self,"GlacierCrystal",p,rng.randf_range(12,22),rng.randf_range(0.5,5),height,5,ice if i%3!=0 else pale)
			shard.rotation.z = rng.randf_range(-0.19,0.19)
			shard.rotation.y = rng.randf_range(0,TAU)
			cylinder(self,"IceShelf",Vector3(p.x,0,p.z),27,20,9,6,pale)

func _volcano() -> void:
	var basalt := material(Color("#29252a"),0.1,0.94)
	var crust := material(Color("#5c322d"),0.06,0.9)
	var lava := material(Color("#ff4f10"),0.0,0.8,1.6)
	for i in 16:
		var angle := TAU*i/16.0
		var p := Vector3(cos(angle)*265,0,sin(angle)*220)
		var ht := rng.randf_range(21,70)
		cylinder(self,"BasaltCrag",p+Vector3(0,ht*0.25,0),rng.randf_range(18,31),rng.randf_range(2,12),ht,5,basalt if i%2==0 else crust)
		box(self,"LavaFissure",p+Vector3(0,-0.3,0),Vector3(5,0.3,55),lava,angle)
	cylinder(self,"DistantVolcano", Vector3(-100,37,-300), 85, 22, 110, 12, basalt)
	cylinder(self,"CalderaGlow", Vector3(-100,92,-300), 22, 22, 1.0, 24, lava)

func _floodlights() -> void:
	var lamp := material(Color("#d1f7ff"),0,0.25,2.7)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			var p := Vector3(x*(W+17),0,z*(H+17))
			box(self,"LightTowerBase",p+Vector3(0,2,0),Vector3(10,4,10),armor)
			box(self,"FloodlightTower",p+Vector3(0,23,0),Vector3(3.2,44,3.2),metal)
			var head := box(self,"FloodlightBank",p+Vector3(0,46,0),Vector3(15,7,2.8),armor)
			head.look_at(Vector3(0,8,0))
			for row in 2:
				for col in 5:
					box(head,"Lamp",Vector3(-5.5+col*2.75,-1.55+row*3.1,-1.55),Vector3(2.35,2.55,0.55),lamp).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			box(self,"LightTowerBase",p+Vector3(0,2,0),Vector3(10,4,10),armor).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if false else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func dress_pit(area: Node3D, disc: MeshInstance3D, radius: float) -> void:
	var dark := material(Color("#111923"),0.65,0.5)
	var hot := material(Color("#ffae43"),0.2,0.42,1.6)
	var core := ShaderMaterial.new()
	core.shader = CORE_SHADER
	disc.name = "RecessedPlasmaCore"
	disc.position.y = -4.5
	disc.material_override = core
	var wall := cylinder(area,"RecessedShaft",Vector3(0,-2.2,0),radius-0.57,radius-0.57,4.4,48,dark)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(wall.mesh as CylinderMesh).cap_top = false
	(wall.mesh as CylinderMesh).cap_bottom = false
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring(area,"RimArmor",radius+1.0,1.1,0.13,dark).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring(area,"InnerRimLight",radius-0.3,0.33,-0.15,hot).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ribs: Array[Transform3D] = []
	for i in 24:
		var a := TAU*i/24.0
		ribs.append(Transform3D(Basis(Vector3.UP,a),Vector3(sin(a)*(radius-0.63),-2.05,cos(a)*(radius-0.63))))
	batch(area,"ShaftWarningLights",Vector3(0.38,3.8,0.22),hot,ribs)

static func dress_bridge(root: Node3D) -> void:
	var edge := material(Color("#20deff"),0.25,0.38,1.6)
	var shell := material(Color("#334653"),0.65,0.48)
	var warm := material(Color("#ff9d36"),0.15,0.4,1.4)
	if GameConfig.arena_index == 4:
		var paint := material(Color("#ff7907"))
		for direction in [-1,1]:
			var ramp := Node3D.new()
			root.add_child(ramp)
			ramp.position = Vector3(0,3.79,50*direction)
			ramp.rotation = Vector3(atan2(7.4,24),0 if direction>0 else PI,0)
			for side in [-1,1]:
				box(ramp,"GuideLight",Vector3(side*10.9,.03,0),Vector3(.54,.16,25.1),edge).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for n in 3:
					box(ramp,"Arrow",Vector3(side*3.4,.04,4*n-5),Vector3(7.8,.065,1.35),paint,-side*.46).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				box(root,"DeckPaint",Vector3(side*10.2,7.44,0),Vector3(.72,.07,76),paint).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if PILOT.enabled():
		var dark := material(Color("#253447"),.55,.50)
		var warm_dull := material(Color("#d49340"),.30,.52)
		for x in [-1.0,1.0]:
			for j in 12:
				var rib := box(root,"TrussBrace",Vector3(x*11.36,6.12,-34+j*6.2),Vector3(.32,.65,4.1),dark)
				rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				rib.rotation.x = .16 if j%2==0 else -.16
			box(root,"BridgeWheelEdge",Vector3(x*10.35,7.43,0),Vector3(.32,.07,75),warm_dull).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-1.0,1.0]:
		box(root,"BridgeSideArmor",Vector3(x*11.35,6.75,0),Vector3(0.4,1.0,76),shell).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		box(root,"BridgeCyanEdge",Vector3(x*11.4,7.02,0),Vector3(0.46,0.28,76),edge).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in 10:
			box(root,"BridgeAmberMarker",Vector3(x*11.45,6.48,-34+7.55*j),Vector3(0.45,0.28,2.8),warm).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for z in [-31.0,31.0]:
			box(root,"BridgePierFoot",Vector3(x*10.2,0.22,z),Vector3(3.3,0.44,3.3),shell).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _oval(parent: Node3D, pos: Vector3, radii: Vector3, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 20
	mesh.rings = 10
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.position = pos
	item.scale = radii * 2.0
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)

func _sky_deck() -> void:
	var white := material(Color("#f7fcff"))
	var orange := material(Color("#ff7509"))
	var panes := ShaderMaterial.new()
	panes.shader = preload("res://assets/gameplay/arena/sky_glass.gdshader")
	var curved := panes.duplicate() as ShaderMaterial
	curved.set_shader_parameter("panes",38.0)
	var bands: Array[Transform3D] = []
	var fins: Array[Transform3D] = []
	var plants: Array[Transform3D] = []
	var far_towers: Array[Transform3D] = []
	var canopy_leaves := material(Color("#78bb32"))
	for i in 68:
		var a := TAU*i/68.0
		var pos := Vector3(312*cos(a),0,260*sin(a))
		if i%2:
			pos *= 1.56
		var h := rng.randf_range(14,82) + (54 if i%9==0 else 0)
		if absf(cos(a))<.24 or absf(sin(a))<.17:
			h = rng.randf_range(-17,-6)
		var w := rng.randf_range(24,46)
		if i%7 == 0:
			cylinder(self,"PanoramaTower",pos+Vector3.UP*(h-92)*.5,w*.52,w*.52,h+92,28,curved).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for level in 5:
				cylinder(self,"SkyTerrace",pos+Vector3.UP*(h-20*level),w*.54,w*.54,1.7,28,white).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			for level in range(-4,2):
				var size := Vector3(w+1,1.35,w+1)
				bands.append(Transform3D(Basis.from_scale(size),pos+Vector3.UP*(h+level*16-16)))
			for x in [-1,1]:
				for z in [-1,1]:
					fins.append(Transform3D(Basis.from_scale(Vector3(1.3,h+92,1.3)),pos+Vector3(x*w*.495,(h-92)*.5,z*w*.495)))
			far_towers.append(Transform3D(Basis.from_scale(Vector3(w,h+92,w)),pos+Vector3.UP*(h-92)*.5))
		for j in 3:
			plants.append(Transform3D(Basis.from_scale(Vector3(w*.17,4,w*.49)),pos+Vector3((j-1)*w*.225,h+2,0)))
		if i%5 == 2:
			# Planted terraces sit on the inner roof edge facing the arena.
			var planter := Node3D.new()
			add_child(planter)
			planter.position = pos+Vector3.UP*(h+1)
			planter.rotation.y = -atan2(pos.z,pos.x)
			box(planter,"Planter",Vector3(-w*.34,0,0),Vector3(5,2,w*.63),white).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for k in 4:
				var tree := cylinder(planter,"Canopy",Vector3(-w*.34,4,(k-1.5)*w*.15),3.6,1.7,rng.randf_range(5,8),7,canopy_leaves)
				tree.rotation.y = k*.45
				tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i%9==0:
			for t in 3:
				box(self,"Crown",pos+Vector3.UP*(h+7+t*12),Vector3(w*(.74-.18*t),13,w*(.74-.18*t)),panes).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cylinder(self,"Spire",pos+Vector3.UP*(h+49),1.5,.12,25,8,white).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch(self,"CurtainWalls",Vector3.ONE,panes,far_towers)
	batch(self,"SkylineBands",Vector3.ONE,white,bands)
	batch(self,"FacadeFins",Vector3.ONE,metal,fins)
	batch(self,"MechanicalRoof",Vector3.ONE,metal,plants)
	# Keep view corridors through to the coastal panorama.
	var foliage := material(Color("#77b629"))
	var palm := material(Color("#13a168"))
	var soil := material(Color("#334f46"))
	var bush_sph := SphereMesh.new(); bush_sph.radial_segments = 14; bush_sph.rings = 7
	var frond_cyl := CylinderMesh.new(); frond_cyl.top_radius = 0.04; frond_cyl.bottom_radius = 0.97; frond_cyl.height = 5.4; frond_cyl.radial_segments = 5
	var bush_f: Array[Transform3D] = []; var bush_p: Array[Transform3D] = []
	var frond_f: Array[Transform3D] = []; var frond_p: Array[Transform3D] = []
	for sx in [-1,1]:
		for sz in [-1,1]:
			var base := Vector3(160*sx,8.8,125*sz)
			box(self,"Terrace",base-Vector3.UP*5,Vector3(26,10,9),white).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			box(self,"Soil",base,Vector3(24,.6,8),soil).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for n in 7:
				var bf := Transform3D(Basis.from_scale(Vector3(5.4,4.6,5.2)), base+Vector3(3*n-9,1,0))
				if n%2: bush_p.append(bf)
				else: bush_f.append(bf)
			for n in [-1,1]:
				var stem := base+Vector3(7*n,0,0)
				cylinder(self,"Palm",stem+Vector3.UP*4,.46,.29,8,8,soil).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for leaf in 7:
					var a := TAU*leaf/7.0
					var fb := Basis.from_euler(Vector3(0,-a,-1.74))
					var fx := Transform3D(fb, stem+Vector3(cos(a)*2.1,7.7,sin(a)*2.1))
					if leaf%2: frond_p.append(fx)
					else: frond_f.append(fx)
	UPGRADE.batch_mesh(self,"PalmBushesA",bush_sph,bush_f); UPGRADE.batch_mesh(self,"PalmBushesB",bush_sph,bush_p)
	var b_m1 := get_node("PalmBushesA") as MultiMeshInstance3D; if b_m1: b_m1.material_override = foliage
	var b_m2 := get_node("PalmBushesB") as MultiMeshInstance3D; if b_m2: b_m2.material_override = palm
	UPGRADE.batch_mesh(self,"PalmFrondsA",frond_cyl,frond_f); UPGRADE.batch_mesh(self,"PalmFrondsB",frond_cyl,frond_p)
	var f_m1 := get_node("PalmFrondsA") as MultiMeshInstance3D; if f_m1: f_m1.material_override = foliage
	var f_m2 := get_node("PalmFrondsB") as MultiMeshInstance3D; if f_m2: f_m2.material_override = palm
	var crane_braces: Array[Transform3D] = []
	var crane_jibs: Array[Transform3D] = []
	for side in [-1.0,1.0]:
		var crane := Node3D.new()
		add_child(crane)
		crane.position = Vector3(107*side,0,-195*side)
		crane.rotation.y = PI if side < 0 else 0.0
		var cr_b := Basis(Vector3.UP, crane.rotation.y)
		for x in [-3,3]:
			box(crane,"Mast",Vector3(x,0,0),Vector3(1.4,164,3),orange)
		for j in 14:
			var lp := Vector3(0,j*6,0)
			crane_braces.append(Transform3D(cr_b * Basis(Vector3.FORWARD, PI/4 if j%2 else -PI/4), crane.position + cr_b * lp))
		box(crane,"Jib",Vector3(-23,69,0),Vector3(94,4,5),orange)
		for n in 22:
			var jp := Vector3(-68+n*4.2,73,0)
			crane_jibs.append(Transform3D(cr_b * Basis(Vector3.FORWARD, PI/4 if n%2 else -PI/4), crane.position + cr_b * jp))
		box(crane,"UpperRail",Vector3(-23,75,0),Vector3(94,.85,2),orange)
		box(crane,"Ballast",Vector3(18,63,0),Vector3(10,8,6),metal)
		box(crane,"Cab",Vector3(-6,64,0),Vector3(7,6,6),armor)
		box(crane,"Cable",Vector3(-55,54,0),Vector3(0.5,26,0.5),metal)
		box(crane,"Cargo",Vector3(-55,38,0),Vector3(12,6,6),orange)
		_disable_shadows(crane)
	batch(self,"CraneTowerBraces",Vector3(8.5,1,2),orange,crane_braces)
	batch(self,"CraneJibBraces",Vector3(6.2,.7,1),orange,crane_jibs)
	var ship := Node3D.new()
	ship.name = "SkyDeckBlimp"
	add_child(ship)
	ship.position = Vector3(-50,85,-215)
	_oval(ship,Vector3.ZERO,Vector3(38,14,14),orange)
	_oval(ship,Vector3(0,-4,0),Vector3(36,11,14),white)
	box(ship,"Gondola",Vector3(0,-17,0),Vector3(17,5,7),armor)
	box(ship,"Tail",Vector3(-32,1,0),Vector3(10,32,2),orange).rotation.z = 0.25
	box(ship,"Fin",Vector3(-32,0,0),Vector3(12,2,32),orange)
	for n in 6:
		box(ship,"CabinWindow",Vector3(-6.25+n*2.5,-17,0),Vector3(2,2.6,7.1),panes)
	for x in [-20,0,20]:
		var hoop := ring(ship,"HullRib",14.04*sqrt(1.0-pow(x/38.0,2)),.27,0,metal)
		hoop.rotation.z=PI*.5
		hoop.position.x=x
	box(ship,"Keel",Vector3(0,-19.6,0),Vector3(18,.7,8),orange)
	_disable_shadows(ship)
	var drift := ship.create_tween().set_loops()
	drift.tween_property(ship,"position:x",65.0,35.0).set_trans(Tween.TRANS_SINE)
	drift.tween_property(ship,"position:x",-50.0,35.0).set_trans(Tween.TRANS_SINE)


static func collect_flat_open_spawns(mesh_tris: PackedVector3Array, bounds_xz: Rect2, min_y: float, max_y: float, obstacles_xz: Array = []) -> Array[Vector3]:
	var grid: Dictionary = {}
	var cell := 12.0
	var end_bx := bounds_xz.position.x + bounds_xz.size.x
	var end_bz := bounds_xz.position.y + bounds_xz.size.y
	for i in range(0, mesh_tris.size() - 2, 3):
		var a := mesh_tris[i]
		var b := mesh_tris[i + 1]
		var c := mesh_tris[i + 2]
		var maxx := maxf(a.x, maxf(b.x, c.x))
		var minx := minf(a.x, minf(b.x, c.x))
		var maxz := maxf(a.z, maxf(b.z, c.z))
		var minz := minf(a.z, minf(b.z, c.z))
		if maxx < bounds_xz.position.x - 5.0 or minx > end_bx + 5.0 or maxz < bounds_xz.position.y - 5.0 or minz > end_bz + 5.0:
			continue
		var miny := minf(a.y, minf(b.y, c.y))
		var maxy := maxf(a.y, maxf(b.y, c.y))
		if maxy < min_y - 0.5 or miny > max_y + 5.5:
			continue
		var cross_n := (b - a).cross(c - a)
		var len_n := cross_n.length()
		if len_n < 1e-5:
			continue
		var ny := absf(cross_n.y / len_n)
		var tri := [a, b, c, minx, maxx, minz, maxz, ny]
		var cx0 := floori(minx / cell)
		var cx1 := floori(maxx / cell)
		var cz0 := floori(minz / cell)
		var cz1 := floori(maxz / cell)
		for gx in range(cx0, cx1 + 1):
			for gz in range(cz0, cz1 + 1):
				var key := Vector2i(gx, gz)
				if not grid.has(key):
					grid[key] = []
				(grid[key] as Array).append(tri)

	var out: Array[Vector3] = []
	var x := bounds_xz.position.x + 8.0
	while x < end_bx - 8.0:
		var z := bounds_xz.position.y + 8.0
		while z < end_bz - 8.0:
			var clear_obs := true
			for obs in obstacles_xz:
				var ov: Vector3 = obs
				if Vector2(x - ov.x, z - ov.z).length() < 8.0:
					clear_obs = false
					break
			if clear_obs:
				var center_y := _sample_flat_floor_y(x, z, grid, cell, min_y, max_y)
				if center_y > -9000.0:
					var flat_ok := true
					for off: Vector2 in [Vector2(4.2, 0.0), Vector2(-4.2, 0.0), Vector2(0.0, 4.2), Vector2(0.0, -4.2)]:
						var ny_val := _sample_flat_floor_y(x + off.x, z + off.y, grid, cell, min_y, max_y)
						if ny_val <= -9000.0 or absf(ny_val - center_y) > 0.28:
							flat_ok = false
							break
					if flat_ok:
						out.append(Vector3(x, center_y + 0.35, z))
			z += 15.0
		x += 15.0
	return out


static func _sample_flat_floor_y(px: float, pz: float, grid: Dictionary, cell: float, min_y: float, max_y: float) -> float:
	var best_y := -9999.0
	var best_ny := 0.0
	var ys: Array[float] = []
	var bucket: Array = grid.get(Vector2i(floori(px / cell), floori(pz / cell)), [])
	for t in bucket:
		if px < float(t[3]) or px > float(t[4]) or pz < float(t[5]) or pz > float(t[6]):
			continue
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var denom := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(denom) < 1e-6:
			continue
		var u := ((b.z - c.z) * (px - c.x) + (c.x - b.x) * (pz - c.z)) / denom
		var v := ((c.z - a.z) * (px - c.x) + (a.x - c.x) * (pz - c.z)) / denom
		var w := 1.0 - u - v
		if u < -0.001 or v < -0.001 or w < -0.001:
			continue
		var y := u * a.y + v * b.y + w * c.y
		ys.append(y)
		var ny: float = float(t[7])
		if y >= min_y and y <= max_y and y > best_y:
			best_y = y
			best_ny = ny
	if best_y <= -9000.0 or best_ny < 0.92:
		return -9999.0
	for yv in ys:
		if yv > best_y + 0.45 and yv < best_y + 5.0:
			return -9999.0
	return best_y


static var _neon_cube_mesh: ArrayMesh = null
static var _neon_shadow_tex: ImageTexture = null


static func neon_turbo_cube_mesh() -> ArrayMesh:
	if _neon_cube_mesh != null:
		return _neon_cube_mesh
	var bolt_tex := _build_neon_cube_face_texture(true)
	var qmark_tex := _build_neon_cube_face_texture(false)
	var bolt_mat := _make_neon_face_material(bolt_tex)
	var qmark_mat := _make_neon_face_material(qmark_tex)
	var h := 1.375
	var mesh := ArrayMesh.new()
	# Surface 0: Front (+Z), Back (-Z), Top (+Y), Bottom (-Y) with orange lightning bolt
	var st_bolt := SurfaceTool.new()
	st_bolt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [
		[Vector3(-h, h, h), Vector3(h, h, h), Vector3(h, -h, h), Vector3(-h, -h, h), Vector3(0, 0, 1)],
		[Vector3(h, h, -h), Vector3(-h, h, -h), Vector3(-h, -h, -h), Vector3(h, -h, -h), Vector3(0, 0, -1)],
		[Vector3(-h, h, -h), Vector3(h, h, -h), Vector3(h, h, h), Vector3(-h, h, h), Vector3(0, 1, 0)],
		[Vector3(-h, -h, h), Vector3(h, -h, h), Vector3(h, -h, -h), Vector3(-h, -h, -h), Vector3(0, -1, 0)],
	]:
		_add_uv_quad(st_bolt, q[0], q[1], q[2], q[3], q[4])
	st_bolt.commit(mesh)
	mesh.surface_set_material(0, bolt_mat)

	# Surface 1: Right (+X), Left (-X) with white question mark
	var st_q := SurfaceTool.new()
	st_q.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [
		[Vector3(h, h, h), Vector3(h, h, -h), Vector3(h, -h, -h), Vector3(h, -h, h), Vector3(1, 0, 0)],
		[Vector3(-h, h, -h), Vector3(-h, h, h), Vector3(-h, -h, h), Vector3(-h, -h, -h), Vector3(-1, 0, 0)],
	]:
		_add_uv_quad(st_q, q[0], q[1], q[2], q[3], q[4])
	st_q.commit(mesh)
	mesh.surface_set_material(1, qmark_mat)
	_neon_cube_mesh = mesh
	return _neon_cube_mesh


static func neon_cube_shadow_texture() -> ImageTexture:
	if _neon_shadow_tex != null:
		return _neon_shadow_tex
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
	svg += '<defs><radialGradient id="sh" cx="50%" cy="50%" r="50%">'
	svg += '<stop offset="0%" stop-color="#04101e" stop-opacity="0.72"/>'
	svg += '<stop offset="42%" stop-color="#0ea5e9" stop-opacity="0.52"/>'
	svg += '<stop offset="72%" stop-color="#38bdf8" stop-opacity="0.18"/>'
	svg += '<stop offset="100%" stop-color="#0f172a" stop-opacity="0.0"/>'
	svg += '</radialGradient></defs>'
	svg += '<circle cx="128" cy="128" r="124" fill="url(#sh)"/></svg>'
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	img.generate_mipmaps()
	_neon_shadow_tex = ImageTexture.create_from_image(img)
	return _neon_shadow_tex


static func _make_neon_face_material(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color(0.66, 0.66, 0.66)
	m.roughness = 0.36
	m.metallic = 0.04
	m.emission_enabled = true
	m.emission = Color(0.45, 0.36, 0.52)
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.22
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


static func _build_neon_cube_face_texture(is_bolt: bool) -> ImageTexture:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
	svg += '<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">'
	svg += '<stop offset="0%" stop-color="#7e22ce"/><stop offset="52%" stop-color="#a21caf"/><stop offset="100%" stop-color="#db2777"/>'
	svg += '</linearGradient>'
	svg += '<linearGradient id="bolt" x1="0" y1="0" x2="0" y2="1">'
	svg += '<stop offset="0%" stop-color="#fde047"/><stop offset="50%" stop-color="#fb923c"/><stop offset="100%" stop-color="#ea580c"/>'
	svg += '</linearGradient></defs>'
	svg += '<rect x="0" y="0" width="256" height="256" fill="url(#bg)"/>'
	svg += '<rect x="14" y="14" width="228" height="18" fill="#ffffff" opacity="0.22"/>'
	svg += '<rect x="14" y="222" width="228" height="20" fill="#000000" opacity="0.28"/>'
	svg += '<rect x="9" y="9" width="238" height="238" fill="none" stroke="#ffffff" stroke-width="20"/>'
	if is_bolt:
		svg += '<path d="M144 48 L84 134 L126 134 L110 208 L174 116 L132 116 Z" fill="#000000" opacity="0.38" transform="translate(3,8)"/>'
		svg += '<path d="M144 48 L84 134 L126 134 L110 208 L174 116 L132 116 Z" fill="url(#bolt)" stroke="#fef08a" stroke-width="3" stroke-linejoin="round"/>'
	else:
		svg += '<g transform="translate(2,8)" opacity="0.40"><path d="M90 92 C90 54 166 54 166 96 C166 123 128 128 128 153" fill="none" stroke="#000000" stroke-width="30" stroke-linecap="round"/><circle cx="128" cy="193" r="17" fill="#000000"/></g>'
		svg += '<path d="M90 92 C90 54 166 54 166 96 C166 123 128 128 128 153" fill="none" stroke="#ffffff" stroke-width="30" stroke-linecap="round"/><circle cx="128" cy="193" r="17" fill="#ffffff"/>'
	svg += '</svg>'
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static var _cube_asset_cache := {}


static func cube_theme_spec(arena_idx: int) -> Dictionary:
	match arena_idx:
		1:
			return {"id": "snes_gold", "stops": ["#fde047", "#f59e0b", "#d97706"], "border": "#fffbeb", "ring": Color("#facc15")}
		2:
			return {"id": "glacier", "stops": ["#06b6d4", "#0284c7", "#1e40af"], "border": "#ffffff", "ring": Color("#38bdf8")}
		3:
			return {"id": "volcano_gold", "stops": ["#facc15", "#f97316", "#ea580c"], "border": "#fef08a", "ring": Color("#fb923c")}
		4:
			return {"id": "sky_gold", "stops": ["#f59e0b", "#ea580c", "#c2410c"], "border": "#ffffff", "ring": Color("#ff8c1a")}
		5:
			return {"id": "rainbow", "stops": ["#e11d48", "#f59e0b", "#0284c7"], "border": "#ffffff", "ring": Color("#ec4899")}
		6:
			return {"id": "desert_cyan", "stops": ["#38bdf8", "#06b6d4", "#0284c7"], "border": "#fef08a", "ring": Color("#facc15")}
		7:
			return {"id": "graveyard_ember", "stops": ["#ef4444", "#dc2626", "#b91c1c"], "border": "#fef08a", "ring": Color("#f59e0b")}
		_:
			return {"id": "cyber_cyan", "stops": ["#06b6d4", "#0ea5e9", "#2563eb"], "border": "#e0f2fe", "ring": Color("#22d3ee")}


static func smash_cube_materials(arena_idx: int) -> Dictionary:
	var spec := cube_theme_spec(arena_idx)
	var tid := String(spec["id"])
	if _cube_asset_cache.has(tid):
		return _cube_asset_cache[tid]
	var side_tex := _build_cube_face_texture(spec, false)
	var cap_tex := _build_cube_face_texture(spec, true)
	var is_daylight := arena_idx == 2 or arena_idx >= 4
	var side_mat := _make_cube_face_material(side_tex, is_daylight)
	var cap_mat := _make_cube_face_material(cap_tex, is_daylight)
	var bundle := {"side": side_mat, "cap": cap_mat, "ring": spec["ring"]}
	_cube_asset_cache[tid] = bundle
	return bundle


static func _make_cube_face_material(tex: Texture2D, is_daylight: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color(0.86, 0.86, 0.86) if is_daylight else Color.WHITE
	m.roughness = 0.42 if is_daylight else 0.24
	m.metallic = 0.05
	if not is_daylight:
		m.emission_enabled = true
		m.emission = Color(0.38, 0.38, 0.38)
		m.emission_texture = tex
		m.emission_energy_multiplier = 0.65
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


static func _build_cube_face_texture(spec: Dictionary, is_cap: bool) -> ImageTexture:
	var stops: Array = spec["stops"]
	var border_hex := String(spec["border"])
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
	svg += '<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">'
	svg += '<stop offset="0%%" stop-color="%s"/><stop offset="50%%" stop-color="%s"/><stop offset="100%%" stop-color="%s"/>' % [stops[0], stops[1], stops[2]]
	svg += '</linearGradient></defs>'
	svg += '<rect x="0" y="0" width="256" height="256" fill="url(#bg)"/>'
	svg += '<rect x="14" y="14" width="228" height="22" fill="#ffffff" opacity="0.28"/>'
	svg += '<rect x="14" y="218" width="228" height="24" fill="#000000" opacity="0.22"/>'
	svg += '<rect x="8" y="8" width="240" height="240" fill="none" stroke="%s" stroke-width="18"/>' % border_hex
	if is_cap:
		svg += '<path d="M128 54L147 109L202 128L147 147L128 202L109 147L54 128L109 109Z" fill="#000000" opacity="0.28" transform="translate(0,7)"/>'
		svg += '<path d="M128 54L147 109L202 128L147 147L128 202L109 147L54 128L109 109Z" fill="#ffffff"/>'
	else:
		svg += '<g transform="translate(0,8)" opacity="0.32"><path d="M90 92 C90 54 166 54 166 96 C166 123 128 128 128 153" fill="none" stroke="#000000" stroke-width="28" stroke-linecap="round"/><circle cx="128" cy="193" r="16" fill="#000000"/></g>'
		svg += '<path d="M90 92 C90 54 166 54 166 96 C166 123 128 128 128 153" fill="none" stroke="#ffffff" stroke-width="28" stroke-linecap="round"/><circle cx="128" cy="193" r="16" fill="#ffffff"/>'
	svg += '</svg>'
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func create_smash_cube_mesh(sz: float, side_mat: Material, cap_mat: Material) -> ArrayMesh:
	var h := sz * 0.5
	var mesh := ArrayMesh.new()
	# Surface 0: 4 vertical faces (clockwise from outside in Godot front-face convention)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side_quads := [
		# Front (+Z), Back (-Z), Right (+X), Left (-X)
		[Vector3(-h, h, h), Vector3(h, h, h), Vector3(h, -h, h), Vector3(-h, -h, h), Vector3(0, 0, 1)],
		[Vector3(h, h, -h), Vector3(-h, h, -h), Vector3(-h, -h, -h), Vector3(h, -h, -h), Vector3(0, 0, -1)],
		[Vector3(h, h, h), Vector3(h, h, -h), Vector3(h, -h, -h), Vector3(h, -h, h), Vector3(1, 0, 0)],
		[Vector3(-h, h, -h), Vector3(-h, h, h), Vector3(-h, -h, h), Vector3(-h, -h, -h), Vector3(-1, 0, 0)],
	]
	for q in side_quads:
		_add_uv_quad(st, q[0], q[1], q[2], q[3], q[4])
	st.commit(mesh)
	mesh.surface_set_material(0, side_mat)

	# Surface 1: Top (+Y) & Bottom (-Y)
	var cap_st := SurfaceTool.new()
	cap_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap_quads := [
		[Vector3(-h, h, -h), Vector3(h, h, -h), Vector3(h, h, h), Vector3(-h, h, h), Vector3(0, 1, 0)],
		[Vector3(-h, -h, h), Vector3(h, -h, h), Vector3(h, -h, -h), Vector3(-h, -h, -h), Vector3(0, -1, 0)],
	]
	for q in cap_quads:
		_add_uv_quad(cap_st, q[0], q[1], q[2], q[3], q[4])
	cap_st.commit(mesh)
	mesh.surface_set_material(1, cap_mat)
	return mesh


static func _add_uv_quad(st: SurfaceTool, tl: Vector3, tr: Vector3, br: Vector3, bl: Vector3, nrm: Vector3) -> void:
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	st.set_normal(nrm)
	st.set_uv(uvs[0]); st.add_vertex(tl)
	st.set_normal(nrm)
	st.set_uv(uvs[1]); st.add_vertex(tr)
	st.set_normal(nrm)
	st.set_uv(uvs[2]); st.add_vertex(br)
	st.set_normal(nrm)
	st.set_uv(uvs[0]); st.add_vertex(tl)
	st.set_normal(nrm)
	st.set_uv(uvs[2]); st.add_vertex(br)
	st.set_normal(nrm)
	st.set_uv(uvs[3]); st.add_vertex(bl)


## Loads packed little-endian float32 XYZ triples (`[u32 count, f32...]`).
static func load_vec3_bin(path: String) -> PackedVector3Array:
	if not FileAccess.file_exists(path):
		return PackedVector3Array()
	var fa := FileAccess.open(path, FileAccess.READ)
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


## Loads pre-baked spawn positions from a `load_vec3_bin` file.
static func load_spawn_bin(path: String) -> Array[Vector3]:
	var pts := load_vec3_bin(path)
	var out: Array[Vector3] = []
	out.resize(pts.size())
	for i in pts.size():
		out[i] = pts[i]
	return out
