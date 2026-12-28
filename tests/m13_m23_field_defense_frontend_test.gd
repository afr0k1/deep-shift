extends "res://tests/campaign_field_belt_frontend_test.gd"
const POST:=Vector2i(2,10)
var hits:Array=[]
func layout_probe():
 var cases:=0
 for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
  root.size=size;await process_frame;await process_frame
  for mode in ["auto","compact","large"]:
   g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame
   var alert:Button=g.hud._defense_button;assert(alert.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(alert.get_global_rect()))
   assert(not alert.get_global_rect().intersects(g.hud._flight.get_global_rect()))
   if g.hud._priority.is_visible_in_tree():assert(not alert.get_global_rect().intersects(g.hud._priority.get_global_rect()))
   var tools:Array=[g.hud._miner_buttons["freezer"][0],g.hud._miner_buttons["pusher"][0],g.hud._belt_action]
   for b:Button in tools:
    assert(b.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(b.get_global_rect()))
    for other in tools:
     if b!=other:assert(not b.get_global_rect().intersects(other.get_global_rect()))
   cases+=1
 root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame;g._process(0.)
 print("FIELD_CAMPAIGN_DEFENSE_LAYOUT_OK ",g.current_id," ",cases)
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 var m23:bool="m23" in args;var use_pusher:bool=m23!=("alternate" in args);var id:="m23" if m23 else "m13";var tool:="pusher" if use_pusher else "freezer";var goal:=45 if m23 else 20
 if "write" in args:
  for i in range(1,23 if m23 else 13):g.completed.append("m%02d"%i)
  g._show_menu();await process_frame;await launch_row(22 if m23 else 12);g.set_process(false);g._process(0.)
  assert(g.current_id==id and g.sim.pusher_available() and g.sim.resource_priority.get("field_guard_duty",false) and not g.sim.defense_alert_active and g.sim.goal==goal)
  assert(g.sim.workers.all(func(w):return w.tools==["drill"]))
  g.sim.defense_pusher_contact.connect(func(w,m,d):hits.append([w,m,d]))
  g.hud.priority_requested.emit("toggle_auto_collect")
  if m23:
   cell(Vector2i(2,10),KEY_1);clock_until("discover southern rock pocket",func():return g.sim.cells[Vector2i(2,10)] in ["rubble","floor"],50.)
  assert(select_worker(0));await layout_probe()
  var b:Button=g.hud._miner_buttons[tool][0];assert(not b.disabled)
  input_click(b.get_global_rect().get_center());await process_frame
  assert(g.sim.workers[0].state=="fetching_tool" and g.sim.workers[0].get("tool_pending")==tool and not g.sim.workers[0].tools.has(tool))
  clock_until("actual field tool pickup",func():return g.sim.workers[0].tools.has(tool),20.)
  assert(select_worker(0));g.world.ground_command.emit(POST)
  clock_until("real defender to southern corridor",func():return g.sim.workers[0].cell==POST and g.sim.workers[0].state=="idle",25.)
  assert(g.sim.revealed.has(Vector2i(2,12)))
  var alert:Button=g.hud._defense_button;assert(alert.is_visible_in_tree())
  if use_pusher:
   clock_until("rock moves toward passage without alert",func():return g.sim.monsters.any(func(m):return m.kind=="rock" and m.state=="roaming" and m.pos.x==2. and m.pos.y<=12.7 and m.pos.y>12.),65.)
   assert(hits.is_empty())
  input_click(alert.get_global_rect().get_center());await process_frame
  assert(g.sim.defense_alert_active and g.sim._guard_on_duty(g.sim.workers[0]))
  if use_pusher:
   clock_until("actual Pusher field contact",func():return hits.size()>0,12.)
   assert(hits.size()==1 and hits[0][0]==0 and is_equal_approx(hits[0][2],.5))
  else:clock_until("actual Freezer field contact",func():return g.sim.monsters.any(func(m):return m.get("defense_frozen",0.)>0.),75.)
  var n:int=g.sim.monsters.find_custom(func(m):return m.has("pusher_recovery") if use_pusher else m.has("defense_frozen"))
  assert(n>=0 and g.sim.monsters_repelled==0 and not g.sim.finished and g.sim.goal==goal)
  assert(g.sim.structures[g.sim.base].get("integrity",100)==100)
  if use_pusher:assert(not g.world._freezer_pulses.is_empty() and g.world.miners[0].get_node("Suit/ArmRight/GripRight/PusherTool").visible)
  else:assert(g.world._monster_models[n].get_node("ToyFrost").visible)
  input_click(alert.get_global_rect().get_center());await process_frame
  assert(not g.sim.defense_alert_active)
  key(KEY_F5);assert(not Save.read_slot().is_empty())
  print("FIELD_CAMPAIGN_DEFENSE_SAVED ",id," ",tool," actual contact pos=",g.sim.monsters[n].pos," oxygen=",g.sim.oxygen_remaining," stock=",g.sim.crystals)
  quit();return
 if "read" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  var n:int=g.sim.monsters.find_custom(func(m):return m.has("pusher_recovery") if use_pusher else m.has("defense_frozen"))
  assert(g.current_id==id and n>=0 and g.sim.workers[0].tools==["drill",tool] and not g.sim.defense_alert_active and g.sim.goal==goal)
  var held:Vector2=g.sim.monsters[n].pos
  clock_until("actual monster resumes roaming",func():return not g.sim.monsters[n].has("pusher_recovery" if use_pusher else "defense_frozen") and g.sim.monsters[n].pos!=held,15.)
  assert(not g.sim.finished and g.sim.monsters_repelled==0 and g.sim.structures[g.sim.base].get("integrity",100)==100)
  print("FIELD_CAMPAIGN_DEFENSE_REAL_OK ",id," cold recovery, normal goal=",goal)
  quit();return
 assert(false,"test mode")
