extends SceneTree
const Game=preload("res://game/main.tscn")
const Save=preload("res://game/mission_save.gd")
func _initialize():call_deferred("run")
func run():
 var slot=Save.read_slot()
 var g=Game.instantiate();root.add_child(g);await process_frame
 assert(g.menu.visible)
 var f=root.gui_get_focus_owner()
 if slot.is_empty():
  assert(f!=g.menu._continue_button and g.menu._continue_button.disabled)
 else:
  assert(f==g.menu._continue_button and not f.disabled,"a valid cold-start slot is the primary keyboard action")
 for d in [true,false]:
  var e:=InputEventKey.new();e.keycode=KEY_ENTER;e.physical_keycode=KEY_ENTER;e.pressed=d;root.push_input(e,true)
 assert(g.world.visible)
 if not slot.is_empty():
  assert(g.current_id==slot.mission_id and g.sim.elapsed_ticks==slot.state.elapsed_ticks and g.sim.stock_slug==slot.state.stock_slug and g.sim.crystals==slot.state.crystals)
 else:assert(g.current_id=="m01")
 print("COLD_HOME_ENTER_OK ",g.current_id," ticks=",g.sim.elapsed_ticks," stock=",g.sim.crystals)
 quit()
