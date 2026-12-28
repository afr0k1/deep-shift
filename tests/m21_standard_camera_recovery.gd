extends "support/screen_player.gd"
const GAP=Vector2i(2,8)
func go():
 captures=not OS.get_cmdline_user_args().is_empty() and OS.get_cmdline_user_args()[-1].is_absolute_path() and DisplayServer.get_name()!="headless"
 root.size=Vector2i(800,480) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,720)
 g=Game.instantiate();root.add_child(g);await process_frame
 var departed:bool="--after-voluntary" in OS.get_cmdline_user_args()
 if departed:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
 else:
  assert(Campaign.entry("m21",g.completed).unlocked);await launch_row(20)
 g.set_process(false);g._process(0.)
 assert(g.current_id=="m21" and g.hud._oxygen.text.contains("↓"))
 if departed:
  assert(g.sim.active_worker_count()==6 and g.sim.workers[0].state=="evacuated" and g._worker_names.get(0)=="Север")
  assert(is_equal_approx(g.sim.oxygen_rate(),-6./7.))
 else:assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
 assert("Расчистите" in g.hud._objective.text)
 var ore:int=g.sim.ore
 cell(GAP,KEY_2);assert(not g.sim.roads.has(GAP) and g.sim.ore==ore)
 if "--delayed" in OS.get_cmdline_user_args():
  clock_until("critical air",func():return g.sim.oxygen_remaining<28.,95.)
  assert(g.hud._oxygen.text.contains("Мало воздуха"))
 assert(g.hud._goal_focus.visible)
 var before_focus:=[g.sim.elapsed_ticks,g.sim.workers.duplicate(true),g.sim.revealed.duplicate(),g.sim.ore,g.sim.crystals]
 if "--compact" in OS.get_cmdline_user_args():key(KEY_F9)
 else:input_click(g.hud._goal_focus.get_global_rect().get_center())
 assert((g.world.center+g.world.pan).distance_to(Vector3(GAP.x,.45,GAP.y))<.01)
 assert(before_focus==[g.sim.elapsed_ticks,g.sim.workers,g.sim.revealed,g.sim.ore,g.sim.crystals])
 assert(g.hud._objective.get_visible_line_count()==g.hud._objective.get_line_count())
 await shot("01-air-warning")
 key(KEY_ESCAPE);assert(g.pause_menu.visible)
 var state=[g.sim.oxygen_remaining,g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore]
 for i in 300:g._process(1./30.)
 assert(state==[g.sim.oxygen_remaining,g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore]);key(KEY_ESCAPE)
 cell(GAP,KEY_1)
 clock_until("actual depot shovel before clear",func():return g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"),15.)
 assert(g.sim.rubble_depth[GAP]==2 and g.sim.oxygen_rate()<0.)
 clock_until("rubble cleared",func():return g.sim.cells[GAP]=="floor",30.)
 assert(g.sim.workers.filter(func(w):return w.tools.has("shovel")).size()==1)
 assert("Проложите" in g.hud._objective.text)
 cell(GAP,KEY_2)
 assert(g.sim.roads.get(GAP,false) and g.sim.oxygen_rate()>0)
 if departed:assert(is_equal_approx(g.sim.oxygen_rate(),4./7.))
 g._process(0.)
 assert(not g.hud._goal_focus.visible)
 assert("↑" in g.hud._oxygen.text and "6/40" in g.hud._objective.text)
 await shot("02-reconnected")
 # Return to the ordinary full view with the real double-middle-click,
 # without directly assigning any camera or world properties.
 var overview:=InputEventMouseButton.new();overview.position=Vector2(root.size)*.5
 overview.button_index=MOUSE_BUTTON_MIDDLE;overview.double_click=true;overview.pressed=true;root.push_input(overview,true)
 overview.pressed=false;root.push_input(overview,true)
 assert(g.world._auto_frame)
 print("RECONNECTED air=",g.sim.oxygen_remaining," HUD=",g.hud._oxygen.text)
 for c in [Vector2i(10,6),Vector2i(21,3)]:
  point(c);clock_until("gate "+str(c),func():return g.sim.cells[c] in ["floor","rubble"],50.)
 for wave in 100:
  if g.sim.finished or g.sim.failed:break
  var available:Array=[]
  for c in g.sim.revealed:
   if g.sim.cells[c]=="crystal" and c not in g.sim.queued and g.sim._route(g.sim.base,c,true)!=null:
    available.append(c)
  available.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
  for c in available:
   if g.sim.queued.size()>=8:break
   point(c,false)
  for t in 150:
   if g.sim.finished or g.sim.failed:break
   g._process(1./30.);frame+=1
 assert(g.sim.finished and not g.sim.failed and g.sim.crystals==40)
 state=[g.sim.oxygen_remaining,g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore]
 for i in 450:g._process(1./30.)
 assert(state==[g.sim.oxygen_remaining,g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore])
 if departed:
  assert(g.sim.active_worker_count()==6 and g.sim.crystals>=40 and g.crew_service.name_of("m21:0")=="Север")
  print("M21_VOLUNTARY_40_OK six active, refilled air, genuine 40 in stock and safe name settled")
 print("M21_SCREEN_OK ",OS.get_cmdline_user_args()," seconds=",frame/30.," final=",state)
 await shot("03-stock")
 g._show_menu();g.queue_free();await process_frame;await process_frame
 quit()
func point(c:Vector2i,required:bool=true):
 for i in 95:
  var p=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
  if Rect2(330,120,570,360).has_point(p):break
  if p.x<330:key(KEY_LEFT)
  elif p.x>900:key(KEY_RIGHT)
  elif p.y<120:key(KEY_UP)
  else:key(KEY_DOWN)
  g.world.render(g.sim,0.)
 # An exposed choice is not always pickable at this particular camera
 # angle. Use another ordinary surveyed crystal rather than synthesize
 # a hidden click; required gates must still be found.
 for orbit in 12:
  if screen_cell(c).is_finite():
   cell(c,KEY_1);return
  key(KEY_Q);g.world.render(g.sim,0.)
 if required:
  push_error("No visible required gate "+str(c));quit(1)
 else:print("M21_SKIP_OCCLUDED_OPTIONAL ",c)
