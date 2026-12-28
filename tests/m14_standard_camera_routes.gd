extends "support/screen_player.gd"
const RALLY := Vector2i(7,7)
func go():
 root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().size()>0 and OS.get_cmdline_user_args()[-1].begins_with("/");g=Game.instantiate();root.add_child(g);await process_frame
 assert(Campaign.entry("m14",g.completed).unlocked)
 var returned:bool="--after-voluntary" in OS.get_cmdline_user_args()
 if returned:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
  g.set_process(false);g._process(0.)
  assert(g.sim.active_worker_count()==4 and g.sim.workers[4].state=="evacuated" and is_equal_approx(g.sim.oxygen_rate(),-.8))
 else:await launch_row(13)
 g.set_process(false);g._process(0.)
 assert(g.current_id=="m14" and g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
 var late := "--late" in OS.get_cmdline_user_args()
 if late:
  clock_until("lava closes west exit",func():return g.sim.cells[Vector2i(2,10)]=="lava",30.)
 else:
  assert(drag_active_group(4 if returned else 5),"a surveyed view must expose all active workers to the real selection box")
  if returned:assert(4 not in g.world.crew_box_indices)
  var p:=screen_cell(RALLY);assert(p.is_finite())
  btn(MOUSE_BUTTON_RIGHT,p,true);btn(MOUSE_BUTTON_RIGHT,p,false)
  clock_until("active crew physically safe",func():return g.sim.workers.all(func(w):return w.state=="evacuated" or w.cell==RALLY),30.)
 await shot("01-late-breach" if late else "01-safe-team")
 var gates := [Vector2i(4,12),Vector2i(10,13),Vector2i(19,13)] if late else [Vector2i(10,7),Vector2i(19,6)]
 for c in gates:
  assert(g.sim.revealed.has(c))
  point(c);clock_until("gate "+str(c),func():return g.sim.cells[c] in ["floor","rubble"],35.)
 assert(g.sim.revealed.has(g.sim.base) and not g.sim.finished and g.sim.crystals==0)
 # Pick only surveyed crystal walls, working east-to-west from the HQ.
 var cs:Array=[]
 for c in g.sim.revealed:
  if g.sim.cells[c]=="crystal":cs.append(c)
 cs.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
 for c in cs:
  if not g.sim.queued.has(c):point(c)
 clock_until("20 stored",func():return g.sim.finished and g.sim.crystals==20,190.)
 await shot("02-finish")
 if returned:
  assert(g.sim.active_worker_count()==4 and g.sim.workers[4].state=="evacuated" and not g.world.miners[4].visible)
  print("M14_VOLUNTARY_20_OK four active, genuine gate route and 20 in stock, late=",late)
 print("M14_SCREEN_ROUTES_OK late=",late," seconds=",frame/30.," air=",g.sim.oxygen_remaining)
 g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame;quit()
func drag_active_group(needed:int)->bool:
 # Cold overview angles differ. Select only geometrically visible workers;
 # if rock or one body hides another, use ordinary player rotation, not
 # selection signals or a fabricated roster.
 for orbit in 12:
  var box:=Rect2(g.world.cam.unproject_position(g.world.miners[0].position+Vector3.UP*.3),Vector2.ZERO)
  for m in g.world.miners:
   if m.is_visible_in_tree():box=box.expand(g.world.cam.unproject_position(m.position+Vector3.UP*.3))
  var start:=box.position-Vector2(12,12);var end:=box.end+Vector2(12,12)
  if root.get_visible_rect().encloses(Rect2(start,end-start)) and not g.world._is_crew_pointer_blocked(start) and not g.world._is_crew_pointer_blocked(end):
   btn(MOUSE_BUTTON_LEFT,start,true)
   var drag:=InputEventMouseMotion.new();drag.position=end;drag.global_position=end;drag.relative=end-start;drag.button_mask=MOUSE_BUTTON_MASK_LEFT;root.push_input(drag,true)
   btn(MOUSE_BUTTON_LEFT,end,false)
   print("M14_SCREEN_GROUP ",g.world.crew_box_indices," view=",orbit)
   if g.world.crew_box_indices.size()==needed:return true
  key(KEY_Q);g.world.render(g.sim,0.)
 return false
func btn(code,pos,down):
 var e:=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=code;e.pressed=down;root.push_input(e,true)
func point(c:Vector2i):
 # Pan with the normal keyboard, not by jumping the camera to a tile.
 for i in 95:
  var p=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
  if Rect2(330,120,570,360).has_point(p):break
  if p.x<330:key(KEY_LEFT)
  elif p.x>900:key(KEY_RIGHT)
  elif p.y<120:key(KEY_UP)
  else:key(KEY_DOWN)
  g.world.render(g.sim,0.)
 cell(c,KEY_1)
