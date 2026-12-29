"""Five original environment dressing GLBs, bottom-center origins. Blender 4.x."""
import bpy,math,random
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[1]/'assets/arena_upgrade'; out=root/'models';out.mkdir(exist_ok=True)
random.seed(19)
def mat(name,c,metal=.0,rough=.6,em=0,tex=None):
    m=bpy.data.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value=(*c,1);b.inputs['Metallic'].default_value=metal;b.inputs['Roughness'].default_value=rough;m.diffuse_color=(*c,1)
    if em:b.inputs['Emission Color'].default_value=(*c,1);b.inputs['Emission Strength'].default_value=em
    if tex:
        for typ,slot in [('normal','Normal'),('roughness','Roughness')]:
            t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(root/'materials'/f'{tex}_{typ}.png'),check_existing=True);t.image.colorspace_settings.name='Non-Color'
            if typ=='normal':
                norm=m.node_tree.nodes.new('ShaderNodeNormalMap');norm.inputs['Strength'].default_value=.5;m.node_tree.links.new(t.outputs['Color'],norm.inputs['Color']);m.node_tree.links.new(norm.outputs['Normal'],b.inputs[slot])
            else:m.node_tree.links.new(t.outputs['Color'],b.inputs[slot])
    return m
def reset():bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def finish(o,m,bevel=0):
    o.data.materials.append(m)
    if bevel:
        mod=o.modifiers.new('Edge bevel','BEVEL');mod.width=bevel;mod.segments=2
        bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
        mod=o.modifiers.new('Weighted normals','WEIGHTED_NORMAL');bpy.ops.object.modifier_apply(modifier=mod.name)
    return o
def cube(loc,dim,m,bevel=.12,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc,rotation=rot);o=bpy.context.object;o.dimensions=dim;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return finish(o,m,bevel)
def cyl(loc,r1,r2,h,m,n=12,rot=(0,0,0),bevel=.07):
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r1,radius2=r2,depth=h,location=loc,rotation=rot);return finish(bpy.context.object,m,bevel)
def rock(loc,w,d,h,m,n=9,seed=0,ice=False):
    rr=random.Random(seed);verts=[];faces=[]
    for layer,z in enumerate([0,.22,.68,1]):
        radius=[.85,1,.77,.23 if ice else .52][layer]
        for i in range(n):
            a=2*math.pi*i/n;rt=radius*rr.uniform(.76,1.24)
            verts.append((math.cos(a)*w*rt/2 + (layer*.10*w if ice else 0),math.sin(a)*d*rt/2,z*h+rr.uniform(-.035,.035)*h))
    for row in range(3):
        for i in range(n):a=row*n+i;b=row*n+(i+1)%n;faces.extend([(a,b,b+n),(a,b+n,a+n)])
    faces.append(tuple(reversed(range(n))));faces.append(tuple(3*n+i for i in range(n)))
    me=bpy.data.meshes.new('Sculpted formation');me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new('Sculpted formation',me);bpy.context.collection.objects.link(o);o.location=loc
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project();bpy.ops.object.mode_set(mode='OBJECT');finish(o,m)
    return o
def export(name):
    obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];bpy.ops.object.select_all(action='DESELECT')
    for o in obs:o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0];bpy.ops.object.join();o=bpy.context.object;bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR');o.name=name
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_apply=True,use_selection=True)
# Rooftop: tiered street-racing mechanical/vent tower and reinforced shutter.
reset();dark=mat('Graphite steel',(.075,.105,.13),.52,.45,tex='rooftop');steel=mat('Satin gunmetal',(.23,.28,.34),.6,.42,tex='rooftop');trim=mat('Warm metal',(.70,.30,.055),.48,.48);glass=mat('Dark smoke glass',(.035,.115,.16),.45,.26);pink=mat('Magenta signal',(.8,.035,.21),.1,.35,1.4);white=mat('Warm lamp',(.92,.83,.55),.1,.3,2)
cube((0,0,1),(18,11,2),steel,.4);cube((0,0,5.4),(15,9.8,8.8),dark,.45);cube((0,0,10),(16,10.5,1.5),steel,.24)
for x in [-6.9,6.9]:
 cube((x,-5.0,5.7),(1.3,.9,8.4),steel,.12);cube((x,-5.51,7.3),(.23,.11,3.3),pink,.03)
for r in range(10):cube((0,-5.02,2.1+r*.68),(11.7,.48,.58),steel if r%2 else dark,.08)
cube((0,-5.34,8.95),(11.7,.4,.44),trim)
for x in [-4.8,0,4.8]:
 cube((x,0,11.3),(4.1,5,1.8),dark,.25)
 cyl((x,0,12.31),1.67,1.67,.28,steel,24);cyl((x,0,12.48),1.32,1.32,.13,glass,24)
 for j in range(5):
  a=j*math.tau/5;cube((x+math.cos(a)*.72,math.sin(a)*.72,12.6),(1.3,.25,.1),steel,.025,(0,0,a+.35))
for x in [-5.8,5.8]:cube((x,-5.55,9.65),(1.6,.25,.55),white,.05)
export('RooftopServiceTower')
# Ice: crystalline geology with asymmetrical frozen layers.
reset();ice=mat('Deep glacier',(.24,.55,.76),.04,.32,tex='glacier');light=mat('Blue fractured ice',(.41,.71,.88),.08,.27,tex='glacier');snow=mat('Frosted cap',(.83,.94,1),0,.73,tex='glacier')
for i,(x,y,w,d,h) in enumerate([(-7,2,14,12,20),(5,1,16,13,29),(0,-4,11,11,36),(-10,-3,8,7,13),(10,-5,10,8,15),(-1,7,22,16,12)]):
 rock((x,y,0),w,d,h,ice if i%2 else light,10,136+i,True)
 rock((x+w*.175,y,h*.84),w*.46,d*.43,h*.16,snow,8,206+i,True)
export('GlacierCrystalMass')
# Basalt: irregular stepped black rock, luminous deep fractures (not many giant lights).
reset();basalt=mat('Basalt',(.093,.077,.076),.10,.79,tex='volcano');ash=mat('Weathered basalt',(.20,.143,.113),.1,.84,tex='volcano');lava=mat('Molten seam',(.92,.12,.018),0,.5,1.8)
for i,(x,y,w,d,h) in enumerate([(-6,0,12,15,21),(5,4,11,14,31),(1,-5,11,9,18),(-10,4,7,9,12),(9,-5,7,7,14)]):
 rock((x,y,0),w,d,h,basalt if i%2 else ash,9,79+i)
 # small luminous cracks in gaps between rock lobes
 cube((x+.05,y-d*.37,h*.31),(.42,.45,h*.55),lava,.04,(.13,.17,.12))
export('VolcanicBasaltCrags')
# Sky Deck: open-sided elevated modern pavilion; polished white alloy, ocean glass.
reset();white=mat('Porcelain alloy',(.73,.85,.90),.28,.39,tex='skydeck');blue=mat('Blue glass',(.035,.28,.48),.50,.19);navy=mat('Navy steel',(.048,.13,.22),.6,.43);amber=mat('Tangerine trim',(.94,.29,.032),.22,.41)
cube((0,0,.6),(25,11,1.2),navy,.25);cube((0,0,1.45),(24,10.7,.7),white,.15)
for x in [-10,0,10]:
 for y in [-4.1,4.1]:cube((x,y,6),(1.0,1.0,8.8),white,.15)
cube((0,0,10.9),(26,11.2,1.5),white,.45);cube((0,0,11.69),(24,9.8,.35),blue,.18)
for x in [-8,-4,0,4,8]:
 cube((x,4.6,5.3),(3.6,.20,6.0),blue,.08);cube((x,-4.8,2.7),(3.75,.25,1.5),blue,.04)
cube((0,-5.0,3.55),(23.2,.4,.26),amber,.06)
for x in [-9,9]:cube((x,-4.9,9.7),(6,.2,.32),amber,.04)
export('SkydeckPanoramaPavilion')
# Skate Park: covered concrete grandstand and colorful edge seating.
reset();concrete=mat('Concrete',(.42,.44,.47),.02,.78,tex='skatepark');navy=mat('Structural navy',(.044,.09,.14),.35,.46);blue=mat('Cyan seats',(.015,.43,.63),.15,.5);orange=mat('Orange seats',(.94,.28,.04),.12,.53);white=mat('Canopy',(.75,.80,.85),.10,.47)
for row in range(4):
 z=1+row*1.28;y=-3.5+row*2.3
 cube((0,y,z*.5),(24,2.4,z),concrete,.13)
 for x in range(-10,11,2):
  m=blue if (x+row)%5 else orange
  cube((x,y,z+.35),(1.6,1.4,.38),m,.13);cube((x,y+.63,z+.95),(1.6,.28,1.0),m,.12)
for x in [-11,0,11]:cube((x,4.7,5.6),(.68,.68,11.2),navy,.10)
cube((0,1.2,11.4),(25,10.1,.9),white,.35,(.08,0,0))
cube((0,-3.95,10.53),(24,.6,1.35),navy,.10)
for x in [-8,-4,0,4,8]:cube((x,-4.3,10.53),(1.6,.24,.32),orange,.04)
export('SkateSpectatorStand')
