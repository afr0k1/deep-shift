extends "support/screen_player.gd"
const North:=Vector2i(7,4)
const South:=Vector2i(7,12)
const Last:=Vector2i(15,13)
const Save=preload("res://game/mission_save.gd")
func go():
 root.size=Vector2i(1280,720)
 g=Game.instantiate();root.add_child(g);await process_frame
 assert(Campaign.entry("m08",g.completed).unlocked);await launch_row(7,true)
 assert(g.current_id=="m08" and g.world.view_mode=="top");g.set_process(false);g._process(0.)
 assert(g.world._frozen_geology)
 var boot_counts:Dictionary={}
 g.world.miner_footfall.connect(func(_cell,medium): boot_counts[medium]=int(boot_counts.get(medium,0))+1)

 captures=DisplayServer.get_name()!="headless"
 var support:bool="--support" in OS.get_cmdline_user_args()
 if support:
  cell(Vector2i(2,8),KEY_3);assert(g.sim.construction_sites.has(Vector2i(2,8)) and not g.sim.structures.has(Vector2i(2,8)));clock_until("generator powered",func():return g.sim.structures.get(Vector2i(2,8),{}).get("powered",false),40.)
  cell(Vector2i(2,7),KEY_5);assert(g.sim.construction_sites.has(Vector2i(2,7)) and g.sim.oxygen_rate()<0);clock_until("first real ore shipment",func():return g.sim.construction_sites.get(Vector2i(2,7),{}).get("delivered",0)==1,40.)
  assert(not g.sim.structures.has(Vector2i(2,7)) and g.sim.oxygen_rate()<0.)
  if captures:
   for i in 4:input_click(g.hud._steering.get_child(4).get_global_rect().get_center())
   g.world.render(g.sim,0.);await shot("m08-air-under-construction")
   for i in 4:input_click(g.hud._steering.get_child(5).get_global_rect().get_center())
   g.world.render(g.sim,0.)
  var workers=g.sim.workers.duplicate(true);var before=g.sim.oxygen_remaining
  key(KEY_ESCAPE);await process_frame;await process_frame
  input_click(g.pause_menu._save.get_global_rect().get_center())
  for b in g.pause_menu._buttons:
   if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
  await process_frame;input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g._process(0.)
  assert(g.sim.staged_build and g.sim.construction_sites[Vector2i(2,7)].delivered==1 and g.sim.workers==workers and g.sim.oxygen_remaining==before)
  clock_until("air support powered",func():return g.sim.structures.get(Vector2i(2,7),{}).get("powered",false),40.)
 var crew:int=g.sim.workers.size()
 assert(not g.sim.revealed.has(Last));cell(North,KEY_1);cell(South,KEY_1)
 clock_until("two on team and third route exposed",func():return g.sim.rescued==2 and g.sim.revealed.has(Last),65.)
 assert(g.sim.workers.size()==crew+2 and not g.sim.finished and g.sim.delivered_crystals==0)
 assert(g.sim.workers[crew].belt_level==0 and g.sim.workers[crew].tools==["drill"] and g.sim.workers[crew+1].belt_level==0 and g.sim.workers[crew+1].tools==["drill"])
 key(KEY_ESCAPE);await process_frame;await process_frame
 input_click(g.pause_menu._save.get_global_rect().get_center());var slot=Save.read_checkpoint("m08")
 assert(slot.state.rescued==2 and slot.state.oxygen_remaining==g.sim.oxygen_remaining)
 if not support:
  key(KEY_ESCAPE);clock_until("natural failure with two found",func():return g.sim.failed,150.)
  assert(g.sim.rescued==2 and g.hud._victory.visible and g.sim.oxygen_remaining==0)
  if "report" in OS.get_cmdline_user_args() or "report-before" in OS.get_cmdline_user_args():await preload("res://tests/support/expedition_story_checks.gd").show(self,g,"m08_loss")
  print("TWO_THEN_NO_AIR ",g.hud._result.text," in ",g.sim.elapsed_active_seconds())
  await process_frame;input_click(g.hud._report_menu.get_global_rect().get_center())
 else:
  var air:float=g.sim.oxygen_remaining
  key(KEY_ESCAPE)
  clock_until("support bought real time",func():return g.sim.elapsed_active_seconds()>90.,150.)
  if g.sim.oxygen_economy:
   assert(not g.sim.failed and g.sim.oxygen_remaining==g.sim.oxygen_capacity and g.sim.oxygen_remaining>=air and g.sim.oxygen_rate()==0.)
  else:assert(not g.sim.failed and g.sim.oxygen_remaining==air)
  key(KEY_ESCAPE);await process_frame;await process_frame
  for b in g.pause_menu._buttons:
   if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
 await process_frame;assert(g.menu.visible)
 # The report deliberately returns to the real list; its old Home button is gone.
 if g.menu._page!="home":key(KEY_ESCAPE);await process_frame
 assert(g.menu._page=="home" and is_instance_valid(g.menu._continue_button))
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
 assert(g.current_id=="m08" and not g.sim.failed and g.sim.rescued==2 and g.sim.workers.size()==crew+2 and g.sim.oxygen_remaining==slot.state.oxygen_remaining)
 assert(g.sim.workers[crew].belt_level==0 and g.sim.workers[crew].tools==["drill"] and g.sim.workers[crew+1].belt_level==0 and g.sim.workers[crew+1].tools==["drill"])
 g._process(0.);await process_frame
 captures=DisplayServer.get_name()!="headless";await shot("m08-two-rescued")
 point(Last);clock_until("last shelter connected",func():return g.sim.finished,80.)
 assert(g.sim.rescued==3 and g.sim.workers.size()==crew+3 and g.sim.oxygen_remaining>0 and g.sim.delivered_crystals==0 and g.hud._victory.visible)
 assert(g.sim.workers.back().belt_level==0 and g.sim.workers.back().tools==["drill"])
 assert(g.hud._result.text=="Найдено шахтёров: 3 из 3.")
 print("M08_SCREEN_OK support=",support," sim=",g.sim.elapsed_active_seconds()," air=",g.sim.oxygen_remaining," report=",g.hud._result.text)
 print("ICE_EXPEDITION_FOOTFALL ",g.current_id," ",boot_counts)
 assert(boot_counts.get("frost",0)>0 and g.world._frozen_geology)
 quit()
func point(c:Vector2i):
 for i in 95:
  var p=screen_cell(c)
  if not p.is_finite():key(KEY_Q);g.world.render(g.sim,0.);continue
  if Rect2(340,140,540,240).has_point(p):break
  if p.x<340:key(KEY_LEFT)
  elif p.x>880:key(KEY_RIGHT)
  elif p.y<140:key(KEY_UP)
  else:key(KEY_DOWN)
  g.world.render(g.sim,0.)
 cell(c,KEY_1)
