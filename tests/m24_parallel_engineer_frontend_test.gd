extends "res://tests/m24_field_engineer_belt_frontend_test.gd"
const SECOND:=Vector2i(4,6)
func count_engineers()->int:
 return g.sim.workers.filter(func(w):return w.get("engineer",false)).size()
func fetching()->int:
 return g.sim.workers.filter(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="spanner").size()
func request_repair_at(c:Vector2i):
 await inspect_cell(c)
 var b:Button=g.hud._repair
 assert(b.is_visible_in_tree() and not b.disabled)
 input_click(b.get_global_rect().get_center());await process_frame
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 if "write" in args:
  if "earned" in args:assert(Campaign.entry("m24",g.completed).unlocked)
  else:
   for i in range(1,24):g.completed.append("m%02d"%i)
  g._show_menu();await process_frame;await launch_row(23);g.set_process(false);g._process(0.)
  act("power_station",PLANT)
  for n in g.sim.workers.size():
   if g.sim.workers[n].cell not in [Vector2i(3,6),SECOND]:continue
   var dest:=Vector2i(2+n%3,4)
   g.world.miner_pressed.emit(n);g.world.ground_command.emit(dest)
   clock_until("worker vacates construction footprint",func():return g.sim.workers[n].cell==dest,15.)
  act("road",Vector2i(3,6));act("support_station",SECOND)
  print("SECOND ",g.sim.structures.get(SECOND,{})," msg=",g.sim.message," stock=",g.sim.ore,"/",g.sim.crystals)
  assert(g.sim.structures.get(SECOND,{}).get("powered",false))
  act("upgrade",SECOND)
  g.hud.priority_requested.emit("toggle_auto_collect")
  clock_until("all ordered freight completes",func():return g.sim.workers.all(func(w):return w.state=="idle"),20.)
  for tile in [Vector2i(2,8),Vector2i(1,8),Vector2i(1,7),WORKSHOP]:
   for n in g.sim.workers.size():
    if g.sim.workers[n].cell!=tile:continue
    var dest:=Vector2i(2+n%3,4)
    g.world.miner_pressed.emit(n);g.world.ground_command.emit(dest)
    clock_until("vacate road or workshop footprint",func():return g.sim.workers[n].cell==dest,15.)
   if tile!=WORKSHOP:act("road",tile);print("ROAD ",tile," ",g.sim.roads.get(tile,"none")," ",g.sim.message)
  g.hud.select_mode("upgrade_station")
  while g._dock_facing!=Vector2i.LEFT:g.hud.dock_orientation_requested.emit()
  act("upgrade_station",WORKSHOP)
  print("NETWORK ",g.sim.roads," base=",g.sim.base," workers=",g.sim.workers.map(func(w):return [w.cell,w.state]))
  print("WORKSHOP ",g.sim.structures.get(WORKSHOP,{})," msg=",g.sim.message," stock=",g.sim.ore,"/",g.sim.crystals)
  assert(g.sim.structures.get(WORKSHOP,{}).get("powered",false))
  for n in [1,2]:
   await inspect_cell(WORKSHOP)
   var b:Button=g.hud._training;assert(b.is_visible_in_tree() and not b.disabled)
   input_click(b.get_global_rect().get_center());await process_frame
   print("COURSE REQUEST ",n," ",g.sim.message," workers=",g.sim.workers.map(func(w):return [w.cell,w.state,w.get("engineer",false)]))
   clock_until("engineer course "+str(n),func():return count_engineers()==n,24.)
  assert(g.sim.workers.filter(func(w):return w.get("engineer",false)).all(func(w):return w.tools==["drill"]))
  clock_until("two natural damaged buildings",func():return g.sim.structures[PLANT].get("integrity",100)==30 and g.sim.structures[SECOND].get("integrity",100)==30,40.)
  assert(count_engineers()==2 and fetching()==0)
  # Pause the service category so both pending jobs are accepted before resumption.
  if not g.hud._jobs_open:input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
  input_click(g.hud._service_jobs_button.get_global_rect().get_center());await process_frame
  input_click(g.hud._job_rows.repair[0].get_global_rect().get_center());await process_frame
  assert(not g.sim.job_enabled("repair"))
  await request_repair_at(PLANT);await request_repair_at(SECOND)
  assert(g.sim.pending_repairs()==[PLANT,SECOND] and fetching()==0)
  # Cancel one through the actual button; no extra worker is dispatched during pause.
  await request_repair_at(SECOND);assert(g.sim.pending_repairs()==[PLANT])
  if "single" in args:
   input_click(g.hud._job_rows.repair[0].get_global_rect().get_center());await process_frame;g._process(1./30.)
   assert(fetching()==1 and count_engineers()==2 and g.sim.pending_repairs()==[PLANT])
   clock_until("one actual repair completes",func():return g.sim.structures[PLANT].get("integrity",100)==100,40.)
   assert(count_engineers()==2 and g.sim.structures[SECOND].get("integrity",100)==30 and g.sim.workers.filter(func(w):return w.tools.has("spanner")).size()==1)
   assert(g.sim.pending_repairs().is_empty() and fetching()==0)
   print("M24_PARALLEL_CANCEL_SINGLE_OK one remaining repair receives only one wrench, cancelled station unchanged")
   quit();return
  await request_repair_at(SECOND);assert(g.sim.pending_repairs()==[PLANT,SECOND])
  input_click(g.hud._job_rows.repair[0].get_global_rect().get_center());await process_frame;g._process(1./30.)
  print("PARALLEL_FETCH observed=",fetching()," expected new=2; jobs=",g.sim.pending_repairs())
  if "baseline" in args:
   assert(fetching()==1);quit();return
  assert(fetching()==2 and count_engineers()==2 and g.sim.pending_repairs().size()==2)
  assert(g.sim.workers.filter(func(w):return w.state=="fetching_tool").all(func(w):return w.engineer and not w.tools.has("spanner")))
  key(KEY_F5);assert(not Save.read_slot().is_empty())
  print("M24_PARALLEL_REPAIR_COLD_READY two physically trained engineers, two naturally damaged buildings, two wrench errands, cancellation")
  quit();return
 if "read" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.current_id=="m24" and fetching()==2 and count_engineers()==2 and g.sim.pending_repairs()==[PLANT,SECOND])
  var store:Dictionary={};var took:Dictionary={};var jobs:Dictionary={};var overlap:=false
  for i in 2000:
   for n in g.sim.workers.size():
    var w:Dictionary=g.sim.workers[n]
    if w.state=="fetching_tool" and w.cell==g.sim.base and w.path.is_empty():store[n]=true
    if w.get("tools",[]).has("spanner"):
     assert(store.has(n) and w.tools.count("spanner")==1);took[n]=true
    if w.state=="repairing":
     assert(took.has(n) and w.target in [PLANT,SECOND]);jobs[w.target]=n
   overlap=overlap or g.sim.workers.filter(func(w):return w.state=="repairing").size()==2
   if g.sim.structures[PLANT].get("integrity",100)==100 and g.sim.structures[SECOND].get("integrity",100)==100:break
   g._process(1./30.)
  assert(store.size()==2 and took.size()==2 and jobs.size()==2 and jobs[PLANT]!=jobs[SECOND] and overlap)
  assert(g.sim.structures[PLANT].get("integrity",100)==100 and g.sim.structures[SECOND].get("integrity",100)==100 and g.sim.structures[PLANT].powered and g.sim.structures[SECOND].powered)
  assert(count_engineers()==2 and g.sim.pending_repairs().is_empty())
  print("M24_PARALLEL_REPAIR_REAL_OK two actual pickups, distinct simultaneous physical repairs, both 30->100 powered, no third, cold Continue")
  quit();return
 assert(false,"test mode")
