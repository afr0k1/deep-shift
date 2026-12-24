extends SceneTree
const G=preload('res://game/main.tscn')
const C=preload('res://missions/campaign.gd')
var g
func _initialize():call_deferred('_test')
func dig(c):g.hud.select_mode('dig');g.world.tile_pressed.emit(c)
func move(i,c):
 g.hud.select_mode('dig');g.world.miner_pressed.emit(i);g.world.ground_command.emit(c)
 for t in 2000:
  g._process(1./60.)
  if g.sim.workers[i].cell==c and g.sim.workers[i].state=='idle':return
 assert(false,str(c))
func _test():
 g=G.instantiate();root.add_child(g);await process_frame;g.set_process(false);g.completed=C.PLAYABLE.keys();g.menu.mission_selected.emit('m03')
 move(0,Vector2i(8,4));move(1,Vector2i(12,4));move(2,Vector2i(10,2))
 for c in [Vector2i(8,3),Vector2i(12,3),Vector2i(10,1)]:dig(c)
 for t in 2000:
  g._process(1./60.)
  if g.sim.workers.all(func(w):return w.state=='hauling'):break
 assert(g.sim.workers.all(func(w): return w.state=='hauling' and w.cargo=='crystal'))
 var h=g.hud
 assert(not h._jobs_open)
 h._job_disclosure.pressed.emit()
 var rows=h._job_rows
 assert(rows.dig[1].disabled and rows.haul[2].disabled)
 rows.haul[1].pressed.emit()
 assert(g.sim.job_order==["dig","clear","haul","build"])
 rows.haul[1].pressed.emit()
 assert(g.sim.job_order==["dig","haul","clear","build"])
 rows.haul[2].pressed.emit()
 assert(g.sim.job_order==["dig","clear","haul","build"])
 for id in ["haul","dig","clear","build"]:rows[id][0].pressed.emit()
 assert(g.sim.job_order.all(func(id):return not g.sim.job_enabled(id)))
 assert(g.sim.workers.all(func(w):return w.state=="hauling" and w.cargo=="crystal"))
 dig(Vector2i(11,5))
 for f in 5000:
  g._process(1./60.)
  if g.sim.delivered_crystals==3:break
 assert(g.sim.delivered_crystals==3 and g.sim.queued.has(Vector2i(11,5)))
 g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
 assert(g.sim.job_order==["dig","clear","haul","build"] and g.sim.job_order.all(func(id):return not g.sim.job_enabled(id)))
 h._job_disclosure.pressed.emit()
 rows.dig[0].pressed.emit()
 for f in 4000:
  g._process(1./60.)
  if g.sim.workers.any(func(w):return w.state=="digging" and w.target==Vector2i(11,5)):break
 assert(g.sim.workers.any(func(w):return w.state=="digging" and w.target==Vector2i(11,5)))
 rows.dig[0].pressed.emit()
 assert(g.sim.workers.any(func(w):return w.state=="digging" and w.target==Vector2i(11,5)))
 h._job_reset.pressed.emit()
 assert(g.sim.job_order==["dig","clear","build","haul"] and g.sim.job_order.all(func(id):return g.sim.job_enabled(id)))
 print("PRIORITY_DESK_M03_OK: 3 live deliveries, one waiting dig, saved/restored all paused, resumed and reset")
 quit()
