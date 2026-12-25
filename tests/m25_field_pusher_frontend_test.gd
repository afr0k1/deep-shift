extends "res://tests/campaign_field_belt_frontend_test.gd"
const POST:=Vector2i(4,5)
var hits:Array=[]
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 if "write" in args:
  for i in range(1,25):g.completed.append("m%02d"%i)
  g._show_menu();await process_frame;await launch_row(24);g.set_process(false);g._process(0.)
  assert(g.sim.pusher_available() and not g.sim.classic_store_strike() and g.sim.resource_priority.get("field_pusher",false))
  g.sim.defense_pusher_contact.connect(func(w,m,d):hits.append([w,m,d]))
  g.hud.priority_requested.emit("toggle_auto_collect")
  assert(select_worker(0))
  var tool:Button=g.hud._miner_buttons["pusher"][0];assert(tool.is_visible_in_tree() and not tool.disabled)
  for size in [Vector2i(800,480),Vector2i(1280,720),Vector2i(1920,1080)]:
   root.size=size;await process_frame;await process_frame
   for mode in ["compact","auto","large"]:
    g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame
    assert(tool.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(tool.get_global_rect()))
    for other in [g.hud._miner_buttons["freezer"][0],g.hud._belt_action]:assert(not tool.get_global_rect().intersects(other.get_global_rect()))
  root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame;g._process(0.)
  input_click(tool.get_global_rect().get_center());await process_frame
  assert(g.sim.workers[0].state=="fetching_tool" and g.sim.workers[0].get("tool_pending")=="pusher" and not g.sim.workers[0].tools.has("pusher"))
  key(KEY_F5);assert(Save.read_slot().state.workers[0].tool_pending=="pusher")
  print("M25_FIELD_PUSHER_TRANSIT_SAVED 9 layouts")
  quit();return
 if "push" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.sim.workers[0].state=="fetching_tool" and g.sim.workers[0].get("tool_pending")=="pusher" and not g.sim.workers[0].tools.has("pusher"))
  g.sim.defense_pusher_contact.connect(func(w,m,d):hits.append([w,m,d]))
  clock_until("actual pusher collected",func():return g.sim.workers[0].tools.has("pusher"),20.)
  assert(g.sim.workers[0].tools==["drill","pusher"] and g.sim.workers[0].belt_level==0)
  assert(select_worker(0));g.world.ground_command.emit(POST)
  clock_until("physical defender at passage",func():return g.sim.workers[0].cell==POST,25.)
  clock_until("monster moves toward defender but alert is off",func():return g.sim.monsters.any(func(m):return m.state=="roaming" and m.pos.x==4. and m.pos.y>=3.3 and m.pos.y<4.),70.)
  assert(hits.is_empty() and not g.sim.defense_alert_active)
  var alert:Button=g.hud._defense_button;input_click(alert.get_global_rect().get_center());await process_frame
  clock_until("real pusher contact",func():return hits.size()>0,10.)
  assert(hits.size()==1 and hits[0][0]==0 and is_equal_approx(hits[0][2],.5))
  var n:int=hits[0][1];var held:Dictionary=g.sim.monsters[n].duplicate(true)
  assert(held.has("pusher_recovery") and not held.has("defense_frozen") and held.state=="roaming" and not held.repelled and g.sim.monsters_repelled==0)
  assert(g.world.miners[0].get_node("Suit/ArmRight/GripRight/PusherTool").visible and not g.world._freezer_pulses.is_empty())
  input_click(alert.get_global_rect().get_center());await process_frame
  assert(not g.sim.defense_alert_active and g.sim.monsters[n]==held)
  key(KEY_F5);var slot:Dictionary=Save.read_slot();assert(slot.state.monsters[n]==held)
  var bad:=slot.duplicate(true);bad.state.resource_priority.erase("field_pusher");assert(Save._prepare(bad).is_empty())
  print("M25_FIELD_PUSHER_CONTACT_SAVED ",held.pos," bounded shove ",hits[0][2]," no objective credit")
  quit();return
 if "read" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  var n:int=g.sim.monsters.find_custom(func(m):return m.has("pusher_recovery"))
  assert(n>=0 and not g.sim.defense_alert_active and g.sim.workers[0].tools.has("pusher"))
  var held:Dictionary=g.sim.monsters[n].duplicate(true);var stock:int=g.sim.crystals
  g.sim.defense_pusher_contact.connect(func(w,m,d):hits.append([w,m,d]))
  for i in 12:g._process(0.)
  assert(g.sim.monsters[n]==held)
  clock_until("cold actual shove recovers",func():return not g.sim.monsters[n].has("pusher_recovery") and g.sim.monsters[n].pos!=held.pos,10.)
  assert(hits.is_empty() and g.sim.crystals==stock and not g.sim.finished and g.sim.monsters_repelled==0 and g.sim.goal==50)
  print("M25_FIELD_PUSHER_REAL_OK physical pickup, optional bounded shove, no fake repeat, cold recovery")
  quit();return
 if "prior" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.current_id=="m25" and g.sim.defense_alert_enabled and g.sim.resource_priority.get("field_defense",false) and not g.sim.pusher_available() and not g.sim.resource_priority.has("field_pusher"))
  assert(g.sim.workers[0].tools==["drill","freezer"] and g.sim.monsters.any(func(m):return m.has("defense_frozen")))
  assert(select_worker(0) and not g.hud._miner_buttons["pusher"][0].is_visible_in_tree())
  key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("field_pusher"))
  print("M25_FIELD_PUSHER_PRIOR_SLOT_OK freezer-only saved capability retained")
  quit();return
 assert(false,"test mode")
