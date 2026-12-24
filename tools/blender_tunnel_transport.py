"""Generate the original static Tunnel Transport rescue helicopter.
blender -b -t 2 -P tools/blender_tunnel_transport.py -- game/assets/vehicles [/tmp/editable-folder]
Reference only: LEGO 4980 (1999) instructions and Frozen Frenzy's dual-prop
airlift objective. All geometry and materials below are original.
"""
from pathlib import Path
import math
import sys
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from blender_utility_vehicles import bake_asset, pivot, block, cylinder, line, poly, stud, perforated, material


def tube(root,name,points,r,m,ribs=None):
    """Continuous sweep sampled over a catmull-rom control polyline."""
    points=[Vector(p) for p in points]
    route=[]
    for i in range(len(points)-1):
        a,b,c,d=[points[min(len(points)-1,max(0,j))] for j in [i-1,i,i+1,i+2]]
        for k in range(10):
            t=k/10
            route.append((2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)*.5)
    route.append(points[-1])
    n=10
    v=[]
    for i,p in enumerate(route):
        axis=(route[min(i+1,len(route)-1)]-route[max(i-1,0)]).normalized()
        u=axis.cross(Vector((0,0,1))).normalized()
        if u.length < .02: u=Vector((1,0,0))
        w=axis.cross(u).normalized()
        radius=r*(1.12 if ribs and i%3==0 else .92)
        v.extend(tuple(p+(u*math.cos(j*math.tau/n)+w*math.sin(j*math.tau/n))*radius) for j in range(n))
    faces=[tuple(range(n-1,-1,-1))]+[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j)
        for i in range(len(route)-1) for j in range(n)]+[tuple(range(len(v)-n,len(v)))]
    return poly(root,name,v,faces,m)


def flight_body(rig,C):
    # Long heavy rectangular center deck with a narrowed front cockpit, shaped
    # belly and chamfered rear. Blender -Y is forward; root is on the sole.
    sections=[(-.872,.224,.230,.339),(-.750,.330,.188,.407),(-.548,.401,.181,.429),
              (-.270,.385,.186,.448),(.162,.346,.166,.418),(.632,.373,.196,.411),
              (.783,.268,.227,.351)]
    profile=[(-.56,0),(.56,0),(.86,.12),(1,.42),(1,.77),(.81,1),
             (-.81,1),(-1,.77),(-1,.42),(-.86,.12)]
    v=[(x*w,y,z0+(z1-z0)*zz) for y,w,z0,z1 in sections for x,zz in profile]
    n=len(profile)
    f=[tuple(range(n-1,-1,-1))]+[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k)
        for i in range(len(sections)-1) for k in range(n)]+[tuple(range(len(v)-n,len(v)))]
    poly(rig,'Beveled graphite airframe',v,f,C['dark'],.01)
    block(rig,'Removable central raised cargo spine',(0,.217,.437),(.526,.769,.079),C['dark'],.021)
    for s in (-1,1):
        x=s*.367
        block(rig,'Long hi-vis turquoise sill',(x,-.021,.336),(.105,1.30,.102),C['teal'],.016)
        block(rig,'Raised lower yellow lock rail',(x,-.029,.251),(.065,.961,.036),C['ochre'],.006)
        for i in range(6):
            block(rig,'Ribbed fast-access side panel',(x+s*.05,.039+i*.067,.344),(.017,.041,.045),C['jade'],.004)
        perforated(rig,s*.327,-.237,.428,5,C['jade'])
        # Gray inboard shoulder-sponsons are visibly on the outside of the cockpit.
        for j in range(2):
            block(rig,'Graphite dovetail rescue pylon',(s*.421,-.388+j*.19,.361),(.201,.194,.126),C['jade'],.016)
            block(rig,'Angled light gray shoulder armour',(s*.441,-.384+j*.19,.471),(.211,.183,.131),C['alum'],.023,(0,-s*.29,0))
            stud(rig,s*.476,-.365+j*.175,.532,C['alum'])
        brace=[(s*.293,.302,.233),(s*.401,.434,.166),(s*.411,.493,.115)]
        line(rig,'Landing gear oleo cylinder',brace[0],brace[1],.031,C['dark'])
        line(rig,'Landing gear chromed piston',brace[1],brace[2],.021,C['steel'])
        for y in (-.484,.528):
            p=Vector((s*.399,y,.036))
            block(rig,'Wide ground-contact landing shoe',p,(.184,.239,.062),C['alum'],.018)
            block(rig,'Non-marring underside pad',p-Vector((0,0,.027)),(.161,.191,.020),C['rubber'],.008)
            block(rig,'Molded shoe cross plate',p+Vector((0,0,.052)),(.137,.165,.062),C['dark'],.01)
            line(rig,'Articulated diagonal stand',(s*.302,y-.094,.238),(s*.405,y+.053,.102),.028,C['alum'])
            stud(rig,s*.411,y-.054,.123,C['steel'])
            stud(rig,s*.411,y+.054,.123,C['steel'])
        for y in (-.37,.37):
            block(rig,'Lifting deck rail strake',(s*.241,y,.477),(.095,.182,.034),C['teal'],.006)
    block(rig,'Aft load-bearing bulkhead',(0,.615,.437),(.758,.230,.149),C['alum'],.027)
    block(rig,'Aft rescue access ramp',(0,.755,.328),(.427,.151,.093),C['steel'],.014,(-.31,0,0))
    block(rig,'Rear toe ramp lip',(0,.836,.301),(.420,.037,.039),C['ochre'],.01,(-.31,0,0))
    for j in range(6):
        block(rig,'Aft deck hazard marking',(-.284+j*.109,.661,.519),(.048,.091,.012),C['ochre'],.002,(0,0,-.52))
    for j in range(5):
        block(rig,'Ribbed rear ramp strip',(0,.709+j*.025,.392-j*.008),(.388,.010,.008),C['dark'],.003)
    for s in (-1,1):
        cylinder(rig,'Rear load deck lamp socket',(s*.278,.668,.522),.036,.051,C['ochre'],20)
        cylinder(rig,'Powerless translucent amber safety lens',(s*.278,.673,.553),.027,.023,C['unlit_lamp'],20,b=.006)
        block(rig,'Rear flight status lens',(s*.312,.742,.425),(.103,.018,.042),C['unlit_red'],.007)
    # Belly attachment for the cargo cradle and tip-safe toe rails.
    block(rig,'Underbelly airlift latch fairing',(0,.138,.166),(.390,.381,.084),C['jade'],.021)
    for s in (-1,1):
        for y in (-.016,.303):
            cylinder(rig,'Ground service socket',(s*.156,y,.126),.034,.040,C['dark'],20)
            cylinder(rig,'Inset lift eye retaining ring',(s*.156,y,.104),.023,.014,C['steel'],18)


def cockpit(root,C):
    # Three-dimensional brown truss wraps the glazing, leaving a clear
    # view of the empty charcoal seat and dented amber instrument binnacle.
    lower=[(-.213,-.852,.343),(.213,-.852,.343),(.312,-.581,.418),
           (.283,-.324,.439),(-.283,-.324,.439),(-.312,-.581,.418)]
    upper=[(-.188,-.745,.603),(.188,-.745,.603),(.256,-.556,.650),
           (.230,-.355,.610),(-.230,-.355,.610),(-.256,-.556,.650)]
    for i in range(6):
        j=(i+1)%6
        line(root,'Cinnamon lower canopy truss',lower[i],lower[j],.021,C['brown'])
        line(root,'Cinnamon upper canopy truss',upper[i],upper[j],.020,C['brown'])
        line(root,'Canopy upright',lower[i],upper[i],.018,C['brown'])
        if i not in (0,3):
            line(root,'Triangular canopy brace',lower[i],upper[j],.014,C['brown'])
    line(root,'Top triangulation beam',upper[0],upper[2],.014,C['brown'])
    line(root,'Top triangulation beam',upper[1],upper[5],.014,C['brown'])
    line(root,'Brown canopy central cross beam',upper[2],upper[5],.021,C['brown'])
    # Lower dark inserts only; don't fill the whole cage or obscure the seat.
    for i in (0,1,5):
        j=(i+1)%6
        a,b=Vector(lower[i]),Vector(lower[j])
        c,d=Vector(upper[j]),Vector(upper[i])
        poly(root,'Low smoky windshield insert',[a,b,b.lerp(c,.61),a.lerp(d,.61)],[(0,1,2,3)],C['glass'],fix=False)
    block(root,'Unoccupied seat cushion',(0,-.485,.449),(.255,.239,.063),C['rubber'],.02)
    block(root,'Empty pilot seat back',(0,-.372,.514),(.226,.045,.168),C['dark'],.018,(-.15,0,0))
    block(root,'Empty second crew pad',(-.165,-.612,.414),(.105,.094,.035),C['rubber'],.011)
    block(root,'Unpowered flight dash',(0,-.731,.461),(.339,.089,.056),C['jade'],.014,(-.24,0,0))
    for j in range(6):
        block(root,'Unlit panel gauges',(-.131+j*.050,-.702,.494),(.028,.039,.013),C['steel'],.003)
    line(root,'Control column',(0,-.704,.444),(0,-.660,.500),.012,C['steel'])
    line(root,'Yoke',( -.040,-.660,.501),(.040,-.660,.501),.009,C['dark'])
    for s in (-1,1):
        block(root,'Corner lamp support',(s*.279,-.540,.526),(.072,.103,.057),C['ochre'],.009)
        cylinder(root,'Nonemissive amber foglamp',(s*.294,-.585,.541),.029,.033,C['unlit_lamp'],22,(math.pi/2,0,0))


def prop_assembly(root,C,s):
    x=s*.698
    block(root,'Grey transverse rotor wing',(s*.468,.270,.513),(.532,.241,.077),C['alum'],.015,(0,s*.035,0))
    block(root,'Contrasting nacelle clamshell',(x,.287,.492),(.232,.275,.154),C['ochre'],.025)
    block(root,'Turbine outer mantle',(x,.304,.456),(.230,.176,.107),C['jade'],.019)
    for j in range(4):
        stud(root,s*(.314+j*.091),.320,.560,C['alum'])
    for dx in [-.055,.055]:
        stud(root,x+dx,.300,.579,C['ochre'])
    cylinder(root,'Rotor gearcase flange',(x,.246,.584),.095,.071,C['dark'],28,b=.008)
    cylinder(root,'Teal cast gearbox',(x,.246,.627),.063,.062,C['teal'],28,b=.007)
    cylinder(root,'Stainless independent rotor axle',(x,.246,.664),.032,.039,C['steel'],22)
    rotor=pivot('RotorLeft' if s<0 else 'RotorRight',root,(x,.246,.681))
    phase=.36 if s<0 else -.28
    outline=[(.052,-.033),(.275,-.060),(.464,-.087),(.547,-.071),
             (.552,.005),(.379,.044),(.069,.031)]
    for i in range(3):
        angle=i*math.tau/3+phase
        v=[]
        for z in (-.013,.013):
            for x0,y0 in outline:
                v.append((x0*math.cos(angle)-y0*math.sin(angle),x0*math.sin(angle)+y0*math.cos(angle),z-y0*.30))
        m=len(outline)
        f=[tuple(range(m-1,-1,-1)),tuple(range(m,m*2))]+[(i,(i+1)%m,(i+1)%m+m,i+m) for i in range(m)]
        poly(rotor,'Molded copper composite rescue rotor leaf',v,f,C['brown'],.009)
        # A pale wear shoe at the physical tip catches the snow light. No emission.
        shoe=[(.455,-.079),(.538,-.065),(.542,.002),(.455,.021)]
        cap=[(a*math.cos(angle)-b*math.sin(angle),a*math.sin(angle)+b*math.cos(angle),.015-b*.30) for a,b in shoe]
        poly(rotor,'Replaceable pale rotor tip',cap,[(0,1,2,3)],C['alum'],0,fix=False)
    cylinder(rotor,'Three way rotor root collar',(0,0,-.006),.067,.048,C['brown'],24,b=.008)
    cylinder(rotor,'Ochre rotor retainer',(0,0,.025),.029,.029,C['ochre'],20,b=.006)
    for off in [-.084,.079]:
        block(root,'Wing landing docking cleat',(x,.286+off,.403),(.165,.042,.026),C['steel'],.005)
    for offset in [-.043,.051]:
        tube(root,'Ribbed nacelle conduit',[(s*.150,.517+offset,.515),(s*.230,.468+offset,.679),
             (s*.393,.434+offset,.672),(s*.537,.406+offset,.600),(x,.366+offset,.544)],.017,C['rubber'],True)


def transport(C):
    C.update({
        'brown':material('Cinnamon canopy and rotor molding',0x945044,.31),
        'alum':material('Cloud grey rescue plating',0xb9c6c6,.35,.27),
        'unlit_lamp':material('Cold amber lens',0xd1ae38,.22,.07),
        'unlit_red':material('Unlit rear red lens',0x8e5143,.24,.13),
    })
    rig=pivot('TunnelTransport')
    root=pivot('RescueAirframe',rig)
    # Heavier lift frame, stretched fore/aft rather than vertically inflating the cabin.
    root.scale=(1.11,1.20,1.045)
    flight_body(root,C)
    cockpit(root,C)
    for s in (-1,1): prop_assembly(root,C,s)
    return rig


if __name__=='__main__':
    bake_asset('tunnel_transport',transport)
