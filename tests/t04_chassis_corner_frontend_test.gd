extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
var g
func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func ticks(n):
 for i in n:
  g.sim.advance(.05)
  if i%6==0:g._update_fog()
func _initialize():call_deferred('_test')
func _test():
 var fps:=60 if OS.get_cmdline_user_args().is_empty() else int(OS.get_cmdline_user_args()[0]);var dt:=1./fps
 root.size=Vector2i(1280,720)
 g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false);g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit('t04')
 for r in [['road',Vector2i(1,3)],['power_station',Vector2i(1,2)],['teleport_pad',Vector2i(1,1)],['support_station',Vector2i(2,1)]]:act(r[0],r[1]);
 act('dig',Vector2i(2,1));g.hud._transport_action.pressed.emit();ticks(130);act('vehicle_truck',Vector2i(1,1));ticks(140)
 var k=g.sim.workers.find_custom(func(w):return w.vehicle=='small_truck');assert(k>=0)
 g.hud.priority_requested.emit('prioritize_haul');for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:act('dig',c)
 ticks(210);g._process(0.0);g.hud.priority_requested.emit('toggle_auto_collect')

 var prev:=0.;var peak:=0.;var peak90:=0.;var first_frame:=-1;var aligned:=-1;var snapshots:=0
 var reading:=false;var was_paused:=false
 var capture_dir:="" if OS.get_cmdline_user_args().size()<2 else OS.get_cmdline_user_args()[1]
 var duration:=ceili(10.2*fps)
 for i in duration:
  g._process(dt);var rig:Node3D=g.world.fleets[k];var forward:=rig.global_basis.z.normalized()
  var yaw:=atan2(forward.x,forward.z);var worker:Dictionary=g.sim.workers[k];var pos:=rig.global_position
  var dy:=rad_to_deg(absf(angle_difference(prev,yaw)));var local_deg:=rad_to_deg(absf(rig.rotation.y))
  if i>0 and rig.is_visible_in_tree():peak=maxf(dy,peak)
  if first_frame<0 and worker.cell==Vector2i(9,1) and pos.z>1.015:
   first_frame=i;reading=true;peak90=dy
  if reading and aligned<0 and local_deg<.1:aligned=i
  if first_frame>=0 and i in [first_frame,first_frame+roundi(fps*.25),first_frame+roundi(fps*.56)]:
   print("TURN_SAMPLE fps=",fps," frame=",i," yaw=",snappedf(rad_to_deg(yaw),.001), " remaining=",snappedf(local_deg,.001)," cargo=",worker.cargo_units)
   if not capture_dir.is_empty() and DisplayServer.get_name()!="headless":
    var center:=Vector3(9,.2,1.36);g.world.cam.fov=39.;g.world.cam.position=center+Vector3(1.48,2.1,2.68);g.world.cam.look_at(center)
    g.world.refresh_cutaway();await process_frame;await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(capture_dir+"/s"+str(snapshots)+".png");snapshots+=1
  if first_frame>=0 and not was_paused and i==first_frame+roundi(fps*.10):
   g.hud.time_requested.emit("pause");var chassis:=rig.global_basis;var store:Variant=worker.cargo_units.duplicate()
   for _f in 4:g._process(dt)
   assert(rig.global_basis.is_equal_approx(chassis) and worker.cargo_units==store)
   g.hud.time_requested.emit("pause");was_paused=true
  prev=yaw
 assert(first_frame>=0 and aligned>first_frame and was_paused)
 print("T04_CORNER_DYNAMICS ",fps,"fps; first visible corner frame=",first_frame," first step deg=",peak90, " peak all=",peak, " settle sec=",float(aligned-first_frame)/fps)
 assert(peak*fps<162.0 and peak90*fps>145., "render step exceeded angular cap, or no real moving corner")
 assert((aligned-first_frame)*dt>.46 and (aligned-first_frame)*dt<.59)
 print("T04_VISIBLE_CHASSIS_OK simulation route, real rig basis, pause; build=",Engine.get_version_info().string)
 quit()
