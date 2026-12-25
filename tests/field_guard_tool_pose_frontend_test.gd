extends "res://tests/campaign_field_belt_frontend_test.gd"
func tool_visible(name_:String)->bool:
 var n:Node3D=g.world.miners[0].get_node_or_null("Suit/ArmRight/GripRight/"+name_)
 return n!=null and n.is_visible_in_tree()
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 var pusher:bool="pusher" in args;var cargo:bool="cargo" in args
 var tool:="PusherTool" if pusher else "FreezerTool";var kind:="pusher" if pusher else "freezer"
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
 assert(g._selected_miner==-1 and g.sim.workers[0].tools.has(kind) and g.sim.resource_priority.get("field_guard_duty",false))
 if cargo:
  assert(g.sim.workers[0].state=="hauling" and g.sim.workers[0].cargo=="crystal" and g.sim.defense_alert_active)
  assert(not tool_visible(tool) and g.world.miners[0].get_node("HandCargo").visible)
  var stock:int=g.sim.crystals
  clock_until("committed crystal delivered before guard pose",func():return g.sim.crystals==stock+1 and g.sim.workers[0].state=="idle",20.)
  assert(tool_visible(tool) and not g.world.miners[0].get_node("HandCargo").visible)
  print("GUARD_STANCE_CARGO_OK actual cargo remains exclusively held, then real defender returns to ready pose")
  quit();return
 assert(not g.sim.defense_alert_active and not tool_visible(tool) and g.world._freezer_pulses.is_empty())
 var prev=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.workers.duplicate(true),g.sim.monsters.duplicate(true)]
 input_click(g.hud._defense_button.get_global_rect().get_center());await process_frame;g._process(0.)
 assert(g.sim.defense_alert_active and prev==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.workers,g.sim.monsters])
 print("GUARD_STANCE_IDLE ",g.current_id," tool=",tool," visible=",tool_visible(tool)," selected=",g._selected_miner)
 if "baseline" in args:
  assert(not tool_visible(tool));quit();return
 assert(tool_visible(tool) and g.world._freezer_pulses.is_empty())
 var arm:Node3D=g.world.miners[0].get_node("Suit/ArmRight")
 for i in 12:g.world.render(g.sim,1./60.)
 var grip:Node3D=arm.get_node("GripRight");var model:Node3D=grip.get_node(tool)
 var pose:Transform3D=model.global_transform
 assert(model.visible and arm.rotation.x<-.30 and arm.rotation.x>-.95 and model.get_parent()==grip)
 assert(model is MeshInstance3D and model.mesh.get_surface_count()>0 and model.get_aabb().size.length()>.12 and model.position.length()<.10)
 key(KEY_ESCAPE);g._process(0.);assert(g.pause_menu.visible)
 for i in 10:g.world.render(g.sim,.05)
 assert(model.global_transform.is_equal_approx(pose) and tool_visible(tool) and g.world._freezer_pulses.is_empty())
 g.pause_menu.continue_requested.emit();g._process(0.)
 assert(not g.paused)
 var contacts:Array=[]
 g.world.miner_footfall.connect(func(c,k):contacts.append([c,k]))
 g.world.miner_pressed.emit(0);g.world.ground_command.emit(Vector2i(2,8))
 assert(g.sim.workers[0].state=="direct_move")
 for i in 14:g._process(1./30.)
 assert(tool_visible(tool) and g.sim.workers[0].state=="direct_move" and not g.world._walk_hands_free(g.world.miners[0],g.world.miners[0].get_node("Suit"),g.sim.workers[0]))
 assert(not contacts.is_empty(),"held tool must not stop actual heel contacts")
 print("GUARD_WALK_CONTACTS ",contacts.size()," exact physical feet while equipped")
 input_click(g.hud._defense_button.get_global_rect().get_center());await process_frame;g._process(0.)
 assert(not g.sim.defense_alert_active and not tool_visible(tool))
 print("GUARD_STANCE_REAL_OK ",g.current_id," unselected visible tool, frozen pause transform, ready carry during walk, off hides tool")
 quit()
