extends "res://tests/m07_found_scout_pilot_frontend_test.gd"
# Continue a genuine dry discovery in M07. An existing pilot stays in the
# paid aircraft; a dark school cannot put a new pilot into the found one.
func power(wanted:bool):
 tile(PAD,KEY_1);await process_frame;g._process(0.)
 var b:Button=g.hud._power_action
 assert(g._selected_structure==PAD and b.is_visible_in_tree() and not b.disabled)
 assert(g.sim.structures[PAD].powered!=wanted and g.sim.structures[PAD].get("manual_off",false)==wanted)
 input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
 assert(g.sim.structures[PAD].powered==wanted and g.sim.structures[PAD].get("manual_off",false)!=wanted)
func parked_click(first:int,mode:String):
 await deselect_foot_for_found(first)
 var b:Button=g.hud._parking_action
 assert(g.hud._parking_mode==mode and b.is_visible_in_tree() and not b.disabled,str([mode,g.hud._parking_mode,b.text]))
 input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
func layout_check(mode:String):
 var s=g.sim;var t:int=s.elapsed_ticks;var saved:Array=[s.workers.duplicate(true),s.revealed.duplicate(true),s.parked_vehicles.duplicate(true)]
 for v in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1080)]:
  root.size=v;await process_frame;await process_frame
  for density in ["compact","auto","large"]:
   g.graphics.set_preferences({"hud_scale":density});g._apply_hud_scale();g.hud.render(s);await process_frame
   var b:Button=g.hud._parking_action;var rec:Rect2=b.get_global_rect()
   assert(g.hud._parking_mode==mode and b.is_visible_in_tree() and not b.disabled and root.get_visible_rect().encloses(rec) and not rec.intersects(g.hud._parking_label.get_global_rect()))
   assert(b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x<=b.size.x)
 root.size=Vector2i(1280,720);g.graphics.set_preferences({"hud_scale":"auto"});g._apply_hud_scale();await process_frame;g._process(0.)
 assert(t==s.elapsed_ticks and saved==[s.workers,s.revealed,s.parked_vehicles])
func no_course():
 assert(g.sim.workers.filter(func(w):return w.state=="training_pilot" or (w.state=="boarding_parked" and w.target==FOUND)).is_empty())
 assert(scout_indices().size()==1)
func go():
 root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
 var s=g.sim;assert(g.current_id=="m07" and s.resource_priority.get("found_scout_pilot")==FOUND and s.revealed.has(FOUND));no_rescue()
 var first:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("vehicle_paid_crystals")==3)
 assert(first>=0 and s.workers.filter(func(w):return w.get("pilot",false)).size()==1)
 var keep:Dictionary=s.workers[first].duplicate(true);var stock:Array=[s.ore,s.crystals,s.delivered_crystals];var args:=OS.get_cmdline_user_args()
 if "island_cancel" in args:
  assert(s.structures[PAD].powered and s.parked_vehicles[FOUND].driver_requested and s.cells[GATE1]=="wall" and s.cells[GATE2]=="wall");no_course()
  await parked_click(first,"cancel_board");assert(not s.parked_vehicles[FOUND].has("driver_requested"))
  tile(GATE1,KEY_1);clock_until("first real southern door after cancel",func():return s.revealed.has(GATE2),120.)
  tile(GATE2,KEY_1);clock_until("east and west physically connected after cancel",func():return s.cells[GATE2] in ["floor","rubble"],120.)
  for f in 180:g._process(1./30.)
  no_course();assert(not s.parked_vehicles[FOUND].has("driver_requested") and stock==[s.ore,s.crystals,s.delivered_crystals]);no_rescue()
  await parked_click(first,"auto_board");clock_until("fresh order after shore connected trains exactly one",func():return s.workers.any(func(w):return w.state=="training_pilot"),5.)
  assert(s.workers.filter(func(w):return w.state=="training_pilot").size()==1)
  key(KEY_F5);assert(Save.read_slot().state.parked_vehicles[FOUND].driver_requested)
  print("M07_FOUND_ISLAND_CANCEL_OK t=",s.elapsed_ticks," old order not replayed after physical shore tunnel, new request trains one.");quit();return
 if "dark" in args:
  await power(false);await parked_click(first,"auto_board");assert(s.parked_vehicles[FOUND].get("driver_requested",false))
  for f in 180:g._process(1./30.)
  no_course();assert(keep==s.workers[first] and stock==[s.ore,s.crystals,s.delivered_crystals])
  await layout_check("cancel_board");key(KEY_F5);var slot:=Save.read_slot()
  assert(slot.state.parked_vehicles[FOUND].driver_requested and slot.state.structures[PAD].manual_off)
  print("M07_FOUND_DARK_PENDING_OK t=",s.elapsed_ticks," crew=",s.workers.size()," 18 pending layouts");quit();return
 assert(s.structures[PAD].manual_off and s.parked_vehicles[FOUND].driver_requested);no_course()
 await parked_click(first,"cancel_board");assert(not s.parked_vehicles[FOUND].has("driver_requested"))
 await layout_check("auto_board");await power(true)
 for f in 124:g._process(1./30.)
 no_course();assert(not s.parked_vehicles[FOUND].has("driver_requested") and s.structures[PAD].powered)
 await parked_click(first,"auto_board")
 clock_until("exactly one new school course",func():return s.workers.any(func(w):return w.state=="training_pilot"),5.)
 assert(s.workers.filter(func(w):return w.state=="training_pilot").size()==1 and s.workers[first]==keep and stock==[s.ore,s.crystals,s.delivered_crystals])
 no_rescue();key(KEY_F5);assert(Save.read_slot().state.parked_vehicles[FOUND].driver_requested)
 print("M07_FOUND_DARK_CANCEL_REOPEN_OK t=",s.elapsed_ticks," 18 free layouts, cancelled request stays cancelled after power; real new course.");quit()
