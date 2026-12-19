"""Stylized fictional mining installation toy art.
Referenced the original Windows game screenshots and printed manual images.
Creates only decorative geometry and named scene markers, no functional optics.
"""
from pathlib import Path
import math,sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import blender_utility_vehicles as v
from blender_utility_vehicles import block,cylinder,pivot,poly,stud,brace,line,material
P=math.pi

def tapered(parent,name,center,levels,mat,bevel=.008):
    x,y=center
    verts=[(x+sx*w*.5,y+sy*d*.5,z) for z,w,d in levels for sx,sy in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    faces=[(3,2,1,0)]
    for i in range(len(levels)-1):
        for j in range(4):faces.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
    n=(len(levels)-1)*4
    faces.append((n,n+1,n+2,n+3))
    return poly(parent,name,verts,faces,mat,bevel)

def side_shell(parent,name,x,y0,y1,z,profile,mat,bevel=.007):
    # Closed decorative 8-sided molded housing.
    pts=[(x+u,y,z+w) for y in (y0,y1) for u,w in profile]
    n=len(profile)
    faces=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]
    faces += [(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    return poly(parent,name,pts,faces,mat,bevel)

def main_base(rig,C):
    root=pivot('Platform',rig)
    # Gray square plate visible in the actual 1999 image.
    block(root,'Grey foundation lower rim',(0,0,.026),(.974,.974,.052),C['rim'],.012)
    block(root,'Concrete top foundation plate',(0,0,.065),(.946,.946,.039),C['foundation'],.010)
    for x in [-.408,.408]:
        for y in [-.408,.408]:
            cylinder(root,'Recessed plate corner stud',(x,y,.086),.021,.009,C['rim'],16)
    # Distinct twin tapered teal molded pedestal legs with dark central gap.
    for sign in (-1,1):
        x=sign*.125
        tapered(root,'Petrol tapered foot',(x,.032),[(.084,.222,.385),(.115,.219,.380),(.362,.139,.255)],C['teal'],.010)
        block(root,'Dark outer inset',(sign*.228,.041,.217),(.025,.219,.115),C['black'],.008)
        for y in [-.107,.145]:
            cylinder(root,'Pedestal pin plate',(sign*.238,y,.137),.026,.018,C['rim'],20,(0,P/2,0))
    block(root,'Black square pedestal collar',(0,.032,.386),(.429,.350,.090),C['black'],.009)
    block(root,'Yellow pedestal shoulder block',(0,-.045,.440),(.408,.222,.024),C['ochre'],.006)
    # Taller black upright and side silver plates match the original.
    tapered(root,'Central upright',(0,.032),[(.425,.318,.270),(.543,.245,.238),(.700,.245,.238)],C['black'],.012)
    for sign in (-1,1):
        block(root,'Silver molded side panel',(sign*.135,.031,.565),(.052,.213,.197),C['gray'],.007)
        block(root,'Yellow side grille',(sign*.167,.031,.582),(.039,.182,.165),C['ochre'],.006)
        for j in range(4):
            block(root,'Dark horizontal grille slot',(sign*.189,.031,.522+j*.038),(.011,.151,.014),C['black'],.003)
        for xx in [-.037,.037]:cylinder(root,'Upper yellow stud',(sign*.137+xx,.036,.687),.026,.017,C['ochre'],16)
    block(root,'Top black shoulder',(0,.032,.724),(.325,.304,.075),C['black'],.009)
    cylinder(root,'Decorative pivot pedestal',(0,.032,.782),.148,.057,C['gray'],32)
    cylinder(root,'Dark turntable collar',(0,.032,.824),.131,.040,C['black'],32)
    for i in range(8):
        a=i*P/4
        cylinder(root,'Top cover stud',(.106*math.cos(a),.032+.106*math.sin(a),.848),.013,.011,C['rim'],14)
    # Separate colored game status light; no circuitry implied.
    block(root,'Status block',(0,-.191,.206),(.132,.043,.063),C['black'],.009)
    for name,color in [('StatusLight',C['green']),('IdleLight',C['dim'])]:
        light=pivot(name,rig,(0,-.218,.206))
        block(light,'Rounded signal pane',(0,0,0),(.085,.021,.039),color,.008)

def head_module(head,x,C,index):
    # Vintage gray slanted toy housing and open built-in operator seat.
    # All local measurements are dimensionless model/tile coordinates.
    block(head,'Black upper molded platform',(x,.163,.077),(.307,.447,.142),C['black'],.010)
    tapered(head,'Gray shoulder slope',(x,.163),[(.125,.312,.459),(.220,.304,.435)],C['gray'],.008)
    block(head,'Black inset upper panel',(x,.163,.226),(.276,.382,.021),C['black'],.005)
    side_shell(head,'Dark grey mining tool outer shell',x,-.430,-.028,.116,
          [(-.126,-.094),(-.157,-.052),(-.157,.054),(-.114,.094),(.114,.094),(.157,.054),(.157,-.052),(.126,-.094)],
          C['graphite'],.009)
    # A shorter decorative tapered end cap like the manual model.
    prof=[(-.11,-.08),(-.13,-.04),(-.13,.04),(-.09,.08),(.09,.08),(.13,.04),(.13,-.04),(.11,-.08)]
    side_shell(head,'Silver shaped end cap',x,-.470,-.407,.116,prof,C['gray'],.007)
    block(head,'Dark front decorative inset',(x,-.477,.116),(.123,.018,.062),C['black'],.006)
    block(head,'Lime decorative front detail',(x,-.491,.116),(.076,.015,.029),C['green'],.006)
    for side in (-1,1):
        block(head,'Gray angled side molding',(x+side*.151,-.141,.135),(.019,.181,.103),C['gray'],.005,(0,0,side*.13))
        for j in range(3):
            cylinder(head,'Small molding rivets',(x+side*.164,.038+j*.081,.099),.016,.012,C['rim'],16,(0,P/2,0))
    block(head,'Yellow rear molded step',(x,.351,.235),(.268,.142,.037),C['ochre'],.007)
    for dx in [-.084,0,.084]:stud(head,x+dx,.359,.265,C['ochre'])
    block(head,'Black seat cushion',(x,.236,.245),(.207,.174,.034),C['black'],.010)
    block(head,'Black upright seat back',(x,.321,.320),(.202,.044,.151),C['black'],.010,(-.17,0,0))
    block(head,'Petrol control console',(x,.064,.256),(.193,.105,.083),C['teal'],.009,(-.14,0,0))
    for side in (-1,1):
        line(head,'Toy control lever',(x+side*.061,.057,.301),(x+side*.061,.019,.355),.010,C['rim'])
        cylinder(head,'Rounded yellow lever handle',(x+side*.061,.019,.359),.018,.032,C['ochre'],18,(P/2,0,0))
    pivot('SeatA' if index==0 else 'SeatB',head,(x,.236,.286))
    # Presentation marker only, for the existing fictional mining visual.
    pivot('BeamOrigin' if index==0 else 'BeamOriginSecond',head,(x,-.505,.116))

def installation(C,twin):
    C.update({'foundation':material('FoundationConcrete',0x97918a,.89),
              'black':material('Black molded ABS',0x161b1f,.35),
              'gray':material('Neutral grey ABS',0x879195,.30,.05),
              'graphite':material('Graphite molded ABS',0x474e51,.36),
              'dim':material('Inactive amber polymer',0x6d391e,.44)})
    rig=pivot('MiningLaser')
    main_base(rig,C)
    head=pivot('Head',rig,(0,.032,.851))
    if twin:
        block(head,'Twin upper shared adapter',(0,.145,.024),(.638,.485,.055),C['black'],.008)
        for i,x in enumerate([-.169,.169]):head_module(head,x,C,i)
    else:head_module(head,0,C,0)
    return rig

if __name__=='__main__':
    v.out=Path(__file__).resolve().parents[1]/'game/assets/buildings'
    v.bake_asset('mining_laser',lambda C:installation(C,False))
    v.bake_asset('mining_laser_twin',lambda C:installation(C,True))
