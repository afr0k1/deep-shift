"""Generate original interlocking-brick style miner. Blender 4.x.
blender -b -t 2 -P tools/blender_crew.py -- [path-to-output.glb]
An optional second argument is a .blend file for editing.
Coordinates: +Z up and -Y forward; glTF exports to Godot's +Y up, +Z forward.
"""
import bpy
import math
import sys
from pathlib import Path
from mathutils import Vector

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
TAU = math.tau


def material(name, html, rough=.26, metallic=0.0, emission=0):
    def linear(v):
        return v / 12.92 if v < .04045 else ((v+.055)/1.055)**2.4
    rgb=tuple(linear(int(html[i:i+2],16)/255) for i in (0,2,4))
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*rgb,1)
    p.inputs['Roughness'].default_value=rough
    p.inputs['Metallic'].default_value=metallic
    p.inputs['Coat Weight'].default_value=.21 if rough<.32 and metallic==0 else .025
    p.inputs['Coat Roughness'].default_value=.23
    if emission:
        p.inputs['Emission Color'].default_value=(*rgb,1)
        p.inputs['Emission Strength'].default_value=emission
    return m

teal=material('Deep ocean teal ABS', '006D76')
teallight=material('Petrol blue ABS', '008591')
black=material('Dark moulded rubber', '263340', .34)
gold=material('Ochre ABS', 'FFB91C')
skin=material('Warm yellow ABS', 'FFD34B')
rust=material('Burnt orange ink', 'CF6027', .41)
brown=material('Dark walnut beard ink', '603C34', .38)
dark=material('Carbon ink', '292D32', .39)
pale=material('Ivory reflective ink', 'FFF1CE', .37)
mint=material('Cyan indicator', 'B5F8FF', .21, emission=1.5)
alloy=material('Brushed alloy', 'B3CBD0', .31,.65)
glass=material('Smoked teal polymer', '124B62', .19,.40)
mark=material('Safety lime ink', 'CFE941')
boot_rubber=material('Boot outsole vulcanized graphite', '171D22', .46)
boot_panel=material('Boot shell dark nylon', '354A51', .34)
tread=material('Boot tread blue-black', '283440', .44)
warm_gold=material('Helmet recessed ochre', 'B97816', .31)
deep_teal=material('Backplate inset ABS', '08454E', .29)
reflective=material('Helm lens outer glow', '419FAF', .23, emission=.32)
rubber_joint=material('Glove joint TPE', '172631', .46)

def pivot(name, p=(0,0,0)):
    o=bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(o)
    o.location=p
    return o

def finish(o,name,m,parent=None,bevel=0, smooth=True):
    o.name=name
    o.data.materials.append(m)
    if parent: o.parent=parent
    if smooth:
        for poly in o.data.polygons: poly.use_smooth=True
    if bevel:
        b=o.modifiers.new('Mold edge fillet', 'BEVEL')
        b.width=bevel
        b.segments=2 if bevel <= .0045 else 4
        b.angle_limit=.27
    if bevel or not smooth:
        m=o.modifiers.new('Preserve broad molded faces', 'WEIGHTED_NORMAL')
        m.keep_sharp=True
        m.weight=55
    return o

def shape(name,v,f,m,parent=None,b=0,smooth=True):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(v,[],f)
    mesh.update()
    o=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(o)
    return finish(o,name,m,parent,b,smooth)

def box(name, p, dims, m, parent=None, b=.004, r=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    o=bpy.context.object
    o.dimensions=dims
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler=r
    return finish(o,name,m,parent,b)

def cylinder(name, p, radius, length,m,parent=None, r=(0,0,0),b=.004,n=40):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n, radius=radius, depth=length, location=p)
    o=bpy.context.object
    o.rotation_euler=r
    return finish(o,name,m,parent,b)

def ring_profile(name,rings,m,parent=None,sx=1,sy=1,cy=0,n=52):
    v=[(sx*r*math.cos(TAU*i/n), cy+sy*r*math.sin(TAU*i/n),z) for r,z in rings for i in range(n)]
    f=[tuple(reversed(range(n)))]+[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(rings)-1) for i in range(n)]+[tuple(range((len(rings)-1)*n,len(rings)*n))]
    return shape(name,v,f,m,parent)

def soft_shell(name, pos, layers, mat, parent, exponent=.48, count=32):
    """Loft molded rounded-rectangle sections, with one continuous sidewall."""
    vx, vy, vz = pos
    v=[]
    for half_x, half_y, z in layers:
        for i in range(count):
            angle=TAU*i/count
            u, w=math.cos(angle), math.sin(angle)
            v.append((vx + half_x*math.copysign(abs(u)**exponent,u),
                      vy + half_y*math.copysign(abs(w)**exponent,w),vz+z))
    f=[tuple(reversed(range(count)))]
    f += [(j*count+i,j*count+(i+1)%count,(j+1)*count+(i+1)%count,(j+1)*count+i)
          for j in range(len(layers)-1) for i in range(count)]
    f.append(tuple(range((len(layers)-1)*count,len(v))))
    o=shape(name,v,f,mat,parent)
    o.data.polygons[0].use_smooth=False
    o.data.polygons[-1].use_smooth=False
    return o

def beside(name,a,b,width,depth,m,parent,bv=.002):
    a=Vector(a); b=Vector(b); axis=b-a
    o=box(name,(a+b)*.5,(width,depth,axis.length),m,parent,bv)
    o.rotation_euler=axis.to_track_quat('Z','Y').to_euler()
    return o

def strut(name,a,b,r,m,parent,bv=.002):
    a=Vector(a); b=Vector(b); axis=b-a
    o=cylinder(name,(a+b)*.5,r,axis.length,m,parent,b=bv)
    o.rotation_euler=axis.to_track_quat('Z','Y').to_euler()
    return o

def sweep_tube(name,points,r,m,parent,res=8):
    v=[]
    for j,p in enumerate(points):
        p=Vector(p)
        tang=(Vector(points[min(len(points)-1,j+1)])-Vector(points[max(0,j-1)])).normalized()
        u=tang.cross(Vector((0,0,1))).normalized()
        if u.length < .1: u=tang.cross(Vector((0,1,0))).normalized()
        w=tang.cross(u).normalized()
        v += [tuple(p+r*(math.cos(k*TAU/res)*u+math.sin(k*TAU/res)*w)) for k in range(res)]
    f=[tuple(reversed(range(res)))]+[(j*res+i,j*res+(i+1)%res,(j+1)*res+(i+1)%res,(j+1)*res+i) for j in range(len(points)-1) for i in range(res)] + [tuple(range((len(points)-1)*res,len(points)*res))]
    return shape(name,v,f,m,parent)

def flat_print(name,points,m,parent,y=-.084):
    return shape(name,[(x,y,z) for x,z in points],[tuple(range(len(points)))],m,parent,smooth=False)

def decal_rect(name,x,z,w,h,m,parent,y=-.084):
    return flat_print(name,[(x-w/2,z-h/2),(x+w/2,z-h/2),(x+w/2,z+h/2),(x-w/2,z+h/2)],m,parent,y)

waist=pivot('Waist')
box('Hip yoke', (0,0,.227),(.231,.155,.069),black,waist,.007)
for sign,part in ((-1,'Left'),(1,'Right')):
    leg=pivot('Leg'+part,(sign*.065,0,.222))
    # One continuous stepped side profile, rounded hinge at pelvis, flat toe box.
    profile=[(-.104,-.219),(.072,-.219),(.072,-.071),(.064,-.037),
             (.05,-.012),(.021,.017),(-.029,.026),(-.057,.008),
             (-.068,-.025),(-.068,-.143),(-.104,-.163)]
    v=[(x,y,z) for x in [-.062,.062] for y,z in profile]
    n=len(profile)
    f=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)]
    shape('Molded hinge leg '+part,v,f,teal,leg,.008)
    # Outsole retains original ground height; rounded edges and contrasting
    # midsole deliberately read in three-quarter views rather than underneath.
    soft_shell('Rounded safety outsole '+part,(0,-.019,-.218),
               [(.058,.093,0),(.065,.098,.006),(.065,.098,.016),(.061,.095,.023)],
               boot_rubber,leg,.40)
    soft_shell('Overmoulded boot upper '+part,(0,-.021,-.200),
               [(.059,.092,0),(.062,.092,.008),(.059,.090,.025),(.049,.083,.037)],
               boot_panel,leg,.40)
    soft_shell('Steel toe safety cap '+part,(0,-.085,-.196),
               [(.053,.030,0),(.060,.033,.007),(.057,.031,.028),(.046,.025,.040)],
               black,leg,.48)
    box('Sole contrast welt '+part,(0,-.111,-.199),(.103,.012,.008),teallight,leg,.003)
    for edge in (-1,1):
        for j in range(6):
            box('Side lug rib '+part+str(edge)+str(j),(edge*.061,-.088+j*.026,-.207),
                (.009,.014,.017),tread,leg,.002,(.12*(j%2),0,edge*.12))
    for j in (-1,0,1):
        box('Front lug '+part+str(j),(j*.031,-.112,-.210),(.023,.011,.012),
            tread,leg,.002,(0,j*.1,0))
    box('Reflective shin band '+part,(0,-.069,-.128),(.094,.002,.014),pale,leg,.0006)
    box('Kneepad resilient collar '+part,(0,-.073,-.084),(.096,.023,.067),rubber_joint,leg,.011)
    box('Knee impact plate '+part,(0,-.088,-.086),(.073,.017,.043),gold,leg,.009,(.15,0,0))
    for j in (0,1,2):
        box('Knee flex channel '+part+str(j),((j-1)*.018,-.096,-.085),(.005,.004,.023),
            warm_gold,leg,.002,(.15,0,0))
    box('Knee tether return '+part,(0,.070,-.095),(.094,.012,.022),teallight,leg,.004)
    cylinder('Pin end '+part,(sign*.061,.012,-.011),.033,.007,teallight,leg,(0,math.pi/2,0),.002)
    for i in range(3):
        box('Sole tread '+part+str(i),(0,-.075+.05*i,-.217),(.102,.022,.006),dark,leg,.002)

torso=pivot('Torso')
# Broad shoulder and tapered waist on the front and back trophy plates.
verts=[(x,-.083,z) for x,z in [(-.106,.252),(.106,.252),(.141,.432),(.117,.472),(-.117,.472),(-.141,.432)]]
verts+= [(x,.078,z) for x,y,z in verts]
shape('Tapered minifig torso',verts,[(0,1,2,3,4,5),(11,10,9,8,7,6)]+[(j,j+6,(j+1)%6+6,(j+1)%6) for j in range(6)],teal,torso,.008)
# UV-free vest prints generated as thin flat vector decals with original badge.
flat_print('Vest left panel',[(-.095,.272),(-.048,.267),(-.059,.436),(-.113,.438)],gold,torso)
flat_print('Vest right panel',[(.047,.267),(.095,.272),(.113,.438),(.062,.435)],gold,torso)
for sign in [-1,1]:
    decal_rect('Vest lower reflective tape',sign*.073,.334,.043,.012,pale,torso,-.085)
    decal_rect('Vest utility pocket',sign*.075,.311,.048,.023,rust,torso,-.085)
    decal_rect('Trim edge',sign*.068,.399,.025,.006,pale,torso,-.085)
decal_rect('Center zipper',0,.368,.012,.152,black,torso)
decal_rect('Zipper pull',.003,.397,.012,.023,alloy,torso,-.086)
decal_rect('Printed safety belt',0,.275,.204,.023,black,torso,-.085)
box('Machined buckle',(0,-.088,.274),(.043,.008,.027),alloy,torso,.003)
box('Buckle insert',(0,-.094,.274),(.022,.003,.012),black,torso,.001)
flat_print('Survey team patch',[(.05,.42),(.096,.42),(.096,.386),(.073,.376),(.05,.386)],black,torso,-.086)
flat_print('Original mountain icon',[(.055,.389),(.069,.409),(.076,.398),(.082,.407),(.092,.389)],pale,torso,-.087)
for sign,part in ((-1,'Left'),(1,'Right')):
    arm=pivot('Arm'+part,(sign*.117,0,.432))
    # Rounded elbow blends a sequence of fully molded radial sections.
    center=[(0,0,0,.04),(sign*.021,0,-.016,.057),(sign*.038,.003,-.05,.052),
            (sign*.05,-.002,-.092,.047),(sign*.053,-.017,-.119,.045),
            (sign*.055,-.044,-.143,.039),(sign*.055,-.062,-.158,.032)]
    v=[]
    for i,(x,y,z,r) in enumerate(center):
        p=Vector((x,y,z))
        axis=Vector(center[min(len(center)-1,i+1)][:3])-Vector(center[max(0,i-1)][:3])
        axis=axis.normalized()
        u=Vector((1,0,0))-axis*axis.x
        u.normalize()
        w=axis.cross(u)
        v += [tuple(p+r*(math.cos(TAU*j/36)*u+math.sin(TAU*j/36)*w)) for j in range(36)]
    n=36
    f=[tuple(reversed(range(n)))]+[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(center)-1) for j in range(n)]+[tuple(range((len(center)-1)*n,len(center)*n))]
    shape('Curved sleeve '+part,v,f,teal,arm)
    strut('Bright cuff '+part,(sign*.055,-.044,-.143),(sign*.055,-.062,-.158),.035,pale,arm)
    palm=pivot('Grip'+part,(sign*.055,-.068,-.168))
    palm.parent=arm
    palm.rotation_euler=(.06,0,sign*.08)
    # ABS C-grip: solid swept ring sector with beveled finger tips; gap points forward.
    v=[]
    n=40
    for i in range(n+1):
        a=math.radians(-48+276*i/n)
        for radius,z in [(.041,-.019),(.041,.019),(.023,.019),(.023,-.019)]:
            v.append((radius*math.cos(a),radius*math.sin(a)-.019,z))
    f=[(3,2,1,0)]+[(i*4+j,(i+1)*4+j,(i+1)*4+(j+1)%4,i*4+(j+1)%4) for i in range(n) for j in range(4)]+[tuple(range(n*4,n*4+4))]
    shape('Open C-grip '+part,v,f,black,palm,.004)
    # Molded reinforced knuckles sit on top of the original ring sector,
    # leaving the mouth and center open for the held tool mesh.
    for j in range(3):
        a=math.radians(92+j*42)
        box('Impact glove knuckle '+part+str(j),
            (.031*math.cos(a),.031*math.sin(a)-.019,.022),
            (.021,.012,.009),warm_gold,palm,.003,(0,0,a+math.pi/2))
    cylinder('Wrist pin '+part,(0,.012,.015),.021,.031,black,palm,(math.pi/2,0,0))
    cylinder('Wrist boot cuff '+part,(0,.025,.014),.024,.012,rubber_joint,palm,(math.pi/2,0,0),.002,28)

head=pivot('Head',(0,0,.471))
cylinder('Neck post',(0,0,.013),.052,.039,gold,head)
ring_profile('Smooth cylindrical head',[(.084,.018),(.097,.024),(.103,.035),(.105,.058),(.105,.128),(.102,.146),(.094,.159),(.084,.162)],skin,head)
cylinder('Head stud',(0,0,.168),.047,.025,skin,head)
# Ink mapped directly to the curved face; no transparent quad outlines.
def face_point(x,z,offset=.0012):
    return (x,-math.sqrt(.105**2-x*x)-offset,z)
def face_oval(name,x,z,w,h,m,offset=.0012):
    coords=[(x+w*math.cos(i*TAU/32),z+h*math.sin(i*TAU/32)) for i in range(32)]
    center=face_point(x,z,offset)
    return shape(name,[center]+[face_point(a,b,offset) for a,b in coords],[(0,i+1,(i+1)%32+1) for i in range(32)],m,head,smooth=False)

for s in [-1,1]:
    face_oval('Printed eye',s*.038,.103,.010,.014,dark)
    face_oval('Eye catchlight',s*.038-.002,.109,.0032,.004,pale,.0021)
    face_oval('Cheek print',s*.065,.075,.011,.0035,rust,.0015)
    pts=[face_point(s*.04+i*.008,.126-i*s*.0012,.0015) for i in range(-2,3)]
    sweep_tube('Printed brow',pts,.0019,brown,head)
pts=[face_point(i*.004,.061+.00019*i*i,.0015) for i in range(-6,7)]
sweep_tube('Smile ink',pts,.0023,dark,head)
for x,z in [(-.042,.058),(-.035,.051),(-.038,.063),(.042,.058),(.036,.052),(.043,.064),(.021,.044),(0,.041),(-.021,.044)]:
    face_oval('Printed stubble',x,z,.0018,.0016,brown,.0021)

helmet=pivot('HardHat',(0,0,.471))
ring_profile('Molded swept hard hat',[(.11,.139),(.126,.143),(.131,.150),(.131,.162),(.127,.177),(.122,.196),(.108,.214),(.082,.232),(.045,.243),(.012,.249)],gold,helmet,1.045,.94)
ring_profile('Extended hard hat peak',[(.134,.136),(.141,.14),(.146,.145),(.143,.15),(.135,.153)],gold,helmet,1.03,1.06,-.019)
box('Crown rib',(0,-.007,.242),(.032,.118,.023),gold,helmet,.01)
for s in [-1,1]:
    box('Helmet side tab',(s*.115,.017,.155),(.044,.075,.026),gold,helmet,.007)
    box('Vent cassette '+str(s),(s*.121,.036,.189),(.017,.077,.023),warm_gold,helmet,.006,(.12,s*.16,0))
    for i in range(3):
        box('Recessed helmet vent slot '+str(i),(s*.131,.016+i*.019,.191-i*.002),
            (.004,.010,.008),dark,helmet,.001,(.12,s*.16,0))
box('Hard hat rear retention dial',(0,.123,.152),(.051,.031,.032),black,helmet,.007)
for j in range(5):
    box('Harness adjustment spline '+str(j),((j-2)*.008,.141,.152),(.004,.006,.02),
        warm_gold,helmet,.001)
for i in (-1,1):
    # Follow the shell's horizontal ellipse, never a floating straight chord.
    arc=[-.88+.105*j for j in range(16)]
    curve=[(i*.1297*math.cos(a),.1167*math.sin(a),.188) for a in arc]
    sweep_tube('Helmet mould parting rib '+str(i),curve,.0023,warm_gold,helmet)
box('Lamp socket',(0,-.125,.183),(.087,.044,.073),black,helmet,.014)
cylinder('Lamp ribbed shock bezel',(0,-.149,.183),.035,.030,rubber_joint,helmet,(math.pi/2,0,0),.004,40)
cylinder('Lamp polished reflector',(0,-.164,.183),.028,.012,alloy,helmet,(math.pi/2,0,0),.002)
cylinder('Lamp outer lens tint',(0,-.171,.183),.024,.007,reflective,helmet,(math.pi/2,0,0),.001)
cylinder('Lamp core',(0,-.175,.183),.015,.004,mint,helmet,(math.pi/2,0,0),.001)
for i in range(8):
    a=TAU*i/8
    box('Bezel grip rib '+str(i),(.033*math.cos(a),-.154,.183+.033*math.sin(a)),
        (.008,.021,.005),boot_panel,helmet,.001,(0,-a,0))
for s in [-1,1]:
    box('Overlay lamp grills',(s*.013,-.176,.183),(.002,.003,.021),alloy,helmet,.001)

pack=pivot('Backpack')
box('Breather frame',(0,.126,.373),(.213,.14,.189),black,pack,.023)
soft_shell('Rounded backpack cartridge',(0,.179,.374),
           [(.051,.037,-.079),(.064,.046,-.073),(.069,.048,-.059),(.069,.050,.054),(.063,.045,.072),(.049,.040,.080)],
           gold,pack,.37)
box('Rear battery cartridge inset',(0,.220,.381),(.091,.018,.105),deep_teal,pack,.009)
for i in (-1,1):
    box('Battery clamp vertical rail '+str(i),(i*.046,.225,.383),(.012,.014,.087),alloy,pack,.004)
    box('Battery frame corner shoe '+str(i),(i*.045,.225,.335),(.022,.016,.018),black,pack,.004)
box('Pack manifold bridge',(0,.181,.453),(.168,.046,.026),teallight,pack,.006)
for s in [-1,1]:
    cylinder('Side bottle',(s*.096,.157,.363),.044,.157,teallight,pack,b=.01)
    cylinder('Quick lock valve',(s*.096,.157,.451),.025,.032,alloy,pack)
    cylinder('Bottle band',(s*.096,.157,.337),.045,.029,black,pack)
    curve=[(s*(.101+.028*math.sin(math.pi*i/16)),.174+.042*math.sin(math.pi*i/16),.401-.072*i/16) for i in range(17)]
    sweep_tube('Bendable breathing hose',curve,.009,black,pack)
for i in range(4):
    box('Rear vent',(0,.213,.346+i*.017),(.091,.003,.007),black,pack,.002)
box('Reflective pack trim',(0,.215,.424),(.089,.004,.014),pale,pack,.002)
for s in [-1,1]: box('Battery marker',(s*.017,.216,.449),(.015,.004,.008),mark,pack,.002)

# Game-camera detail pass. Larger accent groups survive the wide strategic
# camera; smaller molded fasteners and tooling remain legible on close inspection.
for sign,part in ((-1,'Left'),(1,'Right')):
    leg=bpy.data.objects['Leg'+part]
    arm=bpy.data.objects['Arm'+part]
    face_dir=(0,math.pi/2,0)
    # Molded ankle sidewall, outsole grooves, and separate shin inserts.
    box('Side boot heel counter '+part,(sign*.060,.007,-.186),(.010,.102,.049),black,leg,.005)
    box('Side boot inlay '+part,(sign*.065,-.013,-.181),(.006,.055,.014),teallight,leg,.003)
    cylinder('Hinge service cap '+part,(sign*.065,.012,-.011),.019,.008,black,leg,face_dir,.002,24)
    cylinder('Stamped axle dot '+part,(sign*.071,.012,-.011),.010,.006,alloy,leg,face_dir,.001,18)
    for i in range(3):
        box('Toe drainage groove '+part,((i-1)*.025,-.111,-.185),(.009,.004,.014),teallight,leg,.002,(0,.27,0))
    for i in range(2):
        cylinder('Shin pad rivet '+part,((i-.5)*.064,-.081,-.085),.005,.004,alloy,leg,(math.pi/2,0,0),.001,16)
    box('Cuff button '+part,(sign*.084,-.057,-.147),(.008,.025,.02),gold,arm,.003)
    box('Injection shoulder reinforcement '+part,(sign*.066,-.019,-.046),(.026,.068,.071),teallight,arm,.010,(0,sign*.27,0))
    box('Arm crescent seam '+part,(sign*.073,-.029,-.076),(.023,.055,.014),gold,arm,.003,(.245,sign*.30,.22*sign))
    box('Reflective shoulder square '+part,(sign*.070,-.047,-.045),(.023,.012,.030),pale,arm,.007,(0,sign*.28,0))

    # Ribbed helmet height key originally molded on the inner liner.
    cylinder('Hard hat accessory lug '+part,(sign*.133,-.028,.152),.025,.016,black,helmet,face_dir,.004,28)
    cylinder('Keyed ochre lug cap '+part,(sign*.145,-.028,.152),.017,.010,gold,helmet,face_dir,.003,24)
    box('Helmet reflective side patch '+part,(sign*.127,.046,.179),(.008,.042,.013),pale,helmet,.003,(.18,sign*.1,0))
    box('Chin strap hinge '+part,(sign*.104,-.009,.109),(.014,.028,.052),black,head,.005,(.29,-sign*.10,0))

    # Webbing beneath the manifold with hardware and orange work loops.
    box('Rear webbing strip '+part,(sign*.057,.083,.383),(.035,.014,.165),rust,torso,.002)
    box('Waist tool hook '+part,(sign*.111,.038,.263),(.014,.044,.058),gold,waist,.004,(.13,0,0))
    cylinder('Pressure gauge collar '+part,(sign*.082,.198,.451),.018,.024,black,pack,(math.pi/2,0,0),.003,24)
    cylinder('Pressure glass '+part,(sign*.082,.211,.451),.012,.006,glass,pack,(math.pi/2,0,0),.001,24)
    box('Pressure needle '+part,(sign*.083,.216,.450),(.013,.002,.003),pale,pack,.001,(0,sign*.52,0))
    for i in range(4):
        box('Air tank dash '+part,(sign*.108,.195,.382-i*.020),(.023,.005,.006),pale,pack,.002)

box('Backpack lock bar',(0,.217,.396),(.092,.012,.019),black,pack,.004)
box('Embossed filter badge',(0,.226,.398),(.052,.006,.014),rust,pack,.003)
box('Lamp housing amber switch',(0,-.125,.220),(.044,.018,.009),rust,helmet,.003)
for i in range(3):
    box('Front vent daylight port',(0,-.173,.137+i*.004),(.048+.011*i,.005,.0025),dark,helmet,.0007)
decal_rect('Radio front grille field',-.074,.395,.034,.039,dark,torso,-.087)
for i in range(3):
    decal_rect('Radio print grille',-.074,.388+i*.009,.020,.0025,alloy,torso,-.089)
decal_rect('Radio power indicator',-.083,.409,.006,.006,mark,torso,-.089)
decal_rect('Harness right catch',.066,.359,.032,.011,dark,torso,-.087)
decal_rect('Harness right steel insert',.066,.359,.019,.004,alloy,torso,-.089)

args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
out=Path(args[0] if args else 'game/assets/crew_miner.glb').resolve()
out.parent.mkdir(parents=True,exist_ok=True)
if len(args)>1:
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(args[1]).resolve()))
# Bake non-destructively for the game: each independently posed part is one
# glTF MeshInstance with materials, rather than a node per modeled detail.
for group in [o for o in bpy.context.scene.objects if o.type == 'EMPTY']:
    meshes=[o for o in group.children if o.type == 'MESH']
    if not meshes: continue
    for o in meshes:
        bpy.context.view_layer.objects.active=o
        for modifier in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes: o.select_set(True)
    bpy.context.view_layer.objects.active=meshes[0]
    bpy.ops.object.join()
    meshes[0].name=f'{group.name}Geometry'
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_apply=True)
# Use renderer-specific palettes for GL and Forward+; Mobile and unknown renderers retain the original.
# Both variants derive from the same just-exported source geometry.
import importlib.util
spec = importlib.util.spec_from_file_location("batch_miner_materials", Path(__file__).with_name("batch_miner_materials.py"))
palette_module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(palette_module)
palette_module.batch(out, out.with_name(out.stem + "_compat.glb"))
palette_module.batch(out, out.with_name(out.stem + "_linear.glb"), "linear")
