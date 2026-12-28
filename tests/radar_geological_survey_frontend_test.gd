extends "res://tests/m16_screen_ice_route.gd"
const PLANT:=Vector2i(2,8)
const AIR:=Vector2i(2,7)
const GEO:=Vector2i(2,6)
const POCKET:=Vector2i(1,3)
const CRYSTAL:=Vector2i(2,3)
const ORE:=Vector2i(2,1)
const OUTSIDE:=Vector2i(0,0)
const GATE:=Vector2i(3,4)
func order(mode:String,p:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(p);g._process(0.)
func hover(p:Vector2i)->String:return g.radar.panel._get_tooltip(g.radar._map_point(Vector2(p)))
func radar_on():
	if not g.radar.visible:g.hud.view_requested.emit("radar")
	g.radar.render(g.sim,0.);assert(g.radar.visible)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(15,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m16")
	if "old" in a:
		assert(not s.resource_priority.has("station_survey") and s.surveyed_terrain(POCKET)=="");key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("station_survey"));print("M16_GEO_HISTORIC_OK no surveyed cavern backfill on old slot");quit();return
	assert(s.resource_priority.has("station_survey"));var survey:Dictionary=s.resource_priority.station_survey
	if "fresh" in a:
		assert(survey.centers.is_empty() and survey.tiles.is_empty() and not s.revealed.has(POCKET) and not s.revealed.has(CRYSTAL) and not s.revealed.has(ORE));radar_on()
		assert(hover(POCKET)=="" and s.geology_contacts().is_empty())
		order("power_station",PLANT);order("dig",PLANT);g.hud.energy_requested.emit();clock_until("real battery powers station",func():return s.structures[PLANT].powered,20.)
		order("support_station",AIR);order("geological_center",GEO);assert(not s.structures.has(GEO) and survey.tiles.is_empty())
		order("upgrade",AIR);var original:Dictionary=s.revealed.duplicate();order("geological_center",GEO)
		assert(s.structures[GEO].powered and s.geology_radius(GEO)==4 and survey.centers[GEO]==1 and s.geology_contacts().get(CRYSTAL)=="crystal" and not s.geology_contacts().has(ORE))
		assert(s.surveyed_terrain(POCKET)=="cavern" and s.surveyed_terrain(CRYSTAL)=="crystal" and s.surveyed_terrain(ORE)=="" and s.surveyed_terrain(OUTSIDE)=="")
		assert(g.world._visible_kind(s,POCKET)=="fog" and g.world._visible_kind(s,CRYSTAL)=="fog")
		assert(hover(POCKET)=="По сканеру: скрытая полость" and hover(CRYSTAL).contains("кристальная жила") and hover(ORE)=="")
		var focused:Array=[];g.radar.focus_requested.connect(func(p):focused.append(p))
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=g.radar._map_point(Vector2(POCKET));g.radar._pick(e)
		assert(focused.is_empty() and not g.radar._tracking and original==s.revealed and s._route(s.base,POCKET,false,false,false,true)==null)
		order("dig",CRYSTAL);assert(not s.queued.has(CRYSTAL) and not s.revealed.has(CRYSTAL) and not g.radar._discovery_pending)
		var count:int=survey.tiles.size();order("upgrade",GEO);assert(s.geology_radius(GEO)==6 and s.surveyed_terrain(ORE)=="ore" and survey.tiles.size()>count and s.surveyed_terrain(OUTSIDE)=="")
		assert(hover(ORE).contains("рудная жила") and original==s.revealed);order("dig",GEO);g.hud.structure_power_requested.emit();g._process(0.)
		assert(not s.structures[GEO].powered and s.geology_contacts().is_empty() and s.surveyed_terrain(ORE)=="ore" and s.surveyed_terrain(POCKET)=="cavern")
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m16" and slot.state.resource_priority.station_survey==survey)
		for issue in ["far","fake_class","oversize","hidden_witness","center"]:
			var x:=slot.duplicate(true);var q:Dictionary=x.state.resource_priority.station_survey
			match issue:
				"far":q.tiles[OUTSIDE]="solid_rock"
				"fake_class":q.tiles[POCKET]="hard_rock"
				"oversize":q.centers[GEO]=4
				"hidden_witness":q.centers[POCKET]=2
				"center":q.centers.erase(GEO)
			assert(Save._prepare(x).is_empty())
		print("M16_GEO_HIDDEN_MAP_OK paid scanner levels 1->2, hidden chart samples ",count,"->",survey.tiles.size(),"; no fog, orders, stock, focus or discoveries from scanning; chart survives off");quit();return
	if "finish25" in a:
		assert(s.revealed.has(POCKET) and s.surveyed_terrain(POCKET)=="" and s.delivered_crystals>0 and s.cells[GATE] in ["floor","rubble"]);point(NORTH)
		clock_until("join separated mining groups through actual northern gate",func():return s.cells[NORTH] in ["floor","rubble"],65.)
		var saw24:bool=false
		for wave in 140:
			if s.finished:break
			var choices:Array=[]
			for c in s.revealed:
				if s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null:choices.append(c)
			choices.sort_custom(func(c,d):return c.distance_squared_to(s.base)<d.distance_squared_to(s.base))
			for c in choices.slice(0,maxi(0,7-s.queued.size())):point(c)
			for j in 120:
				if s.finished:break
				g._process(1./30.);frame+=1
				if s.crystals==24 and not saw24:
					saw24=true;key(KEY_F5);assert(Save.read_slot().state.crystals==24 and not s.finished and not g.hud._victory.visible)
		assert(saw24 and s.finished and s.crystals==25 and not s.failed and s.cells[SOUTH]=="wall");print("M16_GEO_AUTHENTIC_WIN_OK charted chamber and early mineral did not finish mission; proper dry link, 24 before victory and 25 stored");quit();return
	radar_on();assert(s.surveyed_terrain(POCKET)=="cavern" and s.surveyed_terrain(ORE)=="ore" and not s.revealed.has(POCKET) and s.geology_contacts().is_empty())
	if "retire" in a:
		assert(s.structures.has(GEO) and not s.structures[GEO].powered);order("dig",GEO);await process_frame;assert(g.hud._return_action.is_visible_in_tree() and not g.hud._return_action.disabled,s.building_return_error(GEO))
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible);g._evacuation_dialog.confirmed.emit();g._evacuation_dialog.hide();g._process(0.)
		assert(not s.structures.has(GEO) and s.piles[GEO].get("return_crystal",0)==3 and survey.centers[GEO]==2 and hover(POCKET).contains("скрытая полость"));key(KEY_F5);assert(Save.read_slot().state.resource_priority.station_survey.centers[GEO]==2)
		print("M16_GEO_STATION_RETIRED_OK actual paid scanner returned for 15/3 on floor, no active contacts, prior geology remains mapped without station");quit();return
	var oldfog:Dictionary=s.revealed.duplicate();var discover:Array=[]
	g.radar.discovery_pending_changed.connect(func(p):if p:discover.append(p))
	order("dig",GATE);clock_until("crew opens genuinely new chamber guided by radar outline",func():return s.revealed.has(POCKET),50.)
	assert(s.cells[GATE] in ["floor","rubble"] and s.revealed.size()>oldfog.size() and s.surveyed_terrain(POCKET)=="" and hover(POCKET)=="Пол пещеры" and s.revealed.has(CRYSTAL))
	point(CRYSTAL);clock_until("actual hidden seam extracted and physically banked",func():return s.cells[CRYSTAL] in ["floor","rubble"] and s.delivered_crystals>0,80.)
	assert(not s.finished and hover(POCKET)!="По сканеру: скрытая полость");key(KEY_F5);assert(not Save.read_slot().is_empty())
	print("M16_GEO_CHAMBER_BREACH_OK cold preserved chart; real drilling revealed chamber; formerly mapped crystal physically extracted and deposited; radar now shows genuine floor, retired=",not s.structures.has(GEO));quit()
