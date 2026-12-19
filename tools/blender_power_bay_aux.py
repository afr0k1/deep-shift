"""Original auxiliary power converter for the optional Power Station practice bay.
Run Blender with -- game/assets/buildings /tmp/editable power_bay_aux.
Origin: auxiliary body tile, local +X toward main tower, -Y towards entrance.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from blender_utility_vehicles import *
from math import pi

def auxiliary(C):
    rig=pivot('PowerBayAuxiliary')
    body=pivot('ConverterDeck',rig)
    live=pivot('LiveBus',rig)
    off=pivot('IdleBus',rig)
    # The simulation's flush footing remains beneath this panelled converter.
    block(body,'Chamfered dark converter plinth',(0,.016,.149),(.765,.730,.067),C['dark'],.027)
    block(body,'Teal interlocked base seam',(0,.016,.185),(.738,.686,.034),C['jade'],.014)
    block(body,'Tall rear electrical manifold',(0,.120,.429),(.649,.424,.385),C['teal'],.045)
    block(body,'Split graphite heat duct',(0,.009,.544),(.570,.461,.224),C['dark'],.028)
    block(body,'Covered outlet elbow',(0,.237,.587),(.563,.198,.126),C['jade'],.023)
    for s in (-1,1):
        block(body,'Cast yellow anchor shoe',(s*.275,-.246,.224),(.164,.208,.052),C['ochre'],.011)
        block(body,'Bolted teal service cheek',(s*.295,-.088,.413),(.130,.492,.264),C['teal'],.032)
        block(body,'Ochre armoured carrier strap',(s*.294,.149,.529),(.084,.365,.106),C['ochre'],.014)
        for j in range(3):
            block(body,'Dark ventilation notch',(s*.366,-.018+j*.067,.386),(.019,.032,.096),C['hubdark'],.004)
        for y in (-.20,.17):
            cylinder(body,'Polarized retaining bolt',(s*.31,y,.592),.017,.015,C['steel'],12)
        for y in (-.29,.301):
            cylinder(body,'Corner deck stud',(s*.299,y,.205),.026,.018,C['dark'],16)
        # Individually cast fin banks over genuinely shadowed coolant channels.
        for i in range(6):
            y=-.176+i*.063
            block(body,'Raised fin with tapered cap',(s*.126,y,.571),(.189,.025,.113),C['rim'],.007,(.22,0,0))
            block(body,'Teal edge of heat bank',(s*.232,y,.553),(.025,.027,.077),C['jade'],.005)
        line(body,'Silver coolant supply header',(s*.144,-.256,.484),(s*.144,.301,.484),.033,C['steel'])
        cylinder(body,'Brass locknut on collector',(s*.144,-.246,.483),.051,.039,C['ochre'],12,(pi*.5,0,0))
        cylinder(body,'Graphite fluid return collar',(s*.144,-.278,.482),.036,.025,C['dark'],22,(pi*.5,0,0))
    block(body,'Sloped front circuit service hatch',(0,-.224,.346),(.436,.203,.157),C['jade'],.023,(.24,0,0))
    block(body,'Recessed switch display',(0,-.329,.381),(.170,.023,.081),C['dark'],.012)
    block(live,'Mint illuminated relay window',(0,-.345,.392),(.111,.008,.036),C['ice'],.006)
    block(off,'Muted relay window',(0,-.345,.392),(.111,.008,.036),C['glass'],.006)
    for s in (-1,1):
        cyl=cylinder(body,'Hatch bolt',(s*.160,-.304,.373),.016,.016,C['steel'],12,(pi*.5,0,0))
    # Twin external conduits couple the converter to the generator across the
    # centre seam of the occupied body tiles, never across the yellow entry.
    # A two-bay mounting saddle keeps the amber lines off the rock.
    block(body,'Converter cable bulkhead',(0.350,.027,.296),(.101,.359,.105),C['dark'],.019)
    block(body,'Two-body cable bridge saddle',(.494,.022,.253),(.285,.289,.067),C['jade'],.019)
    block(body,'Cable bridge graphite lip',(.502,.023,.288),(.205,.259,.023),C['dark'],.009)
    for y in (-.063,.107):
        route=[(.373,y,.333),(.422,y,.347),(.509,y,.350),(.607,y,.350),(.678,y,.363)]
        for a,b in zip(route,route[1:]):
            line(body,'Insulated amber power coupling',a,b,.035,C['ochre'],20)
        for j,x in enumerate((.445,.488,.54,.595,.645)):
            cylinder(body,'Dark strain-relief lockring',(x,y,.350),.041,.014,C['hubdark'],16,(0,pi*.5,0))
        cylinder(body,'Silver cable entry collar',(.669,y,.361),.052,.035,C['steel'],20,(0,pi*.5,0))
    # Center power bus slot and front-rear split are easy to see from play height.
    block(body,'Guarded middle bus',(0,.043,.659),(.083,.403,.031),C['dark'],.008)
    for j in range(4):
        p=(0,-.093+j*.081,.678)
        block(live,'Running coolant indicator',p,(.038,.052,.009),C['ice'],.004)
        block(off,'Inactive indication',(p[0],p[1],p[2]),(.038,.052,.009),C['glass'],.004)
    return rig

if __name__=='__main__':
    bake_asset('power_bay_aux',auxiliary)
