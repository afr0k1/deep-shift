"""Generate our own Upgrade Station crane following the original PC manual."""
from pathlib import Path
import math
import sys
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
import bmesh
import blender_buildings as b
from blender_buildings import box,disk,stud,truss,hose

def taper(x,y,z0,z1,w0,d0,w1,d1,mat):
    points=[(x+sx*w/2,y+sy*d/2,z) for z,w,d in [(z0,w0,d0),(z1,w1,d1)]
            for sx,sy in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    mesh=bpy.data.meshes.new("Tapered molded housing")
    mesh.from_pydata(points,[],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
    m=bmesh.new(); m.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(m,faces=m.faces); m.to_mesh(mesh); m.free()
    o=bpy.data.objects.new("Tapered molded housing",mesh)
    bpy.context.collection.objects.link(o)
    b.polish(o,mat,.012,3)

def chain_link(p,orientation):
    bpy.ops.mesh.primitive_torus_add(major_segments=16,minor_segments=8,major_radius=.017,minor_radius=.0045,location=p)
    obj=bpy.context.object
    obj.scale=(.78,1.36,1)
    # Rotate first about X for the vertical link, and alternate its axis.
    obj.rotation_euler=(math.pi/2,0,orientation)
    b.polish(obj,'coldsteel',.001,2)

def upgrade(wide=False):
    # The original has a small black tower base, an open four-post lower
    # scaffold, and a single cantilever over the vehicle service markers.
    x=0 if wide else -.260
    y=0 if wide else .165
    if wide:
        box((0,0,.026),(.958,.958,.052),'FoundationRim',.008)
        box((0,0,.069),(.934,.934,.034),'FoundationConcrete',.009)
    box((x,y,.046),(.364,.354,.085),'FoundationRim',.012)
    box((x,y,.105),(.346,.336,.045),'charcoal',.009)
    for sx in (-1,1):
        for sy in (-1,1):
            px=x+sx*.126; py=y+sy*.113
            box((px,py,.279),(.061,.061,.302),'charcoal',.009)
            box((px,py,.151),(.082,.083,.045),'base',.005)
            b.recessed_fastener((px,py-.034,.156),(0,-1,0),.013)
    for sy in (-1,1):
        for z in (.224,.368):
            box((x,y+sy*.113,z),(.252,.039,.037),'charcoal',.006)
    for sx in (-1,1):
        for z in (.224,.368):
            box((x+sx*.126,y,z),(.039,.226,.037),'charcoal',.006)
        truss((x+sx*.126,y-.107,.18),(x+sx*.126,y+.107,.37),.023,'base')
    box((x,y,.441),(.352,.337,.072),'light',.011)
    taper(x,y,.481,.737,.302,.287,.179,.172,'teal')
    for s in (-1,1):
        truss((x+s*.140,y-.108,.488),(x+s*.086,y-.069,.733),.026,'teal2')
        disk((x+s*.133,y-.151,.482),.019,.014,'LampAmber')
    box((x,y-.163,.472),(.229,.025,.054),'yellow',.005)
    for i in range(5):
        stripe=box((x+(i-2)*.041,y-.178,.472),(.017,.010,.047),'charcoal',.002)
        stripe.rotation_euler.y=-.43
    box((x,y,.755),(.207,.205,.048),'light',.009)
    disk((x,y,.801),.101,.049,'charcoal')
    # Gearhouse and yellow controls on the small gray top.
    box((x+.014,y,.855),(.325,.273,.080),'light',.012)
    taper(x+.012,y,.896,.965,.288,.24,.192,.168,'yellow')
    for sx in (-1,1):
        for sy in (-1,1):
            stud((x+.012+sx*.069,y+sy*.060,.973),'yellow',True,.026)
        disk((x+sx*.127,y-.083,.945),.018,.025,'LampAmber')
    for s in (-1,1):
        disk((x-.004,y+s*.144,.861),.032,.023,'LampLime',(0,s,0))
        b.recessed_fastener((x+.086,y+s*.145,.856),(0,s,0),.019)
    box((x-.125,y+.081,.957),(.076,.060,.038),'charcoal',.006)
    for s in (-1,1):
        truss((x-.125,y+s*.067,.967),(x-.164,y+s*.092,1.032),.016,'charcoal')
        disk((x-.164,y+s*.092,1.032),.009,.014,'yellow')
    if wide:
        # Keep the crane visible above the service lane, without stretching
        # the individual links/pulley. Relative tower height 1.25 tiles.
        for obj in list(bpy.context.scene.objects):
            if obj.type=='MESH' and obj.data.materials and obj.data.materials[0].name not in ['FoundationRim','FoundationConcrete']:
                obj.location.z*=1.24
                obj.scale.z*=1.24
                obj.location.x*=1.25
                obj.location.y*=1.25
                obj.scale.x*=1.25
                obj.scale.y*=1.25
        box((.52,0,1.10),(.91,.132,.107),'charcoal',.012)
        box((.69,0,1.105),(.58,.082,.057),'base',.006)
        for i in range(10):
            stud((.12+i*.079,0,1.167),'charcoal',False,.022)
        box((1.0,0,1.10),(.13,.21,.132),'light',.011)
        for side in (-1,1):
            box((.99,side*.075,1.10),(.116,.039,.094),'charcoal',.008)
            disk((1.004,side*.112,1.10),.038,.018,'metal',(0,side,0))
            disk((1.004,side*.122,1.10),.014,.009,'charcoal',(0,side,0),16)
        # Separate powered lenses on the road perimeter, not a blocking plate.
        for i in range(8):
            a=i*math.tau/8
            px=1+.39*math.cos(a); py=.33*math.sin(a)
            disk((px,py,.065),.035,.015,'metal',verts=20)
            disk((px,py,.08),.024,.012,'LampLime',verts=20)
        return
    # Long dark metal boom with visible rectangular studs and silver end pulley.
    box((.076,y,.886),(.516,.113,.087),'charcoal',.010)
    box((.231,y,.884),(.311,.074,.051),'base',.005)
    for i in range(6):
        stud((-.136+i*.091,y,.939),'charcoal',False,.022)
    box((.389,y,.884),(.073,.151,.117),'light',.010)
    for s in (-1,1):
        disk((.393,y+s*.077,.879),.032,.017,'metal',(0,s,0))
        disk((.393,y+s*.088,.879),.014,.009,'charcoal',(0,s,0),16)
    for i in range(8):
        chain_link((.389,y,.817-i*.032),0 if i%2==0 else math.pi/2)
    disk((.389,y,.555),.040,.038,'charcoal')
    hose([(.389,y,.534),(.389,y,.496),(.415,y,.476),(.439,y,.490),(.433,y,.514)],.011,'metal')
    # Only the tower sits on its plinth; floor markers identify the service bay,
    # leaving the actual terrain visible, as in the original illustration.
    for i in range(8):
        a=i*math.tau/8
        px=.16+.257*math.cos(a); py=-.145+.246*math.sin(a)
        disk((px,py,.037),.026,.018,'metal',verts=20)
        disk((px,py,.051),.017,.010,'LampLime',verts=20)

if __name__ == '__main__':
    b.OUT = Path(__file__).resolve().parents[1] / 'game/assets'
    b.export('upgrade_station_expanded',lambda:upgrade(True),include_foundation=False)
