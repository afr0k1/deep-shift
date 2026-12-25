extends "res://tests/campaign_field_belt_frontend_test.gd"
const POST:=Vector2i(4,5)
func layout_probe():
 var cases:=0
 for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
  root.size=size;await process_frame;await process_frame
  for mode in ["auto","compact","large"]:
   g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame
   assert(not g.hud._defense_button.get_global_rect().intersects(g.hud._flight.get_global_rect()))
   if g.hud._priority.is_visible_in_tree():assert(not g.hud._defense_button.get_global_rect().intersects(g.hud._priority.get_global_rect()))
   for button:Button in [g.hud._defense_button,g.hud._miner_buttons["freezer"][0],g.hud._belt_action]:
    assert(button.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(button.get_global_rect()))
    for other in [g.hud._defense_button,g.hud._miner_buttons["freezer"][0],g.hud._belt_action]:
     if button!=other:assert(not button.get_global_rect().intersects(other.get_global_rect()))
   cases+=1
 root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame;g._process(0.)
 print("M25_FIELD_DEFENSE_12_LAYOUTS_OK ",cases)
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 if "write" in args:
  for i in range(1,25):g.completed.append("m%02d"%i)
  g._show_menu();await process_frame;await launch_row(24);g.set_process(false);g._process(0.)
  assert(g.current_id=="m25" and g.sim.defense_alert_enabled and g.sim.resource_priority.get("field_defense",false) and not g.sim.defense_alert_active)
  assert(g.sim.workers.all(func(w):return w.tools==["drill"]))
  g.hud.priority_requested.emit("toggle_auto_collect")
  assert(select_worker(0))
  var freezer:Button=g.hud._miner_buttons["freezer"][0];assert(freezer.is_visible_in_tree() and not freezer.disabled)
  await layout_probe()
  input_click(freezer.get_global_rect().get_center());await process_frame
  assert(g.sim.workers[0].state=="fetching_tool" and not g.sim.workers[0].tools.has("freezer"))
  clock_until("actual freezer retrieved",func():return g.sim.workers[0].tools.has("freezer"),18.)
  assert(g.sim.workers[0].tools==["drill","freezer"] and g.sim.workers[0].belt_level==0)
  assert(select_worker(0))
  g.world.ground_command.emit(POST)
  clock_until("physical defender approaches northern choke",func():return g.sim.workers[0].cell==POST,25.)
  var alert:Button=g.hud._defense_button
  assert(alert.is_visible_in_tree() and alert.text=="Тревога")
  input_click(alert.get_global_rect().get_center());await process_frame
  assert(g.sim.defense_alert_active)
  clock_until("actual rock monster frozen",func():return g.sim.monsters.any(func(m):return m.get("defense_frozen",0.)>0.),75.)
  var n:int=g.sim.monsters.find_custom(func(m):return m.get("defense_frozen",0.)>0.)
  assert(n>=0 and g.sim.monsters_repelled==0 and not g.sim.finished and g.sim.goal==50)
  assert(g.world._monster_models[n].get_node("ToyFrost").visible)
  var held:Vector2=g.sim.monsters[n].pos
  if "active" not in args:input_click(alert.get_global_rect().get_center());await process_frame
  assert(g.sim.defense_alert_active==("active" in args) and g.sim.monsters[n].pos==held)
  key(KEY_F5);var slot:Dictionary=Save.read_slot();assert(not slot.is_empty() and slot.state.monsters[n].defense_frozen>0.)
  var bad:=slot.duplicate(true);bad.state.resource_priority.erase("field_defense");assert(Save._prepare(bad).is_empty())
  print("M25_FIELD_DEFENSE_SAVED mask=",g.sim.revealed.size()," held=",held," timer=",g.sim.monsters[n].defense_frozen," stock=",g.sim.crystals)
  quit();return
 if "read" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  var n:int=g.sim.monsters.find_custom(func(m):return m.get("defense_frozen",0.)>0.)
  assert(g.current_id=="m25" and n>=0 and g.sim.defense_alert_active==("active" in args) and g.sim.workers[0].tools==["drill","freezer"])
  if "active" in args:
   assert(g.hud._defense_button.text=="Отбой")
   input_click(g.hud._defense_button.get_global_rect().get_center());await process_frame
   assert(not g.sim.defense_alert_active)
  var held:Vector2=g.sim.monsters[n].pos;var time:float=g.sim.monsters[n].defense_frozen
  for i in 12:g._process(0.)
  assert(g.sim.monsters[n].pos==held and g.sim.monsters[n].defense_frozen==time)
  clock_until("saved monster thaws and moves",func():return not g.sim.monsters[n].has("defense_frozen") and g.sim.monsters[n].pos!=held,25.)
  assert(g.sim.monsters_repelled==0 and g.sim.goal==50 and not g.sim.finished and not g.sim.defense_alert_active)
  var damage:int=g.sim.structures[g.sim.base].get("integrity",100)
  assert(damage==100)
  print("M25_FIELD_DEFENSE_REAL_OK optional alert, physical kit, frozen scene, cold thaw, unchanged 50 objective and no tutorial store damage")
  quit();return
 assert(false,"test mode")
