extends "res://tests/m08_standard_camera_rescue.gd"

var joins:Array=[]
var nearest:=INF
var samples:=0

func track():
	g.sim.worker_rescued.connect(func(i,p,water):
		assert(not water and i==g.sim.rescued+2 and p!=g.sim.base)
		joins.append([i,p,g.sim.elapsed_ticks]))
	g.sim.pedestrian_route_motion.connect(func(i,a,b):
		if i<3:return
		var h:=Vector2(g.sim.base)
		var d:=h.distance_to(Geometry2D.get_closest_point_to_segment(h,a,b)) if a!=b else h.distance_to(a)
		nearest=minf(nearest,d);assert(d>1.0))
	observe_step("",0)

func observe_step(_phase:String,_frames:int):
	for i in range(3,g.sim.workers.size()):
		var w:Dictionary=g.sim.workers[i];var d:=Vector2(g.sim.base).distance_to(w.pos)
		nearest=minf(nearest,d);samples+=1
		assert(d>1. and w.cell!=g.sim.base)

func verify_brief():
	var t:int=g.sim.elapsed_ticks
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("вести спасённых на базу не нужно"))
	key(KEY_F4);assert(not g.pause_menu.visible and not g.paused and g.sim.elapsed_ticks==t)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		assert(Campaign.entry("m08",g.completed).unlocked);await launch_row(7,true);g.set_process(false);g._process(0.)
		assert(g.sim.workers.size()==3 and g.sim.stranded.size()==3 and g.sim.rescued==0)
		verify_brief();track();cell(North,KEY_1);cell(South,KEY_1)
		clock_until("two discoveries",func():return g.sim.rescued==2 and g.sim.revealed.has(Last),65.)
		assert(joins.size()==2 and g._unread_found==2 and g.sim.stranded.size()==1 and not g.sim.finished)
		var t:int=g.sim.elapsed_ticks
		clock_until("undisturbed 2/3",func():return g.sim.elapsed_ticks>=t+90,5.)
		assert(joins.size()==2 and g.sim.workers.size()==5 and not g.sim.finished);key(KEY_F5)
		var slot:=Save.read_slot();assert(slot.mission_id=="m08" and slot.state.rescued==2 and slot.state.stranded==g.sim.stranded)
		print("M08_NO_HOME_TWO_OK events=",joins," min_HQ=",nearest," samples=",samples," remaining=",slot.state.stranded," tick=",g.sim.elapsed_ticks)
		quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m08" and g._unread_found==0 and g._found_notice_pending.is_empty() and g.sim.rescued==2 and g.sim.workers.size()==5 and not g.sim.finished)
	if "audit" in args or "check" in args:
		var slot:=Save.read_slot()
		for issue in ["extra_rescue","extra_site","fake_site","missing_worker","premature_win","wrong_goal"]:
			var edit:=slot.duplicate(true);var st:Dictionary=edit.state
			match issue:
				"extra_rescue":st.rescued=3
				"extra_site":st.stranded.append(st.stranded[0])
				"fake_site":st.stranded[0]=st.base
				"missing_worker":st.workers.pop_back()
				"premature_win":st.finished=true
				"wrong_goal":st.rescue_goal=2
			var accepted:=not Save._prepare(edit).is_empty()
			print("M08_RECORD_COPY ",issue," accepted=",accepted)
			if "check" in args:assert(not accepted)
		print("M08_RECORD_AUDIT_OK");quit();return
	verify_brief();track();var last:Vector2i=g.sim.stranded[0]
	if "wait" in args:
		clock_until("no discovery without a third opening",func():return g.sim.failed,150.)
		assert(joins.is_empty() and g.sim.rescued==2 and g.sim.workers.size()==5 and g._unread_found==0 and not g.sim.finished and g.sim.oxygen_remaining==0)
		print("M08_NO_HOME_LOSS_OK tick=",g.sim.elapsed_ticks," min_HQ=",nearest," samples=",samples);quit();return
	point(Last);clock_until("third discovered",func():return g.sim.finished,80.)
	assert(joins==[[5,last,g.sim.elapsed_ticks]] and g.sim.rescued==3 and g.sim.workers.size()==6 and g.sim.stranded.is_empty())
	assert(g._unread_found==1 and g.hud._victory.visible and g.hud._result.text=="Найдено шахтёров: 3 из 3.")
	var t:int=g.sim.elapsed_ticks
	for i in 120:g._process(1./30.);observe_step("",i)
	assert(joins.size()==1 and g._unread_found==1 and g.sim.rescued==3 and g.sim.elapsed_ticks==t)
	print("M08_NO_HOME_WIN_OK discovery_and_victory_tick=",t," site=",last," positions=",[g.sim.workers[3].pos,g.sim.workers[4].pos,g.sim.workers[5].pos]," HQ=",g.sim.base," min_HQ=",nearest," samples=",samples," radio=",g._unread_found)
	quit()
