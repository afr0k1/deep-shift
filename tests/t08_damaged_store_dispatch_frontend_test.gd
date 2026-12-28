extends "res://tests/support/lesson_screen_player.gd"
const STORE:=Vector2i(3,7)
func go():
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_lesson(7)
	else:
		root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		g.set_process(false);g._process(0.)
	var s=g.sim;var m:Dictionary=s.monsters[0];var hits:Array=[];var bell:Array=[]
	var hit:=func(c,k,h,cause):hits.append([c,k,h,cause])
	s.structure_damaged.connect(hit);s.defense_alarm_changed.connect(func(on):bell.append(on))
	assert(g.current_id=="t08" and s.classic_store_strike() and s.crystals==1 and not g._threat_notices.has("damage"))
	if "fresh" in a:
		clock_until("real T08 windup reaches the store before contact",func():return m.has("store_strike_remaining") and m.store_strike_remaining<.53,35.)
		assert(m.store_strike_remaining>s.ROCK_STORE_CONTACT_AT and not s.defense_alert_active and not s.structures[STORE].has("integrity") and not g._threat_notices.has("damage"))
		key(KEY_F5);assert(Save.read_slot().state.monsters[0]==m)
		print("T08_DANGER_WINDUP_F5 no false alarm or damage dispatch");quit();return
	assert(m.has("store_strike_remaining") and s.structures[STORE].get("integrity",100)==100)
	for target in [90,80,70,60,50]:
		clock_until("actual next store contact to "+str(target),func():return s.structures[STORE].get("integrity",100)==target,35.)
		var n:int=(100-target)/10
		assert(g._threat_notices.damage.count==n and hits.size()==n and hits.back()==[STORE,"tool_store",target,"strike"] and g._threat_notices.damage.site==STORE)
		assert(g._threat_notices.damage.detail.contains(str(target)+"% после удара.") and s.crystals==1 and not s.finished and bell==[true])
	clock_until("protected store exits fifth hit animation",func():return not m.has("store_strike_remaining"),5.)
	clock_until("sixth real windup, protected integrity floor",func():return m.has("store_strike_remaining"),35.)
	clock_until("sixth contact has physically passed",func():return m.get("store_strike_remaining",1.)<=s.ROCK_STORE_CONTACT_AT,3.)
	assert(s.structures[STORE].integrity==50 and g._threat_notices.damage.count==5 and hits.size()==5 and bell==[true])
	assert(s.crystals==1 and s.monsters_repelled==0 and not s.finished)
	print("T08_DANGER_ONLY_REAL_DAMAGE 100→50, five notices, sixth contact protected, one alarm; no stock or score effect")
	quit()
