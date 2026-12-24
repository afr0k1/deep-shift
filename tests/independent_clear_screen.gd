extends "t01_t03_first_shift_screen.gd"
const R=Vector2i(6,4)
const Save=preload("res://game/mission_save.gd")
func desk_key():
	key(KEY_F6);await process_frame
func push(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
func go():
	root.size=Vector2i(800,480);captures=true
	var args=OS.get_cmdline_user_args()
	g=Game.instantiate();root.add_child(g);await process_frame
	if "reload" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g.sim.job_order[0]=="clear" and not g.sim.job_enabled("dig") and not g.sim.job_enabled("clear") and R in g.sim.queued)
		await desk_key()
		# Enter switches the focused first row back on; drilling remains off.
		assert(g.hud._job_rows.clear[0].has_focus());key(KEY_ENTER);await process_frame
		assert(g.sim.job_enabled("clear") and not g.sim.job_enabled("dig"))
		clock_until("idle worker takes saved shovel order",func():return g.sim.workers.any(func(w):return w.target==R),30.)
		clock_until("worker actually shovelling",func():return g.sim.workers.any(func(w):return w.target==R and w.state=="digging"),40.)
		assert(g.hud._jobs_open and g.sim.job_enabled("clear") and not g.sim.job_enabled("dig"))
		assert(g.hud._hint.text=="ЛКМ по завалу: расчистить. Стены в очередь.")
		var hint_font=g.hud._hint.get_theme_font("font")
		assert(hint_font.get_string_size(g.hud._hint.text,HORIZONTAL_ALIGNMENT_LEFT,-1,g.hud._hint.get_theme_font_size("font_size")).x<=g.hud._hint.size.x)
		await shot("shovel-on-drill-off-caption")
		await push(g.hud._job_rows.clear[0]);assert(not g.sim.job_enabled("clear"))
		clock_until("started shovel continues after switching off",func():return R not in g.sim.queued,60.)
		print("M03_COLD_SHOVEL_OK ",g.sim.job_order)
	elif "t02" in args:
		await open_training(1);var gate:=Vector2i(4,2)
		await take_tool("drill");cell(gate,KEY_1)
		clock_until("T02 produces rubble",func():return g.sim.cells[gate]=="rubble",40.)
		await desk_key();await push(g.hud._job_rows.dig[0]);await desk_key();cell(gate,KEY_1)
		for i in 45:g._process(1./30.)
		assert(gate in g.sim.queued and not "shovel" in g.sim.workers[0].tools and not g.sim.workers.any(func(w):return w.target==gate))
		await take_tool("shovel")
		clock_until("queued T02 shovel works without drill category",func():return g.sim.cells[gate]=="floor",60.)
		print("T02_TOOL_CHECK_OK drill paused; real warehouse shovel")
	else:
		await launch_row(2);g.set_process(false);g._process(0.)
		clock_until("natural M03 landslide",func():return g.sim.cells.get(R)=="rubble",120.)
		await desk_key();await push(g.hud._job_rows.dig[0])
		# Use keyboard and pointer in the compact desk. Up moves clear one place.
		await push(g.hud._job_rows.clear[1]);await push(g.hud._job_rows.clear[0])
		assert(g.sim.job_order[0]=="clear" and not g.sim.job_enabled("clear") and not g.sim.job_enabled("dig"))
		await shot("desk");await desk_key();cell(R,KEY_1)
		for i in 60:g._process(1./30.)
		assert(R in g.sim.queued and not g.sim.workers.any(func(w):return w.target==R))
		key(KEY_F5);await process_frame
		assert(Save.read_slot().state.queued.has(R));print("M03_DISABLED_SAVED")
	g.queue_free();await process_frame;await process_frame;quit()
