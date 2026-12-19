"""Generate an original four-wheel mining loader with an articulated scoop."""
from pathlib import Path
import math
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
import blender_utility_vehicles as v
from blender_utility_vehicles import block,cylinder,stud,line,brace,poly,pivot,side_profile
P=math.pi

def big_wheel(rig,side,axle,C):
    # PC Loader Dozer has four large rubber tires, not crawler tracks.
    wheel=pivot('Wheel'+str(axle*2+int(side>0)),rig,(side*.456,(-.365,.355)[axle],.242))
    tire_colors=dict(C)
    tire_colors['ochre']=C['hubdark']
    v.tire(wheel,side,tire_colors,'truck')
    # Preserve the axle pivot, but bake the larger balloon carcass into the mesh.
    for obj in wheel.children:
        obj.location*=1.53
        obj.scale*=1.53

def scoop(rig,C):
    boom=pivot('LoaderBoom',rig,(0,-.091,.446))
    blade=pivot('Blade',boom,(0,-.570,-.194))
    pivot('Cargo',blade,(0,-.128,.087))
    for s in (-1,1):
        x=s*.375
        side_profile(boom,'Dual flanged lift beam',x,.107,[(-.527,-.231),(-.403,-.092),(-.077,.042),
            (.096,.064),(.082,-.042),(-.207,-.118),(-.447,-.255)],C['gray'])
        block(boom,'Stamped beam reinforcement',(x+s*.040,-.206,-.078),(.048,.273,.069),C['jade'],.012,(-.27,0,0))
        cylinder(boom,'Lift arm trunnion',(x,0,0),.072,.125,C['dark'],24,(0,P/2,0))
        cylinder(boom,'Trunnion locking disc',(x+s*.064,0,0),.046,.029,C['steel'],20,(0,P/2,0))
        line(boom,'Heavy hydraulic cylinder',(x+s*.023,.115,.014),(x+s*.023,-.209,-.024),.040,C['dark'])
        line(boom,'Polished hydraulic ram',(x+s*.023,-.210,-.024),(x+s*.023,-.460,-.153),.024,C['steel'])
        brace(boom,'Protected coolant feed',(x+s*.054,-.057,.017),(x+s*.054,-.222,-.023),.021,C['orange'])
        cylinder(blade,'Bucket replaceable pin',(x,0,0),.051,.105,C['steel'],24,(0,P/2,0))
    # True open curved bucket: thick shell joined to two flared cheek plates.
    section=[(-.344,-.196),(-.207,-.192),(-.114,-.143),(-.079,-.071),
             (-.061,.026),(-.076,.092),(-.133,.096),(-.108,.039),
             (-.117,-.061),(-.156,-.113),(-.230,-.150),(-.345,-.169)]
    verts=[(x,y,z) for x in (-.489,.489) for y,z in section]
    n=len(section)
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
    poly(blade,'Continuous hardened scoop shell',verts,faces,C['bucket'],.009)
    for s in (-1,1):
        x=s*.499
        side_profile(blade,'Open flared scoop cheek',x,.066,
              [(-.347,-.186),(-.137,-.176),(-.063,-.102),(-.062,.076),
               (-.109,.112),(-.203,.082),(-.251,-.039)],C['bucket'])
        side_profile(blade,'Angular exposed cheek plating',s*.536,.017,
              [(-.298,-.169),(-.151,-.153),(-.087,-.092),(-.086,.059),
               (-.115,.083),(-.179,.053)],C['bucket'])
        for y,z in [(-.133,.049),(-.131,-.073),(-.229,-.128)]:
            cylinder(blade,'Replaceable cheek bolt',(s*.548,y,z),.017,.014,C['steel'],14,(0,P/2,0),.002)
    block(blade,'Fully replaceable cutting bar',(0,-.343,-.178),(1.05,.061,.046),C['dark'],.008)
    for i in range(8):
        x=(i-3.5)*.123
        block(blade,'Wear tooth with polished lip',(x,-.391,-.190),(.104,.105,.041),C['bucket'],.009,(-.20,0,0))
        cylinder(blade,'Tooth retaining button',(x,-.36,-.157),.015,.009,C['dark'],12,b=.002)
    for j in range(7):
        x=(j-3)*.131
        block(blade,'Rear scoop stiffening rib',(x,-.059,-.029),(.037,.045,.147),C['dark'],.006,(.12,0,0))
        block(blade,'Top warning stripe',(x,-.080,.088),(.074,.042,.019),C['dark'],.003,(0,0,.41))

def loader(C):
    C.update({
        'gray':v.material('Gray molded Technic brick',0x90999b,.29),
        'cage':v.material('Copper brown ABS cage',0x9b582d,.28),
        'bucket':v.material('Blackened steel scoop',0x272d2e,.43,.38),
        'lime':v.material('Lime circular work light lens',0xb7e336,.25,0,.65),
    })
    rig=pivot('LoaderDozer')
    root=pivot('Chassis',rig)
    pivot('Seat',rig,(0,.081,.545))
    pivot('HeadlampMount',rig,(0,-.335,.55))
    block(root,'Massive stacked three-plate underbody',(0,.047,.299),(.718,1.19,.153),C['dark'],.022)
    block(root,'Main petroleum chassis molding',(0,.039,.398),(.652,1.13,.094),C['teal'],.019)
    block(root,'Rear charcoal counterweight',(0,.49,.468),(.655,.24,.191),C['dark'],.024)
    block(root,'Rear ventilated counterweight insert',(0,.62,.484),(.529,.047,.142),C['gray'],.012)
    for i in range(7):
        block(root,'Counterweight cooling fin',((i-3)*.067,.65,.486),(.029,.026,.097),C['dark'],.004)
    for s in (-1,1):
        for axle in (0,1):
            big_wheel(rig,s,axle,C)
            cylinder(root,'Axle steel cross shaft',(s*.268,(-.365,.355)[axle],.242),.049,.32,C['steel'],24,(0,P/2,0))
        side_profile(root,'Gray side step and axle frame',s*.355,.17,
            [(-.59,.335),(-.56,.421),(-.23,.438),(.45,.413),(.58,.335)],C['gray'])
        for i in range(3): stud(root,s*.36,-.49+i*.13,.43,C['gray'])
        block(root,'Yellow molded side brick',(s*.299,.049,.454),(.032,.18,.11),C['ochre'],.009)
        block(root,'Red rear marker',(s*.288,.637,.521),(.086,.042,.054),C['red'],.009)
        # Angled grey rear engine columns with teal studded caps.
        side_profile(root,'Slanted rear hydraulic upright',s*.222,.135,
            [(.315,.494),(.50,.494),(.432,.755),(.342,.755)],C['gray'])
        block(root,'Teal upper rear cap',(s*.222,.391,.764),(.156,.150,.04),C['teal'],.007)
        for yy in (.35,.43): stud(root,s*.222,yy,.788,C['teal'])
        # Two round lime lights on short outboard sockets.
        cylinder(root,'Round worklamp pod',(s*.34,-.03,.745),.065,.047,C['dark'],28,(P/2,0,0))
        cylinder(root,'Recessed lamp reflector',(s*.34,-.057,.745),.047,.015,C['rim'],24,(P/2,0,0))
        cylinder(root,'Lime circular light',(s*.34,-.066,.745),.035,.010,C['lime'],24,(P/2,0,0))
        # Wide trapezoidal safety cage from the original PC silhouette.
        lower_front=(s*.272,-.255,.626)
        lower_rear=(s*.272,.225,.626)
        upper_front=(s*.168,-.075,.925)
        upper_rear=(s*.168,.195,.925)
        for a,b in [(lower_front,upper_front),(lower_rear,upper_rear),(upper_front,upper_rear),
                    (lower_front,lower_rear),(lower_front,upper_rear)]:
            brace(root,'Copper triangular cockpit brace',a,b,.052,C['cage'])
    for yy,zz,w in [(-.255,.626,.544),(.225,.626,.544),(-.075,.925,.336),(.195,.925,.336)]:
        brace(root,'Transverse copper cage member',(-w/2,yy,zz),(w/2,yy,zz),.052,C['cage'])
    brace(root,'Roof center brace',(0,-.075,.925),(0,.195,.925),.038,C['cage'])
    brace(root,'Front window crossbar',(-.218,-.170,.772),(.218,-.170,.772),.039,C['cage'])
    # Dark tapered cockpit tub and inset seat with visible operator.
    side_profile(root,'Charcoal tapered cockpit tub',0,.566,
        [(-.279,.603),(-.205,.486),(.227,.486),(.295,.605),(.221,.645),(-.255,.645)],C['dark'])
    block(root,'Single bucket seat base',(0,.087,.629),(.258,.231,.045),C['ochre'],.013)
    block(root,'Profiled seat headrest',(0,.238,.710),(.229,.069,.153),C['ochre'],.016,(-.18,0,0))
    block(root,'Protective steering console',(0,-.160,.657),(.329,.102,.069),C['teal'],.010)
    for j in range(4): block(root,'Instrument status display',((j-1.5)*.051,-.169,.697),(.026,.034,.010),C['ice'],.004)
    line(root,'Steering column',(0,-.12,.664),(0,-.069,.722),.017,C['steel'])
    cylinder(root,'Steering ring',(0,-.066,.724),.061,.023,C['dark'],32,(.55,0,0))
    block(root,'Rear engine hood',(0,.416,.598),(.396,.262,.074),C['teal'],.012)
    for j in range(5): block(root,'Rear hood ventilation groove',(0,.35+j*.034,.641),(.286,.015,.020),C['dark'],.004)
    for s in (-1,1):
        cylinder(root,'Front bumper lime tile',(s*.223,-.48,.438),.034,.029,C['lime'],20)
    scoop(rig,C)
    return rig

if __name__=='__main__':
    v.out=Path(__file__).resolve().parents[1]/'game/assets/vehicles'
    v.bake_asset('loader_dozer',loader)
