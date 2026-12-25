extends "res://tests/worker_name_frontend_test.gd"
const ID:="m03:0"
func rename_actual(i:int,text:String):
	g.world.focus_cell(g.sim.workers[i].cell,6.);g._process(0.)
	if not select_worker(i):g.world.miner_pressed.emit(i)
	await open_name(i)
	g._name_edit.text=text
	dialog_key(KEY_ENTER);await process_frame;await process_frame
	assert(not g._name_dialog.visible and g._worker_names.get(i)==text)
func recruit()->int:
	var n:int=g.sim.workers.size()
	cell(g.sim.base,KEY_1);await process_frame
	var b:Button=g.hud._reinforcement_button;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	clock_until("actual named veteran arrives",func():return g.sim.workers.size()==n+1,20.)
	assert(g.crew_service.assigned[n]==ID and g.sim.workers[n].belt_level==1 and g.sim.workers[n].tools==["drill"])
	return n
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		g.completed=["m01"];g._show_menu();await process_frame;await launch_row(2);g.set_process(false);g._process(0.)
		assert(g.current_id=="m03")
		await upgrade(0)
		clock_until("actual first belt qualification",func():return g.sim.workers[0].belt_level==1,20.)
		await rename_actual(0,NAME)
		assert(g.crew_service.name_edits[0]=={"text":NAME,"base_revision":0} and g.crew_service.name_records.is_empty())
		key(KEY_F5);var data:=Save.read_slot()
		assert(data.worker_names=={0:NAME} and data.service.name_edits[0].text==NAME)
		var bad:=data.duplicate(true);bad.worker_names[0]=SECOND;assert(Save._prepare(bad).is_empty())
		print("NAMED_VETERAN_FIRST_SAVED qualification and actual current name, consistent pending intent")
		quit();return
	if "graduate" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g._worker_names[0]==NAME and g.crew_service.name_edits[0].text==NAME)
		for c in [Vector2i(3,7),Vector2i(10,1),Vector2i(8,3),Vector2i(12,3),Vector2i(13,4)]:cell(c,KEY_1)
		clock_until("five real crystals graduate named miner",func():return g.sim.finished,180.)
		assert(g.sim.crystals==5 and g.crew_service.roster=={ID:1<<Crew.BELT_SHIFT} and g.crew_service.name_records[ID]=={"text":NAME,"revision":1})
		print("NAMED_VETERAN_GRADUATED M03 5/5 actual named qualified worker in roster, no extra qualification")
		quit();return
	if "deploy" in args:
		assert(g.crew_service.name_of(ID)==NAME and g.crew_service.roster[ID]==1<<Crew.BELT_SHIFT)
		await launch_row(3);g.set_process(false);g._process(0.)
		assert(g.current_id=="m04" and g._worker_names.is_empty() and g.sim.workers.all(func(w):return w.belt_level==0))
		var n:=await recruit()
		assert(g._worker_names[n]==NAME and g.crew_service.name_edits.is_empty())
		await rename_actual(n,SECOND)
		assert(g.crew_service.name_edits[n]=={"text":SECOND,"base_revision":1} and g.crew_service.name_of(ID)==NAME)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.worker_names[n]==SECOND and slot.service.assigned[n]==ID and slot.service.name_edits[n].base_revision==1)
		print("NAMED_VETERAN_M04_SAVED actual reinforcement same belt/identity/name, local revision pending")
		quit();return
	if "finish-air" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		var n:int=g.crew_service.assigned.keys()[0]
		assert(g.current_id=="m04" and g._worker_names[n]==SECOND and g.crew_service.assigned[n]==ID and g.crew_service.name_of(ID)==NAME and g.crew_service.name_edits[n].base_revision==1)
		assert(g.sim.workers[n].belt_level==1)
		cell(Vector2i(1,3),KEY_3)
		clock_until("actual physical generator",func():return g.sim.structures.get(Vector2i(1,3),{}).get("powered",false),40.)
		cell(Vector2i(1,2),KEY_5)
		clock_until("actual life support wins air mission",func():return g.sim.finished,40.)
		assert(g.crew_service.name_records[ID]=={"text":SECOND,"revision":2} and g.crew_service.roster=={ID:1<<Crew.BELT_SHIFT})
		print("NAMED_VETERAN_RENAMED_M04_OK second actual mission complete, same qualification and revision2, air ",g.sim.oxygen_remaining)
		quit();return
	if "deploy-next" in args:
		assert(g.crew_service.name_of(ID)==SECOND)
		# This independent test opens the later reinforcement-enabled mission;
		# no mine state, resources or veteran data are injected.
		g.completed.append("m10");g._show_menu();await process_frame
		await launch_row(12);g.set_process(false);g._process(0.)
		assert(g.current_id=="m13" and g._worker_names.is_empty())
		var n:=await recruit()
		assert(g._worker_names[n]==SECOND and g.crew_service.name_edits.is_empty())
		print("NAMED_VETERAN_M13_RETURN_OK third distinct actual mission, same specialist, updated name and 3-slot belt")
		quit();return
	assert(false,"required mode")
