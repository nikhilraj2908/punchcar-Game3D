"""Original Punch Car Royale low-poly 3D assets. Run: blender -b -t 4 -P tools/build_cars.py -- <project> <standalone-dir>"""
import bpy, math, sys, os
from mathutils import Vector
from math import sin, cos, pi
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
project=os.path.abspath(args[0] if args else '.')
pack=os.path.abspath(args[1] if len(args)>1 else os.path.join(project,'standalone'))
out=os.path.join(project,'assets','models')
os.makedirs(out,exist_ok=True);os.makedirs(pack,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials): bpy.data.materials.remove(m)

def material(name,col,metal=0,rough=.45,em=0):
    m=bpy.data.materials.new(name);m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF')
    c=tuple((int(col[i:i+2],16)/255)**2.2 for i in (0,2,4))
    b.inputs['Base Color'].default_value=(*c,1);b.inputs['Metallic'].default_value=metal
    b.inputs['Roughness'].default_value=rough
    b.inputs['Emission Color'].default_value=(*c,1);b.inputs['Emission Strength'].default_value=em
    m.diffuse_color=(*c,1)
    return m
M={
 'PaintPrimary':material('PaintPrimary','079fcb',.48,.27),
 'PaintSecondary':material('PaintSecondary','07506c',.52,.35),
 'PaintStripe':material('PaintStripe','ecf6fc',.22,.32),
 'PaintGlow':material('PaintGlow','19e5ff',.1,.25,2.8),
 'Glass':material('Glass','162b40',.28,.19),
 'Armor':material('Armor','313e51',.73,.38),
 'Chrome':material('Chrome','a7b6c9',.75,.26),
 'Dark':material('Dark','101721',.27,.52),
 'Rubber':material('Rubber','171b23',.02,.93),
 'Tread':material('Tread','292f37',.02,.85),
 'Rim':material('Rim','24cbe7',.63,.27),
 'RimGlow':material('RimGlow','27e7ff',.15,.25,2.5),
 'Headlight':material('Headlight','a8f7ff',.1,.22,3.0),
 'Tail':material('Tail','ff263c',.1,.28,3),
 'GlovePaint':material('GlovePaint','e92337',.07,.33),
 'GloveCuff':material('GloveCuff','681522',.16,.4),
 'GloveSeam':material('GloveSeam','40151e',.06,.58),
}
def finish(o,m,name,bevel=0,smooth=False):
    o.name=name;o.data.materials.append(M[m])
    if bevel:
        mod=o.modifiers.new('Rounded armor bevel','BEVEL');mod.width=bevel;mod.segments=2
        mod=o.modifiers.new('Weighted surface normals','WEIGHTED_NORMAL')
    if smooth:
        for p in o.data.polygons:p.use_smooth=True
    return o
def box(name,loc,dim,m='Armor',bev=.06,rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.dimensions=dim
    if rot:o.rotation_euler=rot
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,m,name,bev)
def sphere(name,loc,scale,m='GlovePaint'):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=loc);o=bpy.context.object;o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,m,name,0,True)
def cylinder(name,loc,r,depth,m='Chrome',axis='Z',r2=None,verts=20):
    bpy.ops.mesh.primitive_cone_add(vertices=verts,radius1=r,radius2=r if r2 is None else r2,depth=depth,location=loc)
    o=bpy.context.object
    if axis=='X':o.rotation_euler.y=pi/2
    if axis=='Y':o.rotation_euler.x=pi/2
    return finish(o,m,name,.025,True)
def tube(name,a,b,r,m='Chrome',verts=12):
    a,b=Vector(a),Vector(b);d=b-a
    o=cylinder(name,(a+b)/2,r,d.length,m,verts=verts)
    o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o
def mesh(name,v,f,m,bev=0):
    me=bpy.data.meshes.new(name);me.from_pydata(v,[],f);me.update()
    o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
    return finish(o,m,name,bev)
def loft(name,sections,m,bev=.05):
    # sections are y, half-width, floor, roof: bevelled octagonal profile
    v=[]
    for y,w,bot,top in sections:
        h=top-bot; cut=min(w*.22,.24)
        v += [(-w+cut,y,bot),(w-cut,y,bot),(w,y,bot+h*.26),(w,y,top-h*.18),(w-cut,y,top),(-w+cut,y,top),(-w,y,top-h*.18),(-w,y,bot+h*.26)]
    f=[tuple(range(7,-1,-1))]
    for j in range(len(sections)-1):
        for k in range(8): f.append((j*8+k,j*8+(k+1)%8,(j+1)*8+(k+1)%8,(j+1)*8+k))
    f.append(tuple(range((len(sections)-1)*8,len(sections)*8)))
    o=mesh(name,v,f,m,bev)
    # Normalize face orientation for fixed lighting
    bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');o.select_set(False)
    return o
def panel(name,points,m,thick=.055):
    o=mesh(name,points,[tuple(range(len(points)))],m)
    mod=o.modifiers.new('Panel thickness','SOLIDIFY');mod.thickness=thick
    mod=o.modifiers.new('Edge bevel','BEVEL');mod.width=.035;mod.segments=2
    return o
def parts_since(before):return [o for o in bpy.data.objects if o not in before and o.type=='MESH']
def merge(parts,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:
        bpy.context.view_layer.objects.active=o;o.select_set(True)
        for mod in list(o.modifiers):
            try:bpy.ops.object.modifier_apply(modifier=mod.name)
            except RuntimeError:pass
        o.select_set(False)
    for o in parts:o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();o=bpy.context.object;o.name=name
    bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR');o.select_set(False);return o
def make_body(kind,w,l):
    before=set(bpy.data.objects);h=l/2
    heights={'sports':(1.20,2.02),'bulky':(1.4,2.42),'buggy':(1.14,2.18),'tank':(1.56,2.62)}
    hood,roof=heights[kind]
    loft('Lower chassis',[(-h*.92,w*.38,.35,.77),(-h*.63,w*.48,.35,.83),(h*.65,w*.48,.35,.83),(h*.99,w*.37,.35,.72)],'Dark')
    loft('Sculpted body',[(-h,w*.41,.65,hood-.16),(-h*.70,w*.49,.58,hood),(-.48,w*.49,.57,hood+.06),(.74,w*.49,.57,hood+.02),(h*.76,w*.48,.58,hood-.12),(h,w*.37,.63,hood-.23)],'PaintPrimary',.085)
    # enclosed, tapered cabin with black panoramic windows
    cw=w*.35
    back=-h*.68;front=h*.28
    loft('Armored cabin',[(back,cw,hood-.05,hood+.15),(-h*.36,cw*.89,hood,roof),(.05,cw*.89,hood,roof+.02),(front,cw,hood,hood+.13)],'PaintSecondary',.055)
    panel('Windshield',[(-cw*.88,front-.02,hood+.15),(cw*.88,front-.02,hood+.15),(cw*.74,.05,roof-.03),(-cw*.74,.05,roof-.03)],'Glass')
    panel('Rear glass',[(-cw*.82,back+.045,hood+.18),(-cw*.71,-h*.36,roof-.035),(cw*.71,-h*.36,roof-.035),(cw*.82,back+.045,hood+.18)],'Glass')
    for s in [-1,1]:
        panel('Door glass',[(s*cw*.99,front-.12,hood+.18),(s*cw*.98,-h*.61,hood+.19),(s*cw*.88,-h*.36,roof-.12),(s*cw*.88,.04,roof-.12)],'Glass')
        box('A pillar accent',(s*cw*.95,.10,hood+.29),(.10,.34,.10),'PaintGlow',.015)
        box('Armored side rocker',(s*w*.49,0,.72),(.25,1.55,.26),'Armor',.06)
        box('Side LED',(s*w*.62,0,.79),(.065,1.15,.095),'PaintGlow',.02)
        # bulky scalloped wheel armor (top, front/rear lip), avoids actual tire rotation
        for wy in [-1.52,1.52]:
            box('Fender top',(s*w*.50,wy,1.42),(.68,1.40,.26),'PaintSecondary',.12)
            box('Fender edge',(s*(w*.5+.29),wy,1.38),(.16,1.22,.17),'Chrome',.045)
        box('Rear light',(s*w*.31,-h-.025,.98),(.54,.12,.20),'Tail',.045)
        box('Headlight case',(s*w*.31,h-.025,hood-.21),(.74,.19,.31),'Dark',.06)
        box('Angled LED headlight',(s*w*.31,h+.085,hood-.20),(.65,.10,.16),'Headlight',.035,rot=(0,s*.15,0))
        box('Hood stripe',(s*.36,h*.55,hood+.04),(.20,h*.67,.035),'PaintStripe',.012)
        # front armor guard plate and rivets
        box('Front bumper wing',(s*w*.31,h+.13,.60),(.96,.28,.34),'Armor',.065)
        box('Impact pad',(s*w*.31,h+.29,.60),(.44,.12,.22),'Chrome',.035)
        for xx in [-.16,.16]:
            cylinder('Bumper rivet',(s*w*.31+xx,h+.36,.60),.054,.055,'Dark','Y',verts=8)
        cylinder('Exhaust',(s*w*.28,-h-.08,.55),.16,.47,'Chrome','Y')
        cylinder('Exhaust throat',(s*w*.28,-h-.33,.55),.112,.035,'Dark','Y')
        for k in range(3):box('Side vent',(s*w*.50,-.75+k*.19,hood-.23),(.08,.085,.26),'Dark',.018)
    box('Front armored grille',(0,h+.025,.92),(w*.49,.14,.38),'Dark',.07)
    for x in [-.49,-.245,0,.245,.49]:box('Grille bars',(x,h+.112,.92),(.075,.08,.29),'Chrome',.012)
    box('Punch mechanism holder',(0,h+.15,1.18),(.94,.37,.73),'Armor',.10)
    cylinder('Glove base mount',(0,h+.38,1.18),.37,.22,'Chrome','Y',verts=16)
    box('Rear bumper',(0,-h-.12,.60),(w*.86,.34,.30),'Armor',.08)
    if kind in ('sports','buggy'):
        for s in [-1,1]:
            tube('Wing pylon',(s*w*.30,-h*.84,hood),(s*w*.33,-h*.91,roof-.12),.10,'Armor')
        box('Spoiler',(0,-h*.92,roof-.09),(w*1.12,.59,.16),'PaintSecondary',.055)
        for s in [-1,1]:box('Wing endplate',(s*w*.56,-h*.92,roof-.04),(.12,.65,.37),'PaintPrimary',.035)
    if kind in ('bulky','tank'):
        box('Chromed supercharger',(0,h*.55,hood+.19),(.94,.95,.43),'Chrome',.10)
        box('Intake cowl',(0,h*.63,hood+.42),(.83,.43,.26),'Armor',.06)
        for x in [-.25,0,.25]:cylinder('Blower intake',(x,h*.84,hood+.43),.105,.11,'Dark','Y')
        for s in [-1,1]:
            for k in range(2 if kind=='bulky' else 3):
                cylinder('Armor spike',(s*w*.40,.28-k*.50,hood+.29),.18,.50,'Chrome',r2=0.025,verts=5)
    if kind in ('bulky','buggy','tank'):
        box('Roof light bar',(0,-.23,roof+.11),(cw*1.65,.25,.19),'Armor',.045)
        for x in [-.54,-.18,.18,.54]:
            cylinder('Roof lamp',(x,-.09,roof+.14),.14,.15,'Headlight','Y',verts=16)
    if kind=='buggy':
        for s in [-1,1]:
            tube('Roll cage',(s*cw,.6,hood),(s*cw*.93,.04,roof+.20),.08)
            tube('Roll cage',(s*cw*.93,.04,roof+.20),(s*cw*.93,-.85,roof+.20),.08)
            tube('Roll cage',(s*cw*.93,-.85,roof+.20),(s*cw,-1.5,hood),.08)
        tube('Roll cage cross',(-cw*.93,.04,roof+.20),(cw*.93,.04,roof+.20),.08)
    return merge(parts_since(before),'CarBody_'+kind)
def torus(name,loc,major,minor,m,axis='Z'):
    bpy.ops.mesh.primitive_torus_add(major_segments=24,minor_segments=8,location=loc,major_radius=major,minor_radius=minor)
    o=bpy.context.object
    if axis=='X':o.rotation_euler.y=pi/2
    if axis=='Y':o.rotation_euler.x=pi/2
    return finish(o,m,name,0,True)
def make_wheel(slick=False):
    before=set(bpy.data.objects)
    cylinder('Tire core',(0,0,0),.665,.61,'Rubber','X',verts=32)
    torus('Rounded tire side',(-.23,0,0),.51,.18,'Rubber','X')
    torus('Rounded tire side',(.23,0,0),.51,.18,'Rubber','X')
    if not slick:
        for k in range(18):
            a=k*2*pi/18
            for s in [-1,1]:
                box('Tread lug',(s*.15,.67*cos(a),.67*sin(a)),(.24,.16,.21),'Tread',.025,rot=(a-pi/2,0,s*.20))
    for s in [-1,1]:
        cylinder('Rim dish',(s*.322,0,0),.44,.09,'Dark','X',verts=28)
        torus('Colored rim',(s*.38,0,0),.39,.052,'Rim','X')
        torus('Neon trim',(s*.40,0,0),.43,.022,'RimGlow','X')
        for k in range(6):
            a=k*pi/3
            box('Wheel spoke',(s*.39,.217*cos(a),.217*sin(a)),(.048,.35,.105),'Rim',.018,rot=(a,0,0))
        cylinder('Hub',(s*.42,0,0),.14,.105,'Chrome','X')
    return merge(parts_since(before),'WheelSlick' if slick else 'WheelOffroad')
def make_glove(spiked=False):
    before=set(bpy.data.objects)
    # Local origin is fist center; forearm/cuff points toward -Y (rear)
    cylinder('Leather wrist cuff',(0,-.57,0),.51,.59,'GloveCuff','Y',r2=.60,verts=24)
    torus('Cuff piping',(0,-.84,0),.51,.055,'Chrome','Y')
    torus('Cuff lip',(0,-.33,0),.57,.045,'GloveSeam','Y')
    sphere('Palm',(0,-.07,-.06),(.76,.72,.68))
    sphere('Rounded knuckle shell',(0,.30,.08),(.88,.69,.77))
    sphere('Thumb',(.66,.00,-.12),(.39,.55,.46))
    # Sculpted curved seam along wrist and stitched knuckle decoration
    for k in range(10):
        a=pi*.12+k*pi*.076
        p=(.84*cos(a),.46,.68*sin(a))
        sphere('Stitch',p,(.033,.044,.022),'GloveSeam')
    if spiked:
        for x in [-.45,0,.45]:cylinder('Fist spikes',(x,.78,.18),.15,.42,'Chrome','Y',r2=.025,verts=5)
    return merge(parts_since(before),'BoxingGloveSpiked' if spiked else 'BoxingGlove')
def export(path,objects):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_materials='EXPORT')
    bpy.ops.object.select_all(action='DESELECT')
def dupe(o,name,loc=(0,0,0)):
    d=o.copy();d.data=o.data.copy();d.name=name;bpy.context.collection.objects.link(d);d.location=loc;return d
def recolor(o,colors):
    for i,mat in enumerate(o.data.materials):
        if mat.name not in colors:continue
        new=mat.copy();new.name=mat.name+'_'+colors[mat.name];col=colors[mat.name];c=tuple((int(col[j:j+2],16)/255)**2.2 for j in (0,2,4))
        bs=new.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*c,1);bs.inputs['Emission Color'].default_value=(*c,1);new.diffuse_color=(*c,1);o.data.materials[i]=new
specs=[('sports',3.1,4.7),('bulky',3.45,4.8),('buggy',2.75,4.4),('tank',3.55,5.0)]
bodies={}
for k,w,l in specs:
    o=make_body(k,w,l);bodies[k]=o;export(os.path.join(out,k+'_body.glb'),[o])
wheel=make_wheel();slick=make_wheel(True);glove=make_glove();spike=make_glove(True)
for o,name in [(wheel,'offroad_wheel'),(slick,'slick_wheel'),(glove,'boxing_glove'),(spike,'spiked_glove')]:export(os.path.join(out,name+'.glb'),[o])
fleet=[('Cyber_Raptor','bulky','0bc9e6','075070','dffbff','19e5ff'),('Brute_Gold','bulky','ffb51a','734105','fff2ae','ffc331'),('Volt_Buggy','buggy','8fc923','365313','e6ffb8','baf733'),('Iron_Titan','tank','717f98','27334c','efa322','fbbf24'),('Plasma_Viper','sports','891fe5','4c117e','27f1e0','cb65ff'),('Crimson_Fury','sports','e73245','781f31','fff2cb','ff5b6d')]
for name,k,p,s,st,g in fleet:
    w,l=next((w,l) for ki,w,l in specs if ki==k)
    body=dupe(bodies[k],'Chassis');recolor(body,{'PaintPrimary':p,'PaintSecondary':s,'PaintStripe':st,'PaintGlow':g,'Headlight':g})
    objects=[body]
    for j,(x,y) in enumerate([(-w*.54,1.52),(w*.54,1.52),(-w*.54,-1.52),(w*.54,-1.52)]):
        wh=dupe(wheel,'Wheel_'+str(j+1),(x,y,.72));recolor(wh,{'Rim':g,'RimGlow':g});objects.append(wh)
    gobj=dupe(glove,'PunchGlove',(0,l*.52+.97,1.18));objects.append(gobj)
    before=set(bpy.data.objects)
    for i in range(5):torus('Spring coil',(0,l*.52+.12+i*.13,1.18),.29,.07,'Chrome','Y')
    spring=merge(parts_since(before),'Spring');objects.append(spring)
    export(os.path.join(pack,name+'.glb'),objects)
    for o in objects:bpy.data.objects.remove(o,do_unlink=True)
print('MODEL_GENERATION_COMPLETE')
