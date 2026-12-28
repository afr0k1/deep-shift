extends "res://tests/m02_staged_crystal_frontend_test.gd"

# Three separate executions share only a genuine F5 save. All mission orders
# come from the ordinary viewport input path; no test constructs sim state.
func check_history(count:int):
	var s=g.sim
	assert(s.expedition_walls_opened()==count,str(s.expedition_history))
	assert(s.expedition_history=={"walls":{TARGET:"crystal"} if count==1 else {}})
	print("M02_WALL_HISTORY count=", count," t=",s.elapsed_ticks," seam=",s.staged_seam_remaining(TARGET)," terrain=",s.cells[TARGET])

func go():
	root.size=Vector2i(1280,720); captures=false
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		await launch_row(1,true)
	else:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim;listen()
	assert(g.current_id=="m02" and s.revealed.has(TARGET) and not s.revealed.has(POOL))
	if "fresh" in args:
		assert(s.staged_seam_remaining(TARGET)==4);check_history(0)
		await no_auto(); await click_map(TARGET)
		clock_until("first physical chip",func():return s.staged_seam_remaining(TARGET)==3,140.)
		assert(events.size()==1 and crystals_on_face()==1 and s.cells[TARGET]=="crystal");check_history(0)
		clock_until("second incomplete cut",func():return driller()>=0 and s.workers[driller()].progress>.35,45.)
		assert(s.staged_seam_remaining(TARGET)==3);check_history(0)
		key(KEY_F5);assert(Save.read_slot().state.expedition_history==s.expedition_history)
		print("WALL_HISTORY_PARTIAL_F5_OK");quit();return
	if "finish" in args:
		assert(s.staged_seam_remaining(TARGET)==3 and driller()>=0 and s.workers[driller()].progress>.35)
		check_history(0)
		await click_map(TARGET)
		assert(not s.queued.has(TARGET) and driller()<0 and crystals_on_face()==1)
		check_history(0)
		await click_map(TARGET)
		for remaining in [2,1,0]:
			clock_until("actual seam section; remaining=%s"%remaining,func():return s.staged_seam_remaining(TARGET)==remaining,90.)
			assert(crystals_on_face()==4-remaining)
			check_history(1 if remaining==0 else 0)
		assert(s.cells[TARGET]=="rubble" and events.size()==3)
		key(KEY_F5);assert(Save.read_slot().state.expedition_history==s.expedition_history)
		print("WALL_HISTORY_FOURTH_ONLY_F5_OK");quit();return
	assert("build" in args and s.staged_seam_remaining(TARGET)==0 and s.cells[TARGET]=="rubble")
	check_history(1)
	await click_map(TARGET)
	clock_until("physical shovelling",func():return s.cells[TARGET]=="floor",120.)
	assert(crystals_on_face()==4 and s.delivered_crystals==0);check_history(1)
	await use_mode(FACE,KEY_G)
	clock_until("four independent deposits",func():return s.crystals==4 and s.delivered_crystals==4,230.)
	check_history(1)
	await use_mode(HOME_ORE,KEY_G)
	clock_until("eight initial loose ore delivered",func():return s.ore==38,180.)
	clock_until("crew free",func():return s.workers.all(func(k):return k.state=="idle"),40.)
	await use_mode(s.base,KEY_7);assert(s.structures[s.base].level==2)
	await use_mode(ROAD,KEY_2);clock_until("first power path",func():return s.roads.get(ROAD,false),100.)
	await use_mode(PAD,KEY_4);clock_until("paid teleport pad",func():return s.structures.has(PAD),165.)
	await use_mode(PAD,KEY_7);assert(s.structures[PAD].level==2)
	var next_road:=visible_site("road",Vector2i(2,5));assert(next_road!=Vector2i(-1,-1))
	await use_mode(next_road,KEY_2);clock_until("second power path",func():return s.roads.get(next_road,false),120.)
	var plant:=visible_site("power_station",Vector2i(2,6));assert(plant!=Vector2i(-1,-1))
	await use_mode(plant,KEY_3);assert(s.construction_sites.has(plant) and not s.finished)
	clock_until("real generator powered",func():return s.finished and s.structures.get(plant,{}).get("powered",false),180.)
	for i in 75:g._process(1./30.)
	check_history(1)
	assert(g.hud._victory.visible and not s.failed and not s.revealed.has(POOL))
	input_click(g.hud._ledger_button.get_global_rect().get_center());await process_frame
	assert(g.hud._ledger.visible and g.hud._ledger.text.contains("Стен вскрыто работами: 1"))
	assert(g.hud._ledger.text.contains("Доставлено добычи: 4 ЭК"))
	print("WALL_HISTORY_ACTUAL_M02_WIN_OK report: ",g.hud._ledger.text)
	quit()
