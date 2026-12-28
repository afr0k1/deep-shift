extends "support/screen_player.gd"
func go():
 root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
 g=Game.instantiate();root.add_child(g);await process_frame
 assert(Campaign.entry("m20",g.completed).unlocked)
 await launch_row(19,true)
 assert(g.current_id=="m20" and g.world.view_mode=="top")
 g.set_process(false);g._process(.01)
 assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
 print("START camera ",g.world.cam.global_position," worker ",g.sim.workers[0].cell," goal ",g.sim.hq_cell)
 await shot("01-start")
 if not select_worker(true):return
 var button=g.hud._parking_action;assert(button.is_visible_in_tree() and not button.disabled)
 input_click(button.get_global_rect().get_center());assert(g.sim.workers[0].vehicle=="")
 for c in [Vector2i(7,14),Vector2i(14,4),Vector2i(21,14)]:
  cell(c,KEY_1);clock_until("breach "+str(c),func():return g.sim.cells[c] in ["floor","rubble"],65.)
 await shot("02-survey")
 if not select_worker(false):return
 var dest:=Vector2i(22,16);var pt:=screen_cell(dest)
 assert(pt.is_finite())
 for d in [true,false]:
  var e:=InputEventMouseButton.new();e.position=pt;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=d;root.push_input(e,true)
 clock_until("survey southern gap",func():return g.sim.revealed.has(Vector2i(23,17)),30.)
 cell(Vector2i(23,17),KEY_1)
 clock_until("HQ reached",func():return g.sim.finished and g.sim.recovered_hq,60.)
 if "report" in OS.get_cmdline_user_args() or "report-before" in OS.get_cmdline_user_args():await preload("res://tests/support/expedition_story_checks.gd").show(self,g,"foot")
 await shot("03-hq")
 print("M20_SCREEN_OK air=",g.sim.oxygen_remaining," t=",frame/30.)
 g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame;quit()
func select_worker(rig:bool)->bool:
 var idx=0;var pos=g.world.miners[idx].global_position
 for orbit_try in 8:
  for y in [.42,.7,1.,.2,0.]:
   for dx in [0.,-.23,.23]:
    var p=g.world.cam.unproject_position(pos+Vector3(dx,y,0.))
    if not Rect2(Vector2(5,5),Vector2(root.size)-Vector2(10,10)).has_point(p):continue
    var tile=g.world._pick(p)
    var found=g.world._pick_vehicle(p,g.world._pick_distance_sq,tile) if rig else g.world._pick_miner(p,g.world._pick_distance_sq)
    if found!=idx:continue
    input_click(p)
    if (g._selected_vehicle if rig else g._selected_miner)==idx:return true
  key(KEY_Q);g.world.render(g.sim,0.)
 push_error("No screen click on "+str(pos)+" projected "+str(g.world.cam.unproject_position(pos)));quit(1);return false
