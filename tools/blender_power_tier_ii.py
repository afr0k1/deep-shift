"""Original retrofit regulator for level II+ Power Stations.
blender -b -t 2 -P tools/blender_power_tier_ii.py -- game/assets/buildings /tmp/editable power_tier_ii
Uses the live generator model coordinate system (Blender -Y = Godot +Z).
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from blender_utility_vehicles import *
from math import pi

def retrofit(C):
    rig=pivot('TierIIRegulator')
    body=pivot('Body',rig)
    # Tall enough to clear the foreground rim in the teaching gallery.
    # Preserve the deck anchors and the same horizontal envelope.
    body.scale.z=1.28
    body.location.z=-.0644
    # A tall bolt-on twin-stage regulator rests on the original lower flange.
    # This leaves the four rim contact lenses and the entry free beneath it.
    for sign in (-1,1):
        block(body,'Angled raised graphite support',
              (sign*.223,-.222,.288),(.127,.151,.133),C['dark'],.021,(.07,.15*sign,0))
        block(body,'Brass anchor shoe',
              (sign*.222,-.221,.362),(.138,.155,.069),C['ochre'],.014)
        cylinder(body,'Rear captured anchor bolt',
                 (sign*.247,-.162,.406),.016,.025,C['steel'],12)
        cylinder(body,'Front captured anchor bolt',
                 (sign*.238,-.277,.406),.016,.025,C['steel'],12)
    block(body,'Parting line at graphite heat sink saddle',(0,-.268,.416),(.551,.158,.061),C['dark'],.020)
    for x in (-.117,.117):
        block(body,'Narrow graphite cooler module',(x,-.269,.51),(.191,.148,.194),C['hubdark'],.024)
        block(body,'Petrol ceramic top of cooler',(x,-.27,.618),(.183,.137,.037),C['jade'],.012)
        for k in range(5):
            z=.445+k*.031
            # Raised molded tapered ends catch the stock overhead camera.
            block(body,'Pewter transverse cooling fin',(x,-.329,z),(.177,.055,.018),C['steel'],.005)
        line(body,'Silver coolant spindle',(x,-.255,.626),(x,-.238,.694),.028,C['steel'],20)
        cylinder(body,'Ochre collar under junction',(x,-.234,.644),.04,.024,C['ochre'],12)
    # Curved amber split manifold joins both cooling modules to the existing hub.
    def route(points,r,coat):
        for a,b in zip(points,points[1:]):
            line(body,'Pressure manifold welded segment',a,b,r,coat,16)
        for p in points[1:-1]:
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r,location=p)
            setup(bpy.context.object,'Forged manifold bend',coat,body)
    route([(-.127,-.236,.690),(-.127,-.202,.734),(-.08,-.167,.734),(.08,-.167,.734),(.127,-.202,.734),(.127,-.236,.690)],.021,C['ochre'])
    route([(0,-.167,.734),(0,-.134,.756),(0,-.096,.775)],.022,C['steel'])
    block(body,'Charcoal service bridge on double cooler',(0,-.284,.662),(.145,.105,.048),C['dark'],.013)
    for x in [-.033,.033]:
        block(body,'Two passive rated coupler plates',(x,-.327,.682),(.050,.021,.015),C['ochre'],.004)
    return rig

if __name__=='__main__':
    bake_asset('power_tier_ii',retrofit)
