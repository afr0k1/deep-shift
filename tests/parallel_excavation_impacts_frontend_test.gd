extends "res://tests/campaign_field_belt_frontend_test.gd"
const A:=Vector2i(4,7)
const B:=Vector2i(7,6)
var events:Array=[]
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 if "read" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.current_id=="m01" and g.sim.cells[A]=="floor" and g.sim.cells[B]=="floor" and g._excavation_slot_events.all(func(e):return e.is_empty()))
  for i in 30:g._process(1./30.)
  assert(g._excavation_slot_events.all(func(e):return e.is_empty()))
  print("PARALLEL_IMPACT_COLD_OK no already played physical events replayed")
  quit();return
 await launch_row(0);g.set_process(false);g._process(0.)
 assert(g.current_id=="m01" and not g.sim.finished and g.sim.cells[A]=="crystal" and g.sim.cells[B]=="ore")
 g.hud.priority_requested.emit("toggle_auto_collect")
 if "fast" in args:
  while g.speed<2.:g.hud.time_requested.emit("faster")
  assert(g.speed==2.)
 assert(select_worker(0));g.world.ground_command.emit(Vector2i(4,6))
 clock_until("first miner actually at adjacent seam",func():return g.sim.workers[0].cell==Vector2i(4,6) and g.sim.workers[0].state=="idle",20.)
 assert(g.sim.workers[2].cell==Vector2i(7,5) and g.sim.revealed.has(A) and g.sim.revealed.has(B))
 # Both real contacts are on-screen in one unchanged view. No fabricated sound event.
 g.world.focus_cell(Vector2i(6,6),7.,-.7);g.world.render(g.sim,0.)
 var pa:=Vector3(A.x,.25,A.y);var pb:=Vector3(B.x,.25,B.y)
 assert(g._world_audio_weight(pa)>.1 and g._world_audio_weight(pb)>.1)
 var watch:=func(cue,c):
  if c in [A,B]:
   var record:Dictionary={"cue":cue,"cell":c,"tick":g.sim.elapsed_ticks,"sound_pos":g._sound.position}
   if "baseline" not in args:record["plan"]=g._excavation_slot_events.duplicate(true)
   events.append(record)
 g.sim.excavation_sound.connect(watch)
 cell(A,KEY_1);cell(B,KEY_1)
 clock_until("both real mineral faces cleaved",func():return g.sim.cells[A]=="floor" and g.sim.cells[B]=="floor",35.)
 assert(events.size()==2 and events[0].tick==events[1].tick and events[0].cue=="dig" and events[1].cue=="dig")
 print("PARALLEL_IMPACT_REAL_EVENTS ",events)
 if "baseline" in args:
  assert(events[0].sound_pos==events[1].sound_pos)
  print("PARALLEL_IMPACT_BASELINE one shared voice position for two real same-tick jobs")
  quit();return
 var records:Array=g._excavation_slot_events.filter(func(e):return not e.is_empty() and e.cell in [A,B])
 assert(records.size()==2 and records[0].cell!=records[1].cell and records[0].position!=records[1].position)
 assert(records.all(func(e):return e.cue=="dig" and e.tick==events[0].tick and e.gain<=e.base_gain-2.9))
 assert(g._excavation_voices.size()==4 and g._excavation_voices[0].position!=g._excavation_voices[1].position)
 assert(g._excavation_voices[0].volume_db<0. and g._excavation_voices[1].volume_db<0.)
 # The planner has distinct existing recorded assets but does not claim PCM in headless mode.
 assert(g._sound_bank.get_stream("dig")!=null)
 key(KEY_F5);assert(not Save.read_slot().is_empty())
 key(KEY_ESCAPE);g._process(0.);assert(g.pause_menu.visible and g._excavation_slot_events.all(func(e):return e.is_empty()))
 for i in 12:g._process(0.)
 assert(events.size()==2 and g._excavation_slot_events.all(func(e):return e.is_empty()))
 print("PARALLEL_IMPACT_PLAN_OK same actual tick two spatial one-shots, gain sharing, four slot cap; pause clears; no PCM claim")
 quit()
