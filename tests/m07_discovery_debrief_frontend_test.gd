extends "res://tests/m07_standard_camera_dry_search.gd"
const Save=preload("res://game/mission_save.gd")
const HOVER:=Vector2i(19,10)
const LAST:=Vector2i(22,11)
var discoveries:Array=[]
var arrivals:Array=[]
func observe():
	g.sim.worker_rescued.connect(func(i,p,water):discoveries.append([i,p,water,g.sim.elapsed_ticks]))
	g.sim.pedestrian_route_motion.connect(func(i,a,b):
		if discoveries.any(func(q):return q[0]==i) and b.is_equal_approx(Vector2(g.sim.base)):arrivals.append([i,g.sim.elapsed_ticks]))
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		assert(Campaign.entry("m07",g.completed).unlocked and not g.completed.is_empty());await launch_row(6,true)
		g.set_process(false);g._process(0.);assert(g.current_id=="m07" and g.world.view_mode=="top")
		observe();assert(g.sim.stranded==[LAST] and not g.sim.revealed.has(HOVER) and not g.sim.revealed.has(LAST))
		point(Vector2i(5,14));clock_until("southeast bank",func():return g.sim.revealed.has(Vector2i(19,13)),300.)
		assert(not g.sim.revealed.has(LAST) and not g.sim.finished and discoveries.is_empty())
		point(Vector2i(19,13));clock_until("abandoned vehicle",func():return g.sim.revealed.has(HOVER),300.)
		assert(g.sim.parked_vehicles[HOVER].kind=="hover_scout" and not g.sim.finished and g.sim.rescued==0 and discoveries.is_empty() and not g.hud._victory.visible)
		assert(g.sim.message.contains("Hover Scout"));await preload("res://tests/support/discovery_debrief_checks.gd").active(self,g,"Найдено 0/1");key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.rescued==0 and slot.state.stranded==[LAST] and slot.state.revealed.has(HOVER) and not slot.state.finished and slot.state.parked_vehicles[HOVER].kind=="hover_scout")
		print("M07_DISCOVERY_DEBRIEF_CLUE_F5_OK tick=",g.sim.elapsed_ticks," parked=",HOVER," found people=",g.sim.rescued," no result visible; status=",g.sim.message," ops=",g.hud._operations.text);quit();return
	var old:=Save.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.);g.world.render(g.sim,0.);await process_frame
	var s=g.sim;assert(g.current_id=="m07" and s.rescued==0 and s.stranded==[LAST] and s.revealed==old.state.revealed and s.workers==old.state.workers and s.elapsed_ticks==old.state.elapsed_ticks and s.parked_vehicles[HOVER].kind=="hover_scout" and not s.finished and not g.hud._victory.visible)
	assert(g._unread_found==0 and g._found_notice_pending.is_empty());var crew:int=s.workers.size();observe()
	point(Vector2i(20,10));clock_until("stranded miner",func():return s.finished,300.)
	assert(s.rescued==1 and s.workers.size()==crew+1 and not s.failed and s.delivered_crystals==0 and s.water_rescued==0 and g.hud._victory.visible)
	var rescued:Dictionary=s.workers[crew]
	assert(discoveries==[[crew,LAST,false,s.elapsed_ticks]] and arrivals.is_empty() and rescued.cell==LAST and rescued.pos==Vector2(LAST) and rescued.cell!=s.base and s.parked_vehicles[HOVER].kind=="hover_scout")
	var expected:String="Найдено шахтёров: 1 из 1."
	assert(g.hud._result.text==expected and g.hud._operations.text.contains("Найдено 1/1") and g._unread_found==1,str(g.hud._result.text))
	await preload("res://tests/support/recovery_report_checks.gd").verify(self,g,"Шахтёр найден",expected)
	var t:int=s.elapsed_ticks;for f in 120:g._process(1./30.)
	assert(s.elapsed_ticks==t and rescued.pos==Vector2(LAST) and arrivals.is_empty() and discoveries.size()==1)
	print("M07_DISCOVERY_DEBRIEF_WIN_OK tick=",t," vehicle clue remains parked, actual person found immediately, HQ arrivals=",arrivals," pos=",rescued.pos," HQ=",s.base," heading=",g.hud._report_heading.text," result=",g.hud._result.text," ops=",g.hud._operations.text);quit()
