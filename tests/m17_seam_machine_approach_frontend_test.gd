extends "res://tests/m17_paid_seam_digger_frontend_test.gd"
# Start from the genuine earned #63 north-route final F5. Move the same
# paid Digger near the second deposit, not yet at its face. Save in transit.
const SECOND:=Vector2i(7,12)
const STAGING:=Vector2i(8,10)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_digger" and w.get("driver",false) and w.get("vehicle_paid_crystals")==1)
	assert(g.current_id=="m17" and s.resource_priority.get("staged_digger",false) and i>=0 and s.staged_seam_remaining(HOST)==0 and s.staged_seam_remaining(SECOND)==4)
	var w:Dictionary=s.workers[i];var old_bank:int=s.crystals
	var yielded:Array=[];s.staged_seam_yielded.connect(func(p,f,r):yielded.append([p,f,r]))
	if not "cold" in OS.get_cmdline_user_args():
		assert(w.state=="idle" and w.cell==FACE)
		direct(i,STAGING)
		key(KEY_F1);point(SECOND,KEY_1)
		clock_until("paid rig partway along an actual approach edge",func():return w.state=="moving" and w.target==SECOND and w.path.size()>0 and not Vector2(w.pos).is_equal_approx(Vector2(w.cell)),5.)
		assert(yielded.is_empty() and w.progress==0. and w.cell.distance_squared_to(SECOND)>1 and w.path.back().distance_squared_to(SECOND)==1)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.workers[i]==w and slot.state.queued.has(SECOND))
		print("M17_SEAM_MACHINE_MOVING_F5_OK actor=",i," tick=",s.elapsed_ticks," cell=",w.cell," pos=",w.pos," physical route=",w.path," reserve=",old_bank);quit();return
	var slot:=Save.read_slot()
	assert(slot.state.workers[i]==w and w.state=="moving" and w.target==SECOND and w.progress==0. and not Vector2(w.pos).is_equal_approx(Vector2(w.cell)))
	var foot:Vector2i=w.path.back()
	clock_until("same machine reaches southern contact",func():return w.state=="digging" and w.progress>0.,8.)
	assert(w.cell==foot and yielded.is_empty() and w.path.is_empty() and s.staged_seam_remaining(SECOND)==4)
	clock_until("one actual yield after arrival",func():return s.staged_seam_remaining(SECOND)==3,12.)
	assert(yielded==[[SECOND,foot,3]] and s.piles[foot].crystal==1 and s.crystals==old_bank and s.workers[i].vehicle=="small_digger")
	print("M17_SEAM_MACHINE_MOVING_COLD_OK actor=",i," actual dry contact=",foot," tick=",s.elapsed_ticks," bank unchanged, first southern yield once");quit()
