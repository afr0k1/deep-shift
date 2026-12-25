extends "res://tests/campaign_field_belt_frontend_test.gd"
const TARGET:=Vector2i(6,4)
var decisions:Array=[]
func volume(value:int):
 key(KEY_ESCAPE);assert(g.pause_menu.visible)
 g.pause_menu.settings_requested.emit();assert(g.graphics_menu.visible)
 g.graphics_menu._sound_volume.value=value
 g.graphics_menu._apply.pressed.emit();assert(g.graphics.snapshot().sound_volume==value)
 g.graphics_menu.close_requested.emit();g.pause_menu.continue_requested.emit();g._process(0.)
 assert(not g.paused and not g.graphics_menu.visible)
func go():
 await setup();g.completed=["m01"];g._show_menu();await process_frame;await launch_row(2);g.set_process(false);g._process(0.)
 assert(g.current_id=="m03")
 g.world.focus_cell(TARGET,7.,-.7);g.world.render(g.sim,0.)
 assert(g._world_audio_weight(Vector3(TARGET.x,.25,TARGET.y))>.1)
 g.sim.excavation_sound.connect(func(cue,c):
  if c==TARGET:
   var found:Array=g._excavation_slot_events.filter(func(e):return not e.is_empty() and e.cue==cue and e.cell==c and e.tick==g.sim.elapsed_ticks)
   decisions.append([cue,g.sim.elapsed_ticks,found.size()])
 )
 var args:=OS.get_cmdline_user_args()
 var muted:bool="muted" in args;var offscreen:bool="offscreen" in args
 if muted:volume(0);assert(g._sound_muted)
 if offscreen:
  g.world.focus_cell(Vector2i(13,7),2.5,-.7);g.world.render(g.sim,0.)
  assert(g._world_audio_weight(Vector3(TARGET.x,.25,TARGET.y))<=.001)
 if muted or offscreen:
  clock_until("first real but inaudible rubble layer",func():return g.sim.rubble_depth.get(TARGET,0)==1,20.)
  assert(decisions.size()==1 and decisions[0][2]==0 and g._excavation_slot_events.all(func(e):return e.is_empty()))
  if muted:volume(75);assert(not g._sound_muted)
  if offscreen:g.world.focus_cell(TARGET,7.,-.7);g.world.render(g.sim,0.)
  assert(g._excavation_slot_events.all(func(e):return e.is_empty()))
 clock_until("two naturally recurring rubble layers",func():return g.sim.rubble_depth.get(TARGET,0)==2,25.)
 assert(decisions.size()==2 and decisions[0][0]=="cave_in" and decisions[1][0]=="cave_in" and decisions[0][1]!=decisions[1][1])
 assert(decisions[0][2]==(0 if muted or offscreen else 1) and decisions[1][2]==1)
 g.world.focus_cell(TARGET,3.8,-PI/2);g.world.render(g.sim,.05)
 var point:Vector2=g.world.cam.unproject_position(Vector3(TARGET.x,.05,TARGET.y))
 key(KEY_1);input_click(point)
 assert(TARGET in g.sim.queued or g.sim.workers.any(func(w):return w.target==TARGET))
 clock_until("actual two-layer physical clearing",func():return g.sim.cells[TARGET]=="floor",55.)
 assert(decisions.size()==4 and decisions[2][0]=="shovel_release" and decisions[3][0]=="shovel_release" and decisions[2][1]!=decisions[3][1] and decisions[2][2]==1 and decisions[3][2]==1)
 assert(g._excavation_slot_events.filter(func(e):return not e.is_empty()).size()==(3 if muted or offscreen else 4))
 assert(g._sound_bank.get_stream("cave_in")!=null and g._sound_bank.get_stream("shovel_release")!=null)
 print("EXCAVATION_REPEAT_LAYERS_OK two falls and two separate shovel release contacts, same physical cell ",decisions)
 quit()
