"""Own heavy teleport architecture, based on Windows PC screenshot and manual."""
from pathlib import Path
import math,sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy,bmesh
import blender_buildings as b
from blender_buildings import box,disk,stud,hose,truss
from mathutils import Vector

b.MATS['PortalCable']=b.material('PortalCable','D7AF38',.43,.17)
b.MATS['PortalLamp']=b.material('PortalLamp','F1C947',.32,.08,.85)
b.MATS['PortalRed']=b.material('PortalRed','DD562C',.35,.04,.45)

def profile(name,x,y,levels,mat,bevel=.008):
    verts=[]
    for z,w,d in levels:
        verts.extend((x+sx*w/2,y+sy*d/2,z) for sx,sy in [(-1,-1),(1,-1),(1,1),(-1,1)])
    faces=[(3,2,1,0)]
    for i in range(len(levels)-1):
        for j in range(4): faces.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
    n=(len(levels)-1)*4; faces.append((n,n+1,n+2,n+3))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces)
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(mesh);bm.free()
    o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o)
    b.polish(o,mat,bevel,3)

def arch(x,y,z,half,rise):
    # Corrugated electrical cables: real rounded bends and ring ferrules.
    points=[]; count=40
    for i in range(count+1):
        t=math.pi*i/count
        points.append(Vector((x+half*math.cos(t),y,z+rise*math.sin(t))))
    hose([tuple(p) for p in points[::5]],.012,'PortalCable')
    for i in range(0,count+1,2):
        tangent=points[min(count,i+1)]-points[max(0,i-1)]
        disk(tuple(points[i]),.015,.009,'PortalCable',tuple(tangent),12)
    for s in (-1,1):
        disk((x+s*half,y,z-.014),.026,.040,'charcoal',verts=20)
        disk((x+s*half,y,z+.004),.022,.013,'metal',verts=20)

def rail(x,y):
    # Low studded grey guide arms with yellow sloped end stops.
    box((x,y,.153),(.089,.464,.080),'charcoal',.009)
    box((x,y+.015,.205),(.094,.437,.028),'coldsteel',.006)
    for j in range(5): stud((x,y+.169-j*.076,.222),'light',False,.022)
    profile('Yellow ramp toe',x,y-.238,[(.111,.090,.120),(.145,.090,.120),(.219,.090,.030)],'yellow')
    for s in (-1,1): b.recessed_fastener((x+s*.05,y+.1,.162),(s,0,0),.010)

def foundation(wide=False):
    spread=2 if wide else 1
    box((0,0,.026),(.972*spread,.939,.052),'FoundationRim',.008)
    box((0,0,.068),(.949*spread,.914,.041),'FoundationConcrete',.008)

def portal(wide=False, tag=None, include_foundation=True):
    spread=2 if wide else 1
    # Keep one-cell placement compatibility while visually recreating the
    # rectangular two-module floor, distinctive separate pylons and open bay.
    if include_foundation: foundation(wide)
    box((0,-.015,.109),(.394*spread,.755,.038),'base',.005)
    for j in range(6):
        box((0,-.17-j*.035,.131),(.319*spread,.012,.008),'metal',.002)
    # central hazard-striped loading edge; no overhead gantry on retail.
    box((0,-.335,.137),(.341*spread,.109,.016),'charcoal',.003)
    for j in range(6):
        box(((j-2.5)*.045*spread,-.335,.147),(.023,.096,.008),'yellow',.002,.42)
    # Flat black arrow marker on the deck center.
    box((0,-.377,.108),(.098,.087,.015),'charcoal',.004)
    truss((0,-.403,.122),(0,-.358,.122),.013,'yellow')
    for s in (-1,1): truss((0,-.356,.122),(s*.019,-.374,.122),.010,'yellow')
    if tag: tag('LoadingDeck')
    for s in (-1,1):
        side='A' if s < 0 else 'B'
        rail(s*(.87 if wide else .405),-.145)
        rail(s*(.57 if wide else .136),-.147)
        if tag: tag("GuideRails"+side)
        x=s*(.78 if wide else .357)
        y=.189
        profile('Tapered outer petrol pedestal',x,y,[(.109,.213,.269),(.192,.209,.266),(.412,.125,.186)],'teal',.012)
        profile('Gold waist gasket',x,y,[(.408,.128,.187),(.444,.152,.206)],'yellow',.004)
        profile('Dark wedge head underside',x,y,[(.441,.150,.206),(.548,.234,.273)],'charcoal')
        profile('Teal sloped head cap',x,y,[(.548,.236,.273),(.604,.180,.231)],'teal',.011)
        box((x,y,.609),(.161,.210,.014),'teal2',.005)
        # Orange molded studs and paired cable sockets on top.
        stud((x-.04,y-.035,.632),'orange',True,.024)
        stud((x+.035,y-.042,.632),'orange',True,.024)
        disk((x+s*.068,y+.026,.633),.022,.030,'PortalLamp')
        arch(x,y+.074,.652,.071,.202)
        for z in (.241,.302):
            b.recessed_fastener((x+s*.096,y,z),(s,0,0),.010)
        if tag: tag("PortalPylon"+side)
        # Central paired angular panels with dark tips and open space between.
        xx=s*(.57 if wide else .135)
        profile('Inner angular teal transmitter',xx,.207,[(.103,.110,.204),(.162,.143,.210),(.417,.110,.148),(.514,.079,.102)],'teal')
        profile('Black transmitter tip',xx,.207,[(.512,.079,.102),(.595,.072,.077),(.626,.051,.041)],'charcoal')
        box((xx,.175,.458),(.070,.017,.024),'metal',.003)
        stud((xx,-.109,.242),'PortalRed',True,.020)
        # Slim steel loop-style front guard seen in the manual.
        hose([(xx-.025,-.265,.221),(xx-.025,-.246,.322),(xx+.025,-.246,.322),(xx+.025,-.265,.221)],.009,'coldsteel')
        for z in (.32,.39):
            b.recessed_fastener((xx+s*.057,.193,z),(s,0,0),.008)
        if tag: tag("Transmitter"+side)
    arch(0,.255,.487,.57 if wide else .137,.166)
    if tag: tag("CableBridge")

if __name__=='__main__':
    b.OUT=Path(__file__).resolve().parents[1]/'game/assets'
    if '--assembly' in sys.argv:
        b.OUT=b.OUT/'buildings'
        b.export_assembly('super_teleport',lambda:foundation(True),lambda tag:portal(True,tag,False))
    else:
        b.export('super_teleport_expanded',lambda:portal(True),include_foundation=False)
