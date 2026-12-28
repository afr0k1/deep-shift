extends "res://tests/campaign_field_belt_frontend_test.gd"
const SNAP:="user://manual_viewpoint_qa.bin"
const WALL:=Vector2i(10,7)
func point()->Vector2:
 var aim:Vector3=g.world.center+g.world.pan
 return Vector2(aim.x,aim.z)
func wheel():
 for down in [true,false]:
  var e:=InputEventMouseButton.new();e.position=Vector2(490,300);e.button_index=MOUSE_BUTTON_WHEEL_UP;e.pressed=down;root.push_input(e,true)
func drag():
 var p:=Vector2(435,305);var shift:=Vector2(88,47)
 var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_MIDDLE;e.pressed=true;root.push_input(e,true)
 var m:=InputEventMouseMotion.new();m.position=p+shift;m.global_position=p+shift;m.relative=shift;m.button_mask=MOUSE_BUTTON_MASK_MIDDLE;root.push_input(m,true)
 e.position=p+shift;e.global_position=e.position;e.pressed=false;root.push_input(e,true)
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 var old:bool="old" in args
 if "write" in args:
  await launch_row(12,true);g.set_process(false);g._process(0.)
  assert(g.current_id=="m13" and g.world.view_mode=="top" and g.sim.workers.size()==5)
  key(KEY_F5);assert(not Save.read_slot().has("manual_focus"))
  cell(WALL,KEY_1)
  clock_until("live west team drilling the real central gate",func():return g.sim.workers.any(func(w):return w.state=="digging" and w.target==WALL and w.progress>.18),20.)
  var initial:Vector2=point();var tick:int=g.sim.elapsed_ticks;var fog:int=g.sim.revealed.size()
  for i in 4:key(KEY_RIGHT)
  drag()
  if "pan-only" not in args:wheel();key(KEY_Q)
  g.world.render(g.sim,0.)
  assert(point().distance_to(initial)>1. and g.world.manual_top_zoom()>0. and is_finite(g.world.manual_top_orbit()))
  assert(g.sim.elapsed_ticks==tick and g.sim.revealed.size()==fog and g.sim.cells[WALL]=="wall")
  var ix:int=g.sim.workers.find_custom(func(w):return w.state=="digging" and w.target==WALL)
  var data:Dictionary={"pixel":g.world.cam.unproject_position(Vector3(WALL.x,.5,WALL.y)),"aim":point(),"extent":g.world.focus_cells,"zoom":g.world.zoom,"orbit":g.world.orbit,"progress":g.sim.workers[ix].progress,"fog":fog,"tick":tick,"stock":[g.sim.ore,g.sim.crystals],"index":ix}
  key(KEY_F5);var slot:=Save.read_slot()
  assert(slot.mission_id=="m13" and slot.has("manual_focus")!=old)
  if not old:
   for wrong in ["nan","edge","height","span","zero","shape","yaw","zoom"]:
    var bad:=slot.duplicate(true)
    match wrong:
     "nan":bad.manual_focus.at=Vector3(NAN,0.,0.)
     "edge":bad.manual_focus.at=Vector3(slot.state.width,0.,3.)
     "height":bad.manual_focus.at=Vector3(3.,900.,3.)
     "span":bad.manual_focus.extent=Vector2(4.,10000.)
     "zero":bad.manual_focus.extent=Vector2.ZERO
     "shape":bad.manual_focus.other=true
     "yaw":bad.erase("manual_orbit")
     "zoom":bad.erase("manual_zoom")
    assert(Save._prepare(bad).is_empty(),wrong)
   print("MANUAL_FOCUS_REJECTED_8")
  var f:=FileAccess.open(SNAP,FileAccess.WRITE);f.store_var(data);f.close()
  print("MANUAL_FOCUS_SAVED old=",old," aim=",point()," extent=",g.world.focus_cells," zoom=",g.world.zoom," orbit=",g.world.orbit)
  quit();return
 var file:=FileAccess.open(SNAP,FileAccess.READ);var data:Dictionary=file.get_var();file.close()
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
 g.set_process(false);g._process(0.)
 assert(g.current_id=="m13" and g.world.view_mode=="top" and g.sim.elapsed_ticks==data.tick and g.sim.revealed.size()==data.fog)
 assert([g.sim.ore,g.sim.crystals]==data.stock and is_equal_approx(g.sim.workers[data.index].progress,data.progress))
 assert(is_equal_approx(g.world.zoom,data.zoom) and is_equal_approx(g.world.orbit,data.orbit))
 if old:assert(point().distance_to(data.aim)>1.0)
 else:
  assert(point().is_equal_approx(data.aim) and g.world.focus_cells.is_equal_approx(data.extent) and not g.world._auto_frame)
  if data.has("pixel"):assert(g.world.cam.unproject_position(Vector3(WALL.x,.5,WALL.y)).distance_to(data.pixel)<.05)
  if "resize" in args:
   var before:int=g.sim.elapsed_ticks;var fog:int=g.sim.revealed.size()
   for sz in [Vector2i(800,480),Vector2i(1920,1080),Vector2i(1280,720)]:
    root.size=sz;await process_frame;await process_frame;g._process(0.)
    assert(g.world.manual_top_focus().at.is_equal_approx(g.world.center+g.world.pan) and point().is_equal_approx(data.aim))
   assert(before==g.sim.elapsed_ticks and fog==g.sim.revealed.size())
  if "reset" in args:
   var m:=InputEventMouseButton.new();m.position=Vector2(520,305);m.global_position=m.position;m.button_index=MOUSE_BUTTON_MIDDLE;m.double_click=true;m.pressed=true;root.push_input(m,true)
   m.pressed=false;root.push_input(m,true)
   assert(g.world._auto_frame and g.world.manual_top_focus().is_empty())
   key(KEY_F5);assert(not Save.read_slot().has("manual_focus") and not Save.read_slot().has("manual_zoom"))
   print("MANUAL_FOCUS_RESET_OK reset returns to automatic and removes manual slot")
 clock_until("same worker completes real gate after Continue",func():return g.sim.cells[WALL]=="floor",15.)
 print("MANUAL_FOCUS_COLD_OK old=",old," restored=",point()," target=",data.aim," distance=",point().distance_to(data.aim)," target_open=true")
 quit()
