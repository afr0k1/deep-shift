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
 var priorities:Array=g.sim.job_order.duplicate()
 dig(Vector2i(11,5));var began=false
 for t in 2800:
  g._process(1./60.)
  if t==5:
   assert(g.hud._status.text==g.sim.DIG_WAIT and g.sim.queued.has(Vector2i(11,5)))
   assert(g.sim.workers.all(func(w): return w.state=='hauling' and w.cargo=='crystal'))
  if g.sim.workers.any(func(w):return w.state=='digging' and w.target==Vector2i(11,5)):
   assert(g.hud._status.text!=g.sim.DIG_WAIT and priorities==g.sim.job_order)
   print('WAIT_TO_WORK frames=',t+1,' delivered=',g.sim.delivered_crystals);began=true;break
 assert(began and g.sim.delivered_crystals>=1)
 assert(_cases());print('M03_DIG_WAIT_UI_OK');g.queue_free();await process_frame;await process_frame;quit()

func _cases()->bool:
 var sim=preload('res://game/mine_sim.gd').new();var target:=Vector2i(4,1)
 sim.load_mission({'rows':['SSSSSS','SBWS#S','SSSSSS'],'goal':99});sim.action_at(target,'dig');sim.advance(.1)
 assert(sim.message.begins_with('Нет разведанного прохода') and sim.queued.has(target))
 sim.prioritize_job('haul');sim.message='Внимание: обвал!';sim.advance(.1)
 assert(sim.message=='Внимание: обвал!' and sim.job_order.front()=='haul')
 sim.load_mission({'rows':['SSSSSS','SBW.#S','SSSSSS'],'goal':99,'strict_tools':true,'starting_tools':[]});sim.action_at(target,'dig');sim.advance(.1)
 assert(sim.message=='Для бурения нужен бур.' and sim.workers[0].state=='idle')
 sim.request_tool(0,'drill');sim.advance(15.);assert(sim.cells[target]=='floor')
 sim.load_mission({'rows':['SSSSSS','SBW.#S','SSSSSS'],'goal':99,'fog':true});sim.fog_enabled=true;sim.revealed.clear();sim.revealed[sim.workers[0].cell]=true
 assert(sim._drill_order_hint(target)=='Задание в очереди.' and sim.revealed.size()==1)
 return true
