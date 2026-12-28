extends "support/screen_player.gd"
# Menu layout coverage is intentionally separate from unlocked game playthroughs.
const Save=preload("res://game/mission_save.gd")
# Independent literal: preserve the authored M02 objective guidance and BOTH
# material pickup instructions, not just the earlier five-line paragraph.
const M02_BRIEF="От склада проложите энергопуть к телеплощадке. Улучшите её и продлите путь к месту для станции. Соберите руду и 2 кристалла. Если не хватит запасов, ищите рыхлую стену на востоке. Чтобы взять определённый материал из кучи, выберите свободного шахтёра и щёлкните по самому кристаллу или куску руды. В карточке свободного шахтёра выберите «Поднять руду» или «Поднять ЭК», затем щёлкните по клетке с добычей."

func go():
	if not await verify():
		quit(1)
		return
	print("BRIEF_PAGES_AND_CONTINUE_OK 99 cards, literal M02 11 lines/5+5+1, F5/checkpoint Continue")
	quit(0)

func verify()->bool:
	assert(not FileAccess.file_exists(Save.SLOT) and not FileAccess.file_exists(Save.SLOT+".bak"))
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	g.completed=Campaign.PLAYABLE.keys();g._show_menu()
	captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
	for sz in [Vector2i(800,480),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=sz;await process_frame
		var cards=0;var paged=0
		for cat in ["mission","training"]:
			g.menu._list(cat)
			for i in g.menu._rows.size():
				var b=g.menu._rows[i];b.pressed.emit();var panel=g.menu._brief.get_child(0)
				var title:Label=panel.get_child(1);var objective:Label=panel.get_child(2);var body:Label=panel.get_child(3)
				assert(title.get_visible_line_count()==title.get_line_count() and objective.get_visible_line_count()==objective.get_line_count())
				assert(title.get_rect().end.y<=objective.position.y and objective.get_rect().end.y<=body.position.y)
				for control in [title,objective,body]:
					assert(Rect2(Vector2.ZERO,Vector2(sz)).encloses(control.get_global_rect()))
				assert(not body.text.is_empty());var lines=body.get_line_count();var shown=0
				var pages=g.menu._brief_pages
				var split:Array=[]
				var m02:bool=i==1 and cat=="mission"
				if m02:
					assert(body.text==M02_BRIEF and lines==11 and pages==3)
				for page in pages:
					assert(body.lines_skipped==shown)
					var visible=mini(lines-shown,body.get_visible_line_count())
					assert(visible>0);shown+=visible;split.append(visible)
					if pages>1:
						assert(g.menu._brief_indicator.text.ends_with("%d / %d"%[page+1,pages]))
						assert(body.get_rect().end.y<g.menu._brief_next.get_rect().position.y)
					if m02 and sz.x==1280:
						await shot("M02-briefing-page-%d"%[page+1])
					if page<pages-1:
						var next:Button=g.menu._brief_next;assert(not next.disabled)
						input_click(next.get_global_rect().get_center());assert(g.menu._brief_page==page+1)
				assert(shown==lines and not g.world.visible)
				if m02:
					assert(split==[5,5,1])
					print("M02_BODY_OK window=",sz," lines=",lines," actual page split=",split)
				if pages>1:
					paged+=1;assert(g.menu._brief_next.disabled)
					key(KEY_PAGEUP);assert(g.menu._brief_page==pages-2)
					key(KEY_PAGEDOWN);assert(g.menu._brief_page==pages-1)
					if i==3 and cat=="training" and sz.x==1280:await shot("T04-last-page")
				var primary:Button=b.get_node(b.focus_neighbor_right)
				assert(not primary.disabled and Rect2(Vector2.ZERO,Vector2(sz)).encloses(primary.get_global_rect()))
				cards+=1
		assert(cards==33 and paged>0)
		print("BRIEF_PAGES_OK window=",sz," complete_cards=",cards," paged=",paged," complete lines incl. final pages, no launch until chosen")
	# Native menu selection, F5, pause-menu return and checkpoint-specific Continue
	# verify the newly paginated briefing never replaces the ordinary launch/resume control.
	root.size=Vector2i(1280,720);await process_frame
	g.menu._list("mission");await process_frame
	var row:Button=g.menu._rows[1]
	input_click(row.get_global_rect().get_center());await process_frame
	assert(g.menu._brief_body.text==M02_BRIEF and g.menu._brief_page==0)
	key(KEY_PAGEDOWN);key(KEY_PAGEDOWN)
	assert(g.menu._brief_page==2 and not g.world.visible)
	var start:Button=row.get_node(row.focus_neighbor_right)
	assert(not start.disabled and start.text=="Повторить")
	input_click(start.get_global_rect().get_center());await process_frame
	assert(g.current_id=="m02" and g.world.visible and not g.menu.visible)
	for i in 30:g._process(1./30.)
	var tick:int=g.sim.elapsed_ticks
	assert(tick>0 and not g.sim.finished and not g.sim.failed)
	key(KEY_F5)
	var checkpoint:=Save.read_checkpoint("m02")
	assert(checkpoint.mission_id=="m02" and checkpoint.state.elapsed_ticks==tick)
	key(KEY_ESCAPE);await process_frame
	assert(g.pause_menu.visible)
	var main_button:Button
	for n in g.pause_menu.find_children("*","Button",true,false):
		if n.text=="Главное меню":main_button=n
	assert(main_button!=null and main_button.is_visible_in_tree())
	input_click(main_button.get_global_rect().get_center());await process_frame
	assert(g.menu.visible and not g.world.visible)
	g.menu._list("mission");await process_frame
	row=g.menu._rows[1]
	input_click(row.get_global_rect().get_center());await process_frame
	assert(g.menu._brief_body.text==M02_BRIEF and g.menu._brief_pages==3)
	key(KEY_PAGEDOWN);key(KEY_PAGEDOWN)
	var resume:Button=row.get_node(row.focus_neighbor_right)
	assert(g.menu._brief_page==2 and resume.text=="Продолжить" and not resume.disabled)
	assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(resume.get_global_rect()))
	input_click(resume.get_global_rect().get_center());await process_frame
	assert(g.current_id=="m02" and g.world.visible and not g.menu.visible and g.sim.elapsed_ticks==tick)
	print("BRIEF_M02_NATIVE_CONTINUE_OK saved and restored tick=",tick," from final briefing page")
	g.queue_free();await process_frame;await process_frame
	return true
