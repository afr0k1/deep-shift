extends "res://tests/selected_driller_hold_frontend_test.gd"
const PILE:=Vector2i(6,4)
const CLEAN:=Vector2i(5,4)
const BACK:=Vector2i(4,4)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(2,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var w:Dictionary=s.workers[2]
	assert(g.current_id=="m03")
	if "fresh" in a:
		clock_until("two real landslide layers",func():return s.rubble_depth.get(PILE,0)==2,18.)
		await hold_click(2);await click_right(Vector2i(7,4))
		clock_until("previously selected foot route actually entering double rubble",func():return w.cell==CLEAN and not w.path.is_empty() and w.path.front()==PILE and w.pos.distance_to(Vector2(CLEAN))>.52,45.)
		assert(w.cell==CLEAN and w.state=="direct_move");var p:Vector2=w.pos;var t:int=s.elapsed_ticks
		await click_right(BACK);assert(w.pos==p and s.elapsed_ticks==t and w.path==[CLEAN,BACK])
		key(KEY_F5);assert(Save.read_slot().state.workers[2]==w)
		print("M03_HALF_RUBBLE_CANCEL_F5 t=",t," at=",p," layers=",s.rubble_depth[PILE]);quit();return
	assert(w.state=="direct_move" and w.path==[CLEAN,BACK] and s.rubble_depth[PILE]==2)
	var t:int=s.elapsed_ticks;var p:Vector2=w.pos;var traversed:Array=[]
	var last:Vector2i=w.cell
	for f in 300:
		if w.state=="idle":break
		g._process(1./30.);frame+=1
		if w.cell!=last:traversed.append(w.cell);last=w.cell
	assert(traversed==[BACK] and w.cell==BACK and w.state=="idle" and s.rubble_depth[PILE]==2 and s.crystals==0 and s.rescued==0)
	print("M03_DOUBLE_RUBBLE_WALK_BACK_RESTORED ticks=",s.elapsed_ticks-t," start=",p," visited=",traversed);quit()
