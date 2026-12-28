extends "res://tests/m11_two_docks_frontend_test.gd"
const NOTE:="user://dual_rider_route.bin"
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var args:=OS.get_cmdline_user_args()
	var a:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider" and w.ferry_home==NEAR_WATER)
	var b:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider" and w.ferry_home==FAR_WATER)
	assert(a>=0 and b>=0 and a!=b)
	var near:Dictionary=g.sim.workers[a];var far:Dictionary=g.sim.workers[b]
	var backwards:bool="reverse" in args or "turn" in args
	var desired:=Vector2i(7,11) if "turn" in args else Vector2i(6,10) if backwards else Vector2i(10,10)
	var other:=Vector2i(11,8)
	if "cold" in args:
		var file:=FileAccess.open(NOTE,FileAccess.READ);var d:Dictionary=file.get_var();file.close()
		print("RIDER_COLD_LIVE ",[near.pos,near.path,far.pos,far.path,g.sim.elapsed_ticks]," saved=",d.route)
		assert([near.pos,near.path,far.pos,far.path,g.sim.elapsed_ticks]==d.route)
		var prev:Vector2=near.pos;var stayed:=false
		for i in 800:
			g._process(1./30.)
			var delta:Vector2=Vector2(near.pos)-prev
			assert(delta.length()<.201 and (absf(delta.x)<.001 or absf(delta.y)<.001))
			if delta.length()>.001 and not stayed:
				assert(signf(delta.x)==(-1. if backwards else 1.))
				stayed=true
			prev=near.pos
			if near.state=="idle" and far.state=="idle":break
		assert(stayed and near.cell==desired and far.cell==other and g.sim.water_rescued==0 and g.sim.crystals==d.stock)
		print("RIDER_RETARGET_COLD_OK branch=",args," final=",near.cell,"/",far.cell);quit();return
	assert(near.state=="idle" and far.state=="idle" and near.cell==NEAR_WATER and far.cell==FAR_WATER)
	assert(pick_rig(g.world.fleets[b],b));move_at(other);assert(far.state=="rider_manual_move" and far.target==other)
	assert(pick_rig(g.world.fleets[a],a));move_at(Vector2i(9,10));assert(near.state=="rider_manual_move")
	clock_until("both commissioned boats physically under way",func():return near.pos.distance_to(Vector2(NEAR_WATER))>.4 and far.pos.distance_to(Vector2(FAR_WATER))>.4,3.)
	var p:Vector2=near.pos;var anchor:Vector2i=near.cell;var prior:Vector2=far.pos;var tick:int=g.sim.elapsed_ticks
	var stock:int=g.sim.crystals;var fog:Dictionary=g.sim.revealed.duplicate()
	move_at(desired)
	print("RIDER_RETARGET_MEASURE before=",p," after=",near.pos," displacement=",Vector2(near.pos).distance_to(p)," first=",near.path," other=",far.pos)
	assert(near.target==desired and g.sim.elapsed_ticks==tick and prior==far.pos and fog==g.sim.revealed and stock==g.sim.crystals)
	if "old" in args:
		assert(near.pos==Vector2(anchor) and p.distance_to(near.pos)>.4)
		print("RIDER_RETARGET_OLD_SNAP");quit();return
	assert(near.pos==p and near.path.front()==(anchor if backwards else anchor+Vector2i.RIGHT))
	key(KEY_SPACE);for i in 32:g._process(1./30.)
	assert(near.pos==p and far.pos==prior and g.sim.elapsed_ticks==tick);key(KEY_SPACE)
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.state.workers[a].pos==p and slot.state.workers[b].pos==prior and slot.state.workers[a].target==desired)
	if "reverse" in args:
		for wrong in ["center","diagonal","beyond","dry","repeat","hidden","skip"]:
			var bad:Dictionary=slot.duplicate(true);var x:Dictionary=bad.state.workers[a]
			match wrong:
				"center":x.pos=Vector2(anchor)
				"diagonal":x.pos=Vector2(anchor)+Vector2(.2,.2)
				"beyond":x.pos=Vector2(anchor)+Vector2(1.2,0.)
				"dry":x.pos=Vector2(anchor)+Vector2(0.,-.45)
				"repeat":x.path.insert(1,anchor)
				"hidden":bad.state.revealed.erase(anchor+Vector2i.RIGHT)
				"skip":x.path=[anchor,anchor+Vector2i(-2,0)]
			assert(Save._prepare(bad).is_empty(),wrong)
		print("RIDER_RETARGET_REJECTED_7")
	var file:=FileAccess.open(NOTE,FileAccess.WRITE);file.store_var({"route":[p,near.path,prior,far.path,tick],"stock":stock});file.close()
	print("RIDER_RETARGET_SAVED branch=",args," positions intact at ",p,"/",prior);quit()
