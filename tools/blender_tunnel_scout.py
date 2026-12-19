"""Generate an original unarmed underground reconnaissance rotorcraft."""
from pathlib import Path
import math
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import blender_utility_vehicles as v
from blender_utility_vehicles import block,cylinder,stud,line,brace,poly,pivot,side_profile
P=math.pi

def pod(root,rig,x,C,left):
    rings=[(.117,-.208),(.141,-.154),(.147,.045),(.119,.228),
           (.100,.244),(.082,.239),(.074,.212),(.081,.077),(.096,-.194)]
    N=32
    coords=[(x+r*math.cos(i*math.tau/N),yy,.258+r*math.sin(i*math.tau/N)) for r,yy in rings for i in range(N)]
    tris=[(j*N+i,j*N+(i+1)%N,((j+1)%len(rings))*N+(i+1)%N,((j+1)%len(rings))*N+i)
          for j in range(len(rings)) for i in range(N)]
    poly(root,'Double skin bypass nacelle',coords,tris,C['trim'],.004,
         [C['trim'],C['steel'],C['dark'],C['dark']],
         [[2,0,0,2,1,2,3,3,3][j] for j in range(len(rings)) for i in range(N)])
    accent=-1 if left else 1
    for j in range(5):
        block(root,'Ceramic cooling slab',(x,-.128+j*.038,.394),(.136,.022,.028),C['dark'],.005)
    for y in (-.166,.177):
        cylinder(root,'External motor mount pin',(x+accent*.117,y,.281),.035,.037,C['steel'],18,(0,P/2,0))
    rotor=pivot('ThrusterLeft' if left else 'ThrusterRight',rig,(x,-.194,.258))
    pivot('JetLeft' if left else 'JetRight',rig,(x,.246,.258))
    cylinder(rotor,'Fan lock nut',(0,0,0),.027,.058,C['orange'],18,(P/2,0,0))
    for j in range(6):
        a=j*math.tau/6
        block(rotor,'Intake impeller lobe',(.059*math.cos(a),0,.059*math.sin(a)),(.062,.016,.026),
              C['steel'],.004,(.30,-a,0))
    cylinder(root,'Backlit exhaust ring reactor',(x,.190,.258),.073,.016,C['ice'],20,(P/2,0,0))

def scout(C):
    C=v.field_finish(C)
    C['rotor_copper']=v.material('Copper-orange rotor blades',0xa5642b,.40,.44)
    C['slate']=v.material('Armored gray cockpit shell',0x879293,.40,.20)
    rig=pivot('TunnelScout')
    root=pivot('Fuselage',rig)
    pivot('Seat',rig,(0,-.139,.374))
    pivot('ScannerMount',rig,(0,-.478,.215))
    pivot('HeadlampMount',rig,(0,-.420,.345))
    # Broad compact teal rear engine housing, no long helicopter tail.
    side_profile(root,'Slanted broad teal engine module',0,.52,[(-.13,.205),(.34,.205),(.36,.324),(.24,.429),(.06,.500),(-.12,.390)],C['teal'])
    block(root,'Gray chassis spine',(0,-.096,.195),(.525,.853,.098),C['slate'],.013)
    block(root,'Black forward skid deck',(0,-.341,.130),(.590,.345,.051),C['dark'],.013)
    for s in (-1,1):
        x=s*.375
        pod(root,rig,x,C,s<0)
        # Large circular vent embedded on each slanted turquoise shoulder.
        side_profile(root,'Teal molded side shoulder',s*.264,.100,[(-.111,.234),(.291,.234),(.235,.361),(.048,.459),(-.11,.345)],C['teal'])
        axis=(0,P/2,0)
        cylinder(root,'Circular ventilation recess',(s*.317,.132,.331),.094,.018,C['dark'],40,axis)
        cylinder(root,'Rim around heat-exchanger grille',(s*.328,.132,.331),.081,.013,C['trim'],36,axis)
        cylinder(root,'Inset round filter',(s*.337,.132,.331),.066,.007,C['dark'],32,axis)
        for j in range(7):
            shift=(j-3)*.016
            extent=2*math.sqrt(.063**2-shift**2)
            block(root,'Visible circular filter louver',(s*.344,.132,.331+shift),(.011,extent,.008),C['steel'],.002)
        block(root,'Raised cockpit sill',(s*.187,-.224,.261),(.112,.351,.078),C['slate'],.010)
        for j in range(3): stud(root,s*.185,-.333+j*.107,.309,C['slate'])
        brace(root,'Splayed short landing support',(s*.153,-.211,.181),(s*.261,-.303,.086),.037,C['steel'])
        brace(root,'Short molded landing skid',(s*.261,-.380,.080),(s*.261,.281,.080),.052,C['dark'])
        brace(root,'Turned-up skid tip',(s*.26,-.38,.08),(s*.251,-.438,.133),.046,C['dark'])
        block(root,'Forward flood lamp',(s*.164,-.392,.293),(.074,.042,.035),C['ice'],.006)
        brace(root,'Jet deck strut',(s*.250,.168,.230),(s*.350,.168,.252),.035,C['trim'])
    # Ahead of the engine, an open pilot chair, gray cheeks and sloped black
    # mapping panel. New abstract inlaid scan bands instead of the retail logo.
    block(root,'Pilot bucket seat',(0,-.12,.335),(.244,.224,.068),C['dark'],.017)
    block(root,'Pilot seat back',(0,-.015,.405),(.221,.059,.161),C['dark'],.015,(-.21,0,0))
    block(root,'Open cockpit console',(0,-.333,.344),(.285,.091,.091),C['dark'],.014)
    line(root,'Control stem',(0,-.276,.343),(0,-.236,.438),.016,C['steel'])
    line(root,'Grip bar',(-.088,-.236,.443),(.088,-.236,.443),.018,C['dark'])
    for s in (-1,1): block(root,'Yellow control handles',(s*.091,-.236,.443),(.034,.033,.036),C['ochre'],.006)
    cap=block(root,'Slanted dark front survey plate',(0,-.445,.267),(.282,.039,.205),C['dark'],.012,(-.35,0,0))
    for j in range(4):
        block(root,'Inlaid optical survey bands',((j-1.5)*.043,-.466,.278),(.019,.011,.106),C['steel'],.003,(-.35,0,.20))
    for s in (-1,1):
        block(root,'Gray frame around survey plate',(s*.162,-.421,.261),(.038,.087,.17),C['slate'],.006,(-.35,0,0))
    # Short trapezoidal gearbox and large yellow/black stripe panel directly
    # below the rotor, as in the original illustration.
    side_profile(root,'Tapered graphite rotor gearbox',0,.292,[(-.062,.423),(.219,.423),(.197,.652),(.095,.717),(-.012,.681)],C['dark'])
    block(root,'Angled caution gearbox face',(0,-.046,.566),(.280,.044,.245),C['ochre'],.009,(-.30,0,0))
    for j in range(4):
        o=block(root,'Black diagonal safety strip',((j-1.5)*.055,-.075,.568),(.024,.009,.222),C['dark'],.002,(-.30,.30,0))
    block(root,'Teal rotor cap',(0,.096,.710),(.318,.212,.064),C['teal'],.011)
    for s in (-1,1): stud(root,s*.077,.101,.749,C['trim'])
    cylinder(root,'Short chrome rotor shaft',(0,.100,.773),.042,.105,C['steel'],28)
    main=pivot('MainRotor',rig,(0,.100,.831))
    cylinder(main,'Rotor retaining boss',(0,0,0),.068,.060,C['trim'],28)
    for i in range(3):
        a=i*math.tau/3
        block(main,'Articulated rotor linkage',(.091*math.cos(a),.091*math.sin(a),.005),(.128,.070,.027),C['steel'],.006,(0,0,a))
        block(main,'Copper-orange molded rotor blade',(.308*math.cos(a),.308*math.sin(a),.010),(.388,.073,.021),C['rotor_copper'],.008,(0,0,a))
    return rig

if __name__=='__main__':
    v.out=Path(__file__).resolve().parents[1]/'game/assets/vehicles'
    v.bake_asset('tunnel_scout',scout)
