extends "res://tests/support/screen_player.gd"
# The only soft wall in this stock M03 is also the source of a real
# landslide. Suspending one person's drill must not suspend that hazard.
const SOURCE:=Vector2i(6,3)
const RUBBLE:=Vector2i(6,4)
func worker_at_wall()->int:
	return g.sim.workers.find_custom(func(w):return w.target==SOURCE and w.state=="digging" and w.progress>0.)
func choose(i:int):
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(click_worker_pixel(i));g._process(0.);await process_frame
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a or "old_capture" in a:await launch_row(2,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g._process(0.);var s=g.sim;assert(g.current_id=="m03" and s.cells[SOURCE]=="wall")
	if "fresh" in a or "old_capture" in a:
		g.world.focus_cell(SOURCE,8.,-.7);g.world.render(s,0.);cell(SOURCE,KEY_1)
		clock_until("physical M03 shaft at unstable wall",func():return worker_at_wall()>=0,20.)
	var i:=worker_at_wall();assert(i>=0)
	var w:Dictionary=s.workers[i];var progress:float=w.progress
	var first:int=s.elapsed_ticks;var depth:int=s.rubble_depth.get(RUBBLE,0)
	if "old_capture" in a:
		assert(not s.resource_priority.has("selection_hold"));key(KEY_F5)
		print("M03_HISTORIC_NATIVE_CAPTURE_OK cut=",progress," tick=",first," layers=",depth);quit();return
	await choose(i);assert(g._selected_miner==i)
	if "legacy" in a:
		assert(not s.resource_priority.has("selection_hold") and not s.is_selected_driller_held(i))
		clock_until("historic selected miner keeps digging",func():return w.progress>progress,2.)
		print("M03_SELECTION_HISTORIC_CONTINUE_OK cut=",progress,"→",w.progress," old layers=",depth);quit();return
	assert(s.is_selected_driller_held(i) and s.resource_priority.selection_hold)
	clock_until("natural fall while directly selected",func():return s.rubble_depth.get(RUBBLE,0)>depth,13.)
	print("M03_HAZARD_DETAILS ",w.state," cell=",w.cell," target=",w.target," stun=",w.stun," cut=",w.progress," old=",progress," hold=",s.is_selected_driller_held(i)," meta=",s.has_meta(s.SELECTED_DRILL_META)," selected=",g._selected_miner," queue=",s.queued)
	assert(w.progress==progress and s.is_selected_driller_held(i) and s.cells[SOURCE]=="wall")
	assert(w.stun>0.)
	clock_until("stun resolves even while personally held",func():return w.stun<=0.,2.)
	assert(s.is_selected_driller_held(i) and w.progress==progress)
	var second:int=s.elapsed_ticks
	key(KEY_ESCAPE);g._process(0.);await process_frame
	assert(not s.is_selected_driller_held(i) and g._selected_miner==-1 and g.pause_menu.visible)
	key(KEY_ESCAPE);g._process(0.);await process_frame
	assert(not g.pause_menu.visible and not g.paused)
	clock_until("release after real fall completes ordinary dig",func():return s.cells[SOURCE]!="wall",20.)
	assert(not s.collapse_sources.has(SOURCE) and not s.queued.has(SOURCE) and s.rubble_depth.get(RUBBLE,0)>depth)
	print("M03_SELECTED_REAL_HAZARD_OK cut=",progress," held ticks=",first,"..",second," layers=",depth,"→",s.rubble_depth.get(RUBBLE,0)," wall cleared @",s.elapsed_ticks);quit()
