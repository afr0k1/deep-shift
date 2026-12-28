extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const SITE=Vector2i(1,4)
const ORE=Vector2i(3,3)
const CRYSTAL=Vector2i(2,4)
const HIDDEN=Vector2i(9,2)
const DEPOT=Vector2i(2,3)
const BARRIER=Vector2i(7,3)
var events:Array=[]
func site()->Dictionary:return g.sim.construction_sites.get(SITE,{})
func carriers()->Array:return g.sim.workers.filter(func(w):return w.supply_site==SITE and w.state=="supply_deliver")
func intakes()->Array:return g.sim.workers.filter(func(w):return w.supply_site==SITE and w.state=="supply_pickup")
func stock(p:Vector2i)->Vector2i:
	var d:Dictionary=g.sim.piles.get(p,{})
	return Vector2i(d.get("ore",0),d.get("crystal",0))
func units(kind:String)->Vector2i:return Vector2i(1,0) if kind=="ore" else Vector2i(0,1) if kind=="crystal" else Vector2i.ZERO
func mineral_total()->Vector2i:
	var total:=Vector2i(g.sim.ore,g.sim.crystals)
	for p:Vector2i in g.sim.piles:total+=stock(p)
	for w:Dictionary in g.sim.workers:total+=units(w.cargo)
	if site().has("field_bill"):total+=Vector2i(site().field_bill.placed)
	return total
func focus_tile(p:Vector2i,mode:Key):
	g.world.focus_cell(p,8.,-.7);g.world.render(g.sim,0.);cell(p,mode)
func click_action(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
func check_site():
	assert(site().has("field_bill") and site().ore==2 and site().crystals==1 and site().total==3)
	var b:Dictionary=site().field_bill
	assert(b.bank==Vector2i.ZERO and b.ground.keys().all(func(p):return p in [ORE,CRYSTAL]))
	assert(g.sim.site_remaining_materials(SITE)==Vector3i(2-b.placed.x,0,1-b.placed.y))
	assert(not g.sim.structures.has(SITE))
func save_marker(marker:String):
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m06" and slot.state.resource_priority.field_site_supply==true)
	assert(slot.state.construction_sites[SITE].field_bill==site().field_bill)
	assert(slot.state.workers.any(func(w):return w.supply_site==SITE and w.has("field_bill_kind") and w.has("field_bill_source")))
	print(marker," site=",site().field_bill," bank=",Vector2i(g.sim.ore,g.sim.crystals)," total=",mineral_total()," ticks=",g.sim.elapsed_ticks)
func cold():
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g._process(0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "start" in a or "bank" in a:
		await launch_row(5,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m06" and g.sim.resource_priority.get("field_site_supply",false))
		assert(Vector2i(g.sim.ore,g.sim.crystals)==Vector2i.ZERO and stock(ORE)==Vector2i(20,0) and stock(CRYSTAL)==Vector2i(0,2))
		var fog:Dictionary=g.sim.revealed.duplicate(true)
		assert(not fog.has(HIDDEN) and g.sim.single_cell_placement_preview(HIDDEN,"support_station").is_empty())
		g.world.focus_cell(HIDDEN,8.,-.7);g.world.render(g.sim,0.);assert(not screen_cell(HIDDEN).is_finite() and g.sim.revealed==fog)
		# Known occupied depot is rejected, and an isolated unrevealed site is never exposed.
		focus_tile(DEPOT,KEY_5);assert(g.sim.construction_sites.is_empty() and g.sim.revealed==fog)
		if "bank" in a:
			clock_until("all loose stock delivered to depot by workers",func():return g.sim.ore==20 and g.sim.crystals==2 and g.sim.workers.all(func(w):return w.state=="idle"),150.)
			focus_tile(SITE,KEY_5);assert(not site().has("field_bill") and site().delivered==0 and Vector2i(g.sim.ore,g.sim.crystals)==Vector2i(18,1))
			clock_until("normal bank-paid station",func():return g.sim.structures.get(SITE,{}).get("powered",false),90.)
			print("M06_FIELD_SUPPLY_BANK_OK historical paid warehouse route unchanged");quit();return
		assert(g.sim.single_cell_placement_preview(SITE,"support_station").role=="valid")
		focus_tile(SITE,KEY_5);check_site()
		assert(site().field_bill.ground=={ORE:Vector2i(2,0),CRYSTAL:Vector2i(0,1)} and site().delivered==0)
		assert(Vector2i(g.sim.ore,g.sim.crystals)==Vector2i.ZERO and stock(ORE)==Vector2i(20,0) and stock(CRYSTAL)==Vector2i(0,2) and g.sim.revealed==fog and mineral_total()==Vector2i(20,2))
		# Inbound trips do not remove the reserved ground material before arrival.
		clock_until("at least one reserved miner physically dispatched to a source",func():return not intakes().is_empty(),10.)
		check_site();assert(intakes().all(func(w):return w.cargo=="" and (w.path.back() if not w.path.is_empty() else w.cell)==w.field_bill_source and w.field_bill_source in [ORE,CRYSTAL]))
		save_marker("M06_FIELD_SUPPLY_PICKUP_OK");quit();return
	await cold();assert(g.current_id=="m06")
	if "legacy" in a:
		assert(not g.sim.resource_priority.has("field_site_supply"))
		if site().is_empty() and not g.sim.structures.has(SITE):
			clock_until("historical available bank stock",func():return g.sim.ore>=2 and g.sim.crystals>=1 and g.sim.workers.all(func(w):return w.state=="idle"),150.)
			focus_tile(SITE,KEY_5)
			assert(site().has("ore") and not site().has("field_bill"))
			clock_until("historical paid station",func():return g.sim.structures.get(SITE,{}).get("powered",false),80.)
		print("M06_FIELD_SUPPLY_LEGACY_OK");quit();return
	if "ride" in a:
		assert(g.sim.workers.any(func(w):return w.state=="recovery_return" and w.vehicle=="small_digger" and w.get("driver",false)) and g.sim.structures[SITE].powered and not g.sim.finished)
		clock_until("driver brings recovered rig to real depot",func():return g.sim.finished and g.sim.recovered_vehicle,110.)
		assert(g.sim.workers.any(func(w):return w.cell==DEPOT and w.get("driver",false) and w.get("recovery_rig",false)))
		print("M06_FIELD_SUPPLY_AUTHENTIC_WIN_OK stock=",g.sim.ore," EC=",g.sim.crystals," ticks=",g.sim.elapsed_ticks);quit();return
	check_site();assert(mineral_total()==Vector2i(20,2))
	if "outbound" in a:
		assert(not intakes().is_empty())
		clock_until("reserved actual pile pickup becomes an outbound loaded walk",func():return carriers().any(func(w):return w.cargo in ["ore","crystal"] and not w.path.is_empty() and w.pos.distance_to(Vector2(w.cell))>.08),30.)
		assert(carriers().all(func(w):return w.target==SITE and w.cargo==w.field_bill_kind and w.field_bill_source in [ORE,CRYSTAL]))
		assert(mineral_total()==Vector2i(20,2))
		save_marker("M06_FIELD_SUPPLY_OUTBOUND_OK");quit();return
	if "cancel" in a or "placed_cancel" in a:
		if "placed_cancel" in a:
			clock_until("one stock item already placed and another genuinely en route",func():return site().get("delivered",0)>0 and not carriers().is_empty(),50.)
		assert(not carriers().is_empty())
		var old:=Vector2i(g.sim.ore,g.sim.crystals)
		var total:=mineral_total()
		var floor:Dictionary={}
		for p:Vector2i in g.sim.piles:floor[p]=stock(p)
		var returned:Dictionary={SITE:Vector2i(site().field_bill.placed)}
		for w:Dictionary in carriers():
			var p:Vector2i=g.sim._miner_drop_cell(w)
			var nearest:Vector2i=w.cell
			if not w.path.is_empty() and Vector2(w.pos).distance_to(Vector2(w.path.front()))<Vector2(w.pos).distance_to(Vector2(nearest)):nearest=w.path.front()
			if nearest==SITE or (p==Sim.NONE and w.cell==SITE):p=SITE
			if p==Sim.NONE:
				for d:Vector2i in Sim.DIRECTIONS:
					if w.cell+d==SITE or g.sim._loose_cargo_floor(w.cell+d,0):p=w.cell+d;break
			if p==Sim.NONE:p=SITE
			returned[p]=returned.get(p,Vector2i.ZERO)+units(w.cargo)
		focus_tile(SITE,KEY_1);await process_frame
		assert(g.hud._site_cancel.is_visible_in_tree())
		await click_action(g.hud._site_cancel)
		assert(site().is_empty() and not g.sim.structures.has(SITE) and g.sim.workers.all(func(w):return w.supply_site!=SITE and not w.has("field_bill_kind") and not w.has("field_bill_source")))
		assert(Vector2i(g.sim.ore,g.sim.crystals)==old and mineral_total()==total)
		for p:Vector2i in returned:assert(stock(p)==floor.get(p,Vector2i.ZERO)+returned[p])
		for p:Vector2i in floor:
			assert(stock(p)==floor[p]+returned.get(p,Vector2i.ZERO))
		print("M06_FIELD_SUPPLY_CANCEL_OK physical floor returns=",returned," total=",total);quit();return
	assert("finish" in a and not carriers().is_empty())
	g.sim.resource_handled.connect(func(c,p):events.append([c,p]))
	g.sim.construction_audio_event.connect(func(c,p):events.append([c,p]))
	var last_placed:Vector2i=site().field_bill.placed
	var first:String=""
	while g.sim.construction_sites.has(SITE) and frame<1800:
		g._process(1./30.);frame+=1
		if not site().is_empty():
			var placed:Vector2i=site().field_bill.placed
			if first=="" and placed!=last_placed:first="crystal" if placed.y>last_placed.y else "ore"
			assert(g.sim.delivered_crystals<=1 and not g.sim.structures.has(SITE))
			assert(g.sim.site_remaining_materials(SITE)==Vector3i(2-placed.x,0,1-placed.y))
			assert(mineral_total()==Vector2i(20,2))
	assert(g.sim.structures.get(SITE,{}).get("powered",false) and not g.sim.finished and g.sim.construction_sites.is_empty())
	clock_until("remaining genuine stock reaches depot",func():return g.sim.ore==18 and g.sim.crystals==1 and g.sim.workers.all(func(w):return w.state=="idle"),150.)
	assert(g.sim.delivered_crystals==1 and mineral_total()==Vector2i(18,1))
	print("M06_FIELD_SUPPLY_DIRECT_SITE_OK first=",first," delivered crystal credit=",g.sim.delivered_crystals," bank=",Vector2i(g.sim.ore,g.sim.crystals)," ticks=",g.sim.elapsed_ticks," events=",events)
	focus_tile(SITE,KEY_1);await process_frame
	await click_action(g.hud._transport_action)
	clock_until("driver genuinely trained using supplied station",func():return g.sim.workers.any(func(w):return w.get("driver",false) and w.state=="idle"),70.)
	focus_tile(DEPOT,KEY_7);assert(g.sim.structures[DEPOT].level==2 and g.sim.ore==13)
	focus_tile(DEPOT,KEY_1);await process_frame;await click_action(g.hud._explosives_action)
	clock_until("real trained specialist",func():return g.sim.workers.any(func(w):return w.get("explosives_expert",false) and w.state=="idle"),90.)
	focus_tile(Vector2i(4,3),KEY_1);clock_until("actual approach opens and rig remains concealed",func():return g.sim.revealed.has(BARRIER),90.)
	assert(not g.sim.revealed.has(g.sim.recover_cell))
	focus_tile(BARRIER,KEY_9)
	clock_until("qualified driver boards real recovered Small Digger",func():return g.sim.workers.any(func(w):return w.state=="recovery_return" and w.get("driver",false) and w.vehicle=="small_digger"),180.)
	assert(not g.sim.finished and not g.sim.recovered_vehicle);key(KEY_F5)
	assert(Save.read_slot().state.workers.any(func(w):return w.state=="recovery_return" and w.get("driver",false)))
	print("M06_FIELD_SUPPLY_DRIVER_RIG_OK genuine training + rig in flight ticks=",g.sim.elapsed_ticks);quit()
