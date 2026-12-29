"""Offline asset preview from the delivered GLBs, not an in-engine screenshot."""
import bpy,math,sys
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[1];out=root/'assets/pilot'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def load(name,loc=(0,0,0)):
 old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(out/'models'/name));objs=[x for x in bpy.data.objects if x not in old]
 for o in objs:
  if o.parent is None:o.location+=Vector(loc)
 return objs
body=load('CyberRaptor_Body.glb')
for x in [-1.863,1.863]:
 for y in [-1.52,1.52]:load('CyberRaptor_OffroadWheel.glb',(x,y,.72))
load('CyberRaptor_BoxingGlove.glb',(0,3.64,1.18))
# Tint maps with the in-game selection colors (same GLB textures, offline approximation).
colors={'PaintPrimary':'06bfd1','PaintSecondary':'12596d','PaintStripe':'e2f6ff','Rim':'1dd7e9','GlovePaint':'d63231','GloveCuff':'681a25','GloveSeam':'522326','Armor':'4c5c6b','CratePrimary':'254050'}
for m in bpy.data.materials:
 key=m.name.split('.')[0]
 if key not in colors or not m.use_nodes:continue
 if key=='Armor':continue # fixed texture
 b=m.node_tree.nodes.get('Principled BSDF')
 if b is None:continue
 c=tuple((int(colors[key][i:i+2],16)/255)**2.2 for i in (0,2,4))
 sock=b.inputs['Base Color']
 if sock.is_linked:
  old=sock.links[0];src=old.from_socket;m.node_tree.links.remove(old);n=m.node_tree.nodes.new('ShaderNodeMixRGB');n.blend_type='MULTIPLY';n.inputs[0].default_value=1;n.inputs[2].default_value=(*c,1);m.node_tree.links.new(src,n.inputs[1]);m.node_tree.links.new(n.outputs[0],sock)
 else:sock.default_value=(*c,1)
# spring coils matching source game's dimensions
m=bpy.data.materials.new('Spring chrome');m.diffuse_color=(.55,.62,.7,1);m.use_nodes=True;b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(.55,.62,.7,1);b.inputs['Metallic'].default_value=.9;b.inputs['Roughness'].default_value=.2
for i in range(7):
 bpy.ops.mesh.primitive_torus_add(major_radius=.29,minor_radius=.075,major_segments=24,minor_segments=10,location=(0,2.55+i*.12,1.18),rotation=(math.pi/2,0,0));bpy.context.object.data.materials.append(m)
# ground and hero lighting like asset catalog.
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.04));plane=bpy.context.object
pm=bpy.data.materials.new('Studio dark floor');pm.diffuse_color=(.055,.075,.1,1);pm.use_nodes=True;b=pm.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(.04,.055,.075,1);b.inputs['Roughness'].default_value=.38;plane.data.materials.append(pm)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=40;scene.cycles.use_denoising=False;scene.cycles.max_bounces=5
scene.world.color=(.18,.18,.18)
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
def light(name,loc,col,power,size):
 d=bpy.data.lights.new(name,'AREA');d.color=col;d.energy=power;d.shape='DISK';d.size=size;o=bpy.data.objects.new(name,d);scene.collection.objects.link(o);o.location=loc;aim(o,(0,0,1.0))
light('Key',(-6,6,9),(1,.88,.74),2800,7)
light('Fill',(7,1,6),(.58,.82,1),2000,6)
light('Rim',(-2,-7,6),(.18,.72,1),2400,5)
bpy.ops.object.camera_add(location=(9,12,7.5));cam=bpy.context.object;aim(cam,(0,.65,1.15));cam.data.type='ORTHO';cam.data.ortho_scale=10.6;scene.camera=cam
scene.view_settings.view_transform='AgX'
scene.render.resolution_x=960;scene.render.resolution_y=600;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(out/'CyberRaptor_Preview.png');bpy.ops.render.render(write_still=True)
plane.hide_render=True
scene.render.film_transparent=True
scene.render.resolution_x=681
scene.render.resolution_y=355
scene.cycles.samples=64
cam.data.ortho_scale=10.9
scene.render.filepath=str(root/'assets/ui/garage/card_Cyber_Raptor.png')
bpy.ops.render.render(write_still=True)
