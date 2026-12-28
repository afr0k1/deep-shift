extends "res://tests/m24_parallel_engineer_frontend_test.gd"
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
 g.set_process(false);g._process(0.)
 assert(g.current_id=="m24")
 if "survey" in args:
  assert(fetching()==2 and count_engineers()==2 and g.sim.pending_repairs()==[PLANT,SECOND])
  await request_repair_at(PLANT);await request_repair_at(SECOND)
  assert(g.sim.pending_repairs().is_empty())
  clock_until("both actual spanner errands complete after cancelled repairs",func():return g.sim.workers.filter(func(w):return w.state=="idle" and w.get("engineer",false) and "spanner" in w.tools).size()==2,20.)
  assert(g.sim.structures[PLANT].integrity==30 and g.sim.structures[SECOND].integrity==30 and g.sim.rubble_depth[Vector2i(4,7)]==2)
  var equipped:Array=g.sim.workers.filter(func(w):return w.get("engineer",false))
  for station in [PLANT,SECOND]:
   var starts:Array=[]
   for start:Vector2i in g.sim.revealed:
    if start.x>9 or g.sim.cells[start]!="floor" or g.sim.structures.has(start) or g.sim.workers.any(func(w):return w.cell==start):continue
    var naive=g.sim._route(start,station,true)
    var fast=g.sim._route(start,station,true,false,false,false,false,equipped[0])
    if naive==null or fast==null or naive.size()==0:continue
    starts.append([start,naive.size(),g.sim._foot_route_ticks(naive,false),g.sim._foot_route_ticks(fast,false),naive,fast])
   var cases:Array=[]
   for first in starts:
    for second in starts:
     if first[1]<=second[1] and first[3]>second[3] and first[1]<=6:cases.append([first,second])
   cases.sort_custom(func(a,b):return a[0][2]-a[1][3]>b[0][2]-b[1][3])
   print("M24_ENGINEER_APPROACH_CANDIDATES ",station," ",cases.slice(0,3))
  key(KEY_F5);assert(Save.read_slot().state.workers.filter(func(w):return "spanner" in w.tools).size()==2)
  print("M24_ENGINEER_SURVEY_SAVED actual two trained and equipped, both damaged stations still at 30, double rubble")
  quit();return
 var engineers:Array=[]
 for i in g.sim.workers.size():
  if g.sim.workers[i].get("engineer",false) and "spanner" in g.sim.workers[i].tools:engineers.append(i)
 assert(engineers.size()==2)
 if "place" in args:
  var destinations:=[Vector2i(7,10),Vector2i(3,12)]
  for i in 2:
   g.world.miner_pressed.emit(engineers[i]);g.world.ground_command.emit(destinations[i])
   assert(g.sim.workers[engineers[i]].state=="direct_move")
  clock_until("distinct equipped engineers actually reach both starting areas",func():return g.sim.workers[engineers[0]].cell==destinations[0] and g.sim.workers[engineers[1]].cell==destinations[1] and g.sim.workers[engineers[0]].state=="idle" and g.sim.workers[engineers[1]].state=="idle",20.)
  assert(g.sim.rubble_depth[Vector2i(4,7)]==2 and g.sim.structures[SECOND].integrity==30)
  key(KEY_F5);assert(Save.read_slot().state.workers[engineers[0]].cell==destinations[0])
  print("M24_ENGINEER_APPROACH_START two physical spanners, same six-cell distance, distinct incoming terrain")
  quit();return
 var old:bool="old" in args
 var which:int=engineers[0] if old else engineers[1]
 var busy:Dictionary=g.sim.workers[which]
 if "order" in args:
  assert(busy.state=="idle" and g.sim.structures[SECOND].integrity==30)
  await request_repair_at(SECOND)
  clock_until("one equipped engineer takes real repair",func():return g.sim.workers.any(func(w):return w.state=="repairing"),3.)
  var actual:int=g.sim.workers.find_custom(func(w):return w.state=="repairing")
  print("M24_ENGINEER_SELECTED index=",actual," expected=",which," cell=",g.sim.workers[actual].cell," path=",g.sim.workers[actual].path)
  assert(actual==which and g.sim.workers[engineers[1] if old else engineers[0]].state=="idle")
  assert(busy.path.size()==6 and bool(Vector2i(4,7) in busy.path)==old)
  assert(g.sim._foot_route_ticks(busy.path,false)==(75 if old else 60))
  clock_until("one whole step en route",func():return busy.path.size()==5,2.)
  key(KEY_F5);var slot:=Save.read_slot()
  assert(slot.state.workers[which].path==busy.path and slot.state.structures[SECOND].integrity==30 and slot.state.workers[which].target==SECOND)
  print("M24_ENGINEER_APPROACH_SAVED old=",old," first step cell=",busy.cell," tick=",g.sim.elapsed_ticks)
  quit();return
 assert("finish" in args and busy.state=="repairing" and busy.path.size()==5 and busy.target==SECOND and g.sim.structures[SECOND].integrity==30)
 var start:int=g.sim.elapsed_ticks
 clock_until("engineer actually reaches the work face",func():return busy.path.is_empty(),5.)
 var walk:int=g.sim.elapsed_ticks-start
 print("WORKFACE_TICKS ",walk," start=",start," end=",g.sim.elapsed_ticks)
 assert(walk==(66 if old else 50))
 var clock:int=g.sim.elapsed_ticks
 clock_until("physical wrench repair to full integrity",func():return g.sim.structures[SECOND].get("integrity",100)==100,20.)
 assert(g.sim.structures[PLANT].integrity==30 and g.sim.structures[SECOND].get("integrity",100)==100 and g.sim.pending_repairs().is_empty())
 print("M24_ENGINEER_APPROACH_DONE old=",old," remaining walk=",walk," repair ticks=",g.sim.elapsed_ticks-clock," final=",busy.cell)
 quit()
