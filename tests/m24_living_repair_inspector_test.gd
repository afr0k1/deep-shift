extends "res://tests/m24_parallel_engineer_frontend_test.gd"
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 var old:bool="old" in args
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
 g.set_process(false);g._process(0.)
 assert(g.current_id=="m24" and g.sim.structures[SECOND].integrity==30)
 if "wait" in args:
  if not g.hud._jobs_open:input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
  if not "repair" in g.hud._display_jobs:input_click(g.hud._service_jobs_button.get_global_rect().get_center());await process_frame
  input_click(g.hud._job_rows.repair[0].get_global_rect().get_center());await process_frame
  assert(not g.sim.job_enabled("repair"))
  await request_repair_at(SECOND)
  var waiting:Button=g.hud._repair
  assert(waiting.visible and not waiting.disabled and g.sim.pending_repairs()==[SECOND])
  var caption:float=waiting.get_theme_font("font").get_string_size(waiting.text,HORIZONTAL_ALIGNMENT_LEFT,-1,waiting.get_theme_font_size("font_size")).x
  print("M24_WAIT_CAPTION width=",caption," local=",waiting.size.x," text=",waiting.text," rect=",waiting.get_global_rect()," panel=",g.hud._inspection.get_global_rect())
  if old:assert(not g.hud._inspection.get_global_rect().encloses(waiting.get_global_rect()))
  else:assert(caption<=waiting.size.x-waiting.get_theme_stylebox("normal").get_minimum_size().x and waiting.text=="В очереди ×" and g.hud._inspection.get_global_rect().encloses(waiting.get_global_rect()))
  input_click(waiting.get_global_rect().get_center());await process_frame;g._process(0.)
  assert(g.sim.pending_repairs().is_empty() and not g.sim.workers.any(func(worker):return worker.state=="repairing"))
  print("M24_WAIT_CANCEL_OK old=",old);quit();return
 if "order" in args:
  await request_repair_at(SECOND)
  clock_until("M24 actual closest equipped engineer departs",func():return g.sim.workers.any(func(w):return w.state=="repairing"),3.)
  if old:assert(g.sim.message.contains("ожидает инженера"))
  else:assert(g.sim.message=="Заявка на ремонт принята.")
 var ix:int=g.sim.workers.find_custom(func(w):return w.state=="repairing" and w.target==SECOND)
 assert(ix>=0)
 var w:Dictionary=g.sim.workers[ix]
 await inspect_cell(SECOND)
 var button:Button=g.hud._repair
 assert(button.is_visible_in_tree() and button.disabled)
 if not w.path.is_empty():
  if old:assert(button.text=="В работе" and button.tooltip_text.contains("Поручить"))
  else:assert(button.text=="На подходе" and button.tooltip_text.contains("№%d"%(ix+1)) and not button.tooltip_text.contains("Поручить"))
  print("M24_REPAIR_APPROACH_LABEL old=",old," ",button.text,"; ",button.tooltip_text)
  if "order" in args:
   key(KEY_F5);assert(Save.read_slot().state.workers[ix].state=="repairing" and not Save.read_slot().state.workers[ix].path.is_empty())
   print("M24_REPAIR_LABEL_ROUTE_SAVED");quit();return
  clock_until("actual wrench finishes approach",func():return w.path.is_empty(),6.)
 clock_until("wrench visibly working",func():return w.progress>=.36,3.)
 var actual:int=floori(w.progress*100.)
 assert(g.hud._integrity_line.text.contains("30%"))
 if old:assert(button.text=="В работе")
 else:assert(button.text=="Ремонт %d%%"%actual and button.tooltip_text.contains("№%d"%(ix+1)))
 print("M24_REPAIR_WORK_LABEL old=",old," ",button.text,"; integrity=",g.hud._integrity_line.text)
 if "layout" in args:
  var label:String=button.text
  var stamp:int=g.sim.elapsed_ticks;var work:float=w.progress
  key(KEY_SPACE);assert(g.paused)
  for n in 40:g._process(1./30.)
  assert(w.progress==work and stamp==g.sim.elapsed_ticks and button.text==label)
  key(KEY_SPACE);assert(not g.paused)
  await inspect_cell(PLANT)
  assert(g.hud._repair.visible and not g.hud._repair.disabled and g.hud._repair.text=="Ремонт")
  await inspect_cell(SECOND);assert(button.text==label and button.disabled)
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
  for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
   root.size=size;await process_frame
   for mode in ["auto","compact","large"]:
    g.hud.set_ui_scale(mode);await process_frame;g._process(0.)
    assert(g.hud._repair.is_visible_in_tree() and g.hud._repair.text==label)
    var rect:=button.get_global_rect()
    assert(root.get_visible_rect().encloses(rect) and g.hud._inspection.get_global_rect().encloses(rect))
    assert(button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x<=button.size.x-button.get_theme_stylebox("disabled").get_minimum_size().x)
    assert(not rect.intersects(g.hud._integrity_line.get_global_rect()))
  assert(w.progress==work and stamp==g.sim.elapsed_ticks)
  print("M24_REPAIR_CARD_18_OK cold working state, pause freezes, other station idle, six sizes and three densities")
 if "finish-reload" not in args:
  key(KEY_F5);assert(is_equal_approx(Save.read_slot().state.workers[ix].progress,w.progress))
  print("M24_REPAIR_LABEL_CONTACT_SAVED");quit();return
 clock_until("actual job restores building",func():return g.sim.structures[SECOND].get("integrity",100)==100,3.)
 assert(not button.visible and g.hud._integrity_line.text.contains("100%"))
 print("M24_REPAIR_LABEL_FINISH_OK no premature health, no extra order")
 quit()
