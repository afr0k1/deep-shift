extends "res://tests/m17_generator_intake_frontend_test.gd"
const GAP:=Vector2i(2,8)
const AIR:=Vector2i(1,6)
const PLANT:=Vector2i(1,7)
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	g=Game.instantiate();root.add_child(g);await process_frame
	if "resume" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	else:await launch_row(17,true)
	g.set_process(false);g._process(0.);listen()
	assert(g.current_id=="m18" and station()==PLANT)
	inspect_brief("baseline" not in args)
	key(KEY_F4);assert(g.pause_menu._brief_text.text.contains("разорванный энергопуть")==("baseline" not in args));key(KEY_F4)
	assert(g.hud._objective.text.begins_with("Склад" if "baseline" in args else "Запас штаба"),g.hud._objective.text)
	var dest:Vector2i=g.sim.base if "baseline" in args else PLANT
	var cue:="store_crystal_seat" if "baseline" in args else "deposit_crystal"
	if "connected" in args:
		assert(g.sim.roads[GAP] and g.sim.structures[AIR].powered and g.sim.crystals==3)
		var k:=carrier("crystal");assert(k>=0 and g.sim.workers[k].path.back()==dest)
		var air:float=g.sim.oxygen_remaining
		clock_until("connected plant physical receipt",func():return g.sim.crystals==4,30.)
		assert(receipts==[[cue,dest]] and g.sim.workers[k].cell==dest and g.sim.oxygen_remaining==air)
		k=pick(Vector2i(5,6),"ore")
		var ore:int=g.sim.ore
		assert(g.sim.workers[k].path.back()==g.sim.base)
		clock_until("mined ore at Tool Store",func():return g.sim.ore>ore,30.)
		assert(receipts.back()==["deposit_ore",g.sim.base] and g.sim.crystals==4 and g.sim.oxygen_remaining==air)
		print("M18_INTAKE_POWER_COLD_OK ",args," charged receipt at ",dest," and ore at ",g.sim.base," air ",air)
		quit();return
	assert(not g.sim.structures[AIR].powered and not g.sim.structures[PLANT].powered and not g.sim.roads.has(GAP))
	if "resume" in args:
		var k:=carrier("crystal");assert(k>=0 and g.sim.workers[k].path.back()==dest)
		if "drop" in args:
			var prior_saved:int=g.sim.crystals
			var prior_count:int=g.sim.delivered_crystals
			g.hud.select_mode("dig");g.world.miner_pressed.emit(k)
			assert(g._selected_miner==k and g.hud._miner_drop.is_visible_in_tree() and not g.hud._miner_drop.disabled)
			input_click(g.hud._miner_drop.get_global_rect().get_center());await process_frame
			var floor_cell:Vector2i=g.sim.workers[k].cell
			assert(g.sim.workers[k].cargo=="" and g.sim.piles[floor_cell].crystal==1 and g.sim._paused_piles.has(floor_cell))
			assert(g.sim.crystals==prior_saved and g.sim.delivered_crystals==prior_count and store_pulses.is_empty())
			assert(receipts==[["deposit_crystal",floor_cell]])
			receipts.clear()
			# Move the empty-handed miner off the pile so the player can pick the ground cell.
			g.world.ground_command.emit(floor_cell+Vector2i.DOWN)
			clock_until("drop tile clear",func():return g.sim.workers[k].cell!=floor_cell,4.)
			k=pick(floor_cell,"crystal")
			assert(g.sim.workers[k].path.back()==dest and g.sim.crystals==prior_saved)
			print("M18_RECOLLECT_OK floor ",floor_cell," no stock credit, picked again for ",dest)
		var air:float=g.sim.oxygen_remaining
		var credit:int=g.sim.delivered_crystals
		clock_until("dark plant courier arrives",func():return g.sim.crystals==3,30.)
		assert(receipts==[[cue,dest]] and g.sim.workers[k].cell==dest and g.sim.delivered_crystals==credit+1)
		assert(g.sim.oxygen_remaining<air and not g.sim.structures[PLANT].powered and not g.sim.structures[AIR].powered and not g.sim.roads.has(GAP))
		assert(g._visible_field_goal()==GAP)
		var low:float=g.sim.oxygen_remaining
		point(GAP)
		clock_until("real shovel clears both rubble layers",func():return g.sim.cells[GAP]=="floor",40.)
		assert(not g.sim.structures[AIR].powered and g.sim.oxygen_remaining<low)
		point(GAP,KEY_2)
		assert(g.sim.roads[GAP] and g.sim.structures[AIR].powered and g.sim.structures[PLANT].powered)
		low=g.sim.oxygen_remaining
		k=pick(Vector2i(4,2),"crystal")
		assert(g.sim.workers[k].path.back()==dest and g.sim.crystals==3 and g.sim.oxygen_remaining==low)
		key(KEY_F5);assert(Save.read_slot().state.workers[k].path.back()==dest)
		print("M18_INTAKE_REPAIRED_SAVE_OK ",args," disconnected deposit without air ",air,"→",low,". Physical repair then next crystal en route ",dest)
		quit();return
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());assert(not g.sim.auto_collect)
	clock_until("pending collection cleared",func():return g.sim.workers.all(func(w):return w.state not in ["collecting","hauling"]),30.)
	var k:=pick(Vector2i(5,8),"crystal")
	assert(g.sim.crystals==2 and g.sim.oxygen_remaining<125. and not g.sim.structures[AIR].powered)
	assert(g.sim.workers[k].path.back()==dest,str(g.sim.workers[k].path))
	key(KEY_F5)
	assert(Save.read_slot().state.workers[k].cargo=="crystal" and Save.read_slot().state.crystals==2)
	print("M18_INTAKE_DARK_SAVE_OK ",args," disconnected but reachable plant, actual courier at ",g.sim.workers[k].cell," destination ",dest," air ",g.sim.oxygen_remaining)
	quit()
