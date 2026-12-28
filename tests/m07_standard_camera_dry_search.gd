extends "support/screen_player.gd"
## Known survey targets, but no direct tile/selection signals or provided vehicle.
# A discovered driverless vehicle can cover a genuine wall pixel. Try another
# exposed corner of that wall instead of sending a synthetic tile event.
func screen_cell(c:Vector2i)->Vector2:
 for lift in [1.50,.9,.45,.2,.04]:
  for z in [0.,.26,-.26,.42,-.42]:
   for x in [0.,.26,-.26,.42,-.42]:
    var p:Vector2=g.world.cam.unproject_position(Vector3(c.x+x,lift,c.y+z))
    if not Rect2(260,100,root.size.x-510,root.size.y-244).has_point(p) or g.world._pick(p)!=c:continue
    var dd=g.world._pick_distance_sq
    if g.world._pick_miner(p,dd)>=0 or g.world._pick_vehicle(p,dd,c)>=0:continue
    if g.world.parked.has(g.world._pick_parked_vehicle(p,dd,c)):continue
    return p
 return Vector2.INF
func point(c:Vector2i):
 for i in 180:
  var p:Vector2=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
  if Rect2(345,140,515,290).has_point(p):break
  if p.x<345:key(KEY_LEFT)
  elif p.x>860:key(KEY_RIGHT)
  if p.y<140:key(KEY_UP)
  elif p.y>430:key(KEY_DOWN)
  g.world.render(g.sim,0.)
 assert(g.sim.revealed.has(c))
 cell(c,KEY_1)
func go():
 root.size=Vector2i(1280,720)
 captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
 g=Game.instantiate();root.add_child(g);await process_frame
 assert(Campaign.entry("m07",g.completed).unlocked and not g.completed.is_empty());await launch_row(6)
 assert(g.current_id=="m07" and g.world.view_mode=="top");g.set_process(false);g._process(0.)
 assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
 var their_vehicle:=Vector2i(19,10);var stranded:=Vector2i(22,11)
 assert(not g.sim.revealed.has(their_vehicle) and not g.sim.revealed.has(stranded))
 var gate1:=Vector2i(5,14);var gate2:=Vector2i(19,13)
 point(gate1);clock_until("southeast bank",func():return g.sim.revealed.has(gate2),300.)
 assert(not g.sim.revealed.has(stranded) and not g.sim.finished)
 point(gate2);clock_until("abandoned vehicle",func():return g.sim.revealed.has(their_vehicle),300.)
 assert(not g.sim.finished and g.sim.rescued==0 and g.sim.parked_vehicles.has(their_vehicle))
 print("M07 visible clue ",g.sim.message)
 await shot("unoccupied-vehicle")
 key(KEY_F5);await process_frame
 var prior=g.sim.revealed.duplicate();key(KEY_ESCAPE);assert(g.pause_menu.visible)
 await process_frame;await process_frame
 for b in g.pause_menu._buttons:
  if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
 await process_frame
 assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
 assert(g.current_id=="m07" and g.sim.revealed==prior and not g.sim.finished)
 await process_frame;g._process(0.);g.world.render(g.sim,0.);await process_frame
 point(Vector2i(20,10));clock_until("stranded miner",func():return g.sim.finished,300.)
 assert(g.sim.rescued==1 and not g.sim.failed and g.sim.delivered_crystals==0 and g.hud._victory.visible)
 assert(g.sim.workers.back().belt_level==0 and g.sim.workers.back().tools==["drill"])
 assert(g.hud._result.text=="Найдено шахтёров: 1 из 1.")
 print("M07_SCREEN_SEARCH_OK only actual find counts; no crystal delivery; dry route; real save/continue; seconds=",g.sim.elapsed_active_seconds())
 await shot("search-result");quit()
