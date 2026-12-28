extends "res://tests/m07_standard_camera_dry_search.gd"
const Save=preload("res://game/mission_save.gd")
const PLANT:=Vector2i(3,11)
const SUPPORT:=Vector2i(2,11)
const PAD:=Vector2i(4,11)
const GATE1:=Vector2i(5,14)
const GATE2:=Vector2i(19,13)
const FOUND:=Vector2i(20,6)
const HOVER:=Vector2i(19,10)
const LAST:=Vector2i(20,10)
const LOST:=Vector2i(22,11)
func tile(c:Vector2i,code:Key):
 key(KEY_F1);key(code)
 assert(g.sim.revealed.has(c),str(["hidden tile",c]))
 var at:=Vector2.INF
 for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
  g.world.focus_cell(c,6.,angle);g.world.render(g.sim,0.)
  for lift in [1.50,.9,.45,.2,.04]:
   for z in [0.,.26,-.26,.42,-.42]:
    for x in [0.,.26,-.26,.42,-.42]:
     var pt:Vector2=g.world.cam.unproject_position(Vector3(c.x+x,lift,c.y+z))
     if not root.get_visible_rect().has_point(pt) or g.world._is_crew_pointer_blocked(pt) or g.world._pick(pt)!=c:continue
     var dd=g.world._pick_distance_sq
     if g.world._pick_miner(pt,dd)>=0 or g.world._pick_vehicle(pt,dd,c)>=0 or g.world.parked.has(g.world._pick_parked_vehicle(pt,dd,c)):continue
     at=pt;break
    if at.is_finite():break
   if at.is_finite():break
  if at.is_finite():break
 assert(at.is_finite(),str(["no visible tile",c]))
 var seen:=[false];var cb:=func(q):seen[0]=q==c
 g.world.tile_pressed.connect(cb);input_click(at);g.world.tile_pressed.disconnect(cb);g._process(0.)
 assert(seen[0],str([c,at,g.sim.message]))
 print("M07_TILE ",c," native mode=",g.mode," message=",g.sim.message)
func choose_foot(i:int):
 key(KEY_1);g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
 assert(click_worker_pixel(i) and g._selected_miner==i)
 g._process(0.);await process_frame
func pick_hull(c:Vector2i,i: int=-1):
 key(KEY_1)
 for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
  g.world.focus_cell(c,8.,angle);g.world.render(g.sim,0.)
  var rig:Node3D=g.world.parked.get(c) if i<0 else g.world.fleets.get(i)
  assert(rig!=null)
  var box: AABB=rig.get_meta("pick_bounds")
  var center:Vector2=g.world.cam.unproject_position(rig.to_global(box.get_center()))
  for y in range(-65,66,3):
   for x in range(-55,56,3):
    var at:=center+Vector2(x,y)
    if not Rect2(170,75,960,465).has_point(at) or g.world._is_crew_pointer_blocked(at):continue
    var p:Vector2i=g.world._pick(at)
    var selected:bool=g.world._pick_parked_vehicle(at,g.world._pick_distance_sq,p)==c if i<0 else g.world._pick_vehicle(at,g.world._pick_distance_sq,p)==i
    if not selected:continue
    input_click(at);g._process(0.);await process_frame
    if (g._selected_parked==c if i<0 else g._selected_vehicle==i):return
 assert(false,str([c,i,g._selected_miner,g._selected_vehicle,g._selected_parked]))
func order(i:int,c:Vector2i,allowed:=true):
 var s=g.sim
 if s.workers[i].vehicle=="":
  if g._selected_miner!=i:await choose_foot(i)
 else:await pick_hull(s.workers[i].cell,i)
 var at:=Vector2.INF
 for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
  g.world.focus_cell(c,8.,angle);g.world.render(s,0.)
  for lift in [1.50,.9,.45,.2,.04]:
   for z in [0.,.26,-.26,.42,-.42]:
    for x in [0.,.26,-.26,.42,-.42]:
     var pt:Vector2=g.world.cam.unproject_position(Vector3(c.x+x,lift,c.y+z))
     if root.get_visible_rect().has_point(pt) and not g.world._is_crew_pointer_blocked(pt) and g.world._pick(pt)==c:
      at=pt;break
    if at.is_finite():break
   if at.is_finite():break
  if at.is_finite():break
 assert(at.is_finite(),str([c,s.revealed.has(c)]))
 var old:Dictionary=s.workers[i].duplicate(true)
 for down in [true,false]:
  var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
 g._process(0.);await process_frame
 if not allowed:assert(s.workers[i]==old);return
 assert(s.workers[i].state=="direct_move" and s.workers[i].target==c,str([i,c,s.message]))
 clock_until("actual independent actor "+str(i)+" to "+str(c),func():return s.workers[i].cell==c and s.workers[i].state=="idle",80.)
func train()->int:
 var s=g.sim;var prior:Array=s.workers.map(func(w):return w.get("pilot",false))
 tile(PAD,KEY_1);await process_frame;g._process(0.)
 var b:Button=g.hud._transport_action;assert(g._selected_structure==PAD and b.is_visible_in_tree() and not b.disabled)
 input_click(b.get_global_rect().get_center());await process_frame
 assert(s.workers.any(func(w):return w.state=="training_pilot" and w.target==PAD))
 clock_until("actual free pilot qualification",func():return s.workers.filter(func(w):return w.get("pilot",false)).size()==prior.count(true)+1,25.)
 for k in s.workers.size():
  if s.workers[k].get("pilot",false) and not prior[k]:return k
 assert(false);return -1
func buy_paid():
 key(KEY_1)
 input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
 var b:Button=g.hud._tools["vehicle_empty_tunnel"][0]
 assert(b.is_visible_in_tree())
 if b.disabled:return
 input_click(b.get_global_rect().get_center());await process_frame
 assert(g.mode=="vehicle_empty_tunnel")
 g.world.focus_cell(PAD,8.,-.7);g.world.render(g.sim,0.)
 cell(PAD,KEY_NONE);g._process(0.);await process_frame
func assign_paid()->int:
 var s=g.sim
 var hulls:Array=s.parked_vehicles.keys().filter(func(c):return s.parked_vehicles[c].get("kind")=="tunnel_scout" and s.parked_vehicles[c].get("vehicle_paid_crystals",0)==3)
 assert(hulls.size()==1)
 var bay:Vector2i=hulls[0];clock_until("paid Scout materializes",func():return not g.world._empty_vehicle_arrivals.has(bay),5.)
 await pick_hull(bay)
 var b:Button=g.hud._parking_action;assert(g._selected_miner<0 and b.is_visible_in_tree() and not b.disabled and b.text=="Пилот",str([g._selected_miner,b.text]))
 input_click(b.get_global_rect().get_center());await process_frame
 clock_until("actual qualified paid Scout boards",func():return scout_indices().size()==1,25.)
 return scout_indices()[0]
func scout_indices()->Array:
 var a:Array=[]
 for i in g.sim.workers.size():
  if g.sim.workers[i].vehicle=="tunnel_scout":a.append(i)
 return a
func briefing(wanted:bool):
 var s=g.sim
 var snapshot:Array=[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.revealed.duplicate(true),s.workers.duplicate(true),s.parked_vehicles.duplicate(true)]
 key(KEY_F4);assert(g.paused and g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("запросите пилота")==wanted)
 for f in 30:g._process(1./30.)
 assert(snapshot==[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.revealed,s.workers,s.parked_vehicles])
 key(KEY_F4);assert(not g.paused and s.elapsed_ticks==snapshot[0])
 print("M07_71_F4_OK found guide=",wanted," frozen clock/fog/stock")
func deselect_foot_for_found(first:int):
 await pick_hull(g.sim.workers[first].cell,first)
 assert(g._selected_miner<0)
 await pick_hull(FOUND)
 assert(g._selected_miner<0 and g._selected_parked==FOUND)
func no_rescue():
 var s=g.sim;assert(s.rescue_goal==1 and s.goal==0 and s.rescued==0 and not s.finished and not s.revealed.has(LOST) and s.cells[LAST]=="wall")
func isolated_route(first:int):
 var s=g.sim
 assert(s.workers.filter(func(w):return w.get("pilot",false)).size()==1)
 for c in [Vector2i(6,9),Vector2i(6,8),Vector2i(6,7),Vector2i(7,7),Vector2i(8,7),Vector2i(9,7),Vector2i(10,7),Vector2i(11,7),Vector2i(11,6),Vector2i(11,5),Vector2i(12,5),Vector2i(13,5),Vector2i(14,5),Vector2i(15,5)]:await order(first,c)
 var bank_cell:=Vector2i(15,5)
 await pick_hull(bank_cell,first);var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled and b.text=="Выйти")
 input_click(b.get_global_rect().get_center());await process_frame
 assert(s.workers[first].vehicle=="" and s.parked_vehicles[bank_cell].get("vehicle_paid_crystals")==3)
 tile(Vector2i(17,5),KEY_1);clock_until("actual far-bank wall reveals original unpaid aircraft",func():return s.revealed.has(FOUND) and s.revealed.has(HOVER),60.)
 no_rescue();assert(s.cells[GATE1]=="wall" and s.cells[GATE2]=="wall" and s._route(s.base,FOUND,false,false,false,true)==null)
 await choose_foot(first);await pick_hull(bank_cell);assert(b.text=="Сесть" and not b.disabled)
 input_click(b.get_global_rect().get_center());await process_frame
 clock_until("original paid pilot physically returns to his own machine",func():return s.workers[first].vehicle=="tunnel_scout",40.)
 assert(s.workers[first].vehicle_paid_crystals==3 and s.workers.filter(func(w):return w.get("pilot",false)).size()==1)
 briefing(true);await deselect_foot_for_found(first)
 assert(b.is_visible_in_tree() and not b.disabled and b.text=="Пилот")
 input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
 assert(s.parked_vehicles[FOUND].get("driver_requested",false))
 var prior:Dictionary=s.workers[first].duplicate(true);var stock:Array=[s.ore,s.crystals,s.delivered_crystals]
 for k in 120:g._process(1./30.)
 assert(s.parked_vehicles[FOUND].driver_requested and s.workers[first]==prior and s.workers.filter(func(w):return w.get("pilot",false)).size()==1 and not s.workers.any(func(w):return w.state in ["training_pilot","boarding_parked"]) and stock==[s.ore,s.crystals,s.delivered_crystals])
 key(KEY_F5);var slot:=Save.read_slot()
 assert(slot.state.parked_vehicles[FOUND].driver_requested and slot.state.resource_priority.get("found_scout_pilot")==FOUND)
 print("M07_71_ISOLATED_PENDING_F5_OK dry southern gates still closed, no bogus trainee or teleport, no stock change")
 quit();return
func go():
 root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
 var args:=OS.get_cmdline_user_args()
 if "fresh" in args or "start" in args:
  assert(Campaign.entry("m07",g.completed).unlocked);await launch_row(6,true);g.set_process(false);g._process(0.)
  var s=g.sim;assert(g.current_id=="m07" and s.ore==8 and s.crystals==3 and s.workers.size()==3 and s.vehicle_parking)
  no_rescue();assert(not s.revealed.has(FOUND) and not s.revealed.has(HOVER) and s.parked_vehicles[FOUND].kind=="tunnel_scout");briefing(false)
  if "start" in args:
   key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m07" and not slot.state.revealed.has(FOUND))
   print("M07_71_FRESH_HIDDEN_F5_OK flags=",slot.state.resource_priority);quit();return
  for p in [Vector2i(2,10),Vector2i(4,14),Vector2i(3,10),Vector2i(1,13),Vector2i(5,11),Vector2i(2,14),Vector2i(1,10)]:
   tile(p,KEY_1)
   clock_until("native actual west mining "+str(p),func():return s.queued.is_empty() and s.piles.is_empty() and s.workers.all(func(w):return w.state=="idle"),100.)
   assert(s.cells[p] in ["floor","rubble"])
  clock_until("all required actual stock transported",func():return s.crystals==6 and s.ore==12 and s.delivered_crystals==3,70.)
  tile(PLANT,KEY_3);tile(SUPPORT,KEY_5);tile(PAD,KEY_4)
  assert(s.structures[PLANT].powered and s.structures[SUPPORT].powered and s.structures[PAD].powered)
  var f:int=await train();var j:int=-1
  if not "auto-course" in args:j=await train();assert(f!=j)
  print("M07_71_PILOTS_OK initially qualified indices=",f,",",j," bank=",s.crystals,",",s.ore)
  tile(PAD,KEY_7);assert(s.structures[PAD].level==2)
  var bank:int=s.crystals;await buy_paid()
  var first:int=await assign_paid()
  var second:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.get("pilot",false)) if j>=0 else s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle")
  assert(first in [f,j] and s.workers[first].pilot and s.workers[first].get("vehicle_paid_crystals")==3 and second>=0 and s.workers[second].vehicle=="" and s.crystals==bank-3 and s.crystals==0)
  assert(s.workers[second].get("pilot",false)==(j>=0))
  no_rescue();assert(not s.revealed.has(FOUND))
  for c in [Vector2i(6,12),Vector2i(6,11),Vector2i(6,10)]:await order(first,c)
  assert(s.workers[first].vehicle=="tunnel_scout" and s.cells[s.workers[first].cell]=="water")
  # Bank zero: a second paid launch cannot replace the found vehicle.
  var old_parked:Dictionary=s.parked_vehicles.duplicate(true);await buy_paid()
  assert(s.crystals==0 and scout_indices()==[first] and s.parked_vehicles==old_parked and not s.workers.any(func(w):return w.state=="boarding"))
  print("M07_71_SECOND_PAID_REFUSED ",s.message)
  if "river-save" in args:
   key(KEY_F5);var slot:=Save.read_slot()
   assert(slot.state.workers[first]==s.workers[first] and not slot.state.revealed.has(FOUND) and s.cells[GATE1]=="wall" and s.cells[GATE2]=="wall")
   print("M07_71_RIVER_F5_OK t=",s.elapsed_ticks," paid pilot on surveyed water, no dry gate")
   quit();return
  if "isolated" in args:await isolated_route(first);return
  no_rescue();tile(GATE1,KEY_1);clock_until("natural dry southern first gate",func():return s.revealed.has(GATE2),120.)
  no_rescue();tile(GATE2,KEY_1);clock_until("dry second gate opens and finds abandoned Hover",func():return s.revealed.has(HOVER),120.)
  no_rescue()
  for c in [Vector2i(18,10),Vector2i(18,9),Vector2i(19,8),Vector2i(19,7)]:
   if s.revealed.has(FOUND):break
   assert(s.revealed.has(c),str([c,s.revealed.has(FOUND)]));await order(second,c)
  assert(s.revealed.has(FOUND) and s.parked_vehicles[FOUND].kind=="tunnel_scout");no_rescue()
  briefing(s.resource_priority.has("found_scout_pilot"));key(KEY_F5);var discovered:=Save.read_slot()
  assert(discovered.state.revealed.has(FOUND) and discovered.state.parked_vehicles[FOUND].kind=="tunnel_scout" and not discovered.state.revealed.has(LOST))
  print("M07_71_DISCOVERED_F5_OK t=",s.elapsed_ticks," paid=",first," on water=",s.workers[first].cell," foot=",second," qualified=",s.workers[second].get("pilot",false)," real Scout/Hover, no rescue, bank0")
  quit();return
 var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
 var s=g.sim;assert(g.current_id=="m07");no_rescue()
 if "isolated-cold" in args:
  var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
  assert(first>=0 and s.workers[first].cell==Vector2i(6,10) and not s.revealed.has(FOUND))
  await isolated_route(first);return
 if "legacy" in args:
  var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
  assert(first>=0 and not s.resource_priority.has("found_scout_pilot") and not s.has_independent_driver_request(FOUND))
  briefing(false);await deselect_foot_for_found(first)
  assert(not g.hud._parking_action.is_visible_in_tree() or g.hud._parking_action.disabled)
  key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("found_scout_pilot"))
  print("M07_71_LEGACY_NO_AUTO_OK");quit();return
 if "auto" in args:
  var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
  assert(first>=0 and s.resource_priority.get("found_scout_pilot")==FOUND and s.revealed.has(FOUND) and s.has_independent_driver_request(FOUND))
  var second_free:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.get("pilot",false) and w.state=="idle")
  var paid_state:Dictionary=s.workers[first].duplicate(true);var stock:Array=[s.ore,s.crystals,s.delivered_crystals]
  briefing(true);await deselect_foot_for_found(first)
  var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled and b.text=="Пилот",str([b.text,b.disabled,g._selected_miner]))
  input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
  if second_free>=0:
   clock_until("existing free pilot physically assigned to found Scout",func():return s.workers[second_free].state=="boarding_parked",2.)
   assert(s.workers[second_free].target==FOUND and not s.parked_vehicles[FOUND].has("driver_requested"))
   clock_until("real requested pilot partial boarding walk",func():return s.workers[second_free].pos!=Vector2(s.workers[second_free].cell),5.)
  else:
   clock_until("actual second pilot begins training for found Scout",func():return s.workers.any(func(w):return w.state=="training_pilot"),5.)
   assert(s.parked_vehicles[FOUND].driver_requested and s.workers.filter(func(w):return w.state=="training_pilot").size()==1)
  assert(s.workers[first]==paid_state and stock==[s.ore,s.crystals,s.delivered_crystals] and s.parked_vehicles[FOUND].get("vehicle_paid_crystals",0)==0 and not s.parked_vehicles[FOUND].has("independent_driver"))
  key(KEY_F5);var slot:=Save.read_slot()
  assert(slot.state.parked_vehicles[FOUND]==s.parked_vehicles[FOUND] and slot.state.resource_priority.get("found_scout_pilot")==FOUND)
  print("M07_71_AUTO_F5_OK free pilot=",second_free," real parked receipt-free request/boarding, no stock change")
  quit();return
 if "connect" in args:
  var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
  assert(first>=0 and s.parked_vehicles[FOUND].driver_requested and s._route(s.base,FOUND,false,false,false,true)==null and not s.workers.any(func(w):return w.state=="training_pilot"))
  briefing(true)
  for k in 60:g._process(1./30.)
  assert(s.parked_vehicles[FOUND].driver_requested and not s.workers.any(func(w):return w.state in ["training_pilot","boarding_parked"]))
  tile(GATE1,KEY_1);clock_until("actual first dry connecting gate opens",func():return s.cells[GATE1]=="floor",100.)
  assert(s._route(s.base,FOUND,false,false,false,true)==null and not s.workers.any(func(w):return w.state=="training_pilot"))
  tile(GATE2,KEY_1);clock_until("actual second dry gate allows genuine automatic pilot course",func():return s.workers.any(func(w):return w.state=="training_pilot"),120.)
  assert(s._route(s.base,FOUND,false,false,false,true)!=null and s.parked_vehicles[FOUND].driver_requested)
  key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.parked_vehicles[FOUND].driver_requested)
  print("M07_71_DRY_CONNECTION_PENDING_OK pending starts only when physical route opened")
  quit();return
 if "pending" in args:
  var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
  assert(first>=0 and s.parked_vehicles[FOUND].driver_requested and s.workers.filter(func(w):return w.state=="training_pilot").size()==1)
  var paid_state:Dictionary=s.workers[first].duplicate(true)
  clock_until("real trained pilot starts boarding discovered aircraft",func():return s.workers.any(func(w):return w.state=="boarding_parked" and w.target==FOUND),30.)
  var j:int=s.workers.find_custom(func(w):return w.state=="boarding_parked" and w.target==FOUND)
  assert(j>=0 and s.workers[j].pilot and s.workers[first]==paid_state and not s.parked_vehicles[FOUND].has("driver_requested"))
  clock_until("actual trained pilot partway toward original hull",func():return s.workers[j].pos!=Vector2(s.workers[j].cell),5.)
  key(KEY_F5);var slot:=Save.read_slot()
  assert(slot.state.workers[j]==s.workers[j] and slot.state.resource_priority.get("found_scout_pilot")==FOUND)
  print("M07_71_TRAINED_BOARDING_F5_OK actual second pilot=",j," path=",s.workers[j].path)
  quit();return
 if "mounted" in args:
  var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
  var second:int=s.workers.find_custom(func(w):return w.state=="boarding_parked" and w.target==FOUND)
  assert(first>=0 and second>=0 and s.workers[second].pilot and s.resource_priority.get("found_scout_pilot")==FOUND)
  var paid_state:Dictionary=s.workers[first].duplicate(true);var stock:Array=[s.ore,s.crystals,s.delivered_crystals]
  clock_until("actual second pilot reaches found Scout and boards",func():return scout_indices().size()==2,100.)
  assert(s.workers[first]==paid_state and s.workers[second].vehicle=="tunnel_scout" and s.workers[second].pilot and not s.workers[second].has("vehicle_paid_crystals") and not s.workers[second].has("independent_driver") and not s.resource_priority.has("found_scout_pilot") and not s.parked_vehicles.has(FOUND) and stock==[s.ore,s.crystals,s.delivered_crystals])
  no_rescue();briefing(false)
  key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[first]==s.workers[first] and slot.state.workers[second]==s.workers[second] and not slot.state.resource_priority.has("found_scout_pilot"))
  print("M07_71_AUTO_MOUNTED_F5_OK second=",second," found marker consumed, paid first stays independently active")
  quit();return
 if "repark" in args:
  var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
  var second:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and not w.has("vehicle_paid_crystals"))
  assert(first>=0 and second>=0 and s.workers[second].cell==FOUND and not s.resource_priority.has("found_scout_pilot"))
  var stock:Array=[s.ore,s.crystals,s.delivered_crystals]
  await pick_hull(FOUND,second);var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled and b.text=="Выйти")
  input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
  assert(s.parked_vehicles[FOUND].kind=="tunnel_scout" and not s.parked_vehicles[FOUND].has("vehicle_paid_crystals") and not s.has_independent_driver_request(FOUND) and s.workers[second].vehicle=="" and not s.resource_priority.has("found_scout_pilot"))
  # Dismount selects the real pilot. Move one dry step away from the hull
  # before reselecting it, so no overlapping model can mask the manual control.
  assert(g._selected_miner==second);await order(second,Vector2i(20,7))
  briefing(false);await deselect_foot_for_found(first)
  assert(not b.is_visible_in_tree() or b.disabled)
  await choose_foot(second);await pick_hull(FOUND)
  assert(b.is_visible_in_tree() and not b.disabled and b.text=="Сесть")
  input_click(b.get_global_rect().get_center());await process_frame
  clock_until("manual boarding of same now ordinary unpaid hull",func():return s.workers[second].vehicle=="tunnel_scout",25.)
  assert(scout_indices().size()==2 and not s.resource_priority.has("found_scout_pilot") and stock==[s.ore,s.crystals,s.delivered_crystals] and not s.workers[second].has("vehicle_paid_crystals") and s.vehicle_return_value(second)==0)
  key(KEY_F5);assert(Save.read_slot().state.workers[second]==s.workers[second])
  print("M07_71_REPARK_ONE_USE_OK no revived auto request/receipt/refund; manual board works")
  quit();return
 if "manual" in args or "manual-new" in args:
  var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
  var second:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.get("pilot",false))
  assert(first>=0 and second>=0 and s.parked_vehicles[FOUND].kind=="tunnel_scout" and s.revealed.has(FOUND) and s.crystals==0)
  var nonpilot:int=s.workers.find_custom(func(w):return w.vehicle=="" and not w.get("pilot",false) and w.state=="idle")
  assert(nonpilot>=0);await deselect_foot_for_found(first)
  if "manual-new" in args:assert(g.hud._parking_action.is_visible_in_tree() and not g.hud._parking_action.disabled and g.hud._parking_action.text=="Пилот")
  else:assert(not g.hud._parking_action.is_visible_in_tree() or g.hud._parking_action.disabled)
  await choose_foot(nonpilot);await pick_hull(FOUND)
  var b:Button=g.hud._parking_action;assert(not b.is_visible_in_tree() or b.disabled)
  assert(s.workers[nonpilot].vehicle=="" and s.parked_vehicles.has(FOUND))
  await choose_foot(second);await pick_hull(FOUND)
  assert(b.is_visible_in_tree() and not b.disabled and b.text=="Сесть",str([g._selected_miner,g._selected_parked,b.text,b.disabled,s.message]))
  input_click(b.get_global_rect().get_center());await process_frame
  assert(s.workers[second].state=="boarding_parked" and s.workers[second].target==FOUND)
  if "manual-new" in args:
   clock_until("actual manual found Scout boarding fraction",func():return s.workers[second].state=="boarding_parked" and s.workers[second].pos!=Vector2(s.workers[second].cell),5.)
   key(KEY_F5);var mid:=Save.read_slot()
   assert(mid.state.workers[second]==s.workers[second] and mid.state.resource_priority.get("found_scout_pilot")==FOUND)
   print("M07_71_MANUAL_BOARDING_F5_OK pilot=",second," real fractional pos=",s.workers[second].pos)
   quit();return
  clock_until("second qualified foot pilot reaches and mounts the discovered Scout",func():return scout_indices().size()==2,100.)
  assert(s.workers[second].vehicle=="tunnel_scout" and s.workers[second].pilot and s.workers[second].get("vehicle_paid_crystals",0)==0 and not s.parked_vehicles.has(FOUND) and s.parked_vehicles.has(HOVER))
  assert(s.workers[first].vehicle=="tunnel_scout" and s.workers[first].get("vehicle_paid_crystals")==3 and s.workers[first].cell==Vector2i(6,10) and s.crystals==0)
  no_rescue();key(KEY_F5);var slot:=Save.read_slot()
  assert(slot.state.workers[first]==s.workers[first] and slot.state.workers[second]==s.workers[second] and slot.state.parked_vehicles==s.parked_vehicles)
  print("M07_71_TWO_SCOUTS_F5_OK first=",first," second=",second," real paid/rescued hulls=",s.workers[first].cell,",",s.workers[second].cell," bank0, actual goal untouched")
  quit();return
 assert(scout_indices().size()==2);no_rescue()
 var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==3)
 var second:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals",0)==0)
 assert(first>=0 and second>=0 and s.workers[first]==old.state.workers[first] and s.workers[second]==old.state.workers[second] and s.workers[first].pilot and s.workers[second].pilot)
 var other:Dictionary=s.workers[second].duplicate(true)
 await order(first,Vector2i(6,9));assert(s.workers[second]==other)
 other=s.workers[first].duplicate(true)
 await order(second,Vector2i(20,7));assert(s.workers[first]==other)
 no_rescue();assert(s.parked_vehicles.has(HOVER))
 tile(LAST,KEY_1);clock_until("actual lost miner discovered ONLY after final wall",func():return s.finished,120.)
 assert(s.rescued==1 and not s.failed and s.revealed.has(LOST) and scout_indices().size()==2 and s.workers[first].pilot and s.workers[second].pilot)
 print("M07_71_TWO_SCOUTS_COLD_RESCUE_OK two independent mounted pilots survived, actual last wall rescue, stock0")
 quit()
