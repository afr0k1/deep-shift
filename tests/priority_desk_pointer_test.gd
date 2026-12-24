extends SceneTree
const G=preload("res://game/main.tscn")
var game
func _initialize():call_deferred("run")
func click_at(pos:Vector2):
 var motion:=InputEventMouseMotion.new()
 motion.position=pos;motion.global_position=pos;root.push_input(motion,true)
 for down in [true,false]:
  var event:=InputEventMouseButton.new()
  event.position=pos;event.global_position=pos;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
  root.push_input(event,true)
func press(b:Button):
 assert(b.is_visible_in_tree() and not b.disabled)
 click_at(b.get_global_rect().get_center())
func run():
 game=G.instantiate();root.add_child(game);await process_frame
 game.completed=["m01","m02"];game.set_process(false)
 for size in [Vector2i(800,600),Vector2i(1280,720)]:
  root.size=size
  game.menu.mission_selected.emit("m03")
  for i in 4:await process_frame
  var h=game.hud
  press(h._job_disclosure)
  assert(h._jobs_open and h._job_disclosure.has_focus())
  for j in ["dig","clear","build","haul"]:
   press(h._job_rows[j][0]);assert(not game.sim.job_enabled(j) and h._job_rows[j][0].has_focus())
  if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]+"/desk-"+str(size.x)+".png")
  press(h._job_disclosure)
  assert(not h._jobs_open and "0/4" in h._job_disclosure.text and "бурение" in h._job_disclosure.tooltip_text)
  var cell=Vector2i(8,3)
  h.select_mode("dig");game.world.tile_pressed.emit(cell)
  game._process(.05)
  assert(cell in game.sim.queued and h._status.text==game.sim.DIG_PAUSED)
  for msg in ["Обвал оставил новый слой завала.","Шахтёр спасён и присоединился к команде."]:
   game.sim.message=msg
   game.sim.action_at(Vector2i(12,3) if msg.begins_with("Обвал") else Vector2i(10,1),"dig")
   game._process(.05)
   assert(game.sim.message==msg)
  # M03 does not offer manual pile collection; priorities must not grant it.
  var key:=InputEventKey.new()
  key.keycode=KEY_G;key.pressed=true
  root.push_input(key,true)
  assert(game.hud._mode!="collect")
  press(h._job_disclosure);press(h._job_reset);assert(game.sim.job_enabled("dig"))
  game.hud.menu_requested.emit();game.menu.mission_selected.emit("t01")
  var ore=Vector2i(3,3)
  game.hud.priority_requested.emit("toggle_auto_collect")
  game.hud.select_mode("dig");game.world.tile_pressed.emit(ore)
  for step in 1200:
   game.sim.advance(.05)
   if game.sim.piles.has(ore):break
  assert(game.sim.piles.has(ore))
  game.hud.render(game.sim)
  press(h._job_disclosure)
  for j in ["dig","clear","build","haul"]:press(h._job_rows[j][0])
  press(h._job_disclosure)
  root.push_input(key,true)
  assert(game.hud._mode=="collect")
  game.world.tile_pressed.emit(ore)
  for step in 1800:
   game.sim.advance(.05)
   if game.sim.workers[0].cargo=="ore":break
  assert(game.sim.workers[0].cargo=="ore" and game.sim.job_order.all(func(j):return not game.sim.job_enabled(j)))
  game.hud.menu_requested.emit()
  print("POINTER_PRIORITY_OK ",size," collapsed indicator, focus, 4 clicked toggles, G in T01 collected actual ore, G unavailable in M03; pause and urgent status")
 quit()
