"""Bevelled original modular arena wall panel. Reuses project geometry helpers."""
from pathlib import Path
import sys,os
root=Path(__file__).resolve().parents[1]
# Import only common pilot helper/material setup, not the vehicle construction.
src=(root/'tools/build_cyber_pilot_models.py').read_text().split('# New shell with lowered angled cab')[0]
exec(compile(src,'pilot_material_helpers','exec'))
M['WallGlow']=material('WallGlow','35d4f0',.12,.28,1.65)
M['WallAmber']=material('WallAmber','ff9d36',.15,.40,.8)
before=set(bpy.data.objects)
# 3D panel width 12.9 m, height 5.7 m, front is +Y (Godot -Z).
box('Bevelled wall chassis',(0,0,0),(12.9,.72,5.7),'Dark',.16)
box('Upper chamfer',(0,.23,2.35),(12.3,.47,.82),'Armor',.14)
box('Lower armor plate',(0,.26,-1.55),(12.35,.36,1.80),'Armor',.14)
for s in [-1,1]:
 box('Reinforced end cap',(s*5.63,.35,.0),(1.48,.60,5.04),'Armor',.18)
 box('End cap contrasting inset',(s*5.67,.665,.32),(.38,.09,2.10),'Chrome',.075)
 box('Amber edge marker',(s*5.67,.716,-1.46),(.38,.075,.76),'WallAmber',.065)
 for z in [-2.19,2.09]:
  cylinder('Fastener',(s*5.65,.70,z),.15,.105,'Chrome','Y',verts=12)
# Main recessed vent, dark interior with separate visibly sculpted slats.
box('Vent bezel',(0,.42,.12),(9.70,.21,2.82),'Armor',.14)
box('Recessed vent face',(0,.56,.04),(9.27,.11,2.40),'Dark',.10)
for x in [-4.02,-3.02,-2.02,-1.02,-.02,.98,1.98,2.98,3.98]:
 box('Armored ventilation louver',(x,.64,.03),(.31,.20,1.91),'Chrome',.035,rot=(0,-.19,0))
box('Recessed luminous slot',(0,.48,1.71),(10.07,.30,.46),'Dark',.08)
box('Cyan energy strip',(0,.658,1.71),(9.66,.09,.20),'WallGlow',.035)
for x in [-3.9,0.0,3.9]:
 box('Amber floor guidance',(x,.51,-2.06),(1.36,.14,.21),'WallAmber',.04)
o=merge(parts_since(before),'CyberWallPanel');export_new('CyberWallPanel',o)
print('CYBER WALL PANEL EXPORT COMPLETE')
