extends "res://tests/m24_empty_truck.gd"
const PLANT:=Vector2i(3,7)
const FALL:=Vector2i(4,7)
const ORIGIN:=Vector2i(4,6)
const GOAL:=Vector2i(3,8)
const WAYPOINTS:=[Vector2i(3,6),Vector2i(3,7),Vector2i(3,8)]
func tile(c:Vector2i,code:Key):
 key(KEY_F1);g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.);cell(c,code)
func order(i:int,target:Vector2i):
 key(KEY_1);g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
 assert(select_truck(i))
 var at:=Vector2.INF
 for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
  g.world.focus_cell(target,8.,angle);g.world.render(g.sim,0.)
  var p:=screen_cell(target)
  if p.is_finite() and not g.world._is_crew_pointer_blocked(p):at=p;break
 assert(at.is_finite())
 var received:Array=[];var cb:=func(c):received.append(c)
 g.world.ground_command.connect(cb);right_click(at);g.world.ground_command.disconnect(cb)
 assert(received==[target] and g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==target,str([received,g.sim.message]))
func go():
 root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
 var a:=OS.get_cmdline_user_args()
 if "fresh" in a:
  assert(Campaign.entry("m24",g.completed).unlocked);await launch_row(23,true);g.set_process(false);g._process(0.)
  var s=g.sim;assert(g.current_id=="m24" and s.ore==31 and s.crystals==5)
  if s.auto_collect:
   if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
   input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
  assert(not s.auto_collect)
  # Do not brace the actual original old cave-in; preserve its natural rubble.
  tile(PLANT,KEY_3);tile(SUPPORT,KEY_5);tile(PAD,KEY_4)
  assert(s.structures[PLANT].powered and s.structures[SUPPORT].powered and s.structures[PAD].powered)
  var cost:Array=[s.ore,s.crystals]
  key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
  var b:Button=g.hud._tools["vehicle_empty_truck"][0];assert(b.is_visible_in_tree() and not b.disabled)
  input_click(b.get_global_rect().get_center());await process_frame
  g.world.focus_cell(PAD,8.,-.7);g.world.render(s,0.);cell(PAD,KEY_NONE);g._process(0.);await process_frame
  assert(s.parked_vehicles.size()==1 and [s.ore,s.crystals]==[cost[0],cost[1]-2])
  var bay:Vector2i=s.parked_vehicles.keys()[0]
  assert(s.parked_vehicles[bay].get("kind")=="small_truck" and s.parked_vehicles[bay].get("vehicle_paid_crystals")==2)
  clock_until("actual paid Truck hull materializes",func():return not g.world._empty_vehicle_arrivals.has(bay),5.)
  key(KEY_1);g.world.focus_cell(bay,8.,-.7);g.world.render(s,0.)
  var selected:=false
  for k in 12:
   if select_empty(bay):selected=true;break
   key(KEY_Q);g.world.render(s,0.)
  assert(selected and g.hud._parking_action.text=="Водитель" and not g.hud._parking_action.disabled)
  input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
  clock_until("qualified actual driver gets in paid Truck",func():return s.workers.any(func(w):return w.vehicle=="small_truck"),25.)
  var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck")
  assert(s.workers[i].driver and s.workers[i].vehicle_paid_crystals==2 and s.workers[i].independent_driver)
  clock_until("natural two old falls create depth-two rubble",func():return s.rubble_depth.get(FALL,0)==2,60.)
  assert(s.cells[FALL]=="rubble" and s.collapse_sources[Vector2i(5,7)].bursts==0 and not s.failed)
  print("TRUCK70_REAL_DEPTH2 tick=",s.elapsed_ticks," rubble=",s.rubble_depth," actor=",i," cost=",cost)
  order(i,ORIGIN)
  clock_until("paid Truck goes to ordinary junction above rubble",func():return s.workers[i].state=="idle" and s.workers[i].cell==ORIGIN,25.)
  assert(s.rubble_depth.get(FALL,0)==2)
  key(KEY_F5);var slot:=Save.read_slot()
  assert(slot.state.workers[i]==s.workers[i] and slot.state.rubble_depth[FALL]==2)
  print("TRUCK70_SHARED_ORIGIN_F5_OK t=",s.elapsed_ticks," physical paid Truck ",s.workers[i].cell," native dry route, rubble remains")
  quit();return
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
 var s=g.sim;assert(g.current_id=="m24" and s.rubble_depth.get(FALL)==2)
 var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.driver and w.vehicle_paid_crystals==2)
 assert(i>=0)
 var w:Dictionary=s.workers[i];var old:=Save.read_slot()
 assert(old.state.workers[i]==w and old.state.elapsed_ticks==s.elapsed_ticks)
 var route:Array=[];var observe:=func(j,k,fr,to):
  if j==i:route.append([fr,to])
 s.vehicle_route_segment.connect(observe)
 var origin_ticks:int=s.elapsed_ticks
 if "approach-early" in a or "approach-late" in a:
  assert(w.cell==ORIGIN and w.state=="idle")
  var count:int=13 if "approach-early" in a else 30
  order(i,FALL);assert(w.path==[FALL])
  clock_until("actual fractional entry to depth-two rubble",func():return s.elapsed_ticks==origin_ticks+count,5.)
  assert(s.elapsed_ticks==origin_ticks+count and route.size()==count and w.cell==ORIGIN and w.pos.y>ORIGIN.y and w.pos.y<FALL.y)
  assert(absf(w.pos.y-ORIGIN.y-count*(.5859375/30.))<.0001)
  key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
  print("TRUCK70_FRACTIONAL_PREORDER_F5_OK steps=",count," exact pos=",w.pos," terrain depth=",s.rubble_depth[FALL])
  s.vehicle_route_segment.disconnect(observe);quit();return
 var baseline:bool="baseline" in a
 if "finish" in a:
  assert(w.state=="direct_move" and w.target==GOAL and w.cell==ORIGIN and w.pos.y>ORIGIN.y and w.pos.y<FALL.y and w.path.front() in [ORIGIN,FALL])
  var prior:Vector2=w.pos;var start_pos:Vector2=w.pos
  var early:bool=w.pos.y<ORIGIN.y+.4
  var expected_count:int=(79 if baseline else 65) if early else 62
  clock_until("cold actual weighted continuation reaches target",func():return w.state=="idle" and w.cell==GOAL,12.)
  assert(route.size()==expected_count and s.elapsed_ticks-origin_ticks==expected_count+1,str([route.size(),s.elapsed_ticks-origin_ticks,expected_count]))
  for edge in route:
   var delta:Vector2=edge[1]-edge[0]
   assert(Vector2(edge[0]).is_equal_approx(prior) and (absf(delta.x)<.00001 or absf(delta.y)<.00001) and delta.length()<=.0521)
   prior=edge[1]
  assert(prior==Vector2(GOAL) and w.driver and w.vehicle_paid_crystals==2 and s.rubble_depth[FALL]==2 and not s.failed)
  key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
  print("TRUCK70_PARTIAL_COLD_ARRIVAL_OK baseline=",baseline," start=",start_pos," early=",early," physical ticks=",route.size()," idle inclusive=",s.elapsed_ticks-origin_ticks)
  s.vehicle_route_segment.disconnect(observe);quit();return
 if "retarget-early" in a or "retarget-late" in a:
  var early:bool="retarget-early" in a
  assert(w.state=="direct_move" and w.cell==ORIGIN and w.path==[FALL] and w.pos.y>ORIGIN.y and w.pos.y<FALL.y)
  assert((w.pos.y<ORIGIN.y+.4)==early)
  var pos:Vector2=w.pos;var prior_receipt:int=w.vehicle_paid_crystals;var bank:int=s.crystals;var credit:int=s.delivered_crystals;var ore:int=s.ore
  order(i,GOAL);g._process(0.)
  var wanted:Array=[FALL,Vector2i(4,8),GOAL] if baseline or not early else [ORIGIN]+WAYPOINTS
  assert(w.path==wanted and w.pos==pos and s.elapsed_ticks==origin_ticks and route.is_empty() and prior_receipt==w.vehicle_paid_crystals and bank==s.crystals and credit==s.delivered_crystals and ore==s.ore,str([w.path,wanted,w.pos,pos]))
  key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
  print("TRUCK70_PARTIAL_WEIGHTED_F5_OK baseline=",baseline," early=",early," exact fractional pos=",pos," chosen path=",w.path," no motion input")
  s.vehicle_route_segment.disconnect(observe);quit();return
 assert(w.cell==ORIGIN and w.state=="idle")
 if "shortest" in a or "fixed" in a:
  order(i,GOAL);var wanted:Array=[FALL,Vector2i(4,8),GOAL] if baseline else WAYPOINTS
  assert(w.path==wanted,str(w.path));print("TRUCK70_NATIVE_CHOSEN ",w.path)
  clock_until("actual one-order route completed",func():return w.state=="idle" and w.cell==GOAL,20.)
  assert(route.size()==(92 if baseline else 60) and s.elapsed_ticks-origin_ticks==(93 if baseline else 61),str([route.size(),s.elapsed_ticks-origin_ticks]))
 else:
  assert("detour" in a)
  for c in WAYPOINTS:
   order(i,c);assert(w.path==[c]);print("TRUCK70_NATIVE_WAYPOINT ",c," path=",w.path)
   clock_until("actual dry waypoint completed",func():return w.state=="idle" and w.cell==c,10.)
  assert(route.size()==60 and s.elapsed_ticks-origin_ticks==63)
 assert(w.cell==GOAL and not s.failed and s.rubble_depth[FALL]==2 and w.driver and w.vehicle_paid_crystals==2)
 key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
 print("TRUCK70_BASELINE_TIMED_OK ",a," ticks=",s.elapsed_ticks-origin_ticks," segments=",route.size()," paid driver still mounted, same rubble")
 s.vehicle_route_segment.disconnect(observe);quit()
