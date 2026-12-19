"""Original ground-effect scouting sled, shaped from the Windows visual reference."""
from pathlib import Path
import math
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import blender_utility_vehicles as v
from blender_utility_vehicles import block,cylinder,stud,line,brace,poly,pivot,side_profile

def fan(root,rig,x,y,C,s):
    # Recessed modern impeller, beneath the sloped silver side panel.
    rings=[(.073,.035),(.106,.058),(.115,.101),(.109,.139),(.088,.145),(.077,.125),(.068,.045)]
    n=48
    verts=[(x+r*math.cos(i*math.tau/n),y+r*math.sin(i*math.tau/n),z) for r,z in rings for i in range(n)]
    faces=[(j*n+i,j*n+(i+1)%n, ((j+1)%len(rings))*n+(i+1)%n,((j+1)%len(rings))*n+i) for j in range(len(rings)) for i in range(n)]
    poly(root,'Recessed lift duct',verts,faces,C['trim'],.002,
         [C['dark'],C['steel'],C['trim']],
         [int([0,2,2,1,0,1,0][j]) for j in range(len(rings)) for i in range(n)])
    cylinder(root,'Lower air diffuser',(x,y,.046),.067,.021,C['dark'],32)
    rotor=pivot('HoverRotorLeft' if s<0 else 'HoverRotorRight',rig,(x,y,.094))
    pivot('HoverJetLeft' if s<0 else 'HoverJetRight',rig,(x,y,.035))
    cylinder(rotor,'Impeller hub',(0,0,.002),.027,.023,C['teal'],24)
    cylinder(rotor,'Central locknut',(0,0,.018),.012,.013,C['cream'],12,b=.002)
    for i in range(7):
        a=i*math.tau/7
        block(rotor,'Pitched rotor vane',(.048*math.cos(a),.048*math.sin(a),0),(.049,.024,.009),C['steel'],.003,(0,.24,a+.5))

def scout(C):
    C=v.field_finish(C)
    C['silver_panel']=v.material('Light gray molded hover panels',0xb7bec0,.38,.16)
    C['headlamp_yellow']=v.material('Yellow scout headlamp',0xffe252,.24,0,1.3)
    C['jet_red']=v.material('Scarlet rear scout light',0xff4326,.25,0,1.05)
    rig=pivot('HoverScout')
    root=pivot('Chassis',rig)
    pivot('Seat',rig,(0,.039,.310))
    pivot('ScannerMount',rig,(0,.346,.405))
    pivot('HeadlampMount',rig,(0,-.415,.19))
    # Original narrow gray sled, not a fully enclosed turquoise speedboat.
    stations=[(.364,.127,.148),(.29,.176,.126),(-.21,.185,.126),(-.39,.154,.151),(-.43,.107,.166)]
    section=[(-1,0),(-.75,-.047),(0,-.064),(.75,-.047),(1,0),(.88,.047),(-.88,.047)]
    verts=[(x*w,y,z+h) for y,w,z in stations for x,h in section]
    n=len(section)
    faces=[tuple(reversed(range(n)))]; ids=[0]
    for j in range(len(stations)-1):
        for i in range(n):
            faces.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
            ids.append([1,0,0,1,2,2,2][i])
    faces.append(tuple(range(len(verts)-n,len(verts)))); ids.append(2)
    poly(root,'Shallow angular gray sled',verts,faces,C['silver_panel'],.007,[C['dark'],C['trim'],C['silver_panel']],ids)
    for s in (-1,1):
        x=s*.252
        fan(root,rig,x,.07,C,s)
        # Angled broad silver wing cheek has a visible seam and two molded studs.
        pts=[(s*.155,-.295,.189),(s*.302,-.268,.111),(s*.338,.163,.107),(s*.172,.232,.191)]
        lower=[(a,b,c-.027) for a,b,c in pts]
        f=[(0,1,2,3),(7,6,5,4)]+[(j,(j+1)%4,(j+1)%4+4,j+4) for j in range(4)]
        if s<0: f=[tuple(reversed(face)) for face in f]
        poly(root,'Sloped molded silver lateral panel',pts+lower,f,C['silver_panel'],.007)
        for j in range(2):
            disk=cylinder(root,'Molded circular wing detail',(s*.250,-.027+j*.084,.157),.024,.008,C['silver_panel'],24,(0,-s*.43,0))
        brace(root,'Under-wing supporting beam',(s*.145,-.240,.13),(s*.258,.183,.09),.024,C['trim'])
        # Twin low warm yellow headlamps and red rear nozzles seen on retail model.
        y=-.387
        cylinder(root,'Front lamp barrel',(s*.182,y,.171),.055,.084,C['dark'],32,(math.pi/2,0,0))
        cylinder(root,'Headlamp bezel',(s*.182,y-.044,.171),.045,.013,C['steel'],32,(math.pi/2,0,0))
        cylinder(root,'Yellow front lens',(s*.182,y-.053,.171),.037,.008,C['headlamp_yellow'],32,(math.pi/2,0,0))
        cylinder(root,'Rear thruster casing',(s*.174,.299,.186),.053,.111,C['trim'],32,(math.pi/2,0,0))
        cylinder(root,'Rear orifice',(s*.174,.362,.186),.038,.017,C['dark'],24,(math.pi/2,0,0))
        cylinder(root,'Red rear light',(s*.174,.376,.186),.023,.014,C['jet_red'],24,(math.pi/2,0,0))
        line(root,'Visible rear feed line',(s*.109,.205,.226),(s*.155,.288,.243),.010,C['orange'])
        # Raised gray rear panels shield the open chair from the two jet packs.
        side_profile(root,'Raked tall gray rear fin',s*.122,.043,[(.13,.205),(.287,.183),(.322,.247),(.281,.472),(.229,.486),(.195,.307)],C['silver_panel'])
        brace(root,'Seat frame brace',(s*.096,.067,.228),(s*.116,.227,.403),.019,C['trim'])
        cylinder(root,'Side brace pin',(s*.153,.204,.279),.019,.016,C['dark'],16,(0,math.pi/2,0))
        block(root,'Step rail',(s*.140,-.068,.183),(.061,.208,.035),C['dark'],.007)
        for j in range(3): stud(root,s*.140,-.143+j*.071,.212,C['silver_panel'])
    # Upright teal console in front of an uncovered driver, no windshield.
    side_profile(root,'Tall teal control pedestal',0,.198,[(-.303,.177),(-.144,.176),(-.081,.383),(-.133,.425),(-.198,.411)],C['teal'])
    block(root,'Graphite instrument head',(0,-.146,.421),(.219,.085,.043),C['dark'],.008)
    for i in range(3): block(root,'Instrument key',((i-1)*.040,-.159,.448),(.018,.021,.009),C['ice'],.003)
    line(root,'Steering yoke bar',(-.100,-.105,.440),(.100,-.105,.440),.016,C['dark'])
    for s in (-1,1): block(root,'Yellow grip',(s*.099,-.105,.440),(.034,.036,.035),C['ochre'],.006)
    block(root,'Single open seat cushion',(0,.043,.272),(.202,.171,.061),C['dark'],.013)
    block(root,'Bucket seat back',(0,.125,.344),(.208,.055,.171),C['lining'],.012,(-.20,0,0))
    block(root,'Silver back panel',(0,.195,.350),(.221,.047,.236),C['silver_panel'],.011,(-.18,0,0))
    block(root,'Low graphite turbine block',(0,.261,.227),(.231,.159,.110),C['dark'],.012)
    for i in range(4): block(root,'Turbine ventilation rib',((i-1.5)*.046,.261,.288),(.029,.090,.013),C['trim'],.003)
    return rig

if __name__=='__main__':
    v.out=Path(__file__).resolve().parents[1]/'game/assets/vehicles'
    v.bake_asset('hover_scout',scout)
