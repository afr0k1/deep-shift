extends "support/screen_player.gd"
const Slope:=Vector2i(6,6)
const Landing:=Vector2i(5,6)
const Ceiling:=Vector2i(6,7)
func go():
 root.size=Vector2i(1280,720)
 g=Game.instantiate();root.add_child(g);await process_frame
 assert(Campaign.entry("m05",g.completed).unlocked);await launch_row(4)
 assert(g.current_id=="m05" and g.world.view_mode=="top");g.set_process(false);g._process(0.)
 captures=DisplayServer.get_name()!="headless";var brace:bool="--brace" in OS.get_cmdline_user_args()
 if brace:
  cell(Slope,KEY_H)
  clock_until("brace fitted",func():return g.sim.reinforced_walls.has(Slope),14.)
 else:
  clock_until("rockfall",func():return g.sim.rubble_depth.get(Landing,0)>0,35.)
  if captures:
   await process_frame
   var target=g.hud._landslide_impact
   assert(target.is_visible_in_tree())
   input_click(target.get_global_rect().get_center())
   for i in 3:input_click(g.hud._steering.get_child(4).get_global_rect().get_center())
   g.world.render(g.sim,0.);await shot("m05-fall")
   for i in 3:input_click(g.hud._steering.get_child(5).get_global_rect().get_center())
   g.world.render(g.sim,0.)
 for c in [Vector2i(4,8),Vector2i(8,7),Vector2i(12,5),Vector2i(15,12),Vector2i(11,3),Vector2i(12,8),Vector2i(13,12)]:
  mine(c)
 clock_until("four delivered",func():return g.sim.delivered_crystals==4,75.)
 assert(not g.sim.finished and not g.hud._victory.visible)
 var c:=Vector2i(20,12)
 mine(c)
 clock_until("fifth carried",func():return g.sim.workers.any(func(w):return w.state=="hauling" and w.cargo=="crystal"),100.)
 assert(not g.sim.finished and g.sim.delivered_crystals==4)
 clock_until("fifth delivered",func():return g.sim.finished,180.)
 assert(g.hud._victory.visible and g.sim.delivered_crystals==5 and not g.sim.failed)
 var depth:int=g.sim.rubble_depth.get(Landing,0)
 assert((depth==0 and g.sim.cells[Ceiling]=="floor") if brace else (depth>=2 and g.sim.cells[Ceiling]=="rubble"))
 print("M05_SCREEN_OK brace=",brace," depth=",depth," ceiling=",g.sim.cells[Ceiling]," sim=",g.sim.elapsed_active_seconds()," report=",g.hud._result.text)
 quit()
func mine(c:Vector2i):
 clock_until("revealed "+str(c),func():return g.sim.revealed.has(c),45.)
 for i in 95:
  var p=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
  if Rect2(330,120,570,360).has_point(p):break
  if p.x<330:key(KEY_LEFT)
  elif p.x>900:key(KEY_RIGHT)
  elif p.y<120:key(KEY_UP)
  else:key(KEY_DOWN)
  g.world.render(g.sim,0.)
 cell(c,KEY_1)
 assert(c in g.sim.queued)
 clock_until("mined "+str(c),func():return c not in g.sim.queued,85.)
