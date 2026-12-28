extends "res://tests/campaign_field_belt_frontend_test.gd"
## Genuine manual refinery batches. Four-budget preparation: geology_block_construction_frontend_test -- workshop-budget.
const SITE:=Vector2i(4,7)
func order_workshop():
	g.hud.select_mode("upgrade_station")
	for turn in 4:
		if g._dock_facing==Vector2i.LEFT:break
		g.hud._dock_heading_button.pressed.emit()
	assert(g._dock_facing==Vector2i.LEFT and g.mode=="upgrade_station")
	cell(SITE,KEY_NONE)
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	var b:Button=g.menu._continue_button
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m18")
	var s=g.sim
	if "complete" in args or "cancel" in args:
		var site:Dictionary=s.construction_sites[SITE]
		assert(site.studs==4 and site.ore==0 and site.crystals==3 and site.delivered>0 and site.delivered<7)
		var prev:int=site.delivered
		var raw_before:int=s.ore
		if "cancel" in args:
			order_workshop()
			assert(not s.construction_sites.has(SITE) and s.studs==4 and s.crystals==5 and s.ore==raw_before)
			assert(not s.workers.any(func(w):return w.supply_site==SITE))
			print("WORKSHOP_CANCEL_OK in-flight=",prev," refunded real 4 blocks +3EC; no raw ore")
		else:
			var loads:Array=[]
			s.construction_audio_event.connect(func(material,where):
				if where==SITE and material in ["construction_stud","construction_crystal"]:loads.append(material))
			clock_until("all remaining physical deliveries",func():return s.structures.get(SITE,{}).get("powered",false),90.)
			assert(not s.construction_sites.has(SITE) and s.workshop_bay_owner(SITE+Vector2i.LEFT)==SITE)
			assert(s.studs==0 and s.crystals==2 and s.ore>=raw_before and not s.workers.any(func(w):return w.supply_site==SITE))
			assert(loads.count("construction_stud")==4-prev and loads.count("construction_crystal")==3,str(loads))
			print("WORKSHOP_COMPLETE_OK cold from ",prev," of 7 to powered completed; loads=",loads," raw ore ",raw_before,"→",s.ore)
		quit();return
	assert(s.crystals==5 and s.studs==4 and s.ore==0)
	var label:Label=g.hud._tools["upgrade_station"][2]
	order_workshop()
	if "old" in args:
		assert(not s.structures.has(SITE) and not s.construction_sites.has(SITE) and s.crystals==5 and s.studs==4)
		assert(not label.text.contains("блок"))
		print("WORKSHOP_OLD_REJECT_OK actual four refined blocks cannot replace missing 20 ore; ",s.message)
		quit();return
	assert(label.text.contains("бл") and s.construction_sites.has(SITE),str([label.text,s.message]))
	var site:Dictionary=s.construction_sites[SITE]
	assert(site.ore==0 and site.crystals==3 and site.studs==4 and site.delivered==0 and site.total==7)
	assert(s.studs==0 and s.crystals==2 and s.ore==0)
	clock_until("first physical handoff",func():return s.construction_sites[SITE].delivered>0,30.)
	assert(s.construction_sites[SITE].delivered==1)
	key(KEY_F5)
	var slot:Dictionary=Save.read_slot()
	assert(slot.get("state",{}).get("construction_sites",{}).has(SITE))
	for invalid in ["three","five","raw","ec","total","flag","wrong_type","wrong_kind","orientation"]:
		var bad:Dictionary=slot.duplicate(true)
		var p:Dictionary=bad.state.construction_sites[SITE]
		match invalid:
			"three":p.studs=3;p.total=6
			"five":p.studs=5;p.total=8
			"raw":p.ore=1;p.total=8
			"ec":p.crystals=2;p.total=6
			"total":p.total=8
			"flag":bad.state.resource_priority.erase("field_stud_workshop")
			"wrong_type":bad.state.resource_priority.field_stud_workshop=1
			"wrong_kind":p.kind="power_station"
			"orientation":p.erase("workshop_facing")
		assert(Save._write_data(bad,"user://bad_site.rrs")==ERR_INVALID_DATA,"accepted "+invalid)
	print("WORKSHOP_MID_SAVE_OK actual delivered=",site.delivered," of seven, crew=",s.workers.map(func(w):return [w.state,w.cargo]),"; 9 bad receipts rejected")
	quit()
