"""Original stud-built utility vehicles, no external geometry.
blender -b -t 2 -P tools/blender_utility_vehicles.py -- game/assets/vehicles [/tmp/editable-folder] [small_digger small_truck rapid_rider]
Blender -Y points forward; Godot glTF conversion yields +Z forward.
"""
from pathlib import Path
import math
import sys
import bpy
import bmesh
from mathutils import Vector

args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
out=Path(args[0] if args else 'game/assets/vehicles').resolve()
out.mkdir(parents=True,exist_ok=True)
P=.104


def material(name,color,rough=.27,metal=0,emit=0):
    def linear(x):
        x/=255
        return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
    rgb=tuple(linear(color>>k&255) for k in (16,8,0))
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*rgb,1)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    p.inputs['Coat Weight'].default_value=.18 if metal==0 else .03
    if emit:
        p.inputs['Emission Color'].default_value=(*rgb,1)
        p.inputs['Emission Strength'].default_value=emit
    return m


def palette():
    colors={
        'teal':('Petrol ABS',0x00858f), 'jade':('Blue-green ABS',0x00646c),
        'ochre':('Safety yellow ABS',0xffb91b), 'orange':('Amber ABS',0xef7830),
        'steel':('Brushed axle alloy',0xb6cacf,.31,.64),
        'dark':('Graphite ABS',0x293742,.33), 'rubber':('Carbon black sidewall',0x171b1d,.76),
        'tread':('Cut tire tread compound',0x202426,.83),
        'sidewall':('Embossed rubber details',0x262b2c,.72),
        'rim':('Satin forged aluminum',0x879497,.31,.78),
        'hubdark':('Dished dark gunmetal',0x344044,.42,.67),
        'ice':('Aqua lamp lens',0xa0f6ff,.2,0,.65),
        'red':('Red navigation signal',0xff4b2c,.24,0,.53),
        'green':('Green navigation signal',0x9fe348,.24,0,.48),
        'blue':('Polar blue ABS',0x246e99),
        'glass':('Smoked cyan polymer',0x27758a,.2,.29),
        'cream':('Ivory ABS',0xfbf0cf),
    }
    return {k:material(*v) for k,v in colors.items()}


def pivot(name,parent=None,p=(0,0,0)):
    o=bpy.data.objects.new(name,None)
    bpy.context.collection.objects.link(o)
    o.parent=parent
    o.location=p
    return o


def setup(o,name,m,parent,w=0,smooth=True):
    o.name=name
    o.parent=parent
    o.data.materials.append(m)
    if smooth:
        for poly in o.data.polygons: poly.use_smooth=True
    if w:
        b=o.modifiers.new('Injection molded radius','BEVEL')
        b.width=w; b.segments=2
        n=o.modifiers.new('Face-weighted highlights','WEIGHTED_NORMAL')
        n.keep_sharp=True
    return o


def block(root,name,p,d,m,b=.005,r=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    o=bpy.context.object
    o.dimensions=d
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler=r
    return setup(o,name,m,root,b)


def cylinder(root,name,p,rad,h,m,n=24,r=(0,0,0),b=.003):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n,radius=rad,depth=h,location=p)
    o=bpy.context.object
    o.rotation_euler=r
    return setup(o,name,m,root,b)


def line(root,name,a,b,r,m,n=16):
    a=Vector(a);b=Vector(b);d=b-a
    o=cylinder(root,name,(a+b)*.5,r,d.length,m,n)
    o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    return o


def brace(root,name,a,b,w,m):
    a=Vector(a);b=Vector(b);d=b-a
    o=block(root,name,(a+b)*.5,(w,w,d.length),m,.004)
    o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    return o


def poly(root,name,vertices,faces,m,bevel=0,slots=None,indices=None,smooth=True,fix=True):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    o=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(o)
    setup(o,name,m,root,bevel,smooth)
    if slots:
        for material_ in slots: mesh.materials.append(material_)
    if indices:
        for face,i in zip(mesh.polygons,indices): face.material_index=i
    if fix:
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
    return o


def stud(root,x,y,z,m):
    return cylinder(root,'Clutch stud',(x,y,z),.029,.021,m,16)


def perforated(root,x,y,z,count,m):
    """Beam with genuine bored Technic-style holes along its transverse axis."""
    step=.084
    rings=[]
    vertices=[]
    for i in range(count):
        u=(i-(count-1)*.5)*step
        loops=[]
        for side in (-1,1):
            ix=len(vertices)
            for radius in (.022,1):
                for k in range(16):
                    phi=k*math.tau/16
                    dy=math.cos(phi)*radius
                    dz=math.sin(phi)*radius
                    if radius==1:
                        f=(step*.5)/max(abs(dy),abs(dz))
                        dy*=f;dz*=f
                    vertices.append((x+side*.029,y+u+dy,z+dz))
            loops.append((ix,ix+16))
        rings.append(loops)
    faces=[]
    for i,loops in enumerate(rings):
        for k in range(16):
            kp=(k+1)%16
            a,A=loops[0];b,B=loops[1]
            faces.extend(((a+k,a+kp,A+kp,A+k),(b+kp,b+k,B+k,B+kp),(a+kp,a+k,b+k,b+kp)))
            phi=(k+.5)*math.tau/16
            # Open inter-brick seams leave the close packing in place.
            if abs(math.sin(phi))>=abs(math.cos(phi)) or (i==0 and math.cos(phi)<0) or (i==count-1 and math.cos(phi)>0):
                faces.append((A+k,A+kp,B+kp,B+k))
    return poly(root,'Perforated liftarm',vertices,faces,m,.002)


def wheel_lathe(root,name,profile,m,n=64,use_bevel=0):
    """Closed axial/radial wheel cross section around its gameplay +X axle."""
    verts=[(x,r*math.cos(i*math.tau/n),r*math.sin(i*math.tau/n))
           for x,r in profile for i in range(n)]
    faces=[(j*n+i,j*n+(i+1)%n,((j+1)%len(profile))*n+(i+1)%n,((j+1)%len(profile))*n+i)
           for j in range(len(profile)) for i in range(n)]
    return poly(root,name,verts,faces,m,use_bevel)


def tread_lug(root,phase,half,pattern,C):
    # The lug is deliberately taller than the carcass and deeply recessed
    # between repeats. Its shape runs around the tread shoulder like a
    # molded open-arrow cleat, rather than a row of surface boxes.
    if pattern=='digger':
        q0=-.010
        outline=[(q0,-.074),(.020,-.063),(.055,-.215),(.088,-.255),
                 (.097,-.392),(.073,-.438),(.036,-.285),(q0,-.171)]
    else:
        q0=-.005
        outline=[(q0,.017),(.036,-.018),(.064,-.127),(.090,-.158),
                 (.098,-.278),(.078,-.325),(.041,-.242),(q0,-.154)]
    center_q=sum(p[0] for p in outline)/len(outline)
    center_a=sum(p[1] for p in outline)/len(outline)
    vertices=[]
    for lift,shrink in [(0,1.0),(.72,.91),(1.0,.81)]:
        for q,a in outline:
            q=center_q+(q-center_q)*shrink
            a=center_a+(a-center_a)*shrink
            shoulder=max(0,(q-.058)/.042)
            bottom=.134-.031*shoulder
            top=.156-.014*shoulder-.0015*abs(q)/.095
            rr=bottom+(top-bottom)*lift
            phi=phase+a
            vertices.append((half*q,rr*math.cos(phi),rr*math.sin(phi)))
    n=len(outline)
    faces=[tuple(range(n-1,-1,-1))]+[(r*n+i,r*n+(i+1)%n,(r+1)*n+(i+1)%n,(r+1)*n+i)
                for r in range(2) for i in range(n)]+[tuple(range(n*2,n*3))]
    return poly(root,'Raised directional tread lug '+pattern,vertices,faces,C['tread'],.0014)


def rim_brace(root,s,angle,C,pattern):
    # Sculpted radial support crosses the recessed hub pocket.
    phase=angle+(.126 if pattern=='digger' else .04)
    a=Vector((s*.062,.043*math.cos(angle),.043*math.sin(angle)))
    b=Vector((s*.077,.082*math.cos(phase),.082*math.sin(phase)))
    d=b-a
    spoke=block(root,'Dished rim supporting web',(a+b)*.5,(.011,.010,d.length+.014),C['rim'],.002)
    spoke.rotation_euler=d.to_track_quat('Z','X').to_euler()


def tire(root,s,C,pattern):
    body_width=.091 if pattern=='digger' else .097
    # Rounded shoulders roll into subtly bulged sidewalls with fitted beads.
    profile=[
        (0,.138),(.033,.138),(.054,.135),(.069,.129),(.081,.120),(.087,.114),
        (.094,.103),(.096,.093),(.093,.084),(.087,.079),(.080,.077),
        (.059,.077),(0,.077)
    ]
    half=[(x*(body_width/.094),r) for x,r in profile]
    shaped=half+ [(-x,r) for x,r in reversed(half[1:-1])]
    wheel_lathe(root,'Vulcanized balloon sidewall and folded bead',shaped,C['rubber'],64)
    # Molded rings add real silhouette/lighting change without a fake texture.
    for side in (-1,1):
        for rr,dx in [(.092,.092),(.107,.088)]:
            dx*=body_width/.094
            wheel_lathe(root,'Sidewall radial molded relief',[(side*(dx-.004),rr-.003),
                (side*(dx+.0015),rr-.002),(side*(dx+.003),rr),(side*(dx+.0018),rr+.002)],C['sidewall'],56)
    count=16 if pattern=='digger' else 17
    for i in range(count):
        angle=i*math.tau/count
        for half_sign in (-1,1):
            stagger=0 if pattern=='digger' else .098*half_sign*s
            tread_lug(root,angle+stagger,half_sign,pattern,C)
        # Molded shoulder scallops connect full-width lugs into the sidewall.
        for half_sign in (-1,1):
            a=angle-.244
            stud=block(root,'Shoulder heel',
                (half_sign*.087,.124*math.cos(a),.124*math.sin(a)),
                (.023,.010,.030),C['tread'],.004)
            stud.rotation_euler.x=a

    # Exterior rim is a hollow stepped dish, not a bright circle over rubber.
    # An ochre lock lip identifies the Rock Raiders style; the center stays metal.
    lip=[(.032,.077),(.049,.084),(.071,.088),(.085,.090),(.095,.087),
         (.096,.083),(.090,.076),(.077,.071),(.066,.065),(.051,.064)]
    wheel_lathe(root,'Machined beadlock rim outer',[(s*x,r) for x,r in lip],C['rim'],56)
    color_ring=[(.087,.080),(.090,.078),(.095,.080),(.099,.083),(.098,.086),(.093,.087)]
    wheel_lathe(root,'Ochre segmented rim clamp',[(s*x,r) for x,r in color_ring],C['ochre'],56)
    wheel_lathe(root,'Deep inner barrel', [(-s*.076,.077),(-s*.055,.081),(s*.058,.078),
         (s*.072,.073),(-s*.062,.073),(-s*.079,.073)],C['dark'],56)
    cylinder(root,'Recessed brake drum',(s*.027,0,0),.071,.043,C['hubdark'],48,(0,math.pi/2,0),.003)
    cylinder(root,'Recessed metal axle flange',(s*.057,0,0),.049,.030,C['rim'],40,(0,math.pi/2,0),.005)
    cylinder(root,'Deep inset hub face',(s*.073,0,0),.032,.012,C['hubdark'],32,(0,math.pi/2,0),.003)
    cylinder(root,'Central locking hub cap',(s*.079,0,0),.018,.016,C['steel'],20,(0,math.pi/2,0),.004)
    spoke_count=6 if pattern=='digger' else 8
    for i in range(spoke_count):
        a=i*math.tau/spoke_count
        rim_brace(root,s,a,C,pattern)
        y=.038*math.cos(a); z=.038*math.sin(a)
        cylinder(root,'Dark bolt counterbore',(s*.071,y,z),.0081,.006,C['hubdark'],12,(0,math.pi/2,0),.001)
        cylinder(root,'Hexagon bolt head',(s*.077,y,z),.0056,.010,C['steel'],6,(0,math.pi/2,0),.001)
    for i in range(8):
        a=(i+.45)*math.tau/8
        y=.084*math.cos(a); z=.084*math.sin(a)
        cylinder(root,'Rim clamp rivet',(s*.100,y,z),.0034,.004,C['hubdark'],8,(0,math.pi/2,0),.001)
    cylinder(root,'Protected valve stem',(s*.084,.061,-.025),.006,.018,C['dark'],10,(0,math.pi/2,0),.001)


def paint_stripes(root,x,y,z,C):
    for i in range(3):
        block(root,'Hazard chevron',(x+i*.027,y,z),(.011,.005,.051),C['dark'],.002,(0,.38,0))


def side_profile(root,name,x,width,yz,m):
    v=[(x+width*s/2,y,z) for s in (-1,1) for y,z in yz]
    n=len(yz)
    f=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return poly(root,name,v,f,m,.009)


def ground_wheels(root, rig, C, centers, spacing=.334, narrow=1.0, pattern="digger"):
    for axle,y in enumerate(centers):
        z=.155*narrow
        cylinder(root,'Through axle',(0,y,z),.023,.759,C['steel'],24,(0,math.pi/2,0))
        for side,s in enumerate((-1,1)):
            tire_pivot=pivot(f'Wheel{axle*2+side}',rig,(s*spacing,y,z))
            # The size-local tire meshes pivot around a centered transverse axle.
            tire_pivot.scale=(narrow,narrow,narrow)
            tire(tire_pivot,s,C,pattern)
            # Static control arm, shock body and rod inside the spinning rim.
            line(root,'Inboard forged suspension arm',(s*.135,y+.075,z+.075),
                (s*(spacing-.086),y,z+.015),.018,C['dark'])
            shock_a=Vector((s*.187,y-.051,z+.147))
            shock_b=Vector((s*(spacing-.100),y+.033,z+.022))
            line(root,'Shock absorber cylinder',shock_a,shock_a.lerp(shock_b,.64),.023,C['dark'])
            line(root,'Visible suspension rod',shock_a.lerp(shock_b,.51),shock_b,.011,C['steel'])
            for sg in (-1,1):
                for i in range(3):
                    a=(i+.5)*.23
                    block(root,'Step angled fender',(s*spacing,y+sg*.173*narrow*math.sin(a),z+.174*narrow*math.cos(a)),(.171,.046,.026),C['jade'],.004,(-sg*a,0,0))
            block(root,'Clutch arch plate',(s*spacing,y,z+.178*narrow),(.189,.136,.038),C['teal'],.008)
            stud(root,s*spacing,y,z+.206*narrow,C['teal'])


def seated_controls(root,C,p,large=False):
    x,y,z=p
    block(root,'Open seat base',(x,y,z),(.23,.215,.054),C['dark'],.012)
    block(root,'Open seat upright',(x,y+.108,z+.083),(.215,.045,.147),C['dark'],.014,(-.13,0,0))
    block(root,'Wedge dashboard',(x,y-.235,z+.10),(.275,.089,.057),C['jade'],.012,(-.21,0,0))
    line(root,'Steering column',(x,y-.22,z+.102),(x,y-.158,z+.183),.011,C['steel'])
    cylinder(root,'Steering yoke',(x,y-.158,z+.188),.055,.019,C['dark'],20,(.63,0,0))
    for j in range(3):
        block(root,'Dashboard light',(x-.070+j*.07,y-.242,z+.135),(.019,.016,.009),C['ice'],.002)


def open_tipper(rig,C,y,z,big=True):
    bed=pivot('TipBed',rig,(0,y,z))
    wide=.575 if big else .48
    length=.545 if big else .406
    high=.22 if big else .199
    block(bed,'Open abrasion floor',(0,-length*.5,.014),(wide-.131,length-.013,.054),C['dark'],.012)
    for i in range(5):
        block(bed,'Replaceable steel bed rib',((i-2)*wide*.128,-length*.5,.046),(.013,length*.88,.013),C['steel'],.003)
    for s in (-1,1):
        block(bed,'Flared folded sideplate',(s*(wide*.5-.045),-length*.51,high*.52),(.047,length+.006,high),C['dark'],.012,(0,s*.37,0))
        block(bed,'Steel rim cap',(s*(wide*.5-.002),-length*.51,high),(.054,length+.030,.043),C['steel'],.009)
        for i in range(3):
            block(bed,'Molded side crease',(s*(wide*.5-.021),-length*(.26+i*.241),high*.52),(.016,.03,high*.71),C['jade'],.003,(0,s*.37,0))
        cylinder(bed,'Steel release hinge',(s*(wide*.5-.056),0,0),.033,.05,C['steel'],20,(0,math.pi/2,0))
    block(bed,'Haul tailgate',(0,.017,high*.45),(wide-.035,.043,high*.90),C['dark'],.011,(-.27,0,0))
    block(bed,'Tailgate reinforced lip',(0,.043,high*.88),(wide+.028,.056,.031),C['steel'],.007)
    nose_h=high*.92 if big else high*1.14
    block(bed,'Forward scatter panel',(0,-length-.013,nose_h*.51),(wide-.037,.05,nose_h),C['steel'],.011,(.22,0,0))
    block(bed,'Forward scatter lip',(0,-length-.041,nose_h*.99),(wide+.005,.044,.027),C['steel'],.007)
    return bed


def low_nose(root,C,front,back,w,z):
    # Subdivided cross sections form the round, sloping blue-green bonnet.
    sections=[(front,w*.68,z-.035),(front+.047,w*.93,z+.018),(front+.12,w,z+.066),(back-.022,w*.98,z+.105),(back,w*.9,z+.107)]
    section=[(-.5,-.075),(.5,-.075),(.5,-.024),(.46,.018),(.37,.036),(.20,.045),(-.20,.045),(-.37,.036),(-.46,.018),(-.5,-.024)]
    v=[(sx*ww,y,ht+sz) for y,ww,ht in sections for sx,sz in section]
    n=len(section)
    faces=[tuple(range(n-1,-1,-1))]+[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(len(sections)-1) for k in range(n)]+[tuple(range(len(v)-n,len(v)))]
    poly(root,'Curved tapered molded nose',v,faces,C['teal'],.006)
    block(root,'Bonnet service intake',(0,front+.129,z+.096),(w*.63,.132,.029),C['dark'],.012,(-.38,0,0))
    for i in range(4):
        block(root,'Nose air inlet slat',(0,front+.080+i*.024,z+.090+i*.008),(w*.51,.009,.009),C['steel'],.002,(-.38,0,0))
    block(root,'Rounded tow bumper',(0,front-.025,z-.04),(w*.8,.083,.061),C['jade'],.012)
    for s in (-1,1):
        block(root,'Headlamp guard',(s*w*.291,front+.007,z+.008),(.09,.055,.041),C['dark'],.008)
        block(root,'Warm running headlamp',(s*w*.291,front-.026,z+.01),(.068,.015,.025),C['ice'],.004)
        stud(root,s*w*.194,back-.08,z+.157,C['teal'])


def truck(C):
    rig=pivot('TransportTruck')
    root=pivot('Chassis',rig)
    block(root,'Low graphite chassis spine',(0,.017,.24),(.48,1.235,.108),C['dark'],.021)
    block(root,'Interlocking teal floor',(0,.041,.305),(.558,1.20,.071),C['teal'],.016)
    ground_wheels(root,rig,C,(-.437,.427),.334,1.053,"truck")
    low_nose(root,C,-.683,-.267,.478,.331)
    seated_controls(root,C,(0,-.139,.341),True)
    saddle=open_tipper(rig,C,.632,.418)
    for s in (-1,1):
        block(root,'Low side sill',(s*.267,.093,.341),(.067,.545,.071),C['ochre'],.006)
        block(root,'Step with exposed Technic pins',(s*.331,-.174,.29),(.173,.256,.052),C['ochre'],.007)
        for i in range(4):
            block(root,'Step antiskid yellow-black mark',(s*.333,-.251+i*.046,.322),(.139,.021,.009),C['dark'],.003)
        perforated(root,s*.277,.261,.369,5,C['jade'])
        block(root,'Rear navigation lamp',(s*.268,.654,.322),(.087,.028,.039),C['red'],.007)
        line(root,'Tilt cylinder housing',(s*.18,.28,.323),(s*.188,.35,.386),.025,C['dark'])
        line(root,'Tilt cylinder rod',(s*.188,.334,.367),(s*.196,.429,.435),.014,C['steel'])
        cylinder(root,'Side emergency beacon',(s*.247,.199,.451),.029,.026,C['orange'],18,b=.004)
    for side in (-1,1):
        block(root,'Replaceable sill access panel',(side*.315,.068,.376),(.028,.155,.066),C['dark'],.007)
        for dy in (-.05,.05):
            cylinder(root,'Captive sill screw',(side*.334,.068+dy,.38),.012,.013,C['steel'],12,(0,math.pi/2,0))
        for j in range(3):
            block(root,'Cooling intake blade',(side*.325,.095+j*.024,.384),(.014,.014,.032),C['teal'],.002)
        line(root,'High pressure line return',(side*.252,.25,.334),(side*.252,.50,.347),.012,C['orange'])
        cylinder(root,'Line bulkhead coupler',(side*.252,.49,.349),.019,.037,C['steel'],12,(math.pi/2,0,0))
        block(root,'Mudguard hinge housing',(side*.280,.608,.357),(.10,.066,.032),C['dark'],.006)
    line(root,'Hinged bed cross shaft',(-.216,.453,.403),(.216,.453,.403),.024,C['steel'])
    return rig


def chain_rotor(root,name,x,y,z,C):
    tip=pivot(name,root,(x,y,z))
    cylinder(tip,'Low carbide cutter sprocket',(0,0,0),.071,.054,C['steel'],24,(0,math.pi/2,0))
    cylinder(tip,'Dark steel inner spindle',(0,0,0),.034,.073,C['dark'],20,(0,math.pi/2,0))
    cylinder(tip,'Silver retaining pin',(0,0,0),.014,.084,C['steel'],14,(0,math.pi/2,0))
    for j in range(12):
        a=j*math.tau/12
        block(tip,'Radial cutting lug',(0,math.cos(a)*.075,math.sin(a)*.075),(.071,.027,.023),C['steel'],.004,(a,0,0))
    return tip


def digger(C):
    rig=pivot('SmallDigger')
    root=pivot('Chassis',rig)
    block(root,'Digger spine',(0,.126,.237),(.47,1.041,.104),C['dark'],.016)
    block(root,'Continuous teal side plate',(0,.146,.318),(.611,1.014,.080),C['teal'],.013)
    block(root,'Yellow bumper strip',(0,-.320,.302),(.601,.100,.07),C['ochre'],.01)
    ground_wheels(root,rig,C,(-.359,.464),.334,1.008)
    seated_controls(root,C,(0,-.147,.324))
    open_tipper(rig,C,.639,.448,False)
    block(root,'Angular front tool cross rail',(0,-.298,.319),(.483,.124,.097),C['jade'],.011)
    for s in (-1,1):
        x=s*.244
        side_profile(root,'Gray angled side cheek',s*.264,.111,[(-.291,.353),(.325,.353),(.325,.432),(.226,.517),(.107,.503),(.037,.407),(-.291,.407)],C['steel'])
        block(root,'Teal side inset',(s*.312,-.050,.36),(.071,.488,.041),C['jade'],.005)
        for j in range(3):
            block(root,'Side cooling heat sink',(s*.318,-.022+j*.057,.391),(.056,.026,.014),C['dark'],.002)
        stud(root,s*.266,.161,.512,C['cream'])
        stud(root,s*.266,.262,.477,C['cream'])
        block(root,'Amber perimeter strobe',(s*.257,-.33,.397),(.089,.064,.043),C['orange'],.009)
        # Compact twin rotary cutters. The sliding yoke and bearing move together
        # while the cutting sprocket spins independently around its existing axle.
        sleeve=pivot('CutterSlideLeft' if s<0 else 'CutterSlideRight',rig,(x,-.295,.394))
        side_profile(sleeve,'Open fork cutter yoke',s*.048,.032,[(-.038,.021),(-.017,-.041),(.032,-.044),(.102,-.021),(.102,.033),(.027,.050)],C['dark'])
        cylinder(sleeve,'Protected bronze cutter end bearing',(s*.062,0,0),.038,.024,C['ochre'],24,(0,math.pi/2,0))
        cylinder(sleeve,'Captive axle cap',(s*.074,0,0),.018,.012,C['steel'],18,(0,math.pi/2,0))
        line(sleeve,'Exposed telescoping chrome guide',(s*.041,.024,.028),(s*.041,.127,.043),.015,C['steel'])
        chain_rotor(sleeve,'Bit' if s<0 else 'BitRight',0,0,0,C)
    for side in (-1,1):
        x=side*.244
        cylinder(root,'Offset clevis bearing',(x,-.239,.437),.048,.084,C['ochre'],24,(0,math.pi/2,0))
        cylinder(root,'Hex clevis locking plug',(x+side*.046,-.239,.437),.019,.017,C['steel'],12,(0,math.pi/2,0))
        line(root,'Cutter fluid coupling',(x,-.169,.428),(x,-.278,.425),.029,C['dark'])
        line(root,'Protective pump feed',(side*.231,-.175,.395),(side*.209,-.305,.377),.013,C['orange'])
        cylinder(root,'Pump feed nut',(side*.223,-.240,.387),.019,.038,C['steel'],12,(math.pi/2,0,0))
        for j in range(3):
            block(root,'Recessed side heat guard',(side*.298,.117+j*.037,.494-j*.014),(.052,.025,.014),C['jade'],.003)
    block(root,'Tied pump block',(0,-.253,.394),(.238,.096,.073),C['dark'],.009)
    return rig


def field_finish(C):
    """Separate materials per craft; avoids changing shared fleet palette."""
    specs={
        'case':('Fine-textured petrol enamel',0x087d85,.42,.13),
        'trim':('Pewter anodized aluminum',0x586f78,.34,.72),
        'lining':('Charcoal molded seat lining',0x344653,.63,.03),
        'bronze':('Dark marine bronze',0x997348,.39,.66),
        'warning':('Muted safety ochre',0xc59241,.46,.17),
    }
    return {**C,**{k:material(*v) for k,v in specs.items()}}


def rider(C):
    C=field_finish(C)
    C['rider_lamp']=material('Lime navigation spotlights',0xd1ff35,.22,0,1.10)
    C['hullgray']=material('Molded graphite-gray float body',0x51585a,.42,.14)
    rig=pivot('RapidRider')
    root=pivot('Hull',rig)
    # Two distinct long floats and a short raised connecting deck. Their ends
    # remain separated, as on the original Cat, instead of a speedboat bow.
    stations=[(.401,.087,.059,.172),(.260,.120,.015,.201),(-.200,.115,.008,.202),(-.431,.093,.027,.159),(-.590,.064,.071,.104)]
    for s in (-1,1):
        center=s*.274
        verts=[]
        for y,w,lo,hi in stations:
            verts.extend([(center-w*.70,y,lo),(center+w*.70,y,lo),(center+w,y,lo+.045),
                          (center+w*.87,y,hi),(center-w*.87,y,hi),(center-w,y,lo+.045)])
        n=6
        faces=[tuple(range(n-1,-1,-1))]
        ids=[0]
        for j in range(len(stations)-1):
            for k in range(n):
                faces.append((j*n+k,j*n+(k+1)%n,(j+1)*n+(k+1)%n,(j+1)*n+k))
                ids.append([0,0,1,1,1,0][k] if j==3 else [0,0,1,2,1,0][k])
        faces.append(tuple(range(len(verts)-n,len(verts))));ids.append(1)
        poly(root,'Separate tapered float hull',verts,faces,C['hullgray'],.007,[C['dark'],C['steel'],C['hullgray']],ids)
        side_profile(root,'Slanted raised black float housing',center,.161,[(-.437,.121),(-.286,.243),(-.165,.250),(-.094,.181),(-.101,.152)],C['dark'])
        block(root,'Gray intake pad',(center,-.342,.183),(.130,.122,.027),C['hullgray'],.007,(-.57,0,0))
        # Two large swiveling spotlight heads, not narrow port/starboard LEDs.
        line(root,'Spotlight mounting arm',(center,-.277,.212),(center+s*.038,-.308,.355),.023,C['steel'])
        cylinder(root,'Spotlight hinge',(center,-.277,.224),.042,.035,C['trim'],20,(0,math.pi/2,0))
        x=center+s*.038
        cylinder(root,'Round graphite spotlight casing',(x,-.309,.355),.072,.048,C['dark'],32,(math.pi/2,0,0))
        cylinder(root,'Beveled lamp rim',(x,-.337,.355),.061,.013,C['trim'],32,(math.pi/2,0,0))
        cylinder(root,'Lime spot lens',(x,-.347,.355),.047,.011,C['rider_lamp'],32,(math.pi/2,0,0))
        cylinder(root,'Lens inner disk',(x,-.354,.355),.027,.007,C['rider_lamp'],24,(math.pi/2,0,0))
        # Two outboard jet pods with independent spinning impellers.
        jx=s*.335
        cylinder(root,'Gray rear jet cylinder',(jx,.288,.137),.063,.206,C['trim'],32,(math.pi/2,0,0))
        cylinder(root,'Jet mounting collar',(jx,.260,.137),.074,.042,C['dark'],28,(math.pi/2,0,0))
        cylinder(root,'Open dark jet nozzle',(jx,.395,.137),.051,.032,C['dark'],32,(math.pi/2,0,0))
        cylinder(root,'Recessed jet rim',(jx,.416,.137),.047,.012,C['steel'],28,(math.pi/2,0,0))
        rotor=pivot('Propeller' if s<0 else 'PropellerRight',rig,(jx,.424,.137))
        cylinder(rotor,'Impeller hub',(0,0,0),.014,.027,C['steel'],16,(math.pi/2,0,0))
        for k in range(5):
            angle=k*math.tau/5
            block(rotor,'Waterjet blade',(.027*math.cos(angle),0,.027*math.sin(angle)),(.036,.008,.012),C['bronze'],.003,(.30,-angle,0))
        block(root,'Studded float mounting shoulder',(center,.102,.219),(.176,.169,.052),C['ochre'],.008)
        for j in range(2): stud(root,center,.066+j*.075,.257,C['ochre'])
        block(root,'Modular tool clamp base',(s*.212,-.095,.212),(.105,.156,.033),C['steel'],.006)
        for j in range(3): block(root,'Tool clamp rib',(s*.212,-.144+j*.046,.237),(.081,.022,.023),C['cream'],.003)
    # Bridging deck does not extend into the water gap ahead of the driver.
    block(root,'Crossbeam chassis',(0,.038,.154),(.691,.537,.073),C['hullgray'],.012)
    block(root,'Open cockpit floor',(0,-.074,.147),(.352,.273,.045),C['dark'],.009)
    block(root,'Pilot seat base',(0,-.082,.159),(.231,.171,.071),C['dark'],.014)
    block(root,'Pilot seat back',(0,-.009,.238),(.19,.035,.15),C['dark'],.012,(-.154,0,0))
    side_profile(root,'Teal sloped control console',0,.224,[(-.388,.166),(-.192,.166),(-.153,.325),(-.230,.363),(-.353,.242)],C['teal'])
    block(root,'Yellow lower console trim',(0,-.287,.165),(.236,.186,.035),C['ochre'],.007)
    # circular vent on the sloped forward teal cowl
    axis=(math.pi*.25,0,0)
    cylinder(root,'Circular console intake housing',(0,-.307,.299),.074,.018,C['dark'],32,axis)
    cylinder(root,'Metal intake trim',(0,-.314,.306),.062,.009,C['trim'],28,axis)
    cylinder(root,'Inset circular vent',(0,-.318,.310),.053,.009,C['dark'],28,axis)
    for k in range(5):
        d=(k-2)*.018
        block(root,'Intake louver',(0,-.322+d*.70,.315+d*.70),(.083,.012,.008),C['steel'],.002,(math.pi*.25,0,0))
    block(root,'Gray instrument head',(0,-.205,.347),(.239,.133,.049),C['trim'],.008)
    block(root,'Black control rectangle',(0,-.207,.378),(.144,.079,.014),C['dark'],.004)
    for j in range(4): block(root,'Instrument key',((j-1.5)*.032,-.208,.389),(.016,.018,.006),C['ochre'],.002)
    line(root,'Steering bar',(-.075,-.146,.345),(.075,-.146,.345),.016,C['dark'])
    for s in (-1,1): block(root,'Steering handle',(s*.076,-.142,.347),(.029,.033,.031),C['ochre'],.005)
    # Gray open rear cargo hopper. Also provides the separate rescue perch.
    rings=[(.171,.134,.097),(.352,.221,.166),(.370,.221,.166),(.370,.198,.145),(.189,.117,.080)]
    vv=[]
    for z,w,d in rings:
        vv.extend((x,y+.289,z) for x,y in [(-w,-d),(w,-d),(w,d),(-w,d)])
    ff=[]
    for k in range(len(rings)-1):
        ff.extend((k*4+j,k*4+(j+1)%4,(k+1)*4+(j+1)%4,(k+1)*4+j) for j in range(4))
    ff.extend([tuple(reversed(range(4))),tuple(range(16,20))])
    poly(root,'Open rear gray material hopper',vv,ff,C['steel'],.006)
    for s in (-1,1):
        brace(root,'Hopper steel mount',(s*.148,.232,.164),(s*.210,.367,.266),.026,C['trim'])
    return rig


def bake_asset(kind, build):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    root=build(palette())
    if len(args)>1:
        target=Path(args[1]).resolve()
        target.mkdir(parents=True,exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(target/(kind+'.blend')))
    for group in [o for o in bpy.context.scene.objects if o.type=='EMPTY']:
        meshes=[o for o in group.children if o.type=='MESH']
        if not meshes: continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active=meshes[0]
        bpy.ops.object.convert(target='MESH')
        bpy.ops.object.join()
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        meshes[0].name=f'{group.name}Geometry'
    bpy.ops.export_scene.gltf(filepath=str(out/(kind+'.glb')), export_format='GLB', export_apply=True)


if __name__=='__main__':
    kinds={'small_digger':digger,'small_truck':truck,'rapid_rider':rider}
    for kind in (args[2:] or kinds):
        bake_asset(kind,kinds[kind])
