"""Generate assembled-brick mine buildings, with Godot-ready GLB materials.
Usage: blender -b --python tools/blender_buildings.py
Sizes are in Godot tiles (0.117 pitch). Blender Z becomes Godot Y.
"""
from pathlib import Path
import math
import bpy
from mathutils import Vector
from math import pi

OUT = Path(__file__).resolve().parents[1] / "game/assets/buildings"
OUT.mkdir(parents=True, exist_ok=True)
P = .108

def material(name, color, rough=.25, metallic=0, emission=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    rgb = tuple((int(color[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
    m.diffuse_color = rgb
    b.inputs['Base Color'].default_value = rgb
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metallic
    b.inputs['Emission Color'].default_value = rgb
    b.inputs['Emission Strength'].default_value = emission
    return m

COLORS = {
    'FoundationConcrete': ('777370',.91,.0,0),'FoundationRim': ('969a96',.71,.13,0),
    'base': ('314048',.52,.12,0),'charcoal': ('272e32',.59,.18,0),
    'teal': ('11777a',.42,.10,0),'teal2': ('32a6a0',.38,.05,0),
    'yellow': ('edbc2a',.37,.06,0),'orange': ('d97b2b',.40,.07,0),
    'light': ('b3bfc1',.36,.26,0),'metal': ('7e8d92',.38,.62,0),
    'rubber': ('303739',.82,0,0),'blue': ('245268',.38,.12,0),
    'coldsteel': ('a3b2b7',.36,.71,0),'oxide': ('74564a',.67,.31,0),
    'recess': ('172629',.70,.13,0),'bronze': ('ae753e',.43,.56,0),
    'CrystalFeed': ('91dd2d',.29,.19,.52),
    'LampCyan': ('55e8ff',.2,.08,2.4),'LampLime': ('a4ff20',.2,.1,2.75),
    'LampAmber': ('ff5525',.24,.08,2.4),
}
MATS = {name: material(name,*args) for name,args in COLORS.items()}

def polish(o, mat, radius=.007, segments=3):
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(MATS[mat])
    be = o.modifiers.new("Mold radius","BEVEL")
    be.width = radius
    be.segments = segments
    be.angle_limit = .36
    be.harden_normals = True
    bpy.ops.object.modifier_apply(modifier=be.name)
    try:
        n = o.modifiers.new("Face normals","WEIGHTED_NORMAL")
        n.keep_sharp = True
        bpy.ops.object.modifier_apply(modifier=n.name)
    except RuntimeError:
        pass
    return o

def box(p,size,mat,r=.007,rot=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    o = bpy.context.object
    o.dimensions=size
    o.rotation_euler.z=rot
    return polish(o,mat,r)

def disk(p,r,height,mat,axis=(0,0,1),verts=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=height,location=p)
    o = bpy.context.object
    o.rotation_euler=Vector(axis).to_track_quat('Z','Y').to_euler()
    for poly in o.data.polygons: poly.use_smooth = (len(poly.vertices)==4)
    return polish(o,mat,min(.005,.20*height),2)

def truss(a,b,width,mat,depth=None):
    a,b=Vector(a),Vector(b)
    o=box((a+b)*.5,(width,depth or width,(b-a).length),mat,.008)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()

def stud(p,mat='teal',hole=False,rad=.037):
    disk(p,rad,.024,mat)
    if hole:
        disk((p[0],p[1],p[2]+.012),rad*.57,.003,'charcoal',verts=20)
        disk((p[0],p[1],p[2]+.014),rad*.27,.002,'rubber',verts=20)

def brick(p,nx,ny,height,mat,studs=True):
    box(p,(P*nx-.006,P*ny-.006,height),mat,min(.009,height*.17))
    if studs:
        for i in range(nx):
            for j in range(ny):
                stud((p[0]+(i-(nx-1)/2)*P,p[1]+(j-(ny-1)/2)*P,p[2]+height*.5+.011),mat)

def hose(points,r=.016,mat='rubber'):
    cv=bpy.data.curves.new("Flexible connector","CURVE")
    cv.dimensions='3D'; cv.bevel_depth=r; cv.bevel_resolution=4; cv.resolution_u=8
    cv.use_fill_caps=True
    spl=cv.splines.new("BEZIER")
    spl.bezier_points.add(len(points)-1)
    for v,p in zip(spl.bezier_points,points):
        v.co=p; v.handle_left_type=v.handle_right_type='AUTO'
    o=bpy.data.objects.new("Hose",cv); bpy.context.collection.objects.link(o)
    o.data.materials.append(MATS[mat])

def deck():
    brick((0,0,.048),8,8,.090,'base',False)
    brick((0,0,.104),8,8,.028,'charcoal',False)
    for side in (-1,1):
        for i in range(8):
            x=(i-3.5)*P
            stud((x,side*.365,.129),'base')
            if i in (0,1,6,7): stud((side*.365,x+(.11 if i==1 else -.11 if i==6 else .0),.128),'base',True,rad=.027)
        box((side*.439,0,.061),(.013,.52,.034),'teal2')
        for y in (-.216,0,.216):
            box((side*.413,y,.037),(.058,.185,.034),'rubber')
    for s in (-1,1):
        box((0,s*.439,.065),(.56,.012,.042),'charcoal')
        for i in range(9):
            o=box(((i-4)*.058,s*.447,.065),(.035,.008,.035),'yellow',.002)
            o.rotation_euler.y=-.44
        # The bottom chassis is a laminated steel frame with thick gray
        # locking shoulders rather than a single bright plastic brick.
        for x in (-.376,.376):
            box((x,s*.444,.065),(.094,.021,.065),'metal',.007)
            box((x,s*.455,.065),(.070,.007,.047),'recess',.004)
            for dx in (-.020,.020):
                recessed_fastener((x+dx,s*.461,.065),(0,s,0),.010)

def teleport_foundation():
    # Separate square gray mounting slab and dark gasket, not a Power Path.
    box((0,0,.026),(.934,.934,.050),'FoundationRim',.008)
    box((0,0,.065),(.890,.890,.048),'recess',.005)
    box((0,0,.100),(.865,.865,.045),'FoundationConcrete',.011)
    for x in (-.403,.403):
        for y in (-.403,.403):
            disk((x,y,.121),.014,.005,'recess',verts=16)
            disk((x,y,.124),.009,.004,'metal',verts=8)

def recessed_fastener(p, axis, radius=.016):
    q = Vector(p)
    outward = Vector(axis).normalized()
    disk(q,radius,.012,'recess',axis,16)
    disk(q+outward*.008,radius*.73,.008,'coldsteel',axis,12)
    disk(q+outward*.013,radius*.31,.004,'charcoal',axis,6)

def frame_plate(p, size):
    x,y,z = p
    w,d,h = size
    box(p,(w,d,h),'recess',.008)
    box((x,y-.006,z),(w*.91,d,h*.84),'base',.005)
    for dx in (-w*.38,w*.38):
        for dz in (-h*.32,h*.32):
            recessed_fastener((x+dx,y-d*.5-.009,z+dz),(0,-1,0),.012)

def lamps(p,count=3,mat='LampCyan',dir=1):
    for i in range(count):
        x=p[0]+(i-(count-1)/2)*.059
        disk((x,p[1],p[2]),.023,.022,'charcoal',(0,dir,0))
        disk((x,p[1]+dir*.014,p[2]),.0165,.014,mat,(0,dir,0))

def service_plate(p, width, height, side=1):
    x,y,z=p
    box(p,(.022,width,height),'charcoal',.006)
    box((x+side*.013,y,z),(.011,width*.88,height*.76),'teal2',.004)
    for t in (-1,1):
        for v in (-1,1):
            disk((x+side*.020,y+t*width*.38,z+v*height*.30),.009,.008,'light',(side,0,0),12)
    box((x+side*.018,y,z),(.011,width*.55,.014),'metal',.003)


def manifold(p, sign):
    x,y,z=p
    for i in range(3):
        q=y+(i-1)*.059
        disk((x,q,z),.023,.047,'charcoal')
        disk((x,q,z+.025),.018,.023,'metal',verts=12)
        hose([(x,q,z+.033),(x+sign*.026,q,z+.086),(x+sign*.029,q+.026,z+.136)],.012,'orange')

def depot():
    # Open loading apron in front of a compact, armored rear cabinet.
    box((0,.027,.161),(.677,.719,.080),'base',.012)
    box((0,-.268,.232),(.352,.252,.070),'charcoal',.009)
    box((0,-.266,.270),(.338,.239,.018),'metal',.007)
    for x in (-.111,0,.111):
        for y in (-.349,-.271,-.193):
            disk((x,y,.280),.026,.006,'charcoal',verts=16)
            disk((x,y,.284),.020,.005,'metal',verts=16)
    box((0,-.093,.285),(.357,.154,.147),'recess',.008)
    box((0,-.092,.361),(.299,.126,.017),'charcoal',.006)
    truss((0,-.112,.372),(0,-.060,.372),.034,'yellow',.009)
    for side in (-1,1):
        p=(side*.039,-.085,.372)
        truss(p,(0,-.047,.372),.025,'yellow',.008)

    box((0,.143,.378),(.520,.328,.333),'teal',.025)
    box((0,.122,.556),(.496,.289,.060),'charcoal',.016)
    box((-.039,.083,.650),(.407,.325,.141),'base',.024)
    box((-.039,.043,.720),(.398,.282,.043),'teal2',.009)
    # Retain the game's original remaster roof-fan attachment.
    disk((-.108,.054,.767),.108,.066,'charcoal',verts=32)
    for i in range(4):
        box((.076,.046+(i-1.5)*.043,.750),(.106,.022,.028),'teal',.004)
    frame_plate((0,.296,.418),(.361,.039,.127))
    for side in (-1,1):
        manifold((side*.270,.120,.343),side)
        disk((side*.104,.246,.567),.027,.023,'LampAmber',(0,1,0),16)
        hose([(side*.196,.176,.579),(side*.228,.214,.507),
              (side*.264,.193,.408),(side*.273,.140,.281)],.013,'rubber')

    # Five intake lenses are deliberately a single named material. They
    # already acknowledge a real deposited crystal in the Godot view.
    box((0,-.036,.441),(.308,.043,.066),'recess',.008)
    lamps((0,-.063,.440),5,dir=-1)
    for side in (-1,1):
        x=side*.311
        box((x,-.152,.221),(.138,.253,.078),'base',.010)
        for j in range(3):
            disk((x+(j-1)*.040,-.159,.284),.016,.087,'orange',(0,1,0),16)
            box((x+(j-1)*.040,-.159,.286),(.025,.023,.039),'charcoal',.004)
        for y in (-.301,.045):
            box((x,y,.295),(.061,.067,.201),'charcoal',.008)
            disk((x,y,.403),.023,.025,'LampLime',verts=14)
        box((x,-.123,.380),(.029,.337,.043),'yellow',.004)
        for j in range(5):
            strip=box((x,-.123+(j-2)*.054,.403),(.029,.026,.004),'charcoal',.001)
            strip.rotation_euler.z=.52
        # A molded, externally racked hand drill reads even at RTS distance.
        handle=(side*.343,.032,.432)
        truss((side*.332,.048,.327),handle,.019,'rubber',.027)
        box(handle,(.105,.075,.061),'coldsteel',.009)
        disk((side*.343,-.010,.431),.024,.029,'teal2',(0,-1,0),16)
        disk((side*.343,-.044,.431),.014,.055,'metal',(0,-1,0),12)


def power_crystal_bank():
    # A separate low feed module, alongside rather than inside the tower.
    x,y = -.270,-.252
    box((x,y,.148),(.286,.304,.064),'recess',.011)
    box((x,y,.189),(.254,.270,.041),'metal',.007)
    for dx in (-.105,.105):
        box((x+dx,y,.228),(.035,.248,.063),'charcoal',.006)
    for dy in (-.111,.111):
        box((x,y+dy,.236),(.220,.031,.072),'yellow',.005)
        for i in range(3):
            strip=box((x+(i-1)*.063,y+dy,.273),(.028,.026,.004),'charcoal',.001)
            strip.rotation_euler.z=.52
    for dx,dy,top in [(-.055,-.047,.475),(.061,-.045,.420),(-.003,.045,.505)]:
        socket_x,socket_y=x+dx,y+dy
        disk((socket_x,socket_y,.248),.053,.052,'teal',verts=6)
        # Molded shoulders and flat-faceted crystal tips.
        rings=[(.263,.036),(.287,.047),(top-.047,.044),(top,.026)]
        verts=[(socket_x+r*math.cos(pi*i/3),socket_y+r*math.sin(pi*i/3),h)
               for h,r in rings for i in range(6)]
        faces=[(5,4,3,2,1,0)]+[(j+i,j+(i+1)%6,j+(i+1)%6+6,j+i+6)
              for j in (0,6,12) for i in range(6)]+[(18,19,20,21,22,23)]
        mesh=bpy.data.meshes.new("Faceted crystal feed")
        mesh.from_pydata(verts,[],faces)
        mesh.update()
        o=bpy.data.objects.new("CrystalFeed",mesh)
        bpy.context.collection.objects.link(o)
        o.data.materials.append(MATS['CrystalFeed'])
    for dx in (-.087,.087):
        disk((x+dx,y-.134,.227),.014,.016,'LampAmber',(0,-1,0),12)
    hose([(x+.129,y+.051,.207),(-.140,-.338,.186),
          (-.052,-.323,.197),(.015,-.265,.227)],.014,'rubber')

def power(tag=lambda name: None):
    # Keep the original remaster exciter attachment and tower height.
    power_crystal_bank()
    tag('CrystalBank')
    brick((0,0,.16),6,6,.067,'yellow')
    disk((0,0,.266),.298,.122,'teal',verts=12)
    disk((0,0,.344),.259,.052,'charcoal',verts=12)
    disk((0,0,.388),.224,.046,'metal',verts=12)
    tag('Pedestal')
    for z,r,h,col in [(1.02,.198,.042,'yellow'),(1.075,.199,.067,'teal2'),(1.134,.148,.038,'teal'),(1.177,.100,.061,'charcoal'),(1.273,.077,.124,'LampLime'),(1.351,.061,.027,'teal2')]:
        disk((0,0,z),r,h,col,verts=12 if col!='LampLime' else 8)
    tag('Crown')
    for z,r,h,col in [(.44,.196,.06,'yellow'),(.48,.169,.04,'charcoal'),(.73,.113,.43,'teal2'),(.97,.176,.064,'charcoal')]:
        disk((0,0,z),r,h,col,verts=12)
    for i in range(5):
        z=.535+i*.094
        disk((0,0,z),.172,.026,'teal',verts=12)
        disk((0,0,z+.017),.150,.011,'metal',verts=12)
    tag('Coil')
    for i in range(6):
        a=i*pi/3
        c,s=math.cos(a),math.sin(a)
        disk((c*.245,s*.245,.315),.056,.088,'yellow')
        box((c*.192,s*.192,.758),(.026,.05,.402),'charcoal',rot=a)
        disk((c*.19,s*.19,.963),.041,.039,'light',verts=16)
        hose([(c*.276,s*.276,.357),(c*.314,s*.314,.467),(c*.27,s*.27,.557),(c*.197,s*.197,.595)],.013,'orange')
        if i%2==0:
            box((c*.199,s*.199,1.077),(.122,.075,.062),'charcoal',rot=a-pi/2)
            disk((c*.239,s*.239,1.082),.025,.018,'LampAmber',(c,s,0))
    lamps((0,-.254,.260),3,'LampCyan',-1)

    for i in range(3):
        a=i*math.tau/3+math.pi/6
        c,s=math.cos(a),math.sin(a)
        for j in range(3):
            disk((c*.23,s*.23,1.015+j*.028),.036-j*.005,.021,'metal',verts=12)
        hose([(c*.235,s*.235,.457),(c*.248,s*.248,.535),(c*.233,s*.233,.825),(c*.193,s*.193,.942)],.012,'light')
        disk((c*.28,s*.28,.30),.046,.035,'charcoal',(c,s,0),16)
        disk((c*.304,s*.304,.30),.031,.020,'teal2',(c,s,0),16)
        disk((c*.317,s*.317,.30),.012,.013,'LampAmber',(c,s,0),12)
    # Knurled service flange and physical supports under the high-voltage cap.
    for j in range(12):
        a=j*math.tau/12
        c,s=math.cos(a),math.sin(a)
        recessed_fastener((c*.266,s*.266,.359),(c,s,.04),.012)
        disk((c*.134,s*.134,1.158),.018,.044,'bronze',verts=12)
        if j%2==0:
            box((c*.178,s*.178,.55),(.030,.022,.13),'oxide',.005,a-pi/2)
    disk((0,0,1.194),.057,.072,'coldsteel')
    frame_plate((0,-.294,.211),(.19,.035,.075))
    tag('ServiceFrame')


def teleport(tag=lambda name: None):
    # 1999 Windows pad: one square foundation, clear rectangular landing
    # surface, three rear teal fins and two low yellow/black side guards.
    # Front is Blender -Y (Godot +Z); leave actual approach unobstructed.
    box((0,.027,.137),(.735,.680,.032),'charcoal',.008)
    box((0,.012,.159),(.675,.607,.018),'light',.005)
    # Narrow inset contact seams; not a raised circular teleporter.
    for y in (-.175,.035,.245):
        box((0,y,.169),(.51,.012,.004),'metal',.001)
    for x in (-.242,.242):
        box((x,.026,.169),(.013,.52,.004),'metal',.001)
    # Low flush landing markers, central clear driving aisle.
    tag('Deck')
    for s in (-1,1):
        for y in (-.19,.06,.22):
            box((s*.208,y,.173),(.028,.052,.006),'LampCyan',.002)
        box((s*.358,-.015,.198),(.100,.49,.10),'charcoal',.009)
        box((s*.356,-.054,.253),(.097,.365,.039),'yellow',.004)
        for i in range(5):
            o=box((s*.356,-.195+i*.064,.275),(.085,.028,.007),'charcoal',.001,rot=.36)
        box((s*.351,-.025,.294),(.075,.31,.043),'light',.004)
        for y in (-.151,.115):
            truss((s*.358,y,.309),(s*.358,y,.403),.019,'charcoal')
        truss((s*.358,-.151,.403),(s*.358,.115,.403),.025,'teal')
        for y in (-.18,.15):
            recessed_fastener((s*.412,y,.215),(s,0,0),.014)
        box((s*.358,-.229,.229),(.075,.031,.034),'LampLime',.004)
        tag('GuardLeft' if s<0 else 'GuardRight')
    # Rear fins: tall angled housings and black ribbed return conduits.
    for n,x in enumerate((-.255,0,.255)):
        box((x,.287,.205),(.163,.19,.085),'charcoal',.008)
        bottom=[(x-.077,.22,.245),(x+.077,.22,.245),(x+.077,.368,.245),(x-.077,.368,.245)]
        top=[(x-.063,.300,.555),(x+.063,.300,.555),(x+.063,.371,.555),(x-.063,.371,.555)]
        mesh=bpy.data.meshes.new("Sloped teleport emitter")
        mesh.from_pydata(bottom+top,[],[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)])
        mesh.update()
        o=bpy.data.objects.new("Sloped teleport emitter",mesh)
        bpy.context.collection.objects.link(o);polish(o,'teal',.008)
        box((x,.373,.407),(.142,.025,.278),'charcoal',.006)
        box((x,.34,.565),(.14,.08,.026),'charcoal',.005)
        box((x,.294,.539),(.082,.024,.021),'LampLime',.003)
        hose([(x-.059,.356,.546),(x-.065,.361,.608),(x+.060,.361,.608),(x+.065,.357,.548)],.013,'rubber')
        for z in (.29,.47):
            recessed_fastener((x,.385,z),(0,1,0),.012)
        tag('Emitter%d'%n)
    # An unblocked beveled ramp reaches the roadway. Yellow ticks are flush.
    truss((0,-.415,.130),(0,-.294,.158),.54,'metal',.028)
    for x in (-.27,.27):
        box((x,-.405,.144),(.045,.044,.008),'yellow',.002)
    tag('Ramp')


def air(tag=lambda name: None):
    # Windows Support Station: a tall filter body behind paired sloping open
    # brace frames, with two floor-level intakes and a broad slanted roof.
    box((0,.055,.164),(.704,.650,.082),'charcoal',.012)
    box((0,.070,.218),(.656,.576,.043),'base',.009)
    tag('Footing')
    box((0,.104,.491),(.504,.361,.512),'teal',.021)
    box((0,-.093,.486),(.319,.042,.446),'recess',.011)
    box((0,-.117,.480),(.272,.011,.384),'charcoal',.006)
    for i in range(10):
        box((0,-.129,.316+i*.034),(.242,.018,.014),'metal',.003)
    tag('FilterBody')
    # Molded tapered roof, broad at its lower edge and inset on top.
    bottom=[(-.329,-.211,.692),(.329,-.211,.692),(.329,.301,.692),(-.329,.301,.692)]
    top=[(-.244,-.137,.856),(.244,-.137,.856),(.244,.237,.856),(-.244,.237,.856)]
    mesh=bpy.data.meshes.new("Support roof shell")
    mesh.from_pydata(bottom+top,[],[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)])
    mesh.update()
    o=bpy.data.objects.new("Tapered filter hood",mesh)
    bpy.context.collection.objects.link(o)
    polish(o,'metal',.010)
    plate=box((0,-.180,.776),(.454,.031,.179),'teal2',.008)
    plate.rotation_euler.x=-.42
    box((0,.053,.862),(.478,.358,.027),'charcoal',.009)
    # Roof extraction grille, ribbed housing, low green operating indicator.
    for side in (-1,1):
        for j in range(6):
            box((side*.122,-.077+j*.047,.887),(.182,.022,.023),'coldsteel',.003)
        for j in range(3):
            disk((side*.211,-.096+j*.143,.885),.012,.013,'bronze',verts=12)
    box((0,.047,.886),(.057,.274,.021),'yellow',.004)
    for j in range(5):
        box((0,-.049+j*.047,.899),(.048,.026,.008),'charcoal',.002)
    disk((0,.171,.896),.045,.025,'charcoal',verts=24)
    disk((0,.171,.912),.029,.014,'LampLime',verts=24)
    tag('VentRoof')
    for side in (-1,1):
        x=side*.205
        # The original has two open ladder-like sloped braces. Crosspieces
        # and visible intake faces distinguish the station from a tank rack.
        for dx in (-.058,.058):
            truss((x+dx,-.352,.224),(x+dx,-.116,.700),.028,'coldsteel',.038)
        for j in range(4):
            t=.12+j*.245
            y=-.352+(.236*t)
            z=.224+(.476*t)
            truss((x-.058,y,z),(x+.058,y,z),.023,'metal',.026)
        box((x,-.360,.207),(.157,.162,.065),'teal',.015)
        # Beveled intake angled to match the lower brace.
        cap=box((x,-.361,.250),(.118,.115,.028),'recess',.007)
        cap.rotation_euler.x=.40
        axis=(0,-.389,.921)
        disk((x,-.374,.271),.052,.020,'rubber',axis,32)
        disk((x,-.381,.285),.040,.015,'metal',axis,32)
        disk((x,-.385,.294),.029,.008,'charcoal',axis,24)
        # Animated intake rotor is mounted here by industrial_motion.gd.
        disk((x,-.137,.680),.026,.026,'charcoal',(0,-1,0),24)
        disk((x,-.153,.680),.019,.016,'LampAmber',(0,-1,0),20)
        service_plate((side*.258,.111,.427),.226,.141,side)
        hose([(side*.261,.221,.617),(side*.291,.257,.506),(side*.291,.239,.337),(side*.255,.203,.268)],.014,'rubber')
        for z in (.312,.602):
            recessed_fastener((side*.266,.120,z),(side,0,0),.014)
        for j in range(4):
            box((side*.257,.044+j*.047,.572),(.015,.021,.055),'metal',.004)
        tag("IntakeLeft" if side<0 else "IntakeRight")
    # Short hazard stripe on the front sill, not along the entire slab.
    box((0,-.247,.229),(.241,.031,.038),'yellow',.004)
    for i in range(6):
        o=box(((i-2.5)*.035,-.265,.23),(.017,.006,.035),'charcoal',.002)
        o.rotation_euler.y=-.44
    frame_plate((0,.291,.438),(.285,.034,.186))
    for j in range(6):
        box(((j-2.5)*.036,.315,.450),(.014,.013,.105),'metal',.003)
    tag('ServiceGrille')

def export(name, factory, include_foundation=True):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    if include_foundation:
        (teleport_foundation if name in ("teleport_pad","support_station","ore_refinery") else deck)()
    factory()
    # Consolidate single-material parts before export to minimize draw calls.
    for obj in list(bpy.context.scene.objects):
        if obj.type=='CURVE':
            bpy.ops.object.select_all(action='DESELECT')
            obj.select_set(True)
            bpy.context.view_layer.objects.active=obj
            bpy.ops.object.convert(target='MESH')
    for mat in MATS:
        cohort=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.data.materials[0].name==mat]
        if not cohort: continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in cohort:o.select_set(True)
        bpy.context.view_layer.objects.active=cohort[0]
        if len(cohort)>1:bpy.ops.object.join()
        ob=bpy.context.object
        ob.name=mat
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_apply=True,export_yup=True)

def export_assembly(name, foundation, factory):
    """Authored building geometry, grouped for arrival animation only."""
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    groups={}
    def tag(name):
        fresh=[o for o in bpy.context.scene.objects if o.type in ('MESH','CURVE') and not o.get('assembly_group')]
        for ob in fresh: ob['assembly_group']=name
        groups[name]=fresh
    foundation()
    tag('Foundation')
    factory(tag)
    for group, cohort in groups.items():
        parent=bpy.data.objects.new(group,None)
        bpy.context.collection.objects.link(parent)
        for obj in cohort:
            if obj.type=='CURVE':
                bpy.ops.object.select_all(action='DESELECT')
                obj.select_set(True)
                bpy.context.view_layer.objects.active=obj
                bpy.ops.object.convert(target='MESH')
        for mat in MATS:
            parts=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.get('assembly_group')==group and o.data.materials[0].name==mat]
            if not parts: continue
            bpy.ops.object.select_all(action='DESELECT')
            for o in parts:o.select_set(True)
            bpy.context.view_layer.objects.active=parts[0]
            if len(parts)>1:bpy.ops.object.join()
            ob=bpy.context.object
            ob.name=group+'_'+mat
            bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
            ob.parent=parent
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'_assembly.glb')),export_format='GLB',export_apply=True,export_yup=True)

if __name__ == "__main__":
    import sys
    requested = set(sys.argv[sys.argv.index("--")+1:]) if "--" in sys.argv else set()
    if 'teleport_pad_assembly' in requested:
        export_assembly('teleport_pad',teleport_foundation,teleport)
    if 'power_station_assembly' in requested:
        export_assembly('power_station',deck,power)
    if 'support_station_assembly' in requested:
        export_assembly('support_station',teleport_foundation,air)
    for name,factory in [('tool_store',depot),('power_station',power),('teleport_pad',teleport),('support_station',air)]:
        if not requested or name in requested:
            export(name,factory)
