extends "t01_t03_first_shift_screen.gd"
# Second road is suggested by the actual lesson. It is not a failure or a scripted gift.
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	captures=DisplayServer.get_name()!="headless";baseline=args.has("before")
	g=Game.instantiate();root.add_child(g);await process_frame
	if "legacy-refund" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		assert(g.current_id=="t03" and g.sim.ore==3 and g.sim.staged_seams.is_empty())
		g.set_process(false);g._process(0.);await refund_branch();return
	await open_training(2)
	cell(Vector2i(2,3),KEY_7);cell(Vector2i(3,3),KEY_2)
	clock_until("first path is complete",func():return g.sim.roads.has(Vector2i(3,3)),60.)
	cell(Vector2i(3,2),KEY_2)
	clock_until("optional second path complete",func():return g.sim.roads.has(Vector2i(3,2)),60.)
	cell(Vector2i(4,3),KEY_4)
	clock_until("pad supplied",func():return g.sim.structures.has(Vector2i(4,3)),150.)
	cell(Vector2i(4,3),KEY_7);cell(Vector2i(5,3),KEY_3)
	clock_until("station supplied",func():return g.sim._has_powered_building("power_station"),180.)
	assert(g.sim.ore==3 and g.sim.studs==0 and not g.sim.finished)
	cell(Vector2i(5,3),KEY_7);g._process(0.)
	print("SHORTAGE ",g.sim.message," objective=",label_now()," revealed=",g.sim.revealed.size()," piles=",g.sim.piles," resource=",g.sim.cells.get(Vector2i(7,3),""))
	await shot("01-unaffordable-final-upgrade")
	if "save-shortage" in args:
		key(KEY_F5);await process_frame
		print("T03_OLD_SLOT_WRITTEN stock=",g.sim.ore);g.queue_free();await process_frame;await process_frame;quit();return
	if not baseline:assert(label_now().contains("3/5") and label_now().contains("рудная жила"))
	cell(Vector2i(7,3),KEY_1)
	clock_until("ore chip from the exposed face",func():return g.sim.staged_seam_remaining(Vector2i(7,3))==3,80.)
	var piled:Vector2i=Vector2i(-1,-1)
	for c in g.sim.piles:
		if int(g.sim.piles[c].get("ore",0))>0:piled=c;break
	assert(piled!=Vector2i(-1,-1) and g.sim.ore==3)
	key(KEY_F5);key(KEY_ESCAPE);await process_frame
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame;input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	assert(g.sim.staged_seam_remaining(Vector2i(7,3))==3 and g.sim.piles[piled].ore==1)
	# Auto-haulers collect actual loose ore without a second order.
	await process_frame
	clock_until("ore actually reaches depot",func():return g.sim.ore>=5,180.)
	assert(not g.sim.finished);hint("Улучшите электростанцию")
	cell(Vector2i(5,3),KEY_7)
	clock_until("extra road recovered, real upgrade and victory",func():return g.sim.finished,50.)
	g._process(0.0);await process_frame
	assert(g.completed.has("t03") and not g.sim.failed)
	await shot("02-extra-road-won")
	print("T03_MINE_THE_SHORTFALL_OK stock=",g.sim.ore)
	g.queue_free();await process_frame;await process_frame;quit()


# Continue a real older checkpoint taken after the unnecessary second path.
func refund_branch():
	cell(Vector2i(3,3),KEY_1);g._process(0.);await process_frame
	var b:Button=g.hud._road_reclaim_button
	assert(b.is_visible_in_tree() and b.disabled and g.sim.ore==3)
	cell(Vector2i(3,2),KEY_1);g._process(0.);await process_frame
	assert(b.is_visible_in_tree() and not b.disabled)
	await shot("03-safe-road-refund")
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
	assert(g.sim.ore==5 and not g.sim.roads.has(Vector2i(3,2)) and g.sim.roads.has(Vector2i(3,3)))
	assert(g.sim._has_powered_building("power_station") and not b.is_visible_in_tree())
	cell(Vector2i(5,3),KEY_7);g._process(0.);await process_frame
	assert(g.completed.has("t03") and g.sim.finished and g.sim.ore==0)
	await shot("04-legacy-refund-won")
	print("T03_LEGACY_REFUND_OK protected active path; 3 + 2 - 5; result persisted.")
	g.queue_free();await process_frame;await process_frame;quit()
