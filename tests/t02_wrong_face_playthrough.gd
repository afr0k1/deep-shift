extends "t01_t03_first_shift_screen.gd"
# Deliberately dig the attractive ochre decoy before the actual gate, as a
# first-time screen-only player did. The new cue never uses unsurveyed ground.
func go():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(960,600);captures=DisplayServer.get_name()!="headless";var old=args.has("baseline")
	g=Game.instantiate();root.add_child(g);await process_frame
	assert(g.completed.is_empty());await open_training(1)
	var decoy:=Vector2i(3,3);var gate:=Vector2i(4,2);var seam:=Vector2i(5,2)
	assert(g.sim.revealed.has(decoy) and g.sim.revealed.has(gate) and not g.sim.revealed.has(seam))
	await take_tool("drill");cell(decoy,KEY_1)
	clock_until("ordinary wrong-face opening",func():return g.sim.cells[decoy]=="rubble",40.)
	assert(g.sim.cells[gate]=="wall" and not g.sim.revealed.has(seam))
	g._process(0.);await process_frame
	print("WRONG FACE: ",g.sim.message," | ",g.hud._objective.text," | marker=",g.world.lesson_display_cell)
	if not old:
		assert(g.world.lesson_display_cell==gate and g.world._lesson_arrow.is_visible_in_tree() and g.hud._objective.text.contains("стрелк"))
	await shot("t02-after-wrong-face")
	if old:quit();return
	var known=g.sim.revealed.duplicate();var jobs=g.sim.queued.duplicate()
	key(KEY_F9);g._process(0.);assert(g.sim.revealed==known and g.sim.queued==jobs)
	# F9 is navigation only. Queue the intended wall with actual mouse input.
	cell(gate,KEY_1);clock_until("actual gate opens",func():return g.sim.cells[gate]=="rubble",45.)
	assert(g.sim.revealed.has(seam));await take_tool("shovel")
	g._process(0.);assert(g.world.lesson_display_cell==gate)
	if not args.has("skip-practice"):
		cell(gate,KEY_1);clock_until("clear the right rubble",func():return g.sim.cells[gate]=="floor",40.)
	await take_tool("hammer");g._process(0.)
	assert(g.world.lesson_display_cell==seam and g.hud._objective.text.contains("жил"))
	cell(seam,KEY_1);clock_until("physical crystal delivery",func():return g.sim.finished and g.sim.delivered_crystals==1,85.)
	g._process(0.);assert(g.world.lesson_display_cell==Vector2i(-1,-1))
	if args.has("skip-practice"):
		assert(g.sim.cells[gate]=="rubble" and g.sim.reinforced_walls.is_empty())
	assert(Campaign.mission("t02").briefing.contains("необязательны"))
	await shot("t02-delivered");print("WRONG_FACE_RECOVERY_OK ",DisplayServer.get_name()," crystal=",g.sim.delivered_crystals);quit()
