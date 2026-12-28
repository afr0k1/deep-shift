extends "res://tests/chosen_truck_freight_frontend_test.gd"
const CUTS:=[Vector2i(15,2),Vector2i(17,2),Vector2i(19,2),Vector2i(21,2),Vector2i(15,4),Vector2i(17,4),Vector2i(19,4)]
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m24" and not s.auto_collect)
	var w:Dictionary;var a:int=s.workers.find_custom(func(k):return k.vehicle=="small_truck" and (k.state=="upgrading_vehicle" or k.get("vehicle_upgraded",false)));assert(a>=0);w=s.workers[a]
	var marked:Array=[];var bills:Array=[]
	s.resource_handled.connect(func(c,p):if c=="truck_load_crystal":marked.append(p))
	s.truck_unloaded.connect(func(i,units,t):bills.append([i,units.duplicate()]))
	if "read" in OS.get_cmdline_user_args():
		assert(w.cargo_units.size()==6 and w.cargo_units.count("crystal")==6 and w.pos==old.state.workers[a].pos and s.piles[CUTS[6]].crystal==1)
		var stock:=[s.crystals,s.delivered_crystals,s.truck_delivered]
		clock_until("all six paid bed slots emptied at warehouse",func():return not bills.is_empty(),90.)
		assert(bills==[[a,["crystal","crystal","crystal","crystal","crystal","crystal"]]] and marked.is_empty())
		assert([s.crystals,s.delivered_crystals,s.truck_delivered]==[stock[0]+6,stock[1]+6,stock[2]+6] and s.piles[CUTS[6]].crystal==1)
		print("EXPANDED_TRUCK_REAL_SIX_OK cold full six, one bill of six at base, seventh still in the gallery");quit();return
	clock_until("crane installs bigger physical bed",func():return w.get("vehicle_upgraded",false),40.)
	for c in CUTS:
		assert(s.cells[c]=="crystal" and s.revealed.has(c));act("dig",c)
	clock_until("seven real deposits mined; no global collection",func():return CUTS.all(func(p):return s.piles.get(p,{}).get("crystal",0)==1),170.)
	var stock:=[s.crystals,s.delivered_crystals,s.truck_delivered];await choose(a)
	for i in 6:
		if i>0:
			clock_until("bed settles before next order "+str(i),func():return s.truck_pickup_status(a)=="ready" and w.pos.distance_to(Vector2(w.cell))>.12,10.)
		assert(w.cargo_units.size()==i and g.hud._truck_load_crystal.is_visible_in_tree() and not g.hud._truck_load_crystal.disabled)
		await hud_button("crystal");target(CUTS[i]);assert(w.get("truck_pickup_order",false) and w.pile_cell==CUTS[i])
		clock_until("selected bed slot "+str(i+1),func():return w.cargo_units.size()==i+1,60.)
		assert(not s.piles.has(CUTS[i]) and s.piles[CUTS[6]].crystal==1 and bills.is_empty() and [s.crystals,s.delivered_crystals,s.truck_delivered]==stock)
	assert(marked==CUTS.slice(0,6) and s.truck_pickup_status(a)=="full" and g.hud._truck_load_crystal.disabled and g.hud._truck_load_ore.disabled)
	var b:Button=g.hud._truck_load_crystal;input_click(b.get_global_rect().get_center());await process_frame;assert(not g.world.truck_load_aim and not s.request_truck_pickup(a,CUTS[6],"crystal"))
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[a].cargo_units.size()==6 and slot.state.piles[CUTS[6]].crystal==1)
	print("EXPANDED_TRUCK_REAL_SIX_MID_OK six distinct seams and real contacts, seventh order refused, no precredit.");quit()
