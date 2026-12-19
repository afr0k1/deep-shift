"""Generate original Geological Center body and separate powered scanner from PC references."""
from pathlib import Path
import math
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
import bmesh
import blender_buildings as b
from blender_buildings import box,disk,stud,truss,hose
from mathutils import Vector

b.MATS['SurveyLime']=b.material('SurveyLime','8BCE26',.30,.12,.65)
b.MATS['SurveyCopper']=b.material('SurveyCopper','97643C',.40,.10,0)

def mesh(name,verts,faces,mat,bevel=.009):
    m=bpy.data.meshes.new(name)
    m.from_pydata(verts,[],faces)
    bm=bmesh.new();bm.from_mesh(m)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(m);bm.free()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
    # mesh vertices authored in world local space
    return b.polish(o,mat,bevel,3)

def taper(name,levels,mat):
    v=[]
    for y,z,w,d in levels:
        v.extend((sx*w/2,y+sy*d/2,z) for sx,sy in [(-1,-1),(1,-1),(1,1),(-1,1)])
    f=[(3,2,1,0)]
    for i in range(len(levels)-1):
        for j in range(4): f.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
    n=(len(levels)-1)*4
    f.append((n,n+1,n+2,n+3))
    return mesh(name,v,f,mat)

def body():
    # Rectangular concrete platform, with the original gray service slab rather
    # than a heavy round industrial deck. Kept in current one-tile gameplay footprint.
    box((0,0,.026),(.846,.945,.052),'FoundationRim',.008)
    box((0,0,.067),(.821,.921,.040),'FoundationConcrete',.008)
    box((0,-.013,.111),(.616,.786,.046),'base',.012)
    for s in (-1,1):
        for j in range(6): stud((s*.277,-.295+j*.108,.144),'base',False,.025)
    taper('Angular dark cockpit foundation', [(-.095,.148,.49,.535),(-.088,.215,.551,.575),(-.080,.354,.580,.562),(-.080,.389,.576,.569)], 'charcoal')
    # Tall turquoise rear instrument block, gray base and dark warning deck.
    taper('Rear tapered teal instrument housing',[(.225,.190,.48,.28),(.191,.325,.50,.341),(.232,.659,.435,.230)],'teal')
    box((0,.202,.667),(.435,.254,.045),'charcoal',.011)
    for sx in (-1,1):
        box((sx*.211,.225,.391),(.023,.16,.154),'teal2',.009)
        for z in (.37,.46):
            b.recessed_fastener((sx*.227,.222,z),(sx,0,0),.012)
        disk((sx*.154,.175,.706),.029,.024,'LampLime')
        stud((sx*.082,.293,.693),'yellow',True,.025)
        for i in range(4):
            q=box((sx*.111+(.024*i-.036),.096,.705),(.012,.077,.009),'yellow',.002,.42)
        truss((sx*.102,.079,.702),(sx*.115,.051,.77),.015,'charcoal')
        disk((sx*.115,.051,.775),.014,.016,'yellow')
    box((0,.225,.721),(.217,.187,.041),'metal',.009)
    disk((0,.224,.757),.109,.035,'charcoal')
    disk((0,.224,.780),.073,.022,'teal')
    # Open cockpit with study bench and seated workstation of the manual.
    box((0,-.09,.403),(.438,.357,.046),'base',.010)
    for s in (-1,1):
        box((s*.122,.008,.441),(.147,.106,.066),'yellow',.012)
        box((s*.122,.046,.483),(.151,.046,.103),'charcoal',.009)
        box((s*.128,-.210,.450),(.153,.083,.045),'teal',.008)
        for j in range(4):
            disk((s*.128+(j-1.5)*.021,-.224,.477),.006,.008,'LampCyan',verts=12)
        box((s*.202,-.155,.460),(.023,.120,.070),'metal',.005)
    box((0,-.234,.438),(.135,.075,.039),'charcoal',.008)
    for i in range(3): box(((i-1)*.034,-.24,.461),(.023,.037,.008),'light',.002)
    # Distinct copper-brown angular lattice: thick triangular side braces, sloping windscreen.
    pts={}
    for s in (-1,1):
        pts[s]=[(s*.275,-.329,.393),(s*.275,.134,.393),(s*.170,-.105,.671),(s*.170,.105,.671)]
        a,c,d,e=pts[s]
        for one,two in [(a,c),(a,d),(c,e),(d,e),(a,e)]:
            hose([one,two],.022,'SurveyCopper')
    for j in range(4): hose([pts[-1][j],pts[1][j]],.022,'SurveyCopper')
    hose([(0,-.105,.671),(0,.105,.671)],.018,'SurveyCopper')
    hose([(-.218,-.223,.532),(.218,-.223,.532)],.021,'SurveyCopper')

def ring(name,inner,outer,zhalf,axis,center,mat,segments=64):
    # axis is front normal; a real open annulus, not a solid cylinder.
    u=Vector((1,0,0)); a=Vector(axis).normalized();v=a.cross(u).normalized()
    c=Vector(center)
    verts=[tuple(c + a*h + (u*math.cos(i*math.tau/segments)+v*math.sin(i*math.tau/segments))*r)
         for h,r in [(-zhalf,inner),(-zhalf,outer),(zhalf,outer),(zhalf,inner)] for i in range(segments)]
    faces=[(j*segments+i,j*segments+(i+1)%segments,((j+1)%4)*segments+(i+1)%segments,((j+1)%4)*segments+i) for j in range(4) for i in range(segments)]
    return mesh(name,verts,faces,mat,.003)

def sensor():
    # In PC frame the scanner is nearly upright. Center wheel and six radial
    # supports are visible in the manual render; rear dome has dark recesses.
    axis=Vector((0,-.94,.342)).normalized()
    c=Vector((0,0,.214))
    disk(tuple(c-axis*.044),.208,.073,'charcoal',tuple(axis),48)
    ring('Recessed silver outer reflector ring',.213,.257,.027,axis,c,'coldsteel')
    ring('Inner petrol reflector liner',.199,.217,.022,axis,c+axis*.018,'teal')
    ring('Lime circular front lens rim',.154,.200,.017,axis,c+axis*.044,'SurveyLime')
    u=Vector((1,0,0)); vv=axis.cross(u).normalized()
    for i in range(6):
        a=i*math.tau/6
        radial=u*math.cos(a)+vv*math.sin(a)
        end=c+axis*.045+radial*.162
        start=c+axis*.048+radial*.042
        truss(tuple(start),tuple(end),.034,'SurveyLime',.023)
        # small darker radial joints in the metal rim
        disk(tuple(c+axis*.028+radial*.233),.012,.012,'base',tuple(axis),12)
    disk(tuple(c+axis*.05),.047,.042,'SurveyLime',tuple(axis),32)
    disk(tuple(c+axis*.077),.024,.029,'teal',tuple(axis),24)
    disk(tuple(c+axis*.095),.011,.010,'SurveyLime',tuple(axis),20)
    # Trunnions and lower fork attach to the actual independent turntable pivot.
    for s in (-1,1):
        truss((s*.103,0,.025),(s*.208,.002,.205),.039,'metal')
        disk((s*.225,0,.205),.045,.027,'coldsteel',(s,0,0),24)
        disk((s*.242,0,.205),.020,.012,'charcoal',(s,0,0),16)
    disk((0,0,.015),.084,.030,'charcoal')

if __name__=='__main__':
    b.OUT=Path(__file__).resolve().parents[1]/'game/assets'
    b.export('geological_center_body',body,include_foundation=False)
    b.export('geological_center_dish',sensor,include_foundation=False)
