extends SceneTree
# Standalone UI geometry and actual input signals; no simulation victory fabricated here.
const Menu=preload("res://game/campaign_menu.gd")
const Campaign=preload("res://missions/campaign.gd")
const IDS=[Campaign.BELT_PRACTICE_ID,Campaign.POWER_PRACTICE_ID,Campaign.POWER_RESERVE_PRACTICE_ID,Campaign.CARRIER_PRACTICE_ID,Campaign.ADVANCED_PRACTICE_ID,Campaign.LASER_PRACTICE_ID,Campaign.CRUSHER_PRACTICE_ID,Campaign.DRILL_RELAY_PRACTICE_ID,Campaign.SLUG_PRACTICE_ID]
var actions:Array=[]
func _initialize():call_deferred("go")
func click(button:Button):
	var p=button.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new();motion.position=p;root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
func key(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;root.push_input(e,true)
func go():
	var menu=Menu.new();root.add_child(menu);await process_frame
	menu.mission_selected.connect(func(id):actions.append([id,"start"]))
	menu.mission_checkpoint_requested.connect(func(id):actions.append([id,"resume"]))
	var done=["t01","t02","t03","t04","t05","t06","t07","t08"]
	for sz in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=sz;await process_frame
		var found:=0
		# All exercises and all independent state combinations, including earned without a checkpoint.
		for phase in 4:
			var saved:=phase in [1,3]
			var earned:=phase in [2,3]
			menu.set_advanced_practice_resume(saved,saved,saved,saved,saved,saved,saved,saved,saved)
			for lesson in ["t02","t03","t04","t06","t07","t08"]:
				menu.show_campaign(Campaign.catalog(done),done,[],"training",[],{},{},IDS if earned else [],lesson)
				await process_frame
				assert(menu._result_mission.id==lesson and menu._rows.size()==8)
				var panel:Control=menu._brief.get_child(0)
				var body:Label=panel.get_child(3)
				assert(body.get_visible_line_count()>0)
				var all_controls:Array=[]
				for child in panel.get_children():
					if child is Label or child is Button:all_controls.append(child)
				for c in all_controls:
					assert(root.get_visible_rect().encloses(c.get_global_rect()))
					if c is Label:
						if c!=body:assert(c.get_visible_line_count()==c.get_line_count(),"clipped %s at %s %s/%s height %s line %s"%[c.text,lesson,c.get_visible_line_count(),c.get_line_count(),c.size.y,c.get_line_height()])
						assert(c.get_rect().size.y>0)
					for other in all_controls:
						if c==other:continue
						assert(not c.get_rect().intersects(other.get_rect()),"Overlapping controls: %s / %s at %s phase %s"%[c.text,other.text,lesson,phase])
				for id in IDS:
					if Campaign.practice_parent(id)!=lesson:continue
					var status:Label;var start:Button;var resume:Button
					for child in panel.get_children():
						if child.get_meta("practice_id","")!=id:continue
						if child is Label:status=child
						elif child.get_meta("practice_action","")=="start":start=child
						elif child.get_meta("practice_action","")=="resume":resume=child
					assert(status!=null and status.get_meta("practice_status")==("earned" if earned else "saved" if saved else "new"))
					assert(start!=null and not start.disabled and (resume!=null)==saved)
					if earned and saved:assert(start.position.x<resume.position.x and resume.text=="Открыть F5")
					var count:=actions.size();click(start);await process_frame
					assert(actions.size()==count+1 and actions.back()==[id,"start"])
					if saved:
						resume.grab_focus();key(KEY_ENTER);await process_frame
						assert(actions.size()==count+2 and actions.back()==[id,"resume"])
					found+=1
				if lesson=="t08":assert(not menu._training_next.visible)
				else:
					assert(menu._training_next.visible and root.get_visible_rect().encloses(menu._training_next.get_global_rect()))
					assert(menu._training_hint.get_visible_line_count()==menu._training_hint.get_line_count(),"hint %s %s %s"%[menu._training_hint.text,menu._training_hint.get_line_count(),menu._training_hint.get_visible_line_count()])
					var next=str(menu._training_next.get_meta("next_lesson"));var count:=actions.size()
					click(menu._training_next);await process_frame
					assert(menu._result_mission.id==next and actions.size()==count)
		assert(found==36)
		# Practice-only profiles are not an empty campaign; counts are separate from the 8 lessons.
		menu.set_campaign_slots(1,[{"slot":1,"practices":2},{"slot":2,"practices":9,"completed":25,"training":8},{"slot":3,"practices":9,"inaccessible":true}])
		menu._campaign_slots();await process_frame
		var labels:=[]
		for control in menu._content.get_children():
			if control is Label and control.text.contains("Практики:"):
				labels.append(control.text)
				assert(control.get_visible_line_count()==control.get_line_count() and root.get_visible_rect().encloses(control.get_global_rect()))
		assert(labels.size()==2 and labels[0].contains("Уроки: 0/8") and labels[0].ends_with("Практики: 2/9") and labels[1].ends_with("Практики: 9/9"))
		print("PRACTICE_ROUTE_UI_SIZE ",sz," 9 x4 states; status bounds, mouse replay, keyboard resume, explicit next without launch")
	print("PRACTICE_ROUTE_UI_OK 6/6");quit()
