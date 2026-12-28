extends "res://tests/support/screen_player.gd"
# Branch from an isolated genuine M04 F5 taken during physical mixed funding.
# No fabricated campaign unlock, oxygen setting, resource or worker mutation.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const SITE:=Vector2i(1,2)

func inspect_at(p:Vector2i,k:Key):
	key(k)
	var at:=Vector2.INF
	# Construction cells at the extreme west wall can be obscured by the
	# miner currently lowering his load; turn the normal top-view camera
	# to the visible side of the actual foundation, without advancing time.
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,angle);g.world.render(g.sim,0.)
		for z in [-.43,-.28,0.,.28,.43]:
			for x in [-.43,-.28,0.,.28,.43]:
				for y in [.04,.18,.42,.8,1.3,1.7]:
					var v:Vector2=g.world.cam.unproject_position(Vector3(p.x+x,y,p.y+z))
					if not Rect2(330,120,570,360).has_point(v):continue
					if g.world._pick(v)==p and g.world._pick_miner(v,g.world._pick_distance_sq)<0:at=v;break
				if at.is_finite():break
			if at.is_finite():break
		if at.is_finite():break
	assert(at.is_finite(),"No visible selectable foundation "+str(p))
	input_click(at);g._process(0.);await process_frame

func get_site()->Dictionary:return g.sim.construction_sites.get(SITE,{})
func carriers()->Array:return g.sim.workers.filter(func(w):return w.supply_site==SITE and w.state=="supply_deliver")
func units(kind:String)->Vector2i:return Vector2i(1,0) if kind=="ore" else Vector2i(0,1) if kind=="crystal" else Vector2i.ZERO
func stock(p:Vector2i)->Vector2i:
	var d:Dictionary=g.sim.piles.get(p,{})
	return Vector2i(d.get("ore",0),d.get("crystal",0))
func accounted_total()->Vector2i:
	var s=g.sim
	var out:=Vector2i(s.ore,s.crystals)
	for p:Vector2i in s.piles:out+=stock(p)
	for w:Dictionary in s.workers:out+=units(w.cargo)
	if get_site().has("field_bill"):
		out+=Vector2i(get_site().field_bill.bank)+Vector2i(get_site().field_bill.placed)
	return out
func drop_point(w:Dictionary)->Vector2i:
	# Ask legal floor using the real current half-edge, treating the
	# selected construction cell as vacated exactly at confirmation.
	var s=g.sim
	var refunds:=1 if w.field_bill_source==s.base and w.cargo=="crystal" else 0
	var point:Vector2i=w.cell
	if not w.path.is_empty() and Vector2(w.pos).distance_to(Vector2(w.path.front()))<Vector2(w.pos).distance_to(Vector2(point)):point=w.path.front()
	for p in [point,w.cell]:
		if p==SITE or s._loose_cargo_floor(p,refunds):return p
	for d:Vector2i in Sim.DIRECTIONS:
		var p:Vector2i=w.cell+d
		if p==SITE or s._loose_cargo_floor(p,refunds):return p
	return Sim.NONE

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var args:=OS.get_cmdline_user_args()
	assert(g.current_id=="m04" and s.resource_priority.get("field_site_supply",false) and s.voluntary_evacuation_enabled())
	assert(not s.finished and not s.failed and s.oxygen_remaining>0. and s.oxygen_rate()<0. and s.structures.values().any(func(b):return b.kind=="power_station" and b.powered))
	if "cancel" in args:
		assert(get_site().has("field_bill") and not s.structures.has(SITE))
		clock_until("one physical material set down, another still carried",func():return get_site().get("delivered",0)>0 and not carriers().is_empty(),25.)
		assert(get_site().delivered<get_site().total and not carriers().is_empty() and not s.finished and not s.failed)
		var index:int=s.workers.find_custom(func(w):return w.supply_site==SITE and w.state=="supply_deliver")
		assert(index>=0 and s.active_worker_count()>1)
		var before_tick:int=s.elapsed_ticks;var before_air:float=s.oxygen_remaining;var before_rate:float=s.oxygen_rate()
		var before_count:int=s.active_worker_count();var before_bill:Dictionary=get_site().field_bill.duplicate(true)
		var before_stock:=Vector2i(s.ore,s.crystals);var before_total:=accounted_total();var before_credit:int=s.delivered_crystals
		var carried:Array=carriers()
		var before_floor:Dictionary={};var drops:Dictionary={}
		for p:Vector2i in s.piles:before_floor[p]=stock(p)
		drops[SITE]=Vector2i(before_bill.placed)
		for w:Dictionary in carried:
			var drop:=drop_point(w);assert(drop!=Sim.NONE,"M04 standard route has a local dry drop tile")
			drops[drop]=drops.get(drop,Vector2i.ZERO)+units(w.cargo)
		var selected:Dictionary=s.workers[index]
		g.world.focus_cell(selected.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(index));g._process(0.);await process_frame
		assert(g.hud._miner_evacuation.is_visible_in_tree() and g.hud._miner_evacuation.disabled and not s.can_evacuate_worker(index))
		input_click(g.hud._miner_evacuation.get_global_rect().get_center());await process_frame
		assert(not g._evacuation_dialog.visible and s.active_worker_count()==before_count and s.workers[index].cargo==selected.cargo)
		assert(s.elapsed_ticks==before_tick and s.oxygen_remaining==before_air and get_site().field_bill==before_bill)
		await inspect_at(SITE,KEY_1)
		assert(g._selected_structure==SITE)
		assert(g.hud._site_cancel.is_visible_in_tree() and not g.hud._site_cancel.disabled)
		input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not s.construction_sites.has(SITE) and not s.structures.has(SITE) and not s.failed and not s.finished and not g.hud._victory.visible)
		assert(s.workers.all(func(w):return w.supply_site!=SITE and not w.has("field_bill_kind") and not w.has("field_bill_source")))
		assert(before_tick==s.elapsed_ticks and before_air==s.oxygen_remaining and before_rate==s.oxygen_rate() and before_count==s.active_worker_count())
		assert(Vector2i(s.ore,s.crystals)==before_stock+Vector2i(before_bill.bank) and accounted_total()==before_total and s.delivered_crystals==before_credit)
		for p:Vector2i in before_floor:assert(stock(p)==before_floor[p]+drops.get(p,Vector2i.ZERO), str(p))
		for p:Vector2i in drops:assert(stock(p)==before_floor.get(p,Vector2i.ZERO)+drops[p],str(p))
		if s.expedition_ore_delivered()>=0:
			assert(s.expedition_ore_delivered()==0 and s.expedition_buildings_completed()==2)
			for p:Vector2i in drops:
				assert(s.expedition_economy_history.return_piles.get(p,0)==drops[p].x)

		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m04" and not slot.state.construction_sites.has(SITE) and not slot.state.structures.has(SITE))
		assert(slot.state.oxygen_remaining==before_air and slot.state.delivered_crystals==before_credit and slot.state.piles==s.piles)
		print("M04_EMERGENCY_FIELD_SUPPLY_CANCEL_OK busy evacuation denied; actual partial/site and carried minerals returned only physically ",drops," conserved ",before_total," air unchanged ",before_air," tick ",before_tick);quit();return

	assert(not s.construction_sites.has(SITE) and not s.structures.has(SITE) and s.workers.all(func(w):return not w.has("field_bill_kind")))
	var before_total:=accounted_total();var initial_air:float=s.oxygen_remaining;var initial_tick:int=s.elapsed_ticks;var initial_credit:int=s.delivered_crystals
	if "loss" in args:
		var previous:Array=g.completed.duplicate()
		clock_until("no station after cancellation, oxygen really expires",func():return s.failed,180.)
		assert(s.oxygen_remaining==0. and not s.finished and g.hud._victory.visible and g.hud._report_heading.text=="Воздух закончился")
		assert(not s.structures.values().any(func(b):return b.kind=="support_station") and s.construction_sites.is_empty() and accounted_total()==before_total and s.delivered_crystals==initial_credit)
		assert(s.elapsed_ticks>initial_tick and initial_air>0.)
		input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame
		assert(g.menu.visible and g.completed==previous)
		print("M04_EMERGENCY_FIELD_SUPPLY_REAL_LOSS_OK no phantom station; "+str(initial_air)+" oxygen genuinely depleted; report returned to mission list without new victory");quit();return
	assert("rebuild" in args)
	# There may be a miner finishing his current edge after cancellation.
	clock_until("crew free on physical ground",func():return s.workers.all(func(w):return w.state=="idle" or w.state=="evacuated"),20.)
	var alternatives:Array=[]
	for p:Vector2i in [Vector2i(2,2),Vector2i(2,4),Vector2i(3,3),Vector2i(1,1),Vector2i(3,2),Vector2i(3,4),Vector2i(2,5)]:
		var preview:Dictionary=s.single_cell_placement_preview(p,"support_station")
		if preview.get("role","")=="valid" and p!=SITE:alternatives.append(p)
	assert(not alternatives.is_empty(),"No legal alternate support footprint")
	var replacement:Vector2i=alternatives[0];await inspect_at(replacement,KEY_5)
	assert(s.construction_sites.has(replacement) and not s.structures.has(replacement) and not s.finished and not s.structures.has(SITE))
	clock_until("rebuilt alternative station actually receives all materials",func():return s.finished,110.)
	assert(s.structures[replacement].powered and not s.failed and not s.structures.has(SITE) and s.oxygen_remaining>0. and s.delivered_crystals==initial_credit)
	# Exactly one real 2 ore + 1 crystal site consumes its paid materials.
	assert(accounted_total()==before_total-Vector2i(2,1))
	if s.expedition_ore_delivered()>=0:
		assert(s.expedition_ore_delivered()==0 and s.expedition_buildings_completed()==3)
		for p:Vector2i in s.expedition_economy_history.return_piles:
			assert(s.expedition_economy_history.return_piles[p]<=s.piles.get(p,{}).get("ore",0))

	print("M04_EMERGENCY_FIELD_SUPPLY_REBUILT_OK actual new support station at ",replacement," after physical cancellation; air=",s.oxygen_remaining," ticks=",s.elapsed_ticks," no extra crystal credit");quit()
