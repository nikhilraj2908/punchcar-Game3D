extends Node3D
## One twin-level crossing. Local Z is the elevated lane, X the tunnel.
const Art := preload("res://scripts/arena_visuals.gd")
const HALF := 13.0
const RUN := 46.0
const HEIGHT := 9.0
var pieces: Array[Node3D] = []
var bounds: Array[AABB] = []
var concrete := Art.material(Color("#d2dce2"),.05,.73)
var blue := Art.material(Color("#1271ba"),.16,.42)
var stripe := Art.material(Color("#ff8612"),.1,.48)
var led := Art.material(Color("#42e5ff"),.15,.25,1.3)
var shadow := Art.material(Color("#253f58"),.32,.49)

func _ready() -> void:
	var deck := StaticBody3D.new()
	deck.name = "TunnelRoof"
	add_child(deck)
	deck.collision_mask = 2
	var shape := BoxShape3D.new()
	shape.size = Vector3(26,1.2,28)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 8.4
	deck.add_child(col)
	Art.box(deck,"Road",col.position,shape.size,concrete)
	pieces.append(deck)
	bounds.append(AABB(Vector3(-13,7.65,-14),Vector3(26,1.8,28)))
	for s in [-1.0,1.0]:
		_ramp(float(s))
		_portal(deck,float(s))
		Art.box(deck,"Lintel",Vector3(s*13.22,8,0),Vector3(.12,.26,23),led)
		Art.box(deck,"Lane",Vector3(s*11.8,9.035,0),Vector3(.7,.06,28),stripe)
		for j in 5:
			Art.box(deck,"CeilingLight",Vector3(j*5-10,7.73,s*8),Vector3(3.7,.12,.55),led)
	for j in 5:
		Art.box(deck,"Divider",Vector3(0,9.04,j*5-10),Vector3(.32,.06,2.8),blue)
	for child in find_children("*", "GeometryInstance3D", true, false):
		var gi := child as GeometryInstance3D
		if gi.name != "Road" and gi.name != "RampSurface":
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ramp(s: float) -> void:
	var ramp := StaticBody3D.new()
	ramp.name = "Approach"
	ramp.rotation.y = 0 if s>0 else PI
	add_child(ramp)
	ramp.collision_mask = 2
	# Close the sides so a kart cannot wedge itself underneath a slope.
	var pts := PackedVector3Array()
	for x in [-HALF,HALF]:
		pts.append(Vector3(x,-.35,14))
		pts.append(Vector3(x,HEIGHT,14))
		pts.append(Vector3(x,-.35,60+RUN*.35/HEIGHT))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var col := CollisionShape3D.new()
	col.shape = shape
	ramp.add_child(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,1,2,3,5,4,0,3,4,0,4,1,1,4,5,1,5,2,0,2,5,0,5,3]:
		st.add_vertex(pts[i])
	st.generate_normals()
	var slab := MeshInstance3D.new()
	slab.mesh = st.commit()
	slab.material_override = blue
	ramp.add_child(slab)
	var slope := Node3D.new()
	slope.position = Vector3(0,4.5,37)
	slope.rotation.x = atan2(HEIGHT,RUN)
	ramp.add_child(slope)
	var length := Vector2(HEIGHT,RUN).length()
	Art.box(slope,"RampSurface",Vector3(0,-.09,0),Vector3(26.08,.22,length),concrete)
	for x in [-1,1]:
		Art.box(slope,"RacingLine",Vector3(x*11.8,.06,0),Vector3(.7,.06,length),stripe)
		Art.box(slope,"EdgeLight",Vector3(x*13,-.3,0),Vector3(.32,.36,length),led)
		for j in 3:
			Art.box(slope,"Arrows",Vector3(x*3,.055,8+4*j),Vector3(7,.05,1.4),stripe,-x*.46)
		for j in 6:
			var height := 8.8-(j+.5)*1.44
			Art.box(ramp,"Cladding",Vector3(x*13.06,height*.46,17.8+j*7.43),Vector3(.16,height*.81,6.95),concrete if j%3==1 else shadow)
		Art.box(ramp,"PortalPillar",Vector3(12*x,4,14),Vector3(2,8,.55),shadow)
		Art.box(ramp,"PortalLamp",Vector3(12*x,4,13.67),Vector3(.42,7.2,.14),led)
	for j in 7:
		Art.box(ramp,"TunnelRib",Vector3(-9+j*3,3.85,13.92),Vector3(.5,7.7,.3),shadow)
	Art.box(ramp,"Guide",Vector3(0,1,13.68),Vector3(26,.32,.2),stripe)
	pieces.append(ramp)
	bounds.append(AABB(Vector3(-13,0,14 if s>0 else -60),Vector3(26,9,46)))

func _portal(deck: Node3D, side: float) -> void:
	# The entrance surrounds the existing clearance. Pillars stay when the roof cuts away.
	var x := side*13.46
	Art.box(deck,"EnamelCrown",Vector3(x,8.46,0),Vector3(1.1,1.12,26),concrete)
	Art.box(deck,"LightRecess",Vector3(x+side*.57,8.43,0),Vector3(.11,.68,12),shadow)
	Art.box(deck,"CrownLED",Vector3(x+side*.64,8.44,0),Vector3(.12,.3,11),led)
	Art.box(deck,"PortalBar",Vector3(x,7.79,0),Vector3(.72,.27,23.4),led)
	for z in [-1,1]:
		var edge: float = z*13.3
		Art.box(self,"EnamelJamb",Vector3(x,3.7,edge),Vector3(1.15,7.4,1.48),concrete)
		Art.box(self,"KickPlate",Vector3(x,1.04,edge),Vector3(1.28,2.08,1.57),stripe)
		Art.box(self,"Inset",Vector3(x,3.35,z*12.26),Vector3(.94,6.7,.78),blue)
		Art.box(self,"VerticalLED",Vector3(x+side*.32,3.34,z*11.9),Vector3(.36,6.65,.29),led)
		Art.box(deck,"Chamfer",Vector3(x,7.8,z*12.83),Vector3(1.12,1.39,2.0),concrete).rotation.x=z*.7854
		Art.box(deck,"DiagonalLED",Vector3(x+side*.32,7.15,z*11.28),Vector3(.36,.32,1.76),led).rotation.x=z*.7854
		Art.box(self,"AmberPath",Vector3(side*6.5,.04,z*10.6),Vector3(13,.07,.48),stripe)
		for i in 4:
			Art.box(self,"Runway",Vector3(side*(1.6+i*3.3),.06,z*9.85),Vector3(2.35,.08,.26),led)
	Art.box(self,"TunnelPaving",Vector3(side*6.5,.012,0),Vector3(13,.018,27),shadow)

func _process(_delta: float) -> void:
	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp else null
	var arena: Node = get_parent().get_parent() if get_parent() else null
	var match_root: Node = arena.get_parent() if arena else null
	if not cam or not match_root or not ("player_kart" in match_root):
		return
	var kart: Node3D = null
	var vc_val: Variant = match_root.get("_victory_celebration")
	var vc: Node = vc_val as Node if is_instance_valid(vc_val) else null
	if "match_state" in match_root and int(match_root.get("match_state")) != 0 and vc != null:
		var wk: Variant = vc.get("winner_kart")
		if is_instance_valid(wk) and wk is Node3D:
			kart = wk
	if kart == null:
		var sk: Variant = match_root.get("_spectate_kart")
		if is_instance_valid(sk) and sk is Node3D:
			kart = sk
	if kart == null:
		var pk: Variant = match_root.get("player_kart")
		if is_instance_valid(pk) and pk is Node3D:
			kart = pk
	if kart == null:
		for piece in pieces:
			if is_instance_valid(piece):
				piece.visible = true
		return
	var eye := to_local(cam.global_position)
	var focus := to_local(kart.global_position) + Vector3.UP * 1.4
	for i in pieces.size():
		var cut := i == 0 and absf(focus.x) < 14.0 and absf(focus.z) < 14.0 and focus.y < HEIGHT
		var hit: Variant = bounds[i].intersects_segment(focus, eye)
		if hit != null:
			if i == 0:
				cut = true
			else:
				var end: Variant = bounds[i].intersects_segment(eye, focus)
				for point in [hit, end]:
					if point is Vector3:
						var pv := point as Vector3
						if pv.y <= HEIGHT * (60.0 - absf(pv.z)) / RUN + 0.4:
							cut = true
		pieces[i].visible = not cut
