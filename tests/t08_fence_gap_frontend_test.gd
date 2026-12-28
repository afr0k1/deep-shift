extends "res://tests/t01_t03_first_shift_screen.gd"
const Save=preload("res://game/mission_save.gd")
const GAP:=Vector2i(4,7)
const POWER:=Vector2i(4,6)
const POST:=Vector2i(4,8)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await open_training(7)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="t08" and s.monster_goal==1)
	if "fresh" in a:
		await site(GAP,KEY_2);await site(POWER,KEY_3);await site(POST,KEY_F);g._process(0.)
		assert(s.roads[GAP] and s.structures[POST].powered and s.structures[POWER].powered and not s.structures.has(GAP) and s.ore==0 and s.crystals==0)
		clock_until("natural approach before actual midpoint",func():return s.monsters[0].cell==Vector2i(5,7) and s.monsters[0].state=="roaming",80.)
		assert(s.monsters_repelled==0 and not s.finished and s.structures[s.base].get("integrity",100)==100)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters==s.monsters and is_same(slot.state.resource_priority.get("fence_spans"),true))
		var malformed:=slot.duplicate(true);malformed.state.resource_priority.fence_spans=1;assert(Save._prepare(malformed).is_empty())
		print("T08_GAP_APPROACH_F5 t=",s.elapsed_ticks," monster=",s.monsters[0].cell," post=",POST);quit();return
	var contacts:Array=[];s.fence_contact.connect(func(i,p):contacts.append([i,p]))
	var sounds:Array=[];s.creature_audio_event.connect(func(cue,p):if cue=="fence_shock":sounds.append(p))
	if "return" in a:
		assert(s.monsters[0].repelled and s.monsters[0].state=="retreating" and s.monsters_repelled==0 and not s.finished and g.world._fence_contacts.is_empty())
		clock_until("return to den before victory",func():return s.finished,65.)
		assert(s.monsters_repelled==1 and contacts.is_empty() and sounds.is_empty() and s.structures[s.base].get("integrity",100)==100)
		print("T08_FIELD_COLD_RETURN_WIN t=",s.elapsed_ticks," count=",s.monsters_repelled);quit();return
	assert(s.monsters[0].cell==Vector2i(5,7) and s.monsters_repelled==0 and not s.finished)
	if "old" in a:
		assert(not s.resource_priority.has("fence_spans") and g.world._fence_spans.is_empty())
		clock_until("historic powered-post gap does not intercept, real store hit",func():return s.structures[s.base].get("integrity",100)<100,38.)
		assert(contacts.is_empty() and not s.finished);print("T08_OLD_OPEN_SPAN_STORE_STRUCK health=",s.structures[s.base].integrity," t=",s.elapsed_ticks);quit();return
	assert(s.fence_gap_endpoints(GAP,Vector2i.DOWN)==[POST,POWER] and s.fence_gap_endpoints(GAP,Vector2i.RIGHT).is_empty() and s.fence_gap_endpoints(GAP,Vector2i(1,1)).is_empty() and g.world._fence_spans.size()==1)
	var span:Node3D=g.world._fence_spans.values()[0];var midpoint:Vector3=span.get_child(2).global_position
	print("T08_LINK_MIDPOINT ",midpoint)
	assert(span.get_child_count()==5 and Vector2(midpoint.x,midpoint.z).distance_to(Vector2(GAP))<.55 and midpoint.y>.1 and g.world._fence_contacts.is_empty())
	key(KEY_SPACE);var at:int=s.elapsed_ticks;g._process(.5);assert(s.elapsed_ticks==at and g.world._fence_spans.values()[0]==span);key(KEY_SPACE)
	if "dark" in a:
		await site(POST,KEY_1);var b:Button=g.hud._power_action
		assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
		assert(not s.structures[POST].powered and s.structures[POWER].powered and g.world._fence_spans.is_empty() and s.fence_gap_endpoints(GAP,Vector2i.DOWN).is_empty())
		clock_until("disabled span cannot intercept",func():return s.structures[s.base].get("integrity",100)<100,38.)
		assert(contacts.is_empty() and sounds.is_empty() and not s.finished)
		print("T08_FIELD_DISABLED_STORE_HIT t=",s.elapsed_ticks," health=",s.structures[s.base].integrity);quit();return
	clock_until("contact on actual midpoint",func():return not contacts.is_empty(),30.)
	assert(contacts==[[0,POST]] and sounds==[GAP] and s.monsters[0].cell==GAP and s.monsters[0].repelled and s.monsters_repelled==0 and not s.finished and s.structures[s.base].get("integrity",100)==100)
	g.world.render(s,0.);assert(g.world._fence_contacts[0].cell==POST)
	key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters)
	print("T08_FIELD_ACTUAL_CONTACT t=",s.elapsed_ticks," actor=",s.monsters[0].cell," source=",contacts," sound=",sounds," count=",s.monsters_repelled);quit()
func site(p:Vector2i,code:Key):
	key(code)
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);g._process(0.);await process_frame;return
	assert(false,str([p,g.mode]))
