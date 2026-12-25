extends "res://tests/m24_empty_large_cutter.gd"
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="large_laser_cutter")
	if not check(g.current_id=="m24" and index>=0 and g.sim.workers[index].crusher_pulses==3,"cold existing actual M24 charge"):return
	if not check(pick_rig(g.world.fleets[index],index),"actual physical selection"):return
	var point:Vector2=g.world.last_mouse
	var stock:int=g.sim.crystals
	var terrain:Dictionary=g.sim.cells.duplicate()
	var click:=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.position=point;click.pressed=true;click.double_click=true
	root.push_input(click,true);await process_frame
	click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.position=point;click.pressed=false
	root.push_input(click,true);await process_frame
	if not check(g.mode=="crusher_beam" and g.world.mobile_mining_index==index and g.sim.crystals==stock,"actual second click entered aim without charge"):return
	input_click(point);await process_frame
	if not check(g.mode=="dig" and g.world.mobile_mining_index==-1 and g._selected_vehicle==index and g.sim.cells==terrain and g.sim.crystals==stock and g.sim.workers[index].crusher_pulses==3,"actual same rig exits aim without mining or debit"):return
	print("LASER_DIRECT_AIM_M24_OK actual double-selection, one-click exit, charge remains 3")
	g.queue_free();await process_frame;await process_frame;quit()
