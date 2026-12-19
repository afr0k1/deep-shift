"""Own 2-block Power Station inspired by original Windows screenshot."""
from pathlib import Path
import math,sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy,bmesh
import blender_buildings as b
from blender_buildings import box,disk,stud,hose,truss

def profile(label,x,y,levels,mat,bevel=.012):
    verts=[]
    for z,w,d in levels:
        verts.extend((x+sx*w/2,y+sy*d/2,z) for sx,sy in [(-1,-1),(1,-1),(1,1),(-1,1)])
    faces=[(3,2,1,0)]
    for i in range(len(levels)-1):
        for j in range(4):faces.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
    n=(len(levels)-1)*4;faces.append((n,n+1,n+2,n+3))
    mesh=bpy.data.meshes.new(label);mesh.from_pydata(verts,[],faces)
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(mesh);bm.free()
    o=bpy.data.objects.new(label,mesh);bpy.context.collection.objects.link(o);b.polish(o,mat,bevel,3)

def stripe(x,y,z,w):
    box((x,y,z),(w,.045,.080),'yellow',.004)
    for i in range(5):
        bar=box((x+(i-2)*w/6,y-.026,z),(.032,.009,.071),'charcoal',.002)
        bar.rotation_euler.y=-.43

def plant():
    # Rectangular concrete deck: tower on the anchor, crystal bank one tile left.
    box((-.5,0,.026),(1.956,.944,.052),'FoundationRim',.008)
    box((-.5,0,.068),(1.930,.918,.038),'FoundationConcrete',.009)
    box((0,.04,.113),(.674,.704,.060),'charcoal',.009)
    box((0,.04,.160),(.628,.647,.044),'teal2',.009)
    profile('Petrol tapered main housing',0,.055,[(.18,.588,.560),(.37,.588,.546),(.75,.426,.400)],'teal',.014)
    profile('Dark waist',0,.055,[(.355,.595,.555),(.417,.575,.535)],'charcoal')
    profile('Yellow lower gasket',0,.055,[(.187,.596,.570),(.222,.597,.570)],'yellow',.005)
    for x in [-.225,.225]:
        box((x,-.232,.264),(.102,.039,.127),'charcoal',.007)
        box((x,-.255,.268),(.078,.021,.070),'yellow',.005)
        for z in [.45,.53,.61]: b.recessed_fastener((x,-.205,z),(0,-1,0),.014)
    # Large opposing molded slopes and a low feed tray below the face.
    profile('Black shoulder',0,.055,[(.747,.434,.412),(.820,.654,.586)],'charcoal')
    profile('Teal sloped shoulder',0,.055,[(.82,.658,.589),(.986,.465,.411)],'teal2')
    box((0,.055,.997),(.466,.407,.037),'light',.006)
    stripe(0,-.238,.825,.52)
    for x in [-.255,.255]:
        box((x,-.216,.928),(.106,.13,.106),'yellow',.006)
        disk((x,-.291,.931),.031,.020,'LampLime',(0,-1,0))
    box((0,-.33,.146),(.29,.25,.07),'charcoal',.007)
    for x in [-.10,.10]:box((x,-.35,.20),(.037,.21,.057),'coldsteel',.006)
    stripe(0,-.26,.224,.24)
    # Upper extractor: black tapered support, open gray crosshead and jaw blocks.
    for side in (-1,1):
        xx=side*.16
        profile('Black upper jaw upright',xx,.055,[(1.017,.14,.29),(1.183,.10,.245),(1.285,.143,.18)],'charcoal')
        box((xx,.055,1.29),(.166,.23,.055),'light',.009)
        disk((xx,-.063,1.303),.026,.036,'LampLime',(0,-1,0))
        box((xx,.16,1.333),(.092,.08,.066),'black' if 'black' in b.MATS else 'charcoal',.008)
    box((0,.13,1.245),(.39,.12,.082),'coldsteel',.009)
    disk((0,-.03,1.272),.030,.025,'LampAmber',(0,-1,0))
    # Original side module: large square crystal bank, small warning lenses,
    # separate frame and a black ribbed bus running back to the tower.
    x=-1.0;y=.025
    box((x,y,.126),(.68,.652,.066),'charcoal',.009)
    box((x,y,.184),(.59,.570,.056),'metal',.007)
    for sx in (-1,1):
        box((x+sx*.245,y,.265),(.071,.49,.11),'teal2',.008)
        for sy in (-1,1):
            box((x+sx*.285,y+sy*.263,.205),(.080,.080,.15),'charcoal',.006)
            disk((x+sx*.285,y+sy*.263,.29),.032,.024,'LampLime')
            b.recessed_fastener((x+sx*.309,y+sy*.25,.166),(sx,0,0),.012)
    for sy in (-1,1):
        box((x,y+sy*.237,.277),(.48,.047,.116),'yellow',.006)
        for j in range(6):
            bar=box((x+(j-2.5)*.069,y+sy*.264,.276),(.031,.01,.095),'charcoal',.002);bar.rotation_euler.y=.45
    for i,(dx,dy,h) in enumerate([(-.125,-.025,.47),(.01,.015,.54),(.14,-.024,.49)]):
        profile('Faceted fuel crystal module',x+dx,y+dy,[(.29,.115,.23),(.34,.14,.25),(h-.07,.13,.235),(h,.108,.188)],'CrystalFeed',.004)
        box((x+dx,y-.152,.325),(.10,.024,.055),'teal',.003)
    disk((x-.26,y-.293,.28),.026,.029,'LampAmber',(0,-1,0))
    disk((x+.26,y-.293,.28),.026,.029,'LampCyan',(0,-1,0))
    pts=[(-.70,.22,.19),(-.58,.27,.15),(-.42,.27,.15),(-.31,.19,.17)]
    hose(pts,.028,'rubber')
    for j in range(10):
        t=j/9
        disk((-.70+.39*t,.23+.055*math.sin(math.pi*t),.17),.034,.015,'charcoal',(1,0,0),12)

if __name__=='__main__':
    b.OUT=Path(__file__).resolve().parents[1]/'game/assets'
    b.export('power_station_expanded',plant,include_foundation=False)
