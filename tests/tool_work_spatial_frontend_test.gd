extends "res://tests/m24_parallel_engineer_frontend_test.gd"
func active_repairs()->Array:
 var result:Array=[]
 for n in g.sim.workers.size():
  var w:Dictionary=g.sim.workers[n]
  if w.state=="repairing" and w.path.is_empty() and float(w.progress)>0. and int(g.sim.structures.get(w.target,{}).get("integrity",100))<100:
   var point:=Vector3(w.target.x,.42,w.target.y)
   var weight:float=g._world_audio_weight(point)
   if g.world.cam.is_position_in_frustum(point) and weight>.001:result.append({"worker":n,"target":w.target,"position":g.world.cam.unproject_position(point),"weight":weight})
 return result
func go():
 await setup()
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
 var args:=OS.get_cmdline_user_args()
 assert(g.current_id=="m24" and fetching()==2 and count_engineers()==2 and g.sim.pending_repairs()==[PLANT,SECOND])
 # Both naturally damaged structures lie in the same camera. No sound event
 # or worker state is fabricated; actual repair contacts drive the planner.
 g.world.focus_cell(Vector2i(3,6),7.,.85);g.world.render(g.sim,0.)
 var baseline:bool="baseline" in args
 var seen:=false;var previous:Dictionary={};var froze:=false;var dual_frames:=0;var continuous_dual:=0
 for tick in 2200:
  g._process(1./30.)
  g._sync_active_work_foley(1./30.)
  var contacts:=active_repairs()
  if contacts.size()!=2:continuous_dual=0
  if contacts.size()==2:
   dual_frames+=1;continuous_dual+=1
   var a:Dictionary=contacts[0];var b:Dictionary=contacts[1]
   assert(a.target!=b.target and absf(a.position.x-b.position.x)>25.)
   if baseline:
    if dual_frames<6:continue
    var voice:AudioStreamPlayer2D=g._extra_machine_players["repair_ratchet_loop"]
    var expected:Vector2=(a.position*a.weight+b.position*b.weight)/(a.weight+b.weight)
    assert(g._machine_levels.get("repair_ratchet_loop",0.)>.01 and voice.position.distance_to(expected)<12.)
    print("TOOL_WORK_REAL_BASELINE two actual targets=",[a.target,b.target]," screen=",[a.position,b.position]," shared centroid=",voice.position," level=",g._machine_levels["repair_ratchet_loop"])
    quit();return
   var slots:Array=g._tool_loop_slots["repair_ratchet_loop"]
   var found:Array=[]
   for rec in contacts:
    var index:int=slots.find_custom(func(slot):return slot.worker==rec.worker and slot.target==rec.target and slot.level>.001)
    if index<0:continue
    var slot:Dictionary=slots[index]
    if previous.has(rec.worker):assert(previous[rec.worker]==index,"still working source must retain its voice")
    previous[rec.worker]=index
    assert(slot.voice.position.distance_to(rec.position)<12.)
    assert(slot.voice.stream==g._sound_bank.get_stream("repair_ratchet_loop"))
    found.append(slot)
   if found.size()==2:
    assert(found[0].voice!=found[1].voice and found[0].voice.position.distance_to(found[1].voice.position)>25.)
    var sum:float=slots.reduce(func(total,slot):return total+float(slot.level),0.0)
    var weight:float=a.weight+b.weight
    var expected_budget:=minf(.86,.74*sqrt(weight))/maxf(1.,sqrt(weight))
    assert(is_equal_approx(sum,float(g._machine_levels["repair_ratchet_loop"])) and sum<=.86+.001 and (continuous_dual<6 or absf(sum-expected_budget)<.16),"mix sum=%s budget=%s continuous=%s total=%s"%[sum,expected_budget,continuous_dual,dual_frames])
    if not seen:print("TOOL_WORK_REAL_DUAL distinct actual repair positions ",found.map(func(slot):return slot.voice.position)," aggregate=",sum," cap=",expected_budget)
    seen=true
    if not froze and dual_frames>=9:
     var elapsed:int=g.sim.elapsed_ticks
     key(KEY_ESCAPE);g._process(0.)
     assert(g.pause_menu.visible and g.sim.elapsed_ticks==elapsed and slots.all(func(slot):return slot.level==0. and slot.worker<0))
     previous.clear();key(KEY_ESCAPE);g._process(0.);assert(not g.pause_menu.visible);froze=true;continuous_dual=0
  if g.sim.structures[PLANT].get("integrity",100)==100 and g.sim.structures[SECOND].get("integrity",100)==100:break
 assert(not baseline and seen and froze and dual_frames>=10 and g.sim.structures[PLANT].get("integrity",100)==100 and g.sim.structures[SECOND].get("integrity",100)==100)
 for i in 12:g._sync_active_work_foley(.05)
 assert(g._tool_loop_slots["repair_ratchet_loop"].all(func(slot):return slot.level==0. and slot.worker<0))
 assert(g.sim.pending_repairs().is_empty() and count_engineers()==2)
 print("TOOL_WORK_REAL_DUAL_OK frames=",dual_frames," both physical repairs complete; pause/stops clear slots, no new audio samples or PCM claim")
 quit()
