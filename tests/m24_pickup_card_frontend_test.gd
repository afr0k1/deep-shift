extends "res://tests/m03_pickup_card_frontend_test.gd"
const MIX:=Vector2i(3,7)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;assert(g.sim.workers==Save.read_slot().state.workers)
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m24" and s.piles[MIX]=={"ore":2,"crystal":1,"return_crystal":1} and not s.auto_collect)
	if "finish" in OS.get_cmdline_user_args():
		assert(s.workers[0].pile_kind=="ore" and s.workers[1].pile_kind=="crystal")
		var before:=[s.ore,s.crystals,s.delivered_crystals]
		clock_until("both selected materials received",func():return s.workers[0].state=="idle" and s.workers[1].state=="idle",35.)
		assert([s.ore,s.crystals,s.delivered_crystals]==[before[0]+1,before[1]+1,before[2]] and s.piles[MIX]=={"ore":1,"crystal":0})
		print("M24_PERSONAL_MENU_MIXED_RECEIPTS ",before," -> ",[s.ore,s.crystals,s.delivered_crystals]);quit();return
	await select_person(0);assert(not key_for("ore").disabled and not key_for("crystal").disabled)
	await layouts_now();root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");await process_frame
	await aim_person("ore");field_pixel(MIX,true);assert(s.workers[0].get("personal_pickup",false) and s.workers[0].pile_kind=="ore")
	await select_person(1);await aim_person("crystal");field_pixel(MIX,true)
	await select_person(2);assert(not key_for("ore").disabled and key_for("crystal").disabled and s._available_pile(MIX).ore==1)
	key(KEY_F5);assert(Save.read_slot().state.workers==s.workers);print("M24_MIXED_WHOLE_TILE_CHOICE_F5");quit()
