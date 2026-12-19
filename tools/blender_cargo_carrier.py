"""Original meshes inspired by the 1999 Windows Cargo Carrier, not game assets.

Reference images inspected: RRU Cargo_Carrier_PC.png, Cargo_Carrier_boarding.png
and Cargo_Carrier_manual.png.  Blender -Y is forward; glTF +Z is forward.
The legacy runtime markers and animation pivot names are retained.
"""
from pathlib import Path
import math
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import blender_utility_vehicles as v
from blender_utility_vehicles import block,cylinder,stud,line,brace,poly,pivot,material
P=math.pi

def prism_y(parent,name,x,y0,y1,outline,mat,bevel=.007):
    """Extrude a shaped side block along Y; outline contains relative X,Z."""
    verts=[(x+u,y,z) for y in (y0,y1) for u,z in outline]
    n=len(outline)
    faces=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]
    faces += [(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    return poly(parent,name,verts,faces,mat,bevel)

def side_block(parent,name,sign,y,z,mat,w=.17,h=.14,span=.23):
    # Sloped faceted LEGO-inspired panel, not a row of rectangular rail boxes.
    x=sign*.765
    return prism_y(parent,name,x,y-span/2,y+span/2,
        [(-sign*w*.62,z), (sign*w*.65,z), (sign*w*.43,z+h),(-sign*w*.28,z+h)],mat,.007)

def hazard_strip(parent,center,width,depth,z,C,count=13):
    x,y=center
    block(parent,'Hazard strip backing',(x,y,z),(width,depth,.016),C['black'],.003)
    # Separate diagonal yellow insets contained by the black strip.
    pitch=width/count
    for i in range(count):
        xx=x-width/2+(i+.5)*pitch
        lean=min(depth*.45,pitch*.45)
        pts=[(xx-pitch*.27-lean,y-depth*.44,z+.010),
             (xx+pitch*.27-lean,y-depth*.44,z+.010),
             (xx+pitch*.27+lean,y+depth*.44,z+.010),
             (xx-pitch*.27+lean,y+depth*.44,z+.010)]
        poly(parent,'Inset hazard stripe',pts,[(0,1,2,3)],C['ochre'],0,smooth=False,fix=False)

def pontoon(root,rig,sign,C):
    x=sign*.704
    # Long gray pontoon with broad flat white wedge tips and a dark waterline.
    # A true closed chamfered hull rather than stacked primitive boxes.
    stations=[(1.245,.19,.219),(1.105,.269,.213),(.74,.286,.203),
              (.08,.291,.205),(-.58,.279,.214),(-.99,.243,.223),(-1.25,.148,.258),(-1.338,.065,.258)]
    profile=[(-1,0),(-.94,-.083),(-.69,-.167),(.69,-.167),(.94,-.083),(1,0),
             (.94,.055),(.68,.109),(-.68,.109),(-.94,.055)]
    verts=[(x+t*w,y,z+h) for y,w,z in stations for t,h in profile]
    n=len(profile)
    faces=[tuple(reversed(range(n)))]; ids=[0]
    for j in range(len(stations)-1):
        for i in range(n):
            faces.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
            # dark lower chine, light grey main shell, ivory forward/after wedges
            ids.append(2 if i in (1,2,3) else 1 if j in (0,5,6) else 0)
    faces.append(tuple(range(len(verts)-n,len(verts))));ids.append(1)
    poly(root,'Double chine grey pontoon',verts,faces,C['hull'],.008,[C['ivory'],C['under']],ids)
    for y in [-1.025,1.04]:
        block(root,'Teal molded tip cap',(x,y,.337),(.265,.194,.075),C['jade'],.012)
        for t in [-.052,.052]:stud(root,x+t,y,.385,C['teal'])
        cylinder(root,'Recessed bow service grille',(x,y-.025,.382),.052,.020,C['rim'],24)
        for j in range(5):block(root,'Grille slit',(x-.036+j*.018,y-.025,.394),(.008,.066,.005),C['black'],.002)
    # Distinct graphite sloped ribs from the vintage twin hull.
    for y in [-.61,-.22,.19,.59]:
        side_block(root,'Sloped structural rib',sign,y,.254,C['black'],.25,.170,.225)
        block(root,'Exterior rib step plate',(sign*.916,y,.263),(.101,.214,.036),C['hull'],.009)
        for dy in [-.055,.055]:
            cylinder(root,'Bolted pontoon rib',(sign*.970,y+dy,.270),.016,.016,C['steel'],16,(0,P/2,0))
    for y in [-.43,.39]:
        side_block(root,'Petrol molded service inset',sign,y,.275,C['teal'],.13,.098,.135)
        cylinder(root,'Recessed side socket',(sign*.874,y,.321),.036,.016,C['black'],24,(0,P/2,0))
        cylinder(root,'Side socket hub',(sign*.887,y,.321),.023,.015,C['jade'],22,(0,P/2,0))
    block(root,'Segmented rubber rubbing strake',(sign*.982,.015,.218),(.036,1.50,.048),C['rubber'],.010)
    for y in [-.93,.89]:
        brace(root,'Silver mooring handle',(x-.070,y,.380),(x+.070,y,.380),.027,C['steel'])
        for t in [-.05,.05]:brace(root,'Mooring handle bracket',(x+t,y,.342),(x+t,y,.379),.023,C['dark'])
    # True wet wake origins at stern, independent of air-propeller dimensions.
    pivot('WakeLeft' if sign<0 else 'WakeRight',rig,(x,1.245,.13))

def prop_gantry(root,rig,sign,C):
    x=sign*.675
    # Retail silhouette: two tall angled open ladder uprights, large black/grey
    # motor nacelles and exposed orange twin blades ABOVE the cargo deck.
    block(root,'Stern gantry mounting shoe',(x,.838,.426),(.288,.329,.123),C['hull'],.013)
    block(root,'Yellow retaining side plate',(x,.821,.490),(.294,.196,.054),C['ochre'],.007)
    for dy in [-.077,.077]:
        cylinder(root,'Heavy gantry mounting pin',(x+sign*.153,.841+dy,.446),.032,.028,C['rim'],20,(0,P/2,0))
    top_y=1.006; top_z=1.235
    for dx in [-.085,.085]:
        brace(root,'Open ladder structural stile',(x+dx,.821,.505),(x+dx,top_y,1.105),.037,C['steel'])
    for j in range(5):
        h=.584+j*.108
        yy=.821+(top_y-.821)*(h-.505)/.60
        brace(root,'Open ladder cross rung',(x-.088,yy,h),(x+.088,yy,h),.030,C['steel'])
        for dx in [-.087,.087]:
            cylinder(root,'Ladder rivet',(x+dx,yy-.021,h),.014,.016,C['dark'],14,(P/2,0,0))
    # Angular grey nacelle wrapping the axle and black ABS upper cap.
    prism_y(root,'Sculpted aft motor housing',x,.889,1.104,
        [(-.153,1.070),(.153,1.070),(.173,1.214),(.109,1.336),(-.109,1.336),(-.173,1.214)],C['hull'],.012)
    block(root,'Graphite motor top',(x,.996,1.326),(.232,.211,.126),C['black'],.013)
    block(root,'Teal motor access panel',(x,1.007,1.398),(.192,.175,.038),C['teal'],.007)
    for dx in [-.068,0,.068]:stud(root,x+dx,1.008,1.426,C['jade'])
    block(root,'Front inset motor face',(x,.881,1.32),(.142,.026,.067),C['dark'],.004)
    block(root,'Flush grey access label',(x,.865,1.32),(.105,.009,.040),C['hull'],.002)
    cylinder(root,'Propeller bearing flange',(x,1.117,top_z),.082,.054,C['black'],28,(P/2,0,0))
    cylinder(root,'Axle bearing ring',(x,1.150,top_z),.055,.041,C['rim'],28,(P/2,0,0))
    # A two-blade propeller with pitch and rounded bevels. Spins on exported
    # local Z via WatercraftMotion. No static ring or low nozzle.
    fan=pivot('PropellerLeft' if sign<0 else 'PropellerRight',rig,(x,1.198,top_z))
    cylinder(fan,'Two-blade propeller hub',(0,0,0),.049,.087,C['black'],24,(P/2,0,0))
    cylinder(fan,'Axle cap',(0,.047,0),.029,.025,C['steel'],24,(P/2,0,0))
    for j in range(2):
        a=(sign*.52)+j*P
        # Swept root to tip, tapered and pitched section generated with
        # different local Y edge heights. Closed manifold beveled blade.
        outline=[(.043,-.021),(.126,-.048),(.329,-.039),(.349,.002),(.319,.045),(.113,.041)]
        verts=[(xx,side*.018+zz*.23,zz) for side in (-1,1) for xx,zz in outline]
        n=len(outline)
        faces=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]
        faces.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
        # Mesh belongs directly to animated pivot; rotate coordinates rather
        # than nested animated objects, reducing surface/rig count.
        ca,sa=math.cos(a),math.sin(a)
        verts=[(xx*ca+zz*sa,yy,-xx*sa+zz*ca) for xx,yy,zz in verts]
        poly(fan,'Exposed tapered amber propeller blade',verts,faces,C['blade'],.008)

def cargo_carrier(C):
    C.update({
        'hull':material('Cool grey molded hull',0x909a9d,.35,.08),
        'ivory':material('Light grey wedge plate',0xc7d1d1,.31,.06),
        'under':material('Dark submerged hull chine',0x38494d,.45,.10),
        'black':material('Black studded ABS deck',0x141c20,.39),
        'blade':material('Burnished amber propeller',0xa95a2e,.30,.23),
    })
    rig=pivot('CargoCarrier')
    root=pivot('CatamaranAssembly',rig)
    # Clear real central deck at full vehicle scale; port-side elevated
    # pilot's chair and opposite independent foot-passenger perch.
    pivot('Seat',rig,(-.765,.147,.801))
    pivot('DeckCargo',rig,(0,-.075,.410))
    pivot('PassengerLeft',rig,(-.765,-.369,.409))
    pivot('PassengerRight',rig,(.765,.208,.422))
    pivot('DockApproach',rig,(0,-1.642,.35))
    pivot('BowWake',rig,(0,-1.33,.16))
    for s in (-1,1):pontoon(root,rig,s,C)
    block(root,'Primary cross-deck black beam',(0,.01,.276),(1.48,2.01,.108),C['black'],.014)
    for y in [-.874,-.375,.15,.65,.942]:
        block(root,'Solid transverse grey girder',(0,y,.287),(1.81,.12,.112),C['hull'],.01)
        for s in [-1,1]:cylinder(root,'Girder trunnion',(s*.901,y,.294),.041,.033,C['rim'],20,(0,P/2,0))
    block(root,'Solid black working deck',(0,-.065,.353),(1.380,2.018,.081),C['black'],.012)
    # Real shallow stud grid with molded separations, dark nonslip deck
    # beneath the truck. No exaggerated bright stripes through the cargo.
    for j in range(18):
        y=-.982+j*.104
        for i in range(12):
            x=-.572+i*.104
            stud(root,x,y,.397,C['black'])
    for y in [-.574,.052,.677]:
        block(root,'Deck segment seam',(0,y,.394),(1.33,.014,.006),C['dark'],.002)
    for s in [-1,1]:
        block(root,'Grey support edge',(s*.682,-.08,.38),(.086,1.96,.052),C['hull'],.007)
        for y in [-.754,-.42,.61,.92]:
            block(root,'Short wheel guard base',(s*.756,y,.41),(.148,.173,.068),C['dark'],.008)
            stud(root,s*.756,y,.452,C['dark'])
        # Short black and yellow rails circa original, not the long yellow
        # handrails on the former modern tug-like silhouette.
        for y in [-.825,-.538]:
            brace(root,'Side warning handhold post',(s*.776,y,.448),(s*.776,y,.578),.023,C['rim'])
        brace(root,'Short yellow boarding rail',(s*.776,-.825,.578),(s*.776,-.538,.578),.032,C['ochre'])
        block(root,'Gray side fender body',(s*.848,-.37,.432),(.22,.219,.138),C['hull'],.012,(0,s*-.18,0))
        cylinder(root,'Outer lime work lamp',(s*.915,-.418,.512),.061,.038,C['dark'],28,(P/2,0,0))
        cylinder(root,'Lens with thick rim',(s*.915,-.442,.512),.044,.019,C['green'],24,(P/2,0,0))
        # Axle on hinge just outside the clear working deck.
        cylinder(root,'Folding dock bumper roller',(s*.89,-.612,.441),.103,.084,C['rubber'],28,(0,P/2,0),.006)
        cylinder(root,'Roller wheel centre',(s*.939,-.612,.441),.052,.019,C['rim'],24,(0,P/2,0))
        prop_gantry(root,rig,s,C)
    block(root,'Raised grey rear gantry crossbeam',(0,.996,1.322),(1.35,.137,.105),C['hull'],.010)
    for i in range(9):stud(root,-.416+i*.104,.996,1.386,C['hull'])
    hazard_strip(root,(0,.921),.70,.052,1.383,C,9)
    # Teal angled outer helm pod, exposed driver chair and real controls,
    # away from the cargo volume. The original does not have a glazed cab.
    x=-.765
    prism_y(root,'Tapered teal helm tower',x,-.008,.313,
        [(-.157,.399),(.157,.399),(.128,.615),(.085,.711),(-.085,.711),(-.131,.615)],C['jade'],.013)
    block(root,'Raised grey helm seat support',(x,.147,.724),(.287,.295,.073),C['hull'],.013)
    block(root,'Black helm seat cushion',(x,.147,.768),(.218,.190,.032),C['black'],.009)
    block(root,'Open black helm seat back',(x,.251,.849),(.216,.045,.185),C['black'],.009,(-.16,0,0))
    block(root,'Small sloped helm controls',(x,.022,.779),(.216,.086,.080),C['dark'],.009,(-.18,0,0))
    for j in [-1,1]:
        line(root,'Twin steering levers',(x+j*.067,.036,.817),(x+j*.067,.003,.900),.014,C['rim'])
        cylinder(root,'Yellow control grip',(x+j*.067,.003,.902),.024,.035,C['ochre'],16,(P/2,0,0))
    block(root,'Opposite foot passenger step',(.765,.208,.391),(.25,.283,.053),C['hull'],.009)
    for yy in [.149,.253]:stud(root,.765,yy,.424,C['dark'])
    # Clear hinged ramp with bottle-green panel and central black/yellow
    # warning field. Geometry in local ramp coordinates is animated.
    ramp=pivot('BowRamp',rig,(0,-1.079,.383))
    ramp.rotation_euler.x=-.83
    block(ramp,'Teal boarding ramp main plate',(0,-.248,0),(1.315,.490,.060),C['teal'],.013)
    block(ramp,'Polished ramp lip',(0,-.492,-.005),(1.35,.062,.047),C['hull'],.008)
    block(ramp,'Inset central ramp machinery panel',(0,-.255,.034),(.658,.293,.016),C['black'],.004)
    for side in [-1,1]:
        # Vertical orientation of warning bands on the visible upright ramp.
        for j in range(4):
            block(ramp,'Diagonal yellow ramp safety inlay',(side*.273,-.139-j*.073,.046),(.080,.044,.009),C['ochre'],.002,(0,0,side*.60))
        brace(ramp,'Silver rounded ramp edge rail',(side*.619,-.046,.075),(side*.619,-.470,.075),.024,C['steel'])
        for yy in [-.078,-.435]:
            brace(ramp,'Ramp edge rail mounting pin',(side*.619,yy,.021),(side*.619,yy,.075),.023,C['dark'])
        cylinder(ramp,'Hinge pin',(side*.549,0,0),.057,.128,C['dark'],24,(0,P/2,0))
        cylinder(ramp,'Hinge cap',(side*.622,0,0),.039,.030,C['rim'],20,(0,P/2,0))
        brace(ramp,'Underside stiffener',(side*.494,-.053,-.044),(side*.494,-.443,-.044),.037,C['hull'])
    for j in range(4):
        cylinder(ramp,'Panel recessed bolt',(-.114+j*.076,-.26,.051),.020,.018,C['rim'],18)
    hazard_strip(root,(0,-1.022),1.25,.087,.407,C,16)
    return rig

if __name__=='__main__':
    v.out=Path(__file__).resolve().parents[1]/'game/assets/vehicles'
    v.bake_asset('cargo_carrier',cargo_carrier)
