"""Original premium pilot meshes. Run Blender from the project root."""
import bpy,sys,os,math
from pathlib import Path
# reuse project's existing coordinate-safe geometry helpers (not its four-vehicle build).
root=Path(__file__).resolve().parents[1]
source=(root/'tools/build_cars.py').read_text()
prefix=source.split("specs=[('sports'")[0]
sys.argv=['blender','--',str(root),str(root/'assets/pilot/models')]
exec(compile(prefix,'original_mesh_helpers','exec'))
out=str(root/'assets/pilot/models')
maps=root/'assets/pilot/materials'
# Neutral microtexture maps preserve native paint customization.
def pbr(key,series):
 m=M[key];n=m.node_tree.nodes;l=m.node_tree.links;b=n.get('Principled BSDF')
 for part,slot,noncol in [('albedo','Base Color',False),('roughness','Roughness',True),('normal','Normal',True)]:
  tex=n.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(maps/(series+'_'+part+'.png')),check_existing=True)
  if noncol:tex.image.colorspace_settings.name='Non-Color'
  if part=='albedo': # GLTF base color tex multiplied by editable tint at runtime; grayscale map.
   l.new(tex.outputs['Color'],b.inputs[slot])
  elif part=='normal':
   nm=n.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.55;l.new(tex.outputs['Color'],nm.inputs['Color']);l.new(nm.outputs['Normal'],b.inputs['Normal'])
  else:l.new(tex.outputs['Color'],b.inputs[slot])
b=M['Glass'].node_tree.nodes.get('Principled BSDF');b.inputs['Roughness'].default_value=.33;b.inputs['Metallic'].default_value=.06;b.inputs['Specular IOR Level'].default_value=.23
for k,s in [('PaintPrimary','paint'),('PaintSecondary','paint'),('PaintStripe','paint'),('Armor','metal'),('Chrome','metal'),('Dark','metal'),('Rubber','rubber'),('Tread','rubber'),('Rim','metal'),('GlovePaint','leather'),('GloveCuff','leather'),('GloveSeam','leather')]:pbr(k,s)
# Neutral texture is deliberately editable via Godot material tint; non-repaint materials need darker textures instead.
for k,c in [('Armor','465460'),('Chrome','a8b4bc'),('Dark','18222b'),('Rubber','1b222a'),('Tread','303841')]:
 m=M[k]; node=next(n for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and 'albedo' in n.image.name)
 # glTF texture factor compatibility: create a separate tinted texture for these fixed colors.
 import numpy as np
 src=node.image; pix=np.array(src.pixels[:],dtype=np.float32).reshape((-1,4)); rgb=np.array([int(c[j:j+2],16)/255 for j in (0,2,4)])
 pix[:,:3]*=rgb
 im=bpy.data.images.new(k+'Tint',width=src.size[0],height=src.size[1],alpha=True);im.pixels.foreach_set(pix.flatten());im.pack();node.image=im
def uv(o):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.015);bpy.ops.object.mode_set(mode='OBJECT');o.select_set(False)
def export_new(name,o):
 uv(o);export(os.path.join(out,name+'.glb'),[o])
def clear():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def arch(name,x,cy,cz,r,w,thick,mat):
 # curved fender strip, visible rounded wheel opening
 vertices=[];faces=[];steps=16
 for k in range(steps+1):
  a=math.radians(15+150*k/steps)
  for xx in [x-w*.5,x+w*.5]:
   for rr in [r,r+thick]:
    vertices.append((xx,cy+rr*cos(a),cz+rr*sin(a)))
 for k in range(steps):
  q=k*4
  for li in range(4):
   a=[0,1,3,2][li];b=[0,1,3,2][(li+1)%4];faces.append((q+a,q+b,q+4+b,q+4+a))
 faces.extend([(0,2,3,1),(steps*4,steps*4+1,steps*4+3,steps*4+2)])
 return mesh(name,vertices,faces,mat,.035)
# New shell with lowered angled cab, broad armor and stepped armor sections.
before=set(bpy.data.objects)
loft('Wide armored belly',[(-2.35,1.18,.34,.76),(-1.65,1.47,.32,.78),(1.65,1.47,.32,.78),(2.40,1.16,.35,.72)],'Dark',.075)
loft('Sculpted Raptor body',[(-2.40,1.15,.62,1.12),(-1.80,1.55,.58,1.42),(-.7,1.58,.54,1.52),(.75,1.58,.56,1.46),(1.75,1.48,.57,1.31),(2.40,1.22,.65,1.10)],'PaintPrimary',.105)
loft('Tapered angular cockpit',[(-1.82,1.12,1.37,1.51),(-1.12,1.04,1.43,2.35),(-.62,1.00,1.43,2.52),(.28,.99,1.43,2.46),(1.05,1.08,1.42,1.55)],'PaintSecondary',.075)
panel('Panoramic windshield',[(-.92,1.066,1.53),(.92,1.066,1.53),(.83,.30,2.43),(-.83,.30,2.43)],'Glass',.045)
panel('Rear windshield',[(-.84,-1.84,1.55),(-.84,-1.14,2.32),(.84,-1.14,2.32),(.84,-1.84,1.55)],'Glass',.045)
for s in [-1,1]:
 panel('Angled side window',[(s*1.07,.90,1.58),(s*1.08,-1.63,1.58),(s*.98,-1.08,2.30),(s*.98,.22,2.40)],'Glass',.045)
 box('Structural side sill',(s*1.57,-.02,.67),(.34,1.98,.28),'Armor',.07)
 box('Side dorsal accent',(s*1.61,0,.81),(.07,1.56,.08),'PaintGlow',.022)
 for wy in [-1.52,1.52]:
  arch('Machined curved fender',s*1.79,wy,.73,.75,.65,.15,'PaintSecondary')
  arch('Outer brushed fender bevel',s*2.07,wy,.73,.83,.12,.09,'Armor')
  for a in [35,75,115,145]:
   a=math.radians(a);cylinder('Recessed fender bolt',(s*2.145,wy+.865*math.cos(a),.73+.865*math.sin(a)),.045,.045,'Chrome','X',verts=8)
 box('Side air intake',(s*1.50,-.66,1.21),(.19,.84,.31),'Dark',.04)
 for j in range(4):box('Intake louvre',(s*1.61,-.94+j*.17,1.23),(.09,.08,.23),'Chrome',.012)
 box('Front bumper corner',(s*.99,2.43,.62),(.87,.44,.38),'Armor',.08,rot=(0,0,s*.10))
 box('Front shock plate',(s*.99,2.63,.66),(.66,.11,.23),'Chrome',.035)
 for xx in [-.22,.22]:cylinder('Impact fastener',(s*.99+xx,2.70,.66),.052,.05,'Dark','Y',verts=8)
 box('Headlight bezel',(s*.96,2.36,1.05),(.78,.34,.31),'Dark',.06,rot=(0,0,s*.12))
 box('Headlight white core',(s*.96,2.52,1.06),(.61,.10,.13),'Headlight',.035,rot=(0,s*.16,0))
 box('Shoulder armor',(s*1.39,.63,1.44),(.25,.77,.22),'Armor',.055,rot=(0,s*.13,0))
 box('Shoulder light',(s*1.42,.63,1.57),(.14,.57,.065),'PaintGlow',.018)
 box('Rear tail light',(s*.83,-2.42,1.03),(.68,.10,.17),'Tail',.032)
 cylinder('Rear exhaust nozzle',(s*.79,-2.54,.59),.19,.43,'Chrome','Y')
 cylinder('Exhaust core',(s*.79,-2.78,.59),.128,.04,'Dark','Y')
 box('Rear wing support',(s*.99,-1.88,1.84),(.18,.30,.75),'Armor',.045,rot=(.23,0,0))
 box('Wing endplate',(s*1.55,-2.00,2.29),(.14,.67,.33),'PaintPrimary',.032)
 box('Bonnet stripe',(s*.47,1.68,1.44),(.22,.90,.036),'PaintStripe',.010,rot=(-.09,0,0))
box('Rear racing wing',(0,-2.01,2.28),(3.18,.54,.19),'PaintSecondary',.06)
box('Wing inlaid strip',(0,-2.30,2.28),(2.70,.04,.07),'PaintGlow',.015)
box('Roof plate',(0,-.43,2.52),(1.58,.87,.10),'PaintPrimary',.05)
box('Roof light housing',(0,.15,2.59),(1.42,.27,.27),'Armor',.055)
for x in [-.49,-.16,.16,.49]:
 box('Roof beam',(x,.32,2.59),(.24,.08,.14),'Headlight',.025)
box('Front lower grille',(0,2.36,.81),(1.22,.22,.46),'Dark',.055)
for x in [-.46,-.23,0,.23,.46]:box('Grille rib',(x,2.50,.82),(.075,.06,.35),'Chrome',.012)
box('Spring armored mounting',(0,2.50,1.18),(1.03,.36,.75),'Armor',.08)
cylinder('Spring socket',(0,2.72,1.18),.42,.22,'Chrome','Y',verts=28)
cylinder('Spring socket recess',(0,2.85,1.18),.32,.10,'Dark','Y',verts=28)
box('Rear bumper',(0,-2.45,.55),(2.79,.32,.32),'Armor',.09)
o=merge(parts_since(before),'CyberRaptorPremiumBody');export_new('CyberRaptor_Body',o);clear()
# Chunky directional tyre with two-tone recessed rim and 28 tread blocks.
before=set(bpy.data.objects)
cylinder('Tire carcass',(0,0,0),.65,.63,'Rubber','X',verts=40)
for s in [-1,1]:
 torus('Rounded sidewall',(s*.24,0,0),.52,.16,'Rubber','X')
 torus('Sidewall bead',(s*.34,0,0),.46,.023,'Tread','X')
 for k in range(22):
  a=k*2*pi/22
  box('Siped directional tread',(s*.16,.666*cos(a),.666*sin(a)),(.23,.145,.15),'Tread',.019,rot=(a-pi/2,0,s*.36))
 cylinder('Rim barrel',(s*.30,0,0),.426,.14,'Dark','X',verts=32)
 torus('Machined outer lip',(s*.39,0,0),.412,.045,'Rim','X')
 torus('Thin neon inlay',(s*.422,0,0),.431,.015,'RimGlow','X')
 for k in range(7):
  a=k*2*pi/7
  box('Split spoke',(s*.385,.23*cos(a),.23*sin(a)),(.060,.37,.095),'Rim',.02,rot=(a,0,0))
  b=a+.17
  box('Dark inner spoke',(s*.36,.24*cos(b),.24*sin(b)),(.047,.29,.048),'Armor',.015,rot=(b,0,0))
 cylinder('Axle cap',(s*.44,0,0),.14,.105,'Chrome','X',verts=24)
 for k in range(5):
  a=k*2*pi/5;cylinder('Lug bolt',(s*.494,.101*cos(a),.101*sin(a)),.026,.035,'Dark','X',verts=8)
o=merge(parts_since(before),'CyberRaptorPremiumWheel');export_new('CyberRaptor_OffroadWheel',o);clear()
# Unified padded leather glove silhouette with separate thumb and mechanical cuff.
before=set(bpy.data.objects)
cylinder('Padded leather cuff',(0,-.58,0),.51,.57,'GloveCuff','Y',r2=.59,verts=32)
torus('Wrist cuff edge',(0,-.83,0),.51,.042,'Chrome','Y')
torus('Leather piping',(0,-.34,0),.56,.038,'GloveSeam','Y')
palm=sphere('Palm',(0,-.12,-.055),(.73,.72,.65))
knuckle=sphere('Knuckle pillow',(0,.27,.08),(.86,.70,.74))
thumb=sphere('Thumb',(.59,-.075,-.16),(.32,.47,.36))
solid=merge([palm,knuckle,thumb],'Unified padded leather')
bpy.context.view_layer.objects.active=solid;solid.select_set(True)
solid.data.remesh_voxel_size=.046
bpy.ops.object.voxel_remesh()
for poly in solid.data.polygons:poly.use_smooth=True
mod=solid.modifiers.new('Padded silhouette smoothing','SMOOTH');mod.factor=.75;mod.iterations=4
bpy.ops.object.modifier_apply(modifier=mod.name)
solid.select_set(False)
for k in range(19):
 a=pi*.09+k*pi*.045
 sphere('Thread stitch',(.843*cos(a),.45,.635*sin(a)),(.024,.045,.022),'GloveSeam')
for s in [-1,1]:
 box('Cuff retaining plate',(s*.50,-.63,.0),(.12,.39,.23),'Chrome',.035)
 for yy in [-.74,-.51]:cylinder('Cuff fastener',(s*.57,yy,0),.048,.035,'GloveSeam','X',verts=8)
o=merge(parts_since(before),'CyberRaptorPremiumGlove');export_new('CyberRaptor_BoxingGlove',o);clear()
# Gift cube: actual beveled geometry, metal bands, 4 embossed mystery symbols and cyan latch.
M['CratePrimary']=material('CratePrimary','263c4e',.64,.46);pbr('CratePrimary','crate')
node=next(n for n in M['CratePrimary'].node_tree.nodes if n.type=='TEX_IMAGE' and 'albedo' in n.image.name)
src=node.image;pix=np.array(src.pixels[:],dtype=np.float32).reshape((-1,4));pix[:,:3]*=np.array([.30,.40,.48])
im=bpy.data.images.new('CrateShellTint',width=src.size[0],height=src.size[1],alpha=True);im.pixels.foreach_set(pix.flatten());im.pack();node.image=im
M['CrateRibbon']=material('CrateRibbon','18b7d0',.42,.29)
M['CrateGlow']=material('CrateGlow','3aeeff',.12,.30,2.1)
M['CrateAmber']=material('CrateAmber','ff9d35',.35,.40,.55)
before=set(bpy.data.objects)
box('Beveled armored case',(0,0,0),(2.76,2.76,2.58),'CratePrimary',.19)
for s in [-1,1]:
 for t in [-1,1]:
  for h in [-1,1]:
   box('Reinforced corners',(s*1.18,t*1.18,h*1.10),(.47,.47,.46),'Armor',.11)
for s in [-1,1]:
 box('Metallic ribbon side',(s*1.40,0,0),(.11,.44,2.53),'CrateRibbon',.035)
 box('Metallic ribbon front',(0,s*1.40,.0),(.44,.11,2.53),'CrateRibbon',.035)
 box('Top ribbon X',(0,0,s*1.33),(2.62,.42,.095),'CrateRibbon',.035)
 box('Top ribbon Y',(0,0,s*1.33),(.42,2.62,.095),'CrateRibbon',.035)
# The bow is composed of two extruded, curved ribbon loops.
for s in [-1,1]:
 pts=[(0,0,1.39),(s*.38,0,1.75),(s*.80,0,1.72),(s*.91,0,1.51),(s*.67,0,1.39),(s*.26,0,1.42)]
 for a,b in zip(pts,pts[1:]):tube('Metal bow loop',a,b,.10,'CrateRibbon',verts=12)
box('Mystery lock',(0,0,1.48),(.42,.42,.26),'CrateGlow',.08)
# Actual emissive 3D question mark (no raster decal).
for k in range(4):
 yaw=k*pi/2;front=Vector((sin(yaw),cos(yaw),0));right=Vector((cos(yaw),-sin(yaw),0))
 center=front*1.48
 def point(x,z):return center+right*x+Vector((0,0,z))
 path=[(-.40,.48),(-.30,.72),(0,.80),(.30,.70),(.42,.46),(.36,.22),(.12,.06),(0,-.10),(0,-.32)]
 for a,b in zip(path,path[1:]):tube('Embossed question mark',point(*a),point(*b),.095,'CrateGlow',verts=10)
 sphere('Question dot',point(0,-.57),(.125,.125,.125),'CrateGlow')
 # horizontal light corner segments
 for s in [-1,1]:tube('Amber lower corner',point(s*.75,-.93),point(s*1.05,-.93),.055,'CrateAmber')
o=merge(parts_since(before),'CyberMysteryCrate');export_new('CyberMysteryCrate',o);clear()
print('CYBER PILOT GLB EXPORTS COMPLETE')
