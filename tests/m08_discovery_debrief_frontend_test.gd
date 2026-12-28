extends "res://tests/m08_discovery_before_home_frontend_test.gd"
var reached:Array=[]
func on_route(i:int,a:Vector2,b:Vector2):
	if i<3:return
	if b.is_equal_approx(Vector2(g.sim.base)) and not reached.has(i):reached.append(i)
func monitor():
	g.sim.pedestrian_route_motion.connect(on_route)
func result_text(tag:String,expected:String):
	var s=g.sim
	assert(g.hud._victory.visible and g.hud._result.text==expected,str(g.hud._result.text))
	var positions:Array=[]
	for i in range(3,s.workers.size()):
		positions.append([i,s.workers[i].pos,s.workers[i].cell,s.workers[i].state])
	print(tag," actual tick=",s.elapsed_ticks," found=",s.rescued," reached HQ=",reached," present at HQ=",positions.filter(func(q):return q[1]==Vector2(s.base)).size()," positions=",positions," HQ=",s.base," heading=",g.hud._report_heading.text," result=",g.hud._result.text," ops=",g.hud._operations.text)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		assert(Campaign.entry("m08",g.completed).unlocked);await launch_row(7,true);g.set_process(false);g._process(0.)
		assert(g.sim.workers.size()==3 and g.sim.stranded.size()==3 and g.sim.rescued==0)
		verify_brief();await preload("res://tests/support/discovery_debrief_checks.gd").active(self,g,"Найдено 0/3");track();monitor();cell(North,KEY_1);cell(South,KEY_1)
		clock_until("two discoveries",func():return g.sim.rescued==2 and g.sim.revealed.has(Last),65.)
		assert(joins.size()==2 and reached.is_empty() and g.sim.stranded.size()==1 and not g.sim.finished and not g.hud._victory.visible)
		var t:int=g.sim.elapsed_ticks
		clock_until("undisturbed 2/3",func():return g.sim.elapsed_ticks>=t+90,5.)
		assert(joins.size()==2 and reached.is_empty() and g.sim.workers.size()==5 and not g.sim.finished);await preload("res://tests/support/discovery_debrief_checks.gd").active(self,g,"Найдено 2/3");key(KEY_F5)
		var slot:=Save.read_slot();assert(slot.mission_id=="m08" and slot.state.rescued==2 and slot.state.stranded==g.sim.stranded)
		print("M08_DISCOVERY_DEBRIEF_TWO_F5_OK tick=",g.sim.elapsed_ticks," events=",joins," no HQ arrival min=",nearest," operations=",g.hud._operations.text);quit();return
	var previous:=Save.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	assert(g.current_id=="m08" and g.sim.rescued==2 and g.sim.workers.size()==5 and not g.sim.finished and previous.state.workers==g.sim.workers and previous.state.elapsed_ticks==g.sim.elapsed_ticks)
	assert(g._unread_found==0 and g._found_notice_pending.is_empty());verify_brief();track();monitor();var last:Vector2i=g.sim.stranded[0]
	if "loss" in args:
		clock_until("natural failure with two found, no HQ arrival",func():return g.sim.failed,150.)
		assert(joins.is_empty() and reached.is_empty() and g.sim.rescued==2 and g.sim.workers.size()==5 and g.sim.oxygen_remaining==0)
		result_text("M08_DISCOVERY_DEBRIEF_FAILURE_OK","Найдено шахтёров: 2 из 3.");await preload("res://tests/support/recovery_report_checks.gd").verify(self,g,"Воздух закончился","Найдено шахтёров: 2 из 3.");quit();return
	point(Last);clock_until("third discovered",func():return g.sim.finished,80.)
	assert(joins==[[5,last,g.sim.elapsed_ticks]] and reached.is_empty() and g.sim.rescued==3 and g.sim.workers.size()==6 and g.sim.stranded.is_empty())
	var t:int=g.sim.elapsed_ticks
	result_text("M08_DISCOVERY_DEBRIEF_WIN_OK","Найдено шахтёров: 3 из 3.")
	assert(g.hud._operations.text.contains("Найдено 3/3") and g._unread_found==1)
	await preload("res://tests/support/recovery_report_checks.gd").verify(self,g,"Группа найдена","Найдено шахтёров: 3 из 3.")
	for i in 120:g._process(1./30.);observe_step("",i)
	assert(reached.is_empty() and joins.size()==1 and g.sim.elapsed_ticks==t)
	quit()
