extends SceneTree
var g
func key(k:int):
 for d in [true,false]:
  var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=d;root.push_input(e,true)
 await process_frame
 var f=root.gui_get_focus_owner();print(OS.get_keycode_string(k)," → ",f.text if f is Button else str(f))
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(800,480)
 g=preload("res://game/main.tscn").instantiate();root.add_child(g);await process_frame
 await key(KEY_ENTER) # Home opens the mission briefing, not the field.
 assert(g.menu.visible)
 await key(KEY_RIGHT);await key(KEY_ENTER)
 assert(g.world.visible)
 await key(KEY_SPACE)
 assert(g.paused)
 var h=g.hud
 var time=g.sim.elapsed_ticks
 await key(KEY_F6)
 assert(h.keyboard_desk_open() and h._job_rows.dig[0].has_focus())
 await key(KEY_DOWN);await key(KEY_DOWN);await key(KEY_DOWN)
 assert(h._job_rows.haul[0].has_focus())
 await key(KEY_ENTER)
 assert(not g.sim.job_enabled("haul"))
 await key(KEY_RIGHT);await key(KEY_RIGHT)
 assert(h._job_rows.haul[1].has_focus())
 await key(KEY_ENTER)
 assert(g.sim.job_order==["dig","clear","haul","build"])
 await key(KEY_DOWN);await key(KEY_DOWN)
 assert(h._job_reset.has_focus() and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(h._job_reset.get_global_rect()))
 await key(KEY_ENTER)
 assert(g.sim.job_order==["dig","clear","build","haul"] and g.sim.job_enabled("haul"))
 await key(KEY_ESCAPE)
 assert(g.paused and not h._jobs_open and root.gui_get_focus_owner()==null and g.sim.elapsed_ticks==time)
 await key(KEY_ESCAPE)
 assert(g.pause_menu.visible and g.pause_menu._resume.has_focus())
 await key(KEY_DOWN);assert(g.pause_menu._save.has_focus())
 await key(KEY_ESCAPE);assert(g.paused and root.gui_get_focus_owner()==null)
 await key(KEY_SPACE);assert(not g.paused)
 print("KEYBOARD_800_OK main menu Enter, Space, F6, rank/enable/reset, bottom visible, Esc focus, modal Save navigation, resume")
 g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame;quit()
