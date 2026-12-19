"""Generate the Rock Raiders-inspired articulated quay from our own geometry.
Run blender -b --python tools/blender_dock.py. Blender -Y faces water (Godot +Z).
"""
import math
import sys
sys.dont_write_bytecode = True
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import blender_buildings as b
from blender_buildings import box,disk,stud,truss,hose,brick
import bpy

def shell(side, z0, z1, inner0, inner1, outer0, outer1, depth, mat):
    """Tapered solid pier band with the open passage on the inside."""
    coords = [(side*inner0,-depth/2,z0),(side*outer0,-depth/2,z0),
              (side*outer0,depth/2,z0),(side*inner0,depth/2,z0),
              (side*inner1,-depth/2,z1),(side*outer1,-depth/2,z1),
              (side*outer1,depth/2,z1),(side*inner1,depth/2,z1)]
    faces=[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]
    if side<0: faces=[tuple(reversed(f)) for f in faces]
    mesh=bpy.data.meshes.new("Tapered quay pier")
    mesh.from_pydata(coords,[],faces);mesh.update()
    o=bpy.data.objects.new("Tapered quay pier",mesh)
    bpy.context.collection.objects.link(o);b.polish(o,mat,.006)

def dock(level):
    # The retail dock is an OPEN rectangular portal, not a side crane.
    # Square grey plinth and central yellow guide; both directions unobstructed.
    b.teleport_foundation()
    box((0,0,.137),(.824,.81,.032),'charcoal',.008)
    box((0,0,.156),(.648,.786,.024),'metal',.007)
    for y in (-.31,-.20,-.09,.02,.13,.24,.35):
        for x in (-.213,.213):
            stud((x,y,.176),'base',rad=.021)
        box((0,y,.178),(.17,.088,.015),'yellow',.003)
        for x in (-.045,.045):stud((x,y,.192),'yellow',rad=.020)
    box((0,-.409,.163),(.64,.060,.036),'yellow',.004)
    for i in range(9):box(((i-4)*.068,-.409,.184),(.031,.055,.006),'charcoal',.001,rot=.36)
    # The two bulky teal piers have black/grey banding and a wide clear arch.
    for s in (-1,1):
        shell(s,.172,.315,.320,.318,.424,.419,.77,'base')
        shell(s,.315,.615,.318,.325,.419,.399,.77,'teal')
        shell(s,.615,.821,.325,.332,.399,.391,.77,'charcoal')
        shell(s,.821,.900,.332,.332,.391,.391,.77,'light')
        for y in (-.31,.30):
            box((s*.371,y,.248),(.073,.035,.092),'charcoal',.005)
            b.recessed_fastener((s*.371,y-.022 if y<0 else y+.022,.25),(0,-1 if y<0 else 1,0),.014)
        # Molded seam and bolted steel shoe.
        box((s*.424,0,.205),(.028,.62,.050),'metal',.005)
        for y in (-.25,0,.25): b.recessed_fastener((s*.442,y,.205),(s,0,0),.013)
        # Water-side black wheel fenders with yellow inset hubs, as in retail.
        x=s*.357
        disk((x,-.416,.271),.092,.081,'rubber',(0,-1,0),32)
        for i in range(16):
            a=2*math.pi*i/16
            # tire tread is individual shaped rubber rib, not textured cubes
            o=box((x+math.cos(a)*.091,-.416,.271+math.sin(a)*.091),(.028,.078,.014),'rubber',.003)
            o.rotation_euler.y=a-math.pi/2
        disk((x,-.463,.271),.059,.018,'yellow',(0,-1,0),24)
        disk((x,-.475,.271),.040,.010,'metal',(0,-1,0),20)
        disk((x,-.481,.271),.023,.008,'yellow',(0,-1,0),16)
        for i in range(6):
            a=math.tau*i/6
            b.recessed_fastener((x+.036*math.cos(a),-.478,.271+.036*math.sin(a)),(0,-1,0),.009)

    # Broad grey crossbeam and roof deck, black/yellow hazard sill.
    roof_before=set(bpy.context.scene.objects)
    box((0,0,.872),(.858,.819,.090),'light',.009)
    box((0,-.421,.878),(.817,.034,.057),'metal',.004)
    box((0,-.421,.918),(.745,.041,.035),'yellow',.004)
    for i in range(11):
        o=box(((i-5)*.064,-.445,.920),(.030,.007,.031),'charcoal',.001)
        o.rotation_euler.y=-.42
    box((0,0,.927),(.808,.76,.032),'metal',.005)
    for i in range(7):
        x=(i-3)*.10
        for y in (-.285,.20,.30):stud((x,y,.954),'metal',rad=.021)
    for s in (-1,1):
        disk((s*.367,-.369,.959),.044,.025,'charcoal',verts=24)
        disk((s*.367,-.369,.976),.032,.017,'LampLime',verts=24)
        # Land-side open grey guard frames on the roof.
        a=(s*.37,.326,.941); c=(s*.32,.322,1.102)
        d=(s*.05,.322,1.102); e=(s*.025,.326,.941)
        truss(a,c,.025,'metal');truss(c,d,.025,'metal');truss(d,e,.025,'metal')
        truss((s*.183,.322,.948),(s*.183,.322,1.102),.021,'metal')
    # Silver twin pivot arms and teal/yellow angled cargo-control block.
    for s in (-1,1):
        x=-.201+s*.062
        box((x,.081,.984),(.072,.11,.08),'charcoal',.010)
        truss((x,.081,1.016),(x,-.055,1.092),.038,'metal')
        truss((x,-.055,1.092),(x,-.133,.992),.036,'coldsteel')
        disk((x,-.055,1.092),.032,.047,'metal',(1,0,0),20)
        disk((x,-.133,.992),.025,.043,'charcoal',(1,0,0),20)
    truss((-.263,-.133,.992),(-.139,-.133,.992),.026,'coldsteel')
    box((.20,.052,1.001),(.205,.205,.117),'yellow',.008)
    box((.20,.083,1.080),(.205,.153,.083),'teal',.008)
    o=box((.20,-.025,1.069),(.205,.062,.141),'charcoal',.005);o.rotation_euler.x=-.40
    for i in range(3):
        o=box((.139+i*.061,-.055,1.069),(.034,.009,.118),'yellow',.002);o.rotation_euler.x=-.40
    box((.20,.084,1.129),(.183,.132,.022),'charcoal',.004)
    for x in (.141,.20,.259):
        disk((x,.084,1.145),.017,.014,'metal',verts=12)
    # The original has no dock upgrade. Keep legacy level meshes compatible
    # without inventing a new upgrade or obstructing the opening.
    if level==2:
        box((.20,.147,1.140),(.135,.021,.022),'LampAmber',.003)
    for ob in set(bpy.context.scene.objects)-roof_before:ob.location.z+=.065

for level in (1,2):
    b.export(f"docks_{level}",lambda: dock(level),include_foundation=False)
