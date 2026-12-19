"""Generate the mine's two-module ore refinery; Godot forward is Blender -Y."""
from pathlib import Path
import math
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix
import blender_buildings as b
from blender_buildings import box,disk,stud,truss,hose

def taper_bin():
    # Short open flared gray hopper, a distinct unit forward of the press.
    # Inside is dark metal and the rim is molded, not a closed top.
    rings=[(.326,.101,.063),(.482,.180,.116),(.500,.180,.116),(.500,.161,.099),(.350,.084,.048)]
    verts=[]
    for z,w,d in rings:
        verts.extend((x,y-.105,z) for x,y in [(-w,-d),(w,-d),(w,d),(-w,d)])
    faces=[]
    for r in range(len(rings)-1):
        faces.extend((r*4+i,r*4+(i+1)%4,(r+1)*4+(i+1)%4,(r+1)*4+i) for i in range(4))
    faces.extend([tuple(reversed(range(4))),tuple(range(16,20))])
    mesh=bpy.data.meshes.new("Open gray hopper")
    mesh.from_pydata(verts,[],faces); mesh.update()
    o=bpy.data.objects.new("Open flared ore hopper",mesh); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    b.polish(o,'light',.006)
    o.data.materials.append(b.MATS['metal'])
    o.data.materials.append(b.MATS['charcoal'])
    for p in o.data.polygons:
        if p.center.z < .36 and p.normal.z>.24: p.material_index=2
        elif p.normal.z>.15 and p.center.z<.49: p.material_index=1

def hopper():
    # Front module: hopper on black stands and a striped roller apron.
    box((0,-.214,.157),(.557,.432,.062),'base',.012)
    for s in (-1,1):
        x=s*.175
        box((x,-.100,.269),(.155,.142,.197),'charcoal',.013)
        box((x,-.222,.244),(.123,.100,.139),'charcoal',.010)
        truss((x,-.255,.208),(x,-.117,.326),.043,'metal',.045)
        for z in (.234,.282):
            disk((x+s*.070,-.105,z),.015,.013,'metal',(s,0,0),12)
    box((0,-.105,.320),(.261,.150,.047),'teal',.011)
    taper_bin()
    box((0,-.282,.276),(.364,.190,.034),'charcoal',.006)
    for j in range(7):
        y=-.359+j*.026
        disk((0,y,.294),.015,.255,'metal',(1,0,0),20)
        box((0,y+.012,.297),(.246,.010,.009),'rubber',.002)
    for s in (-1,1):
        box((s*.165,-.282,.305),(.047,.190,.037),'yellow',.006)
        for j in range(5):
            box((s*.165,-.351+j*.031,.327),(.037,.013,.008),'charcoal',.002,.58)
        disk((s*.167,-.363,.294),.013,.018,'metal',(0,-1,0),16)
        # Molded yellow longitudinal links between the two low machines.
        truss((s*.208,-.150,.218),(s*.208,.089,.218),.055,'yellow',.034)
        stud((s*.208,-.022,.242),'yellow',True,rad=.020)
    box((0,-.390,.301),(.282,.034,.033),'yellow',.004)
    for j in range(6):
        box(((j-2.5)*.043,-.391,.321),(.022,.023,.008),'charcoal',.002,.5)
    box((0,-.184,.259),(.284,.035,.027),'teal2',.005)

def press():
    # Back module: low open casting bed with gray sloping buttresses, black
    # overhead crossbeam, and two looped amber supply hoses as in the manual.
    box((0,.229,.157),(.629,.351,.062),'base',.010)
    box((0,.210,.213),(.597,.320,.050),'metal',.010)
    box((0,.182,.266),(.358,.203,.053),'teal',.010)
    box((0,.171,.297),(.276,.153,.017),'charcoal',.006)
    for j in range(7):
        box(((j-3)*.035,.172,.309),(.017,.131,.010),'yellow',.002)
    for s in (-1,1):
        x=s*.247
        box((x,.223,.326),(.138,.249,.178),'charcoal',.012)
        truss((x,.097,.276),(x,.228,.426),.127,'light',.142)
        box((x,.291,.416),(.139,.102,.049),'metal',.008)
        for y in (.127,.320):
            disk((x+s*.070,y,.282),.014,.016,'metal',(s,0,0),12)
        # Recessed powered status at outer end of cross beam.
        disk((x,.317,.471),.042,.024,'charcoal',(0,-1,0),28)
        disk((x,.300,.471),.028,.012,'metal',(0,-1,0),24)
        disk((x,.291,.471),.019,.008,'LampLime',(0,-1,0),24)
        hose([(x,.332,.490),(x,.338,.589),(x,.264,.627),(x,.211,.590),(x,.219,.493)],.012,'orange')
        disk((x,.331,.493),.023,.024,'charcoal',verts=16)
        disk((x,.221,.493),.023,.024,'charcoal',verts=16)
    box((0,.296,.456),(.600,.119,.074),'charcoal',.011)
    box((0,.290,.499),(.568,.101,.020),'base',.005)
    for j in range(8):
        stud(((j-3.5)*.065,.287,.519),'base',False,rad=.021)
    for j in range(3):
        box((0,.250,.350+j*.030),(.271,.025,.014),'metal',.003)
    b.frame_plate((0,.397,.291),(.268,.016,.105))
    for j in range(5):
        box(((j-2)*.036,.413,.29),(.016,.012,.057),'coldsteel',.003)
    disk((.265,.279,.539),.017,.026,'LampAmber',verts=16)

def compact_link():
    # Short low teal and gray separation passage, open enough to read both modules.
    box((0,.006,.173),(.427,.086,.029),'teal2',.006)
    for s in (-1,1):
        box((s*.213,.009,.193),(.052,.073,.021),'yellow',.004)

def refinery():
    hopper()
    press()
    compact_link()

def module(factory,y_source,y_target):
    prior=set(bpy.context.scene.objects)
    factory()
    # Resize each module about its own center, rather than stretching the
    # whole old building or distorting the ferrules and molded studs.
    transform=Matrix.Translation((0,y_target,0)) @ Matrix.Diagonal((1.28,1.30,1.02,1.0)) @ Matrix.Translation((0,-y_source,0))
    for obj in bpy.context.scene.objects:
        if obj not in prior:
            obj.matrix_world=transform @ obj.matrix_world

def expanded():
    # Hopper centered on the entry block, press on the separate rear block.
    # Preserve the clear approach beyond the front edge of the foundation.
    box((0,.50,.026),(.946,1.956,.050),'FoundationRim',.008)
    box((0,.50,.065),(.924,1.934,.048),'recess',.005)
    box((0,.50,.100),(.900,1.910,.045),'FoundationConcrete',.011)
    module(hopper,-.18,0)
    module(press,.23,1.0)
    for x in (-.418,.418):
        for y in (-.423,.38,.62,1.423):
            disk((x,y,.124),.012,.006,'recess',verts=16)
            disk((x,y,.128),.008,.004,'metal',verts=8)

if __name__ == '__main__':
    b.OUT=Path(__file__).resolve().parents[1]/'game/assets'
    # Existing compact exported model remains intact for older saves.
    b.export('ore_refinery_expanded',expanded,include_foundation=False)
