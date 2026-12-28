extends "res://tests/support/screen_player.gd"
## Real field HUD + separate canonical two-line stress. No production UI edits.
const Save=preload("res://game/mission_save.gd")
const SIZES=[Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]
const DENSITIES=["compact","auto","large"]
const M18_GOAL="Накопите запас в 35 кристаллов. При необходимости перерабатывайте руду в строительные блоки."
const M18_OPEN="Запас штаба 2/35. Расчистите завал у склада (1)."
const M18_ROAD="Запас штаба 2/35. Проложите энергопуть на расчищенной клетке (2)."
const M18_BASE_BRIEF="Уцелевший штаб остался без питания. Уберите щебень западнее склада и восстановите энергопуть, чтобы вернуть воздух. Дальше расширяйте добычу, но не стройте у осыпающегося северного прохода. После ремонта у телеплощадки можно заказать пустой Small Digger за кристалл и несколько малых самосвалов за два кристалла каждый. Назначьте каждой машине своего водителя и освободите место для следующей поставки. Если буровая откроет короткий проход вокруг монолита, гружёный самосвал сможет свернуть туда по пути на склад."
const M18_INTAKE="\n\nДоставка кристаллов: пока доступной электростанции нет, пешие шахтёры несут кристаллы на склад. Когда она построена, они несут новую добычу прямо на электростанцию. Доставленный кристалл не восстанавливает разорванный энергопуть: для подачи воздуха нужно соединить штаб."
const M02_GOAL="Улучшите склад, проложите путь, постройте и улучшите телеплощадку. Затем подключите электростанцию."
const M02_BASE_BRIEF="От склада проложите энергопуть к телеплощадке. Улучшите её и продлите путь к месту для станции. Соберите руду и 2 кристалла. Если не хватит запасов, ищите рыхлую стену на востоке. Чтобы взять определённый материал из кучи, выберите свободного шахтёра и щёлкните по самому кристаллу или куску руды. В карточке свободного шахтёра выберите «Поднять руду» или «Поднять ЭК», затем щёлкните по клетке с добычей."
const GAP=Vector2i(2,8)
const AIR=Vector2i(1,6)

func go():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	g.completed=Campaign.PLAYABLE.keys()
	g._show_menu()
	if not await verify():quit(1);return
	print("OBJECTIVE_LAYOUT_OK: real live objectives + canonical stress, all 18 layouts, F4 full text and physical M18 repair")
	quit(0)

func verify()->bool:
	# Preserve coverage of both actual tutorial opening objectives.
	for row in [["t02","ЛКМ по шахтёру → «Бур»."],["t08","1/3 · Энергопуть (2) рядом со складом."]]:
		g.menu.mission_selected.emit(row[0]);g._process(0.)
		assert(g.current_id==row[0])
		assert(await layouts(row[1],1))
		g._show_menu()
	root.size=Vector2i(1280,720);await process_frame;await process_frame
	await launch_row(17,true)
	g._process(0.)
	assert(g.current_id=="m18" and g.sim.rubble_depth.get(GAP,0)==2 and not g.sim.structures[AIR].powered)
	assert(g.hud.field_objective==M18_GOAL and g.hud._field_briefing==M18_BASE_BRIEF and g.hud._goal_focus.visible)
	assert(await layouts(M18_OPEN,1,M18_GOAL))
	assert(await full_brief(M18_GOAL,M18_BASE_BRIEF+M18_INTAKE,"На складе: 2/35 крист."))
	# Actual native rubble order and delivery. No synthetic gameplay states.
	root.size=Vector2i(1280,720);g.graphics.set_preferences({"hud_scale":"auto"});g._apply_hud_scale()
	await process_frame;await process_frame
	key(KEY_F9);g.world.render(g.sim,0.)
	cell(GAP,KEY_1)
	assert(tick_until(func():return g.sim.cells[GAP]=="floor",50.))
	assert(not g.sim.structures[AIR].powered and g.hud._goal_focus.visible)
	assert(await layouts(M18_ROAD,2))
	root.size=Vector2i(1280,720);g.graphics.set_preferences({"hud_scale":"auto"});g._apply_hud_scale()
	await process_frame;await process_frame
	key(KEY_F9);g.world.render(g.sim,0.)
	cell(GAP,KEY_2)
	assert(tick_until(func():return g.sim.roads.get(GAP,false) and g.sim.structures[AIR].powered,35.))
	assert(not g.hud._goal_focus.visible)
	assert(await layouts("Запас штаба 2/35.",1))
	print("M18_ACTUAL_REPAIR_OBJECTIVES_OK rubble → road → connected, ticks=",g.sim.elapsed_ticks)
	g._show_menu()
	root.size=Vector2i(1280,720);await process_frame;await process_frame
	await launch_row(1,true);g._process(0.)
	assert(g.current_id=="m02" and g.hud.field_objective==M02_GOAL and g.hud._field_briefing==M02_BASE_BRIEF)
	assert(await layouts("1/5 · Нажмите 7 → щёлкните по складу · 5 руды.",1,M02_GOAL))
	var forecast:String=g._reinforcement_forecast()
	assert(await full_brief(M02_GOAL,(forecast+"\n\n" if not forecast.is_empty() else "")+M02_BASE_BRIEF,""))
	return true

func tick_until(done:Callable,seconds:float)->bool:
	for i in ceili(seconds*30.):
		if done.call():break
		g._process(1./30.)
		if g.sim.finished or g.sim.failed:break
	g._process(0.)
	return done.call()

func layouts(expected:String,expected_lines:int,canonical_stress:String="")->bool:
	var cases:=0
	for dimensions in SIZES:
		root.size=dimensions;await process_frame;await process_frame
		for density in DENSITIES:
			g.graphics.set_preferences({"hud_scale":density});g._apply_hud_scale();g._process(0.)
			var h=g.hud
			var label:Label=h._objective
			assert(label.text==expected and label.tooltip_text==expected,str([g.current_id,dimensions,density,label.text]))
			assert(measure(expected_lines))
			if not canonical_stress.is_empty():
				# Stress the same existing field label with the actual authored
				# canonical text, under the exact current goal-button geometry.
				# This is explicitly NOT the live hint or a gameplay action.
				assert(h.field_objective==canonical_stress)
				var before:=Save.capture(g.current_id,g.sim)
				var badge:Rect2=h._goal_focus.get_global_rect()
				var badge_visible:bool=h._goal_focus.visible
				var bounds:Rect2=label.get_global_rect()
				h.set_live_objective(canonical_stress)
				assert(label.text==canonical_stress and label.tooltip_text==canonical_stress)
				assert(measure(2),"canonical long two-line stress")
				assert(h._goal_focus.visible==badge_visible and h._goal_focus.get_global_rect()==badge and label.get_global_rect()==bounds)
				g._process(0.)
				assert(Save.capture(g.current_id,g.sim)==before and label.text==expected and label.tooltip_text==expected)
				assert(measure(expected_lines))
			cases+=1
	assert(cases==18)
	print("HUD_LIVE_LAYOUTS_OK ",g.current_id," 18/18 lines=",expected_lines," live=",expected," canonical_two_line_stress=",not canonical_stress.is_empty())
	return true

func measure(expected_lines:int)->bool:
	var h=g.hud
	var obj:Label=h._objective
	var box:=obj.get_global_rect()
	var font_size:=obj.get_theme_font_size("font_size")
	var line_height:=obj.get_line_height()
	var spacing:=obj.get_theme_constant("line_spacing")
	var lines:=obj.get_line_count()
	# Keep the original strict visibility assertion, exact font/wrap, and
	# ensure the measured label height physically accommodates every line.
	assert(lines==expected_lines and obj.get_visible_line_count()==lines,str([g.current_id,obj.text,lines,obj.get_visible_line_count()]))
	assert(font_size==14 and line_height==20 and spacing==-4 and obj.max_lines_visible==2)
	assert(obj.autowrap_mode==TextServer.AUTOWRAP_WORD_SMART and obj.text_overrun_behavior==TextServer.OVERRUN_NO_TRIMMING)
	assert(obj.size.y>=line_height*lines+spacing*(lines-1) and obj.size.y==36)
	var expected_width:=392. if h._goal_focus.visible else 481.
	assert(is_equal_approx(obj.size.x,expected_width))
	var font:=obj.get_theme_font("font")
	var unwrapped:=font.get_string_size(obj.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	assert((unwrapped<=obj.size.x) if lines==1 else (unwrapped>obj.size.x))
	assert(root.get_visible_rect().grow(.5).encloses(box) and h._head.get_global_rect().grow(.5).encloses(box))
	assert(box.size.y>=float(line_height*lines+spacing*(lines-1))*h._root.scale.y-.1)
	for c in [h._progress,h._operations,h._resources,h._ore_readout,h._delivery_readout,h._oxygen,h._transport_count,h._stud_count,h._discharged,h._goal_focus,h._menu,h._title]:
		if c.visible:
			# Sibling local rectangles are exact; scaled global boundaries can
			# differ by floating-point subpixel roundoff when touching at y=85.
			assert(obj.get_parent()==c.get_parent())
			assert(not obj.get_rect().intersects(c.get_rect()),str([g.current_id,obj.text,c.name,obj.get_rect(),c.get_rect()]))
	assert(not box.intersects(h._progress.get_global_rect()))
	assert(obj.position.y>=h._operations.position.y+h._operations.size.y and obj.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	return true

func full_brief(goal:String,body:String,progress_text:String)->bool:
	var before:=Save.capture(g.current_id,g.sim)
	key(KEY_F4);await process_frame;await process_frame
	assert(g.pause_menu.visible and g.pause_menu.reading_brief and g.paused)
	var p=g.pause_menu
	var goal_label:Label=p._brief_goal
	var detail:RichTextLabel=p._brief_text
	assert(goal_label.text=="Цель: "+goal and p._brief_progress.text==progress_text)
	assert(detail.text==body and detail.get_parsed_text()==body and not detail.bbcode_enabled)
	var cases:=0
	for dimensions in SIZES:
		root.size=dimensions
		for density in DENSITIES:
			g.graphics.set_preferences({"hud_scale":density});g._apply_hud_scale()
			await process_frame;await process_frame
			var prev:Rect2=p._mission.get_global_rect()
			for c:Control in [goal_label,p._brief_progress,detail,p._resume]:
				if not c.visible:continue
				var box:=c.get_global_rect()
				assert(root.get_visible_rect().grow(.7).encloses(box) and prev.end.y<=box.position.y+.7,str([g.current_id,dimensions,c.name,prev,box]))
				if c is Label:assert(c.get_visible_line_count()==c.get_line_count() and not c.clip_text)
				prev=box
			assert(p._resume.has_focus() and detail.get_content_height()>detail.size.y)
			var b:=detail.get_v_scroll_bar()
			assert(b.page>0 and b.max_value>b.page)
			for step in 40:key(KEY_PAGEUP)
			assert(is_zero_approx(b.value))
			for step in 40:key(KEY_PAGEDOWN)
			assert(b.value+b.page>=b.max_value-1.)
			for step in 40:key(KEY_PAGEUP)
			assert(is_zero_approx(b.value))
			cases+=1
	assert(cases==18)
	for i in 30:g._process(1./30.)
	assert(Save.capture(g.current_id,g.sim)==before)
	key(KEY_F4);assert(not p.visible and not g.paused)
	print("HUD_CANONICAL_F4_OK ",g.current_id," 18/18 exact goal and ",body.length()," briefing characters, scroll top/bottom, paused unchanged")
	return true
