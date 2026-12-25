extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
var resumed:=false
# Requires a legitimately earned M23 unlock in the campaign profile. Do not seed
# unlocks, terrain or resources here: this drives ordinary keyboard and mouse.
var starting_marks:=0
func signature()->Array:
 return [g.sim.crystals,g.sim.delivered_crystals,g.sim.elapsed_ticks,g.sim.monsters.duplicate(true),g.sim.workers.duplicate(true),g.sim.piles.duplicate(true)]
func go():
 root.size=Vector2i(1280,720)
 g=Game.instantiate();root.add_child(g);await process_frame
 assert(Campaign.entry("m25",g.completed).unlocked);await launch_row(24)
 assert(g.current_id=="m25" and g.world.view_mode=="top");g.set_process(false);g._process(0.)
 assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
 starting_marks=g.completed.count("m25")
 if "--first" in OS.get_cmdline_user_args():assert(starting_marks==0,"Use legitimately earned, not-yet-played M25 progress.")
 var saw49:=false
 for c in [Vector2i(11,14),Vector2i(23,14)]:
  point(c);clock_until("gate "+str(c),func():return g.sim.cells[c] in ["floor","rubble"],50.)
 for wave in 140:
  if g.sim.finished or g.sim.failed:break
  var choices:Array=[]
  for c in g.sim.revealed:
   if g.sim.cells[c]=="crystal" and c not in g.sim.queued and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
  choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
  for c in choices.slice(0,maxi(0,8-g.sim.queued.size())):point(c)
  for step in 150:
   if g.sim.finished or g.sim.failed:break
   g._process(1./30.);frame+=1
   if g.sim.crystals==49:
    assert(not g.sim.finished and not g.hud._victory.visible)
    saw49=true
   if not resumed and g.sim.crystals>=21:
    var snapshot:=signature()
    key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame;await process_frame
    input_click(g.pause_menu._save.get_global_rect().get_center())
    print("SAVE actual ",g.pause_menu._status.text," file=",FileAccess.file_exists(Save.SLOT))
    assert(Save.read_slot().get("state",{}).get("crystals",-1)==snapshot[0])
    for b in g.pause_menu._buttons:
     if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
    await process_frame
    assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
    assert(g.world.visible and g.current_id=="m25" and signature()==snapshot)
    resumed=true
 assert(resumed and saw49 and g.sim.finished and not g.sim.failed and g.sim.crystals==50)
 assert(g.hud._victory.visible and g.hud._finale_epilogue.visible and "m25" in g.completed)
 var frozen=signature()
 for i in 200:g._process(1./30.)
 assert(frozen==signature())
 captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty() and OS.get_cmdline_user_args()[-1].is_absolute_path();await shot("finale")
 if "--campaign-only" in OS.get_cmdline_user_args():
  # No replay, device-volume manipulation or direct cutscene seeking in the continuous route.
  input_click(g.hud._report_scene.get_global_rect().get_center());await process_frame
  assert(is_instance_valid(g.hud._homecoming));await shot("continuous-homecoming")
  while is_instance_valid(g.hud._homecoming):await process_frame
  assert(g.hud._victory.visible and g.completed.count("m25")==1)
  print("M25_CONTINUOUS_FINALE_OK");quit();return
 for size in [Vector2i(1280,720),Vector2i(800,480)]:
  root.size=size
  await process_frame;await process_frame
  var b=g.hud._report_scene
  assert(b.is_visible_in_tree() and root.get_visible_rect().encloses(b.get_global_rect()))
  input_click(b.get_global_rect().get_center());await process_frame
  var epi=g.hud._homecoming
  assert(epi.get_global_rect().size.is_equal_approx(Vector2(root.size)))
  assert(root.disable_3d and not epi.stage.get_viewport().disable_3d)
  assert(epi and epi.crew.size()==3 and epi.skip.has_focus() and epi.stage.get_world_3d()!=g.world.get_world_3d())
  assert(epi.stage.get_viewport().msaa_3d==root.msaa_3d and is_equal_approx(epi.stage.get_viewport().scaling_3d_scale,root.scaling_3d_scale))
  var sfx_bus=AudioServer.get_bus_index("Mine SFX");assert(sfx_bus>=0)
  var muted=AudioServer.is_bus_mute(sfx_bus)
  if size.x==800:AudioServer.set_bus_mute(sfx_bus,true) # Isolated mixer guard; never alters campaign or saved settings.
  epi.set_process(false)
  var start:Vector3=epi.crew[0].position
  epi._advance_to(2.5);assert(epi.crew[0].position.distance_to(start)>.6)
  epi._advance_to(5.);assert(epi.socket_light.light_energy>.5 and epi.caption.text.contains("домой"))
  if DisplayServer.get_name()!="headless":assert(epi.socket_foley.playing==(size.x!=800 and not muted))
  AudioServer.set_bus_mute(sfx_bus,muted)
  await shot("homecoming-"+str(size.x))
  if size.x==800:input_click(epi.skip.get_global_rect().get_center())
  else:key(KEY_ESCAPE)
  await process_frame
  assert(not root.disable_3d and not is_instance_valid(g.hud._homecoming) and g.hud._victory.visible and b.has_focus() and signature()==frozen)
  input_click(b.get_global_rect().get_center());await process_frame
  g.hud._homecoming._advance_to(8.1);await process_frame
  assert(not root.disable_3d and not is_instance_valid(g.hud._homecoming) and g.hud._victory.visible and signature()==frozen)
 if "--realtime" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  root.size=Vector2i(1280,720);await process_frame
  input_click(g.hud._report_scene.get_global_rect().get_center());await process_frame
  var film=g.hud._homecoming;assert(is_instance_valid(film))
  var sfx:int=AudioServer.get_bus_index("Mine SFX")
  var rec:=AudioEffectRecord.new();AudioServer.add_bus_effect(sfx,rec);rec.set_recording_active(true)
  var tails=[0];film.socket_foley.finished.connect(func():tails[0]+=1)
  var opened:=Time.get_ticks_msec();var nframes:=0;var photo:=false
  while is_instance_valid(g.hud._homecoming) and Time.get_ticks_msec()-opened<85000:
   await process_frame;nframes+=1
   if not photo and is_instance_valid(g.hud._homecoming) and film.elapsed>5.1:
    photo=true;await shot("homecoming-live-native")
  rec.set_recording_active(false);var wave=rec.get_recording();assert(wave!=null)
  if captures: assert(wave.save_to_wav(OS.get_cmdline_user_args()[-1]+"/homecoming-native-mix.wav")==OK)
  AudioServer.remove_bus_effect(sfx,AudioServer.get_bus_effect_count(sfx)-1)
  assert(Time.get_ticks_msec()-opened<12500 and photo and nframes>3 and tails[0]==1 and not is_instance_valid(g.hud._homecoming))
  assert(g.hud._victory.visible and g.hud._report_scene.has_focus() and frozen==signature())
  print("NATIVE_HOMECOMING_REALTIME frames=",nframes," elapsed wall ms=",Time.get_ticks_msec()-opened," SFX complete count=",tails[0]," record=",wave.get_length())
 print("M25_SCREEN_FINAL seconds=",frame/30.," stock=",g.sim.crystals," delivered=",g.sim.delivered_crystals," report=",g.hud._result.text)
 await process_frame;input_click(g.hud._report_replay.get_global_rect().get_center());await process_frame
 assert(g.current_id=="m25" and not g.sim.finished and not g.hud._victory.visible and "m25" in g.completed)
 assert(g.completed.count("m25")==1 and starting_marks<=1)
 print("M25_REPLAY_FROM_RESULT_OK initially_marked=",starting_marks," final_marks=",g.completed.count("m25"))
 g._show_menu();g.queue_free();await process_frame;await process_frame;quit()
func point(c:Vector2i):
 for i in 95:
  var p=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
  if Rect2(330,120,570,360).has_point(p):break
  if p.x<330:key(KEY_LEFT)
  elif p.x>900:key(KEY_RIGHT)
  elif p.y<120:key(KEY_UP)
  else:key(KEY_DOWN)
  g.world.render(g.sim,0.)
 for rotation in 12:
  if screen_cell(c).is_finite():break
  key(KEY_Q);g.world.render(g.sim,0.)
 if screen_cell(c).is_finite():cell(c,KEY_1)
 else: print("OCCLUDED this pass ",c)
