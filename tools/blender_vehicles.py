"""Generate editable, studded Granite Grinder and glTF runtime models in Blender.
blender -b -t 2 -P tools/blender_vehicles.py -- /path/to/complete.zip game/assets/vehicles
The 2x4 plate is adapted from the official LDraw library; see docs/ART_CREDITS.md.
"""
import math
import sys
import zipfile
from pathlib import Path
import bpy
import bmesh
from mathutils import Matrix, Vector

ARCHIVE, OUTPUT = sys.argv[sys.argv.index("--") + 1:]
LIB = zipfile.ZipFile(ARCHIVE)
NAMES = {n.lower(): n for n in LIB.namelist()}
OUT = Path(OUTPUT)
OUT.mkdir(parents=True, exist_ok=True)
PITCH = .112

def linear(channel):
    channel /= 255.0
    return channel / 12.92 if channel <= .04045 else ((channel + .055) / 1.055) ** 2.4

def material(name, color, rough=.26, metal=0, emission=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get('Principled BSDF')
    rgba = tuple(linear(color >> i & 255) for i in [16,8,0]) + (1,)
    m.diffuse_color = rgba
    b.inputs['Base Color'].default_value = rgba
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = .18 if metal == 0 else .03
    if emission:
        b.inputs['Emission Color'].default_value = rgba
        b.inputs['Emission Strength'].default_value = emission
    return m

def child(obj, root, material):
    obj.parent = root
    obj.data.materials.append(material)
    return obj

def bevel(obj, width, segments=2):
    b = obj.modifiers.new('Injection molded radius','BEVEL')
    b.width = width
    b.segments = segments
    b.affect = 'EDGES'
    n = obj.modifiers.new('Face-weighted highlights','WEIGHTED_NORMAL')
    n.keep_sharp = True
    return obj

def block(root, name, p, size, mat, radius=.006, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=p)
    o = bpy.context.object
    o.name = name
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler.z = angle
    return bevel(child(o,root,mat),radius)

def cylinder(root,name,p,r,h,mat,n=24,axis='z',r2=None,edge=True):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=n,radius=r,depth=h,location=p)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r2,depth=h,location=p)
    o=bpy.context.object
    o.name=name
    if axis=='x': o.rotation_euler.y=math.pi/2
    if axis=='y': o.rotation_euler.x=math.pi/2
    for polygon in o.data.polygons:
        if len(polygon.vertices) <= 4: polygon.use_smooth=True
    child(o,root,mat)
    return bevel(o,.002) if edge else o

def empty(name,root=None,location=(0,0,0)):
    o=bpy.data.objects.new(name,None)
    bpy.context.collection.objects.link(o)
    o.parent=root
    o.location=location
    return o

def studs(root,x,y,z,nx,ny,m):
    for i in range(nx):
        for j in range(ny):
            cylinder(root,'Clutch stud',(x+(i-(nx-1)/2)*PITCH,y+(j-(ny-1)/2)*PITCH,z),
                     .0335,.023,m,20)

def ldraw_triangles(name, used, transform=Matrix.Identity(4), inverted=False):
    key=name.lower().replace('\\','/')
    resolved=next((NAMES[k] for k in ('ldraw/parts/'+key,'ldraw/p/'+key) if k in NAMES))
    used.add(resolved)
    invert_next=False
    clockwise=False
    for line in LIB.read(resolved).decode('utf-8-sig',errors='replace').splitlines():
        p=line.split()
        if p[:3]==['0','BFC','INVERTNEXT']:
            invert_next=True
        elif p[:3]==['0','BFC','CERTIFY'] and len(p)>3:
            clockwise=p[3]=='CW'
        elif len(p)>2 and p[0]=='1':
            v=list(map(float,p[2:14]))
            mat=Matrix((v[3:6]+[v[0]],v[6:9]+[v[1]],v[9:12]+[v[2]],[0,0,0,1]))
            yield from ldraw_triangles(' '.join(p[14:]),used,transform@mat,
                                      (inverted ^ invert_next ^ (mat.to_3x3().determinant()<0)))
            invert_next=False
        elif p and p[0] in ('3','4'):
            v=list(map(float,p[2:]))
            pts=[]
            for n in range(0,len(v),3):
                x,y,z=transform@Vector(v[n:n+3])
                pts.append((x*PITCH/20,z*PITCH/20,-y*PITCH/20))
            if inverted ^ clockwise: pts.reverse()
            yield pts[:3]
            if len(pts)==4: yield (pts[0],pts[2],pts[3])

def plate(root,name,p,mat,used):
    vertices=[]
    for tri in ldraw_triangles('3020.dat',used): vertices.extend(tri)
    mesh=bpy.data.meshes.new('Community LDraw 3020 mesh')
    mesh.from_pydata(vertices,[],[(i,i+1,i+2) for i in range(0,len(vertices),3)])
    bm=bmesh.new(); bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.00005)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(mesh); bm.free()
    o=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(o)
    o.location=p
    return bevel(child(o,root,mat),.0014,2)

def rod(root,name,one,two,r,mat):
    a,b=Vector(one),Vector(two)
    o=cylinder(root,name,(a+b)*.5,r,(b-a).length,mat,20)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return o

def wedge(root,name,p,width,outline,mat):
    points=[(side*width/2,y,z) for side in (-1,1) for y,z in outline]
    n=len(outline)
    polys=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    polys.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(points,[],polys)
    bm=bmesh.new(); bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(mesh); bm.free()
    o=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(o)
    o.location=p
    return bevel(child(o,root,mat),.007)

def equipment(kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root=empty(kind)
    solid=material('Charcoal molded ABS',0x1B2529,.26)
    rubber=material('Flexible track compound',0x13181C,.62)
    sand=material('Safety yellow molded ABS',0xE9A421,.25)
    teal=material('Dark turquoise molded ABS',0x166861,.23)
    red=material('Oxide red inserts',0xA83C25,.29)
    steel=material('Brushed hardened shank',0x63757C,.32,.6)
    glass=material('Smoky blue windshield',0x3B778A,.15,.19)
    white=material('Cream light tile',0xFFF0B2,.25,0,.8)
    ember=material('Amber beacon',0xF57C23,.22,0,.55)
    used=set()
    heavy=kind=='granite_grinder'
    block(root,'Brick spine',(0,.014,.235),(.62,.85,.115),solid,.014)
    block(root,'Interlocking teal base',(0,.046,.319),(.57,.74,.071),teal,.010)
    plate(root,'2 x 4 rear service deck',(0,.269,.391),teal,used)
    if not heavy:
        for side in (-1,1):
            x=side*.286
            block(root,'Lower brick sponson',(x,.04,.247),(.097,.82,.16),solid,.014)
            studs(root,x,.0,.341,1,6,sand)
            for y in (-.277,.334):
                cylinder(root,'Drive sprocket',(side*.36,y,.145),.118,.082,solid,32,'x')
                cylinder(root,'Recessed yellow axle socket',(side*.416,y,.145),.069,.029,sand,28,'x')
                cylinder(root,'Axle pin',(side*.435,y,.145),.023,.022,steel,12,'x')
            for y in (-.115,.06,.221):
                cylinder(root,'Pressed steel running wheel',(side*.385,y,.131),.077,.104,steel,24,'x')
            for z in (.043,.253):
                for i in range(13):
                    y=-.30+i*.052
                    block(root,'Individual interlocking track shoe',(side*.379,y,z),(.132,.049,.038),rubber,.008)
                    block(root,'Raised track grouser',(side*.379,y,z+(.021 if z<.1 else -.021)),(.123,.016,.014),solid,.003)
            for sign in (-1,1):
                for step in range(1,8):
                    t=math.pi*step/8
                    y=(.32 if sign>0 else -.30)+sign*math.sin(t)*.122
                    o=block(root,'Return track shoe',(side*.379,y,.15+math.cos(t)*.112),(.132,.046,.037),rubber,.007)
                    o.rotation_euler.x=-sign*t
            block(root,'Brick side armor',(side*.31,.078,.349),(.10,.51,.073),sand,.011)
            for i in range(4):
                cylinder(root,'Technic dark pin',(side*.365,-.14+i*.112,.355),.023,.012,solid,18,'x')
            block(root,'Forward bumper brick',(side*.251,-.348,.314),(.14,.155,.104),sand,.01)
            block(root,'Head lamp tile',(side*.254,-.434,.347),(.073,.021,.047),white,.006)
            rod(root,'Lift ram - outer',(side*.273,-.015,.412),(side*.24,-.33,.342),.029,solid)
            rod(root,'Hydraulic shaft',(side*.24,-.24,.367),(side*.21,-.51,.313),.016,steel)
    if heavy:
        cage=material('Copper brown roll cage',0xA05B2F,.28)
        lime=material('Lime marker lens',0xB9E82B,.24,0,.7)
        gray=material('Cool grey Technic molding',0x8B949B,.27)
        for side in (-1,1):
            foot=empty('FootLeft' if side<0 else 'FootRight',root,(side*.282,.015,0))
            block(foot,'Runner toe steel spine',(0,-.136,.064),(.188,.43,.075),gray,.016)
            wedge(foot,'Beveled climbing ski',(0,0,0),.198,
                  [(-.395,.079),(-.20,.142),(.24,.142),(.275,.067),(-.395,.067)],gray)
            # Replaceable soles are separated from the load-bearing spine.
            # Their gaps remain visible at cave-view scale, rather than a solid shoe.
            for j in range(6):
                y=-.323+j*.100
                block(foot,'Individual elastomer traction pad',(0,y,.034),(.211,.083,.045),rubber,.008)
                for q in (-1,1):
                    block(foot,'Triplex steel traction cleat',(q*.053,y,.022),(.092,.027,.019),steel,.004)
                    cylinder(foot,'Countersunk sole bolt',(q*.072,y,.070),.015,.009,solid,12)
                block(foot,'Toe pad outer index marker',(side*.111,y,.047),(.017,.041,.018),gray,.004)
            # Retail's long, broad ski, stepped gray/black hip stack and striped toe.
            block(foot,'Gray lower ski plate',(0,-.045,.094),(.224,.63,.036),gray,.008)
            studs(foot,0,-.315,.122,2,1,gray)
            for py in (-.22,.21):
                cylinder(foot,'Lime runner marker',(side*.091,py,.133),.026,.018,lime,20)
            wedge(foot,'Lifted toe wear shield',(0,0,0),.215,
                  [(-.393,.083),(-.341,.091),(-.250,.124),(-.237,.147),(-.393,.112)],steel)
            wedge(foot,'Dark striped toe housing',(0,0,0),.18,
                  [(-.262,.133),(-.176,.206),(-.135,.206),(-.135,.133)],solid)
            for k in range(3):
                o=block(foot,'Yellow toe warning bar',(-.056+k*.056,-.218,.172),(.019,.079,.010),sand,.002)
                o.rotation_euler.x=.68
                o.rotation_euler.z=-.29
            block(foot,'Dark vibration isolator',(0,.105,.157),(.184,.260,.084),rubber,.009)
            for y in (.026,.109,.195):
                block(foot,'Stacked compression isolator leaf',(0,y,.173),(.207,.028,.070),solid,.005)
            block(foot,'Upper load spreading plate',(0,.052,.223),(.202,.287,.042),gray,.009)
            plate(foot,'Horizontal attachment plate',(0,.07,.274),gray,used).scale=(.44,.69,1)
            for y in (-.136,.075,.216):
                cylinder(foot,'Stabilizing joint socket',(side*.088,y,.186),.036,.025,teal,20,'x')
                cylinder(foot,'Locking axle nut',(side*.107,y,.186),.020,.016,solid,12,'x')
                cylinder(foot,'Joint axial retaining bolt',(side*.115,y,.186),.009,.008,steel,12,'x')
            for j in range(3):
                block(foot,'Black horizontal knee link',(0,-.042+j*.063,.297+j*.023),(.25,.054,.032),solid,.009)
                cylinder(foot,'Yellow exposed knee pivot',(side*.118,-.042+j*.063,.313+j*.023),.022,.013,sand,20)
            rod(foot,'Large painted ram sleeve',(side*.013,.136,.205),(side*.026,.109,.317),.039,teal)
            rod(foot,'Primary exposed telescoping shaft',(side*.026,.109,.304),(side*.036,.039,.384),.022,steel)
            rod(foot,'Ram sleeve lower seal ring',(side*.013,.136,.227),(side*.016,.131,.246),.045,solid)
            rod(foot,'Ram sleeve upper wiper ring',(side*.025,.111,.301),(side*.028,.105,.320),.044,sand)
            cylinder(foot,'Forked hip outer casting',(side*.096,.044,.369),.063,.045,gray,24,'x')
            cylinder(foot,'Recessed hip stub axle',(side*.123,.044,.369),.038,.017,solid,20,'x')
            cylinder(foot,'Hip retaining face',(side*.136,.044,.369),.024,.012,steel,12,'x')
            for k in range(5):
                a=k*math.tau/5
                cylinder(foot,'Hip flange captive nut',(side*.134,.044+.043*math.cos(a),.369+.043*math.sin(a)),.009,.010,solid,10,'x')
            rod(foot,'Trailing bogie actuator barrel',(side*.069,.166,.208),(side*.073,.093,.316),.029,solid)
            rod(foot,'Trailing bogie exposed shaft',(side*.073,.093,.316),(side*.067,.046,.362),.015,steel)
            # Orange pressure return routed over the moving knuckle.
            cable=[(side*.069,-.046,.207),(side*.089,-.081,.241),(side*.091,-.083,.277),
                   (side*.076,-.073,.315),(side*.052,-.057,.349),(side*.043,-.043,.354)]
            for j in range(len(cable)-1):
                rod(foot,'Flexible ram fluid return',cable[j],cable[j+1],.011,red)
            rod(foot,'Return fitting locknut',cable[0],(side*.061,-.040,.202),.017,steel)
        wedge(root,'Sloped cab base',(0,0,0),.55,
              [(-.35,.394),(-.30,.481),(.308,.481),(.334,.418),(.208,.365),(-.239,.365)],gray)
        # Long squared rear crossbeam with downturned gray ends from PC and manual.
        block(root,'Raised gray rear crossbeam',(0,.286,.677),(.755,.164,.063),gray,.012)
        for side in (-1,1):
            wedge(root,'Downturned rear wing',(side*.346,0,0),.075,
                  [(.232,.659),(.340,.699),(.400,.647),(.400,.492),(.324,.478),(.324,.607)],gray)
            for i in range(4):
                o=block(root,'Rear beam safety stripe',(side*(.183+.040*i),.281,.713),(.022,.100,.006),solid,.001)
                o.rotation_euler.z=.44
                o=block(root,'Rear beam yellow stripe',(side*(.203+.040*i),.281,.714),(.018,.100,.006),sand,.001)
                o.rotation_euler.z=.44
            cylinder(root,'Lime rear lamp', (side*.123,.26,.735),.032,.035,lime,24)
        block(root,'Teal generator at rear',(0,.195,.519),(.465,.23,.147),teal,.017)
        studs(root,0,.197,.606,4,2,teal)
        for side in (-1,1):
            block(root,'Generator lift-off side panel',(side*.233,.190,.528),(.027,.149,.073),gray,.008)
            for i in range(4):
                block(root,'Stamped air duct vent lip',(side*.251,.151+i*.025,.529),(.015,.009,.041),solid,.002)
            for y in (.129,.257):
                cylinder(root,'Generator hinge pin',(side*.25,y,.491),.013,.018,steel,12,'x')
            rod(root,'Actuator pressure feed',(side*.164,.087,.417),(side*.168,-.25,.384),.014,red)
            cylinder(root,'Actuator hex pressure union',(side*.168,-.240,.384),.022,.048,steel,12,'y')
        block(root,'Dark cockpit seat',(0,-.038,.51),(.218,.18,.063),solid,.016)
        block(root,'Rear seat rest',(0,.037,.563),(.232,.055,.139),solid,.014)
        block(root,'Keyboard control panel',(0,-.204,.53),(.258,.043,.058),solid,.009)
        for x in (-.07,0,.07):
            block(root,'Control light',(x,-.229,.531),(.034,.009,.021),ember,.004)
        for side in (-1,1):
            low_front=(side*.26,-.306,.477)
            low_back=(side*.26,.263,.477)
            upper_front=(side*.158,-.105,.778)
            upper_back=(side*.158,.162,.784)
            for one,two in ((low_front,upper_front),(low_back,upper_back),(upper_front,upper_back),
                            (low_front,low_back),(low_front,upper_back)):
                rod(root,'Angled triangular ABS cage',one,two,.032,cage)
        for y,z,width in [(-.306,.477,.52),(-.105,.778,.316),(.162,.784,.316),(.263,.477,.52)]:
            rod(root,'Transverse cockpit guard',(-width/2,y,z),(width/2,y,z),.032,cage)
        rod(root,'Roof center brace',(0,-.105,.778),(0,.162,.784),.025,cage)
        for side in (-1,1):
            rod(root,'Roof diagonal brace',(0,-.105,.778),(side*.158,.162,.784),.022,cage)
        for side in (-1,1):
            cyl_x=side*.148
            cylinder(root,'Landing light stud',(cyl_x,.134,.818),.031,.049,white,16)
            rod(root,'Drill bracket cylinder',(side*.135,-.109,.39),(side*.157,-.443,.309),.040,solid)
            rod(root,'Exposed drill actuator',(side*.17,-.311,.331),(side*.163,-.51,.29),.021,steel)
    else:
        block(root,'Open driver platform',(0,.09,.397),(.375,.366,.105),sand,.016)
        block(root,'Bucket seat',(0,.153,.477),(.237,.19,.075),solid,.018)
        block(root,'Bucket seat back',(0,.232,.554),(.224,.067,.182),solid,.019)
        for side in (-1,1):
            rod(root,'Cab side frame',(side*.186,-.177,.423),(side*.186,-.117,.681),.023,solid)
            rod(root,'Exposed support frame',(side*.186,.226,.399),(side*.186,.184,.681),.024,sand)
        block(root,'Removable canopy',(0,.057,.688),(.428,.385,.066),sand,.01)
        studs(root,0,.075,.732,3,2,sand)
        block(root,'Turquoise bonnet',(0,-.273,.421),(.36,.215,.173),teal,.014)
        studs(root,0,-.252,.519,3,1,teal)
        block(root,'Printed instrument housing',(0,-.159,.527),(.203,.052,.059),solid,.007)
    for side in (-1,1):
        cylinder(root,'Beacon socket',(side*.16,.273,.569 if heavy else .404),.036,.025,solid)
        cylinder(root,'Translucent active beacon',(side*.16,.273,.598 if heavy else .433),.03,.04,ember,16,r2=.024)
    drill=empty('Bit',root,(0,-.471,.296 if heavy else .276))
    radius=.179 if heavy else .116
    cylinder(drill,'Keyed shaft',(0,-.063,0),radius*.72,.19,steel,24,'y')
    cylinder(drill,'Distinct exposed teal drill clutch',(0,.009,0),radius*.97,.071,teal,24,'y')
    cylinder(drill,'Forged tapered cone',(0,-.211,0),radius*.86,.31,steel,20,'y',.013)
    # Original PC drill has successive broad, flat-faced silver steps rather
    # than a long continuous spiral. Keep the existing pivot and tip envelope.
    polished=material('Machined silver cutting steps',0xBCC5C8,.27,.68)
    dark=material('Recessed drill step grooves',0x333C40,.43,.45)
    for i in range(7):
        t=i/6
        rad=radius*(1-.82*t)
        y=-.072-i*.046
        cylinder(drill,'Stepped carbide collar',(0,y,0),rad*1.14,.033,polished,48,'y',rad*.91)
        cylinder(drill,'Recessed shank groove',(0,y-.023,0),rad*.81,.017,dark,48,'y')
    cylinder(drill,'Center pilot tip',(0,-.354,0),.034,.046,polished,24,'y',.004)
    # Keep one draw per material per moving group, but preserve the gameplay Bit pivot.
    for group in [obj for obj in bpy.context.scene.objects if obj.type=='EMPTY']:
        by_mat={}
        for obj in list(group.children):
            if obj.type=='MESH': by_mat.setdefault(obj.data.materials[0].name,[]).append(obj)
        for key,objects in by_mat.items():
            bpy.ops.object.select_all(action='DESELECT')
            for obj in objects: obj.select_set(True)
            bpy.context.view_layer.objects.active=objects[0]
            bpy.ops.object.convert(target='MESH')
            bpy.ops.object.join()
            bpy.context.object.name=key
    bpy.ops.export_scene.gltf(filepath=str(OUT/(kind+'.glb')),export_format='GLB',export_apply=True)
    for path in sorted(used):
        headers=LIB.read(path).decode('utf-8-sig',errors='replace').splitlines()
        print('LDRAW_ATTR',path,' | '.join(line[2:] for line in headers if line.startswith(('0 Author:','0 !LICENSE'))))
for name in ('granite_grinder',):
    equipment(name)
