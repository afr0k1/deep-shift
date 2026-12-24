extends "support/screen_player.gd"
func go():
	root.size=Vector2i(640,400);g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0);await process_frame
	var player:int=g._ambient.get_instance_id();var start:=Time.get_ticks_msec()
	var prev:=0.;var high:=0.;var loop:=false;var stage:=0
	var fast:Button;var slow:Button
	for b in g.hud._flight_buttons:
		if b.text=="+":fast=b
		if b.text=="−":slow=b
	while Time.get_ticks_msec()-start<155000:
		await process_frame
		var p:float=g._ambient.get_playback_position()
		if stage==0 and p>3:
			for n in 3:input_click(fast.get_global_rect().get_center())
			assert(g.speed==2.);stage=1
		elif stage==1 and p>8:
			key(KEY_SPACE);await process_frame;await process_frame
			var freeze:float=g._ambient.get_playback_position();var till:=Time.get_ticks_msec()+1000
			while Time.get_ticks_msec()<till:await process_frame
			assert(absf(freeze-g._ambient.get_playback_position())<.05)
			key(KEY_SPACE);await process_frame;await process_frame
			var r:float=g._ambient.get_playback_position();assert(r>=freeze-.1 and r<freeze+3.);print("UNPAUSE from=",freeze," to=",r);stage=2
		elif stage==2 and p>14:
			for n in 5:input_click(slow.get_global_rect().get_center())
			assert(g.speed==.5);stage=3
		high=maxf(high,p)
		if prev>124 and p<4:loop=true;break
		prev=p
	assert(loop and stage==3 and g._ambient.get_instance_id()==player and not g.sim.finished and not g.sim.failed)
	key(KEY_F5);await process_frame
	var disk:Dictionary=g.MissionSave.read_slot();assert(disk.score_sec>=0 and disk.score_sec<5.)
	print("LIVE_SCORE_WRAP_OK high=",high," after=",disk.score_sec," seconds=",(Time.get_ticks_msec()-start)*.001," node=",player)
	g.queue_free();await process_frame;await process_frame;quit()
