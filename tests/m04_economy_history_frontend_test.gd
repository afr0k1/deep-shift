extends "res://tests/emergency_field_supply_frontend_test.gd"

# The inherited driver uses the ordinary campaign row, keyboard, mouse,
# physical construction, and a real F5 midway through direct material
# supply. Probe the independent ledger on every simulated frame, not just
# the final stock: no ore received by a building is credited as depot ore.
var victory_observed:=false

func observe_step(phase:String,_frames:int):
	var s=g.sim
	var completed:=0
	for p in [Station,Pad,Support]:
		if s.structures.has(p):completed+=1
	assert(s.expedition_ore_delivered()==0,str([phase,s.elapsed_ticks,s.ore,s.expedition_ore_delivered()]))
	assert(s.expedition_buildings_completed()==completed,str([phase,s.elapsed_ticks,completed,s.expedition_buildings_completed()]))
	if s.finished and not victory_observed:
		victory_observed=true
		assert(completed==3 and s.expedition_buildings_completed()==3 and s.expedition_ore_delivered()==0)
		print("M04_ECONOMY_HISTORY_DIRECT_WIN_OK three completed buildings, zero depot ore; all 3 material units physically carried to support station")

func go():
	if "loss" not in OS.get_cmdline_user_args():
		await super.go()
		return
	# Independent fresh mission on the earned test campaign. Normal play
	# fails when the player leaves the life support unbuilt.
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);await launch_row(3,true);g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m04" and s.ore==5 and s.expedition_ore_delivered()==0 and s.expedition_buildings_completed()==0)
	clock_until("actual air exhausted without construction",func():return s.failed,115.)
	assert(s.oxygen_remaining<=0. and s.ore==5 and s.expedition_ore_delivered()==0 and s.expedition_buildings_completed()==0)
	assert(g.hud._victory.visible)
	input_click(g.hud._ledger_button.get_global_rect().get_center());await process_frame
	assert(g.hud._ledger.visible and g.hud._ledger.text.contains("Руды принято складом: 0") and g.hud._ledger.text.contains("Строек завершено: 0"))
	print("M04_ECONOMY_HISTORY_ACTUAL_LOSS_OK initial five ore not delivered, starting store not completed; report: ",g.hud._ledger.text)
	quit()
