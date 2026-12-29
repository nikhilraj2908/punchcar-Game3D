"""Render the delivered scenery GLBs in a studio lineup, not an in-game screenshot."""
from pathlib import Path
import bpy,math
from mathutils import Vector
root=Path(__file__).resolve().parents[1]/'assets/arena_upgrade'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
targets=[('RooftopServiceTower','ROOFTOP'),('GlacierCrystalMass','ICE GLACIER'),('VolcanicBasaltCrags','VOLCANO'),('SkydeckPanoramaPavilion','SKY DECK'),('SkateSpectatorStand','SKATE PARK')]
# Place each asset with the same three-quarter view and normalize scale for catalog readability.
for i,(model,label) in enumerate(targets):
 old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(root/'models'/f'{model}.glb'))
 objs=[o for o in bpy.data.objects if o not in old];meshes=[o for o in objs if o.type=='MESH']
 pts=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
 low=Vector([min(p[a] for p in pts) for a in range(3)]);high=Vector([max(p[a] for p in pts) for a in range(3)])
 # 3 across first, 2 across rear; orthographic camera looks towards positive Y.
 at=Vector(((i%3-1)*14 if i<3 else (i-3.5)*15, -6 if i<3 else 9,0))
 scale=9.4/max(high-low)
 for o in objs:
  if o.parent is None:o.scale*=scale;o.location=o.location*scale+at-Vector(((low.x+high.x)*.5*scale,(low.y+high.y)*.5*scale,low.z*scale))
 # dark risers distinguish specimens and expose silhouette.
 bpy.ops.mesh.primitive_cube_add(size=1,location=at+Vector((0,0,-.32)));o=bpy.context.object;o.dimensions=(12.5,10,.55)
 m=bpy.data.materials.get('plinth') or bpy.data.materials.new('plinth');m.diffuse_color=(.095,.12,.15,1);o.data.materials.append(m)
 bpy.ops.object.text_add(location=at+Vector((0,-5.1,.03)),rotation=(math.radians(58),0,0))
 t=bpy.context.object;t.data.body=label;t.data.align_x='CENTER';t.data.size=0.95;t.data.extrude=0.01
 wm=bpy.data.materials.get('label') or bpy.data.materials.new('label');wm.diffuse_color=(.75,.94,1,1);t.data.materials.append(wm)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.65));bpy.context.object.data.materials.append(m)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=40;scene.cycles.use_denoising=False;scene.cycles.max_bounces=4
scene.world.color=(.22,.22,.22)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
def lamp(loc,col,power,size):
 d=bpy.data.lights.new('Area','AREA');d.energy=power;d.shape='DISK';d.size=size;d.color=col;o=bpy.data.objects.new('Area',d);scene.collection.objects.link(o);o.location=loc;aim(o,(0,0,2))
lamp((-18,-20,28),(1,.90,.80),13000,20);lamp((25,-7,18),(.60,.78,1),10000,18);lamp((0,25,20),(.44,.77,1),11000,17)
bpy.ops.object.camera_add(location=(0,-42,35));cam=bpy.context.object;aim(cam,(0,1,2));cam.data.type='ORTHO';cam.data.ortho_scale=46;scene.camera=cam
scene.render.resolution_x=1500;scene.render.resolution_y=900;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=88
scene.render.filepath=str(root/'Arena_Upgrade_Model_Preview.jpg');bpy.ops.render.render(write_still=True)
