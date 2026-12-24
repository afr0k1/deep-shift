extends "res://tests/tactical_mouse_pointer_test.gd"

const GAP:=Vector2i(2,8)
const AIR:=Vector2i(1,8)
func inspect_cell(c:Vector2i,expected:String,title:String):
	# Locate exposed pixels, but never move the camera or change the game state.
	var w=g.world
	var q:Vector2=w.cam.unproject_position(Vector3(c.x,.36,c.y))
	var found:=false
	for radius in [0,5,10,15,20,25,30,35,40,45,50]:
		for i in 16:
			var p=q+Vector2.RIGHT.rotated(TAU*i/16.)*radius
			if w._pick(p)!=c or g.hud.blocks_crew_pointer(p):continue
			motion(p)
			if w._field_tip.visible and w._field_tip.text.contains(expected):
				found=true;break
		if found:break
	print("READOUT ",c," expected=",expected," found=",found," actual=",w._field_tip.text)
	assert(found, str(c)+" "+expected)
	if found and not title.is_empty():await shot(title)
func go():
	root.size=Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless";g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(20);g.set_process(false);g._process(0.)
	key(KEY_F9);g._process(0.)
	var camera=g.world.cam.global_transform
	await inspect_cell(AIR,"Вне сети","01-before")
	var uncharted:Vector2i=Vector2i(21,3);assert(not g.sim.revealed.has(uncharted))
	var terrain:Dictionary=g.sim.revealed.duplicate()
	g.world._sync_field_tip(uncharted);assert(not g.world._field_tip.visible and terrain==g.sim.revealed)
	cell(GAP,KEY_1)
	clock_until("worker physically clears the gap",func():return g.sim.cells[GAP]=="floor",25.)
	assert(not g.sim.structures[AIR].powered)
	cell(GAP,KEY_2);key(KEY_1);g._process(0.)
	assert(camera.is_equal_approx(g.world.cam.global_transform) and g.sim.oxygen_rate()>0)
	await inspect_cell(AIR,"Есть питание","02-after")
	await inspect_cell(GAP,"Есть питание","")
	cell(AIR,KEY_1);g._process(0.);await process_frame;await process_frame
	assert(g.hud._power_action.visible)
	input_click(g.hud._power_action.get_global_rect().get_center());g._process(0.)
	assert(g.sim.structures[AIR].manual_off and g.sim.oxygen_rate()<0 and g.sim.roads[GAP])
	await inspect_cell(AIR,"Выкл. вручную","03-manual")
	input_click(g.hud._power_action.get_global_rect().get_center());g._process(0.)
	assert(g.sim.oxygen_rate()>0)
	var fog:Dictionary=g.sim.revealed.duplicate();var jobs=g.sim.queued.duplicate()
	await inspect_cell(GAP,"Есть питание","")
	var now=Time.get_ticks_usec()
	for i in 10000:g.world._field_grid_status(GAP,{})
	print("GRID_READ_OK hover_average_us=",(Time.get_ticks_usec()-now)/10000.0)
	assert(fog==g.sim.revealed and jobs==g.sim.queued)
	g.queue_free();await process_frame;await process_frame;quit()
