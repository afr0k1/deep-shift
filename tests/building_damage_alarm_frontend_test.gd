extends "res://tests/campaign_field_belt_frontend_test.gd"
var alarms:Array=[]
func layout_probe():
 var cases:=0
 for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
  root.size=size;await process_frame;await process_frame
  for density in ["compact","auto","large"]:
   g.hud.set_ui_scale(density);g.radar.set_ui_scale(density);g._process(0.);await process_frame
   var alert:Button=g.hud._defense_button;assert(alert.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(alert.get_global_rect()))
   assert(not alert.get_global_rect().intersects(g.hud._flight.get_global_rect()))
   if g.hud._priority.is_visible_in_tree():assert(not alert.get_global_rect().intersects(g.hud._priority.get_global_rect()))
   assert(not g.hud._miner_buttons["freezer"][0].is_visible_in_tree() and not g.hud._miner_buttons["pusher"][0].is_visible_in_tree())
   assert(g.hud._belt_action.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(g.hud._belt_action.get_global_rect()))
   cases+=1
 root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame;g._process(0.)
 print("BUILDING_DAMAGE_ALARM_LAYOUT_OK ",g.current_id," ",cases)
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 var id:="m15" if "m15" in args else "m18" if "m18" in args else "m24"
 var plant:=Vector2i(8,7) if id=="m15" else Vector2i(8,6) if id=="m18" else Vector2i(3,7)
 var first:=67 if id=="m18" else 65
 var second:=34 if id=="m18" else 30
 if "write" in args:
  for i in range(1,15 if id=="m15" else 18 if id=="m18" else 24):g.completed.append("m%02d"%i)
  g._show_menu();await process_frame;await launch_row(14 if id=="m15" else 17 if id=="m18" else 23);g.set_process(false);g._process(0.)
  if "no-damage" in args:
   assert(id=="m15" and g.sim.resource_priority.get("field_alarm_only",false))
   g.sim.defense_alarm_changed.connect(func(active):alarms.append([active,g.sim.elapsed_ticks]))
   clock_until("real two collapses without a neighboring building",func():return g.sim.rubble_depth.get(Vector2i(9,7),0)==2,55.)
   assert(not g.sim.defense_alert_active and alarms.is_empty())
   print("BUILDING_DAMAGE_ALARM_NO_DAMAGE_OK rubble alone does not trigger alert")
   quit();return
  if id=="m15":
   for x in range(4,8):cell(Vector2i(x,7),KEY_2)
   cell(plant,KEY_3)
  elif id=="m18":
   clock_until("actually collected existing construction ore",func():return g.sim.ore>=10,20.)
   g.hud.priority_requested.emit("toggle_auto_collect")
   clock_until("already reserved freight settles",func():return g.sim.workers.all(func(w):return w.state=="idle"),20.)
   g.world.focus_cell(g.sim.workers[0].cell,7.,-.7);g.world.render(g.sim,0.)
   assert(select_worker(0));g.world.ground_command.emit(Vector2i(7,7))
   clock_until("miner physically explores northern branch",func():return g.sim.workers[0].cell==Vector2i(7,7) and g.sim.workers[0].state=="idle",15.)
   assert(select_worker(0));g.world.ground_command.emit(Vector2i(9,7))
   clock_until("miner leaves road footprint",func():return g.sim.workers[0].cell==Vector2i(9,7) and g.sim.workers[0].state=="idle",15.)
   assert(g.sim.revealed.has(plant))
   var footprint:Array=g.sim._route(g.sim.base,plant,false,false,false,true)
   assert(not footprint.is_empty() and footprint.back()==plant)
   print("M18 LEGAL BUILD ROUTE ",footprint," crew=",g.sim.workers.map(func(w):return [w.cell,w.state]))
   for n in g.sim.workers.size():
    if g.sim.workers[n].cell not in footprint:continue
    var choices:Array=[]
    for c:Vector2i in g.sim.revealed:
     if c in footprint or c==Vector2i(9,6) or g.sim.cells.get(c)!="floor" or g.sim.structures.has(c):continue
     var route=g.sim._route(g.sim.workers[n].cell,c,false,false,false,true)
     if route!=null and not route.is_empty():choices.append([route.size(),c])
    assert(not choices.is_empty());choices.sort_custom(func(a,b):return a[0]<b[0]);var dest:Vector2i=choices[0][1]
    g.world.miner_pressed.emit(n);g.world.ground_command.emit(dest)
    print("M18 MOVE ",n," to ",dest," state=",g.sim.workers[n].state," msg=",g.sim.message)
    clock_until("vacate actual build route",func():return g.sim.workers[n].cell==dest and g.sim.workers[n].state=="idle",10.)
   for c:Vector2i in footprint.slice(0,footprint.size()-1):
    g.world.focus_cell(c,7.,-.7);g.world.render(g.sim,0.);cell(c,KEY_2)
    assert(g.sim.roads.has(c))
   g.world.focus_cell(plant,7.,-.7);g.world.render(g.sim,0.);cell(plant,KEY_3)
  else:g.hud.select_mode("power_station");g.world.tile_pressed.emit(plant)
  key(KEY_1);g._process(0.)
  print("ALARM_STRUCTURE_READY ",id," ",g.sim.structures.get(plant,{})," stock=",g.sim.ore,"/",g.sim.crystals," road=",g.sim.roads)
  assert(g.sim.structures.get(plant,{}).get("powered",false) and g.sim.structures[plant].get("integrity",100)==100)
  assert(g.sim.resource_priority.get("field_alarm_only",false) and g.sim.defense_alert_enabled and not g.sim.defense_alert_active and not g.sim.freezer_available() and not g.sim.pusher_available())
  assert(select_worker(0))
  assert(not g.hud._miner_buttons["freezer"][0].is_visible_in_tree() and not g.hud._miner_buttons["pusher"][0].is_visible_in_tree())
  var alert:Button=g.hud._defense_button;assert(alert.is_visible_in_tree() and alert.tooltip_text.contains("повреждении"))
  await layout_probe()
  g.sim.defense_alarm_changed.connect(func(active):alarms.append([active,g.sim.elapsed_ticks]))
  # No invented alarm until the building is physically damaged.
  for i in 30:g._process(1./30.)
  assert(alarms.is_empty() and not g.sim.defense_alert_active and g.sim.structures[plant].get("integrity",100)==100)
  clock_until("first real structural damage",func():return g.sim.structures[plant].get("integrity",100)==first,70.)
  assert(alarms.size()==1 and alarms[0][0] and g.sim.defense_alert_active and g.hud._defense_button.text=="Отбой")
  input_click(alert.get_global_rect().get_center());await process_frame
  assert(not g.sim.defense_alert_active and alarms.size()==2 and not alarms[1][0])
  key(KEY_F5);var slot:Dictionary=Save.read_slot();assert(not slot.is_empty() and not slot.state.defense_alert_active and slot.state.structures[plant].integrity==first)
  var bad:=slot.duplicate(true);bad.state.resource_priority.erase("field_alarm_only");assert(Save._prepare(bad).is_empty())
  print("BUILDING_DAMAGE_ALARM_FIRST_SAVED ",id," first physical 100->",first,", one automatic alert, acknowledged and saved")
  quit();return
 if "read" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.current_id==id and not g.sim.defense_alert_active and g.sim.structures[plant].integrity==first and g.sim.resource_priority.get("field_alarm_only",false))
  g.sim.defense_alarm_changed.connect(func(active):alarms.append([active,g.sim.elapsed_ticks]))
  assert(alarms.is_empty())
  clock_until("second real building damage triggers new alarm",func():return g.sim.structures[plant].get("integrity",100)==second,35.)
  assert(alarms.size()==1 and alarms[0][0] and g.sim.defense_alert_active and g.hud._defense_button.text=="Отбой")
  for i in 150:g._process(1./30.)
  assert(alarms.size()==1 and g.sim.structures[plant].integrity==second)
  key(KEY_F5);assert(Save.read_slot().state.defense_alert_active)
  print("BUILDING_DAMAGE_ALARM_REARM_OK ",id," true repeated physical ",first,"->",second,"; no duplicate; new active slot")
  quit();return
 if "active" in args:
  g.sim.defense_alarm_changed.connect(func(active):alarms.append([active,g.sim.elapsed_ticks]))
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.current_id==id and g.sim.defense_alert_active and g.sim.structures[plant].integrity==second and g.hud._defense_button.text=="Отбой" and alarms.is_empty())
  print("BUILDING_DAMAGE_ALARM_COLD_ACTIVE_OK ",id," no replay of prior alert contact")
  quit();return
 assert(false,"test mode")
