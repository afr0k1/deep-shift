extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const Station:=Vector2i(1,3)
const Pad:=Vector2i(1,4)
const Support:=Vector2i(1,2)
const Ore:=Vector2i(3,1)
const Crystal:=Vector2i(3,6)
var construction_events:Array=[]
func aim(c:Vector2i,k:Key):
	key(k)
	for a in [-0.7,0.7,-2.3,2.3,0.,PI/2.,-PI/2.,PI]:
		g.world.focus_cell(c,8.,a);g.world.render(g.sim,0.)
		if screen_cell(c).is_finite():break
	cell(c,KEY_NONE)
func site()->Dictionary:return g.sim.construction_sites.get(Support,{})
func loose(c:Vector2i)->Vector2i:
	var p:Dictionary=g.sim.piles.get(c,{})
	return Vector2i(p.get("ore",0),p.get("crystal",0))
func button(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
func build(c:Vector2i,k:Key):
	aim(c,k);assert(g.sim.construction_sites.has(c))
	clock_until("actual construction "+str(c),func():return g.sim.structures.get(c,{}).get("powered",false),60.)
func stop_automatic_collection():
	await button(g.hud._job_disclosure)
	for k:String in ["haul","crystal","ore"]:
		if k in g.sim.job_order and g.sim.job_enabled(k):
			await button(g.hud._job_rows[k][0]);assert(not g.sim.job_enabled(k))
	await button(g.hud._job_disclosure)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		await launch_row(3,true);g.set_process(false);g._process(0.)
		var s=g.sim
		assert(g.current_id=="m04" and s.resource_priority.get("field_site_supply",false) and s.active_worker_count()==2 and s.oxygen_capacity==85. and s.ore==5 and s.crystals==2 and s.oxygen_rate()<0.)
		s.construction_audio_event.connect(func(c,p):construction_events.append([c,p]))
		await stop_automatic_collection()
		await build(Station,KEY_3)
		assert(s.ore==3 and s.crystals==1 and not s.finished)
		# Optional powered pad retains its real assembly barriers.
		aim(Pad,KEY_4);assert(s.construction_sites.has(Pad) and s.construction_sites[Pad].barriers_placed==0 and s.ore==1 and s.crystals==0)
		clock_until("two physical pad barriers placed before materials",func():return s.construction_sites.get(Pad,{}).get("barriers_placed",-1)==2,35.)
		assert(s.construction_sites[Pad].delivered==0 and not s.structures.has(Pad))
		clock_until("optional pad becomes physically operational",func():return s.structures.get(Pad,{}).get("powered",false),60.)
		assert(construction_events.count(["construction_barrier",Pad])==2 and s.ore==1 and s.crystals==0 and not s.finished)
		# Ordinary map excavation, not injected piles or inventory.
		assert(s.cells[Ore]=="ore" and s.cells[Crystal]=="crystal")
		aim(Ore,KEY_1);aim(Crystal,KEY_1)
		clock_until("two real newly broken mineral seams",func():return loose(Ore).x==1 and loose(Crystal).y==1,70.)
		assert(s.ore==1 and s.crystals==0 and s.delivered_crystals==0 and s.oxygen_remaining>0. and not s.finished)
		# Once loose material exists, the normal HUD auto-collect toggle is visible.
		if s.auto_collect:
			await button(g.hud._auto_button);assert(not s.auto_collect)
		aim(Support,KEY_5);assert(site().has("field_bill") and site().field_bill.bank==Vector2i(1,0) and site().field_bill.ground=={Ore:Vector2i(1,0),Crystal:Vector2i(0,1)})
		assert(s.ore==0 and s.crystals==0 and s.oxygen_rate()<0. and not s.structures.has(Support) and not s.finished)
		var time:=float(s.oxygen_remaining)
		clock_until("genuine partial direct air support assembly",func():return site().get("delivered",0)>0 and site().get("delivered",0)<3 and s.workers.any(func(w):return w.supply_site==Support and w.state=="supply_deliver"),45.)
		assert(site().has("field_bill") and not s.finished and not s.failed and s.oxygen_remaining<time and s.oxygen_remaining>0. and s.oxygen_rate()<0.)
		var remaining:Vector3i=s.site_remaining_materials(Support)
		aim(Support,KEY_1);await process_frame
		assert(g.hud._site_material_label.text=="Руда %d · блоки %d · ЭК %d"%[remaining.x,remaining.y,remaining.z])
		var t:int=s.elapsed_ticks;key(KEY_SPACE);g._process(.4)
		assert(g.paused and s.elapsed_ticks==t);key(KEY_SPACE);key(KEY_F5)
		var slot:=Save.read_slot()
		assert(slot.mission_id=="m04" and slot.state.resource_priority.field_site_supply==true and slot.state.construction_sites[Support].field_bill==site().field_bill and slot.state.workers.any(func(w):return w.supply_site==Support and w.state=="supply_deliver" and w.has("field_bill_kind")))
		print("M04_EMERGENCY_FIELD_SUPPLY_IN_FLIGHT_OK air=",s.oxygen_remaining," tick=",s.elapsed_ticks," placed=",site().field_bill.placed," bank=",site().field_bill.bank," ground=",site().field_bill.ground," stock=",[s.ore,s.crystals]," auto=",s.auto_collect);quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m04")
	if "legacy" in a:
		assert(not s.resource_priority.has("field_site_supply"))
		if not s.structures.has(Station):await build(Station,KEY_3)
		if not s.construction_sites.has(Support) and not s.structures.has(Support):
			aim(Support,KEY_5)
			assert((s.structures.has(Support) or site().has("ore")) and not site().has("field_bill"))
		clock_until("old paid air support",func():return s.finished,70.)
		assert(not s.failed);print("M04_EMERGENCY_FIELD_SUPPLY_LEGACY_OK");quit();return
	assert(site().has("field_bill") and site().delivered>0 and site().delivered<3 and s.oxygen_rate()<0. and not s.finished and not s.failed and s.crystals==0 and s.delivered_crystals==0 and s.structures[Station].powered and s.structures[Pad].powered)
	var last_air:float=s.oxygen_remaining;var placed:Vector2i=site().field_bill.placed
	s.construction_audio_event.connect(func(c,p):construction_events.append([c,p]))
	clock_until("all remaining actual material carriers finish",func():return s.finished,65.)
	assert(not s.failed and s.structures[Support].powered and s.oxygen_remaining>0. and s.oxygen_remaining<=last_air and s.delivered_crystals==0 and s.ore==0 and s.crystals==0 and s.construction_sites.is_empty())
	assert(construction_events.count(["construction_ore",Support])==2-placed.x and construction_events.count(["construction_crystal",Support])==1-placed.y and construction_events.count(["construction_complete",Support])==1)
	print("M04_EMERGENCY_FIELD_SUPPLY_COLD_WIN_OK air=",s.oxygen_remaining," tick=",s.elapsed_ticks," direct crystal never credited to bank; three actual powered buildings");quit()
