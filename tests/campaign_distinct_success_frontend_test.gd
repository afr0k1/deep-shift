extends "res://tests/support/screen_player.gd"
## Distinct full factual outcomes for two earned successes, no imported score.
const Result=preload("res://game/campaign_result.gd")
const Marker="user://qa_first_m04.cfg"
func press(button:Button):
	assert(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame;await process_frame
func button_named(scope:Node,text:String)->Button:
	for child in scope.get_children():
		if child is Button and child.text==text:return child
	return null
func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds168-distinct-results"))
	var phase:=OS.get_cmdline_user_args()[0]
	if phase=="first":
		assert(not FileAccess.file_exists("user://campaign.cfg"))
		var unlocks:=ConfigFile.new()
		unlocks.set_value("campaign","completed",["m01","m02","m03"])
		assert(unlocks.save("user://campaign.cfg")==OK)
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var first_cfg:=ConfigFile.new()
	if phase!="first":assert(first_cfg.load(Marker)==OK)
	var first:Dictionary=first_cfg.get_value("qa","first",{})
	if phase in ["first","second"]:
		if phase=="first":assert(not g.last_mission_results.has("m04"))
		else:assert(g.last_mission_results.m04==first and g.best_mission_ticks.m04==first.ticks)
		await launch_row(3,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m04" and not g.sim.finished and not g.sim.failed)
		if phase=="second":
			# An ordinary player waiting while the clock runs uses more of
			# the actual finite air supply; no synthetic outcome mutation.
			for i in 300:g._process(1./30.)
		cell(Vector2i(1,3),KEY_3)
		clock_until("native generator",func():return g.sim.structures.get(Vector2i(1,3),{}).get("powered",false),50.)
		cell(Vector2i(1,2),KEY_5)
		clock_until("native air support victory",func():return g.sim.finished,70.)
		assert(g.sim.finished and not g.sim.failed)
		var actual:=Result.capture(g.sim)
		var last:Dictionary=g.last_mission_results.m04
		assert(Result.valid(last) and actual==last and last.oxygen_kind=="percent" and last.oxygen>0)
		assert(last.oxygen==roundi(100.*g.sim.oxygen_remaining/g.sim.oxygen_capacity) and last.ticks==g.sim.elapsed_ticks)
		assert(last.crew==g.sim.active_worker_count() and last.crystals==g.sim.crystals and last.delivered==g.sim.delivered_crystals and last.ore==g.sim.ore)
		assert(last.built==g.sim.expedition_buildings_completed() and last.walls==g.sim.expedition_walls_opened() and last.areas==g.sim.expedition_areas_discovered() and last.ore_delivered==g.sim.expedition_ore_delivered())
		var on_disk:=ConfigFile.new()
		assert(on_disk.load("user://campaign.cfg")==OK and on_disk.get_value("campaign","last_mission_results").m04==last)
		if phase=="first":
			assert(g.best_mission_ticks.m04==last.ticks)
			first_cfg.set_value("qa","first",last);assert(first_cfg.save(Marker)==OK)
			print("DISTINCT_RESULT_FIRST_OK ",last)
		else:
			assert(last.ticks>first.ticks and last.oxygen<first.oxygen and last!=first)
			assert(g.best_mission_ticks.m04==first.ticks and on_disk.get_value("campaign","best_mission_ticks").m04==first.ticks)
			first_cfg.set_value("qa","second",last);assert(first_cfg.save(Marker)==OK)
			print("DISTINCT_RESULT_SECOND_OK ",last," BEST ",g.best_mission_ticks.m04)
		quit();return
	assert(phase=="cold")
	var second:Dictionary=first_cfg.get_value("qa","second",{})
	assert(Result.valid(first) and Result.valid(second) and second.oxygen<first.oxygen and second.ticks>first.ticks)
	assert(g.last_mission_results.m04==second and g.best_mission_ticks.m04==first.ticks)
	await press(button_named(g.menu._content,"Кампания"))
	var map_button:Button
	for child in g.menu._content.get_children():
		if child is Button and child.text.contains("Карта"):map_button=child
	await press(map_button)
	assert(g.menu._page=="map")
	await press(g.menu._rows[3])
	assert(g.menu._result_mission.id=="m04")
	await press(g.menu._last_result_button)
	assert(g.menu._showing_result and g.menu._last_result_body.text==Result.format_record(second))
	assert(g.menu._last_result_body.text!=Result.format_record(first))
	assert(g.menu._last_result_body.text.contains("%d%%"%second.oxygen) and g.menu._best_time("m04")=="Лучшее время: "+Result._elapsed(first.ticks))
	var label:="Лучшее время: "+Result._elapsed(first.ticks)
	assert(g.menu._brief.find_children("*","Label",true,false).any(func(control):return control.is_visible_in_tree() and control.text==label))
	print("DISTINCT_RESULT_COLD_OK FIRST ",first," SECOND ",second," DISPLAY ",g.menu._last_result_body.text)
	quit()
