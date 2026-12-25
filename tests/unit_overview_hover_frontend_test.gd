extends "res://tests/campaign_field_belt_frontend_test.gd"
const PLANT:=Vector2i(3,7)
func motion(p:Vector2):
 var e:=InputEventMouseMotion.new();e.position=p;root.push_input(e,true);g._process(0.)
func unit_point(i:int)->Vector2:
 for rotation in 12:
  g.world.render(g.sim,0.)
  var m:Node3D=g.world.miners[i]
  for lift in [.4,.25,.5,.6]:
   var center:Vector2=g.world.cam.unproject_position(m.global_position+Vector3.UP*lift)
   for y in range(-16,17,2):
    for x in range(-16,17,2):
     var at:=center+Vector2(x,y)
     if not Rect2(Vector2(10,12),Vector2(root.size)-Vector2(20,24)).has_point(at) or g.hud.blocks_crew_pointer(at):continue
     g.world._pick(at)
     if g.world._pick_vehicle(at,g.world._pick_distance_sq,g.world._pick(at))<0 and g.world._pick_miner(at,g.world._pick_distance_sq)==i:return at
  key(KEY_Q)
 return Vector2.INF
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 var engineer:bool="engineer" in args
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
 var n:=0
 if engineer:
  assert(g.current_id=="m24")
  n=g.sim.workers.find_custom(func(w):return w.engineer if w.has("engineer") else false);assert(n>=0)
  clock_until("real engineer finishes physical key/repair",func():return g.sim.structures[PLANT].get("integrity",100)==100 and g.sim.workers[n].tools.has("spanner"),60.)
  assert(g.sim.workers[n].tools.has("shovel") and g.sim.workers[n].belt_level==1)
 else:
  assert(g.current_id=="m13" and g.sim.workers[0].tools==["drill","freezer"])
 var count:=0
 for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
  root.size=size;await process_frame;await process_frame
  for density in ["compact","auto","large"]:
   g.hud.set_ui_scale(density);g.radar.set_ui_scale(density);g._process(0.);await process_frame
   g.world.focus_cell(g.sim.workers[n].cell,7.,-.7);g.world.render(g.sim,0.)
   var at:=unit_point(n);assert(at.is_finite(),"unit projection hidden")
   # Visit a genuine HUD control first: dwell state must start from zero.
   motion(g.hud._menu.get_global_rect().get_center());assert(not g.world._field_tip.visible)
   var snapshot=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.workers.duplicate(true),g.sim.revealed.duplicate(),g._selected_miner]
   motion(at);assert(g.world._field_tip.visible and g.world._field_tip.text=="ЛКМ · Шахтёр")
   # The headless display reports native pointer (0,0) if a frame is
   # yielded. Keep the actual injected event in place for a real wall-clock
   # dwell, then execute the ordinary pointer update callback.
   OS.delay_msec(420);g.world._process(0.);g._process(0.)
   var tip:Label=g.world._field_tip
   print("OVERVIEW_DWELL ",size," ",density," visible=",tip.visible," text=",tip.text.replace("\n"," | ")," target=",g.world._tip_unit_index," age=",Time.get_ticks_msec()-g.world._tip_unit_since," hovered=",root.gui_get_hovered_control())
   assert(tip.visible and tip.text.contains("Шахтёр %d"%(n+1)) and tip.text.contains("Бур") and tip.mouse_filter==Control.MOUSE_FILTER_IGNORE)
   if engineer:assert(tip.text.contains("3/3") and tip.text.contains("Лопата") and tip.text.contains("Ключ") and tip.text.contains("Инженер") and not tip.text.contains("Геолог"))
   else:assert(tip.text.contains("2/2") and tip.text.contains("Заморозка") and not tip.text.contains("Инженер"))
   assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(tip.get_global_rect()))
   assert(snapshot==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.workers,g.sim.revealed,g._selected_miner])
   motion(g.hud._menu.get_global_rect().get_center());assert(not tip.visible)
   count+=1
 if not engineer:
  # The same selected defender's status updates from a genuine alarm action.
  input_click(g.hud._defense_button.get_global_rect().get_center());await process_frame;g._process(0.)
  g.world.focus_cell(g.sim.workers[n].cell,7.,-.7);g.world.render(g.sim,0.)
  var guard:=unit_point(n);assert(guard.is_finite())
  motion(guard);OS.delay_msec(420);g.world._process(0.);g._process(0.)
  assert(g.world._field_tip.visible and g.world._field_tip.text.contains("На посту"))
  var other:int=1 if n==0 else 0
  g.world.focus_cell(g.sim.workers[other].cell,7.,-.7);g.world.render(g.sim,0.)
  var other_point:=unit_point(other);assert(other_point.is_finite())
  motion(other_point);assert(g.world._field_tip.visible and g.world._field_tip.text=="ЛКМ · Шахтёр")
  OS.delay_msec(420);g.world._process(0.);g._process(0.)
  assert(g.world._field_tip.text.contains("Шахтёр %d"%(other+1)) and not g.world._field_tip.text.contains("Заморозка") and not g.world._field_tip.text.contains("На посту"))
  key(KEY_ESCAPE);g._process(0.);assert(g.pause_menu.visible and not g.world._field_tip.visible)
  print("UNIT_OVERVIEW_CHANGE_OK actual alarm status, different visible worker resets dwell, pause hides")
 print("UNIT_OVERVIEW_REAL_OK ",g.current_id," ",count," layouts with actual inventory/specialty, dwell, bounds, no state/fog changes")
 quit()
