extends "res://tests/support/screen_player.gd"
# Real M02 with the existing mixed reserve and staged road, not stock injection.
const Save=preload("res://game/mission_save.gd")
const GATE=Campaign.PATH_TO_POWER_GATE
const POOL=Campaign.PATH_TO_POWER_RESERVE
const ROAD:=Vector2i(1,4)
const DIG:=Vector2i(8,4)
const DEFAULT:=["dig","clear","build","haul"]
const SPLIT:=["crystal","build","dig","clear","ore"]

func check(ok:bool,detail:String)->bool:
	if not ok:
		push_error("SPLIT_RESOURCE_PRIORITY_FAILED "+detail)
		quit(1)
	return ok

func press(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	g.set_process(false)

func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode)
	g.world.tile_pressed.emit(c)
	g._process(0.)

func tick(n:int):
	for _i in n:
		g.sim.advance(.05);g._update_fog()
	g._process(0.)

func wait_for(done:Callable,detail:String,n:=6000)->bool:
	for _i in n:
		if done.call():break
		g.sim.advance(.05);g._update_fog()
	g._process(0.)
	return check(done.call(),detail+" / "+str(g.sim.message))

func crystal_claims()->int:
	return g.sim.workers.filter(func(w):return w.state in ["collecting","hauling","cargo_waiting"] and (w.pile_kind=="crystal" or w.cargo=="crystal")).size()

func ore_claims()->int:
	return g.sim.workers.filter(func(w):return w.state in ["collecting","hauling","cargo_waiting"] and (w.pile_kind=="ore" or w.cargo=="ore")).size()

func site_claims()->int:
	return g.sim.workers.filter(func(w):return w.supply_site==ROAD and w.state in ["supply_pickup","supply_deliver"]).size()

func available_site(kind:String,prefer:Vector2i)->Vector2i:
	var candidates:Array=[prefer]
	for c in g.sim.cells.keys():
		if c!=prefer:candidates.append(c)
	candidates.sort_custom(func(a,b):return a.distance_squared_to(prefer)<b.distance_squared_to(prefer))
	for c in candidates:
		if g.sim.single_cell_placement_preview(c,kind).get("role","")=="valid":
			return c
	return Vector2i(-1,-1)

func get_job_desk():
	if not g.hud._jobs_open:await press(g.hud._job_disclosure)

func split_on():
	await press(g.hud._split_jobs_button)
	await get_job_desk()

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args or "ore_first" in args:
		g.completed=["m01"];g._show_menu();await process_frame
		await launch_row(1);g.set_process(false)
		if not check(g.current_id=="m02" and g.sim.job_order==DEFAULT,"normal default M02 desk preserved"):return
		# Stop only automatic collection; mine the existing optional gate.
		await press(g.hud._auto_button)
		if not check(not g.sim.auto_collect and g.sim.revealed.has(GATE),"optional known gate and auto off"):return
		cell(GATE,KEY_1)
		if not wait_for(func():return g.sim.revealed.has(POOL) and g.sim.workers.all(func(w):return w.state=="idle"),"real gate mining"):return
		if not check(g.sim.piles[POOL].ore==12 and g.sim.piles[POOL].crystal==2 and g.sim.piles[Vector2i(4,3)].ore==8,"real mixed reserve and existing ore"):return
		await split_on()
		if not check(g.sim.job_order==["dig","clear","build","crystal","ore"] and g.sim.split_resource_jobs(),"opt-in expands exact row"):return
		var rows:Dictionary=g.hud._job_rows
		await press(rows.crystal[3]);await press(rows.build[1]);await press(rows.build[1])
		if not check(g.sim.job_order==SPLIT,"rank crystals above construction, ore below dig"):return
		# Pause both job categories briefly while placing legitimate waiting
		# work. Then enable all before the next dispatch.
		await press(rows.build[0]);await press(rows.dig[0])
		act("upgrade",g.sim.base)
		act("road",ROAD)
		if not check(g.sim.construction_sites.has(ROAD) and g.sim.revealed.has(DIG),"real paid staged road and revealed ore/crystal seam"):return
		act("dig",DIG)
		if not check(DIG in g.sim.queued,"real queued drill"):return
		if "ore_first" in args:await press(rows.ore[3])
		await press(rows.build[0]);await press(rows.dig[0]);await press(g.hud._auto_button)
		tick(2)
		if "ore_first" in args:
			if not check(g.sim.job_order==["ore","crystal","build","dig","clear"] and ore_claims()==3 and crystal_claims()==0 and site_claims()==0,"ore independently outranks the other resources and waiting construction"):return
			await press(rows.ore[0])
			if not check(not g.sim.job_enabled("ore") and ore_claims()==3,"pausing waiting ore preserves three committed claims"):return
			key(KEY_F5);var slot:=Save.read_slot()
			if not check(not slot.is_empty() and slot.state.job_order.front()=="ore" and not slot.state.resource_priority.ore_enabled,"cold reverse ranking stored"):return
			print("SPLIT_M02_ORE_FIRST_COLD_READY")
			quit(0);return
		if not check(g.sim.job_order==SPLIT and crystal_claims()==2 and site_claims()==1 and g.sim.workers.all(func(w):return w.pile_kind!="ore" and w.target!=DIG),"two crystal carriers + one paid builder before ore/dig; "+str(g.sim.workers.map(func(w):return [w.state,w.pile_kind,w.supply_site,w.target]))):return
		await press(rows.crystal[0])
		if not check(not g.sim.job_enabled("crystal") and g.sim.job_enabled("ore") and crystal_claims()==2,"pause crystal dispatch, committed loads continue"):return
		key(KEY_F5);var data:=Save.read_slot()
		if not check(data.state.job_order==SPLIT and not data.state.resource_priority.crystal_enabled and crystal_claims()==2,"split order and committed claims persisted"):return
		var bad:=data.duplicate(true);bad.state.job_order[4]="haul"
		if not check(Save._prepare(bad).is_empty(),"mixed combined/split invalid order accepted"):return
		bad=data.duplicate(true);bad.state.job_order[4]="crystal"
		if not check(Save._prepare(bad).is_empty(),"duplicate split rank accepted"):return
		bad=data.duplicate(true);bad.state.resource_priority["paused_jobs"]=4
		if not check(Save._prepare(bad).is_empty(),"phantom combined haul bit accepted"):return
		print("SPLIT_M02_DISPATCH_COLD_READY two crystal claims, one paid site, ore untouched")
	elif "ore_finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m02" and g.sim.job_order==["ore","crystal","build","dig","clear"] and not g.sim.job_enabled("ore") and ore_claims()==3 and crystal_claims()==0,"cold three ore claims retained"):return
		var stock:int=g.sim.ore
		if not wait_for(func():return g.sim.ore==stock+3 and ore_claims()==0 and (crystal_claims()>0 or g.sim.delivered_crystals>0) and (site_claims()>0 or g.sim.roads.get(ROAD,false)),"three committed ore loads finish, then crystals/paid work start"):return
		if not check(g.sim.piles[Vector2i(4,3)].ore==5 and not g.sim.job_enabled("ore"),"no new ore collection while paused"):return
		print("SPLIT_M02_ORE_FIRST_COLD_OK ",stock,"->",g.sim.ore," then crystals and road")
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m02" and g.sim.job_order==SPLIT and not g.sim.job_enabled("crystal") and g.sim.job_enabled("ore") and crystal_claims()==2 and site_claims()==1,"cold exact split/claims"):return
		if not wait_for(func():return g.sim.delivered_crystals==2 and g.sim.roads.get(ROAD,false),"two previous actual deliveries and road completed"):return
		if not wait_for(func():return g.sim.piles.has(DIG) and g.sim.cells[DIG] in ["floor","rubble"],"new actual drill while ore below"):return
		if not check(g.sim.piles[DIG].crystal>0 and not g.sim.job_enabled("crystal") and g.sim.workers.all(func(w):return w.pile_cell!=DIG or w.pile_kind!="crystal"),"automatic disabled category does not claim new crystal"):return
		var before:int=g.sim.delivered_crystals
		act("collect",DIG)
		if not wait_for(func():return g.sim.delivered_crystals>before,"explicit manual marked crystal still delivered"):return
		await get_job_desk()
		await press(g.hud._split_jobs_button)
		if not check(g.sim.job_order==["haul","build","dig","clear"] and g.sim.resource_priority.first=="crystal" and not g.sim.resource_priority.crystal_enabled,"explicit merge keeps highest rank and resource switch"):return
		await press(g.hud._split_jobs_button)
		if not check(g.sim.job_order==["crystal","ore","build","dig","clear"],"explicit split expands merged rank"):return
		await press(g.hud._job_reset)
		if not check(g.sim.job_order==DEFAULT and g.sim.resource_priority_info().first=="map" and g.sim.resource_priority.crystal_enabled and g.sim.resource_priority.ore_enabled,"desktop reset normalizes the split desk to original default"):return
		print("SPLIT_M02_COLD_MANUAL_RESET_OK real deliveries=",g.sim.delivered_crystals," ore=",g.sim.ore)
		# Complete the same M02 after using/resuming the new desk; normal
		# mission constraints remain, no target or resource adjustments.
		var pad:=available_site("teleport_pad",Vector2i(1,3))
		if not check(pad!=Vector2i(-1,-1),"legal regular pad site"):return
		act("teleport_pad",pad)
		if not wait_for(func():return g.sim.structures.has(pad),"actual pad construction"):return
		act("upgrade",pad)
		if not check(g.sim.structures[pad].level==2,"regular pad level II"):return
		var road2:=available_site("road",Vector2i(2,5))
		if not check(road2!=Vector2i(-1,-1),"valid second road"):return
		act("road",road2)
		if not wait_for(func():return g.sim.roads.get(road2,false),"actual second road"):return
		var plant:=available_site("power_station",Vector2i(2,6))
		if not check(plant!=Vector2i(-1,-1),"legal power station site"):return
		act("power_station",plant)
		if not wait_for(func():return g.sim.workers.any(func(w):return w.supply_site==plant and w.state=="supply_deliver" and w.cargo=="ore"),"real material on way to plant"):return
		key(KEY_F5)
		var data:=Save.read_slot()
		if not check(data.state.construction_sites.has(plant) and data.state.job_order==DEFAULT,"normal mission continues after new desk"):return
		print("SPLIT_M02_POWER_SITE_COLD_READY ",plant)
	elif "win" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m02" and g.sim.job_order==DEFAULT and g.sim.construction_sites.values().any(func(site):return site.kind=="power_station"),"real cold plant work after resetting split"):return
		if not wait_for(func():return g.sim.finished and g.sim._has_powered_building("power_station"),"actual M02 final victory"):return
		print("SPLIT_M02_WIN_AFTER_COLD_DESK_RESET")
	elif "layout" in args:
		# The user can reach every resource-specific row in the ordinary
		# interface at short and wide sizes, and the controls are distinct.
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=size
			await process_frame;await process_frame
			g.completed=["m01"];g._show_menu();await process_frame
			await launch_row(1);g.set_process(false)
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);await process_frame
				if not g.sim.split_resource_jobs():await split_on()
				await get_job_desk()
				var controls:Array=[]
				for id in g.sim.job_order:
					for control in g.hud._job_rows[id]:controls.append(control)
				controls.append(g.hud._split_jobs_button);controls.append(g.hud._job_reset)
				controls.append(g.hud._job_disclosure);controls.append(g.hud._auto_button)
				var rect:=root.get_visible_rect()
				for i in controls.size():
					var a:Button=controls[i]
					if not check(a.is_visible_in_tree() and rect.grow(.5).encloses(a.get_global_rect()),"split control outside screen "+a.text+" "+str(size)+" "+density):return
					for j in range(i+1,controls.size()):
						if not check(not a.get_global_rect().intersects(controls[j].get_global_rect()),"split desk controls collide "+a.text+" "+str(a.get_global_rect())+" "+controls[j].text+" "+str(controls[j].get_global_rect())):return
				for panel in [g.hud._head,g.hud._foot,g.hud._steering,g.hud._rail,g.hud._flight]:
					if not check(not g.hud._priority.get_global_rect().intersects(panel.get_global_rect()),"split desk blocks existing panel "+str(panel.name)+" "+str(panel.get_global_rect())+" "+str(g.hud._priority.get_global_rect())):return
				print("SPLIT_DESK_LAYOUT_OK ",size," ",density," desk=",g.hud._priority.get_global_rect())
		print("SPLIT_DESK_12_LAYOUTS_OK")
	quit(0)
