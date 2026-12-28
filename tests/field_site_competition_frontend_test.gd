extends "res://tests/m06_reinforcement_frontend_test.gd"

const A:=Vector2i(1,2)
const B:=Vector2i(1,4)
const ROCKS:=Vector2i(3,3)
const GEMS:=Vector2i(2,4)
func aim(c:Vector2i,code:Key):
	key(code)
	for yaw in [-.7,.7,1.6,2.4,3.,-2.2,-1.5,0.]:
		g.world.focus_cell(c,8.,yaw);g.world.render(g.sim,0.)
		var at:=screen_cell(c)
		if at.is_finite():input_click(at);g._process(0.);return
	assert(false,"No exposed face at "+str(c))
func inspect(c:Vector2i):
	aim(c,KEY_1);await process_frame
func build(c:Vector2i):
	aim(c,KEY_5)
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(5,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m06" and s.resource_priority.get("field_site_supply",false))
	if "fresh" in a:
		if s.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
		assert(not s.auto_collect and s.ore==0 and s.crystals==0)
		var prev=[s.piles.duplicate(true),s.revealed.duplicate(true),s.workers.duplicate(true),s.elapsed_ticks]
		var preview:Dictionary=s.single_cell_placement_preview(A,"support_station")
		assert(preview.get("role")=="valid",str([preview,s.workers,s.piles]))
		assert(prev==[s.piles,s.revealed,s.workers,s.elapsed_ticks] and s.construction_sites.is_empty())
		build(A);build(B)
		assert(s.construction_sites.has(A) and s.construction_sites.has(B),str([s.message,s.construction_sites]))
		for p in [A,B]:
			var bill:Dictionary=s.construction_sites[p].field_bill
			assert(bill.ground=={ROCKS:Vector2i(2,0),GEMS:Vector2i(0,1)} and bill.placed==Vector2i.ZERO and bill.bank==Vector2i.ZERO)
		assert(s._available_pile(GEMS).crystal==0 and s._available_pile(ROCKS).ore==16 and s.piles[GEMS].crystal==2 and s.piles[ROCKS].ore==20)
		# Explicit pickup cannot steal the only physical crystals reserved for two sites.
		for i in s.workers.size():assert(not s.request_pickup(i,GEMS))
		key(KEY_F5);assert(Save.read_slot().state.construction_sites.size()==2)
		print("M06_TWO_FIELD_SITES_HELD_OK two grounded orders reserved exactly 4/2 of 20/2, bank zero, intact map, duplicate pickup refused");quit();return
	assert("cold" in a and s.construction_sites[A].field_bill.ground[GEMS]==Vector2i(0,1) and s.construction_sites[B].field_bill.ground[GEMS]==Vector2i(0,1))
	await inspect(B);assert(g.hud._site_cancel.visible);input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame
	assert(not s.construction_sites.has(B) and s.construction_sites.has(A) and s._available_pile(GEMS).crystal==1 and s.piles[GEMS].crystal==2)
	# Freed crystal becomes a legal personal G order, not an instant bank credit.
	var actor:int=s.workers.find_custom(func(w):return s.can_order_pickup(w))
	assert(actor>=0);assert(s.request_pickup(actor,GEMS));assert(s._available_pile(GEMS).crystal==0 and s.crystals==0)
	var wait=s.single_cell_placement_preview(B,"support_station");assert(wait.get("role")=="invalid")
	clock_until("one personal crystal reaches headquarters as the other is held for construction",func():return s.crystals==1,35.)
	clock_until("one real station, not the cancelled one",func():return s.structures.has(A),65.)
	assert(s.structures[A].powered and not s.structures.has(B) and s.crystals==1 and s.ore==0 and s.delivered_crystals==1 and not s.piles.has(GEMS) and s.piles[ROCKS].ore==18)
	key(KEY_F5);assert(Save.read_slot().state.structures.has(A));print("M06_TWO_FIELD_SITES_SPLIT_OK one cancelled solely by UI, one personal crystal went to bank, the other only to the air station; 18 ore left, one delivered credit");quit()
