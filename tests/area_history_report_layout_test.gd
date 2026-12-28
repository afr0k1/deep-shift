extends SceneTree
## UI fixtures only; actual survey events and F5 are exercised by native route tests.
const Hud := preload("res://game/mine_hud.gd")
const Sim := preload("res://game/mine_sim.gd")
const Campaign := preload("res://missions/campaign.gd")

func _initialize()->void:
	call_deferred("_test")

func _test()->void:
	var h := Hud.new()
	root.add_child(h)
	await process_frame
	var s := Sim.new()
	for kind in ["fresh_failure","fresh_win","legacy_failure","walls_only","no_fog","finale"]:
		var id := "m25" if kind=="finale" else "m04"
		var data := Campaign.mission(id)
		s.load_mission(data)
		var entry := Campaign.entry(id,Campaign.PLAYABLE.keys())
		h.configure(entry.title,entry.objective)
		s.failed = kind.ends_with("failure")
		s.finished = not s.failed
		if s.failed:s.oxygen_remaining=0.0
		s.fog_enabled=kind!="no_fog"
		if kind in ["legacy_failure","walls_only","no_fog"]:
			s.expedition_area_history={}
		else:
			# Representative recorded counts, not a terrain validation or survey test.
			var start:=Vector2i(0,0)
			var first:=Vector2i(1,1)
			var second:=Vector2i(3,3)
			var seen:Dictionary={start:false}
			if kind in ["fresh_win","finale"]:
				seen[first]=true
				seen[second]=true
			s.expedition_area_history={"membership":{start:start,first:first,second:second},"seen":seen,"primed":true}
		if kind=="legacy_failure":s.expedition_history={}
		elif kind in ["fresh_win","walls_only","finale"]:
			# Representative nonzero number for typography, not a gameplay result.
			s.expedition_history={"walls":{Vector2i(0,0):"wall",Vector2i(0,1):"dirt",Vector2i(0,2):"hard_rock"}}
		if kind=="finale":h.show_campaign_finale(50)
		h.set_profile_retry("Профиль не записан" if kind=="finale" else "")
		h.render(s)
		await process_frame
		assert(h._victory.is_visible_in_tree() and not h._ledger.visible)
		h._ledger_button.pressed.emit()
		var expected := "Вскрытие стен: не записано" if kind=="legacy_failure" else "Стен вскрыто работами: %d"%s.expedition_walls_opened()
		assert(expected in h._ledger.text and h._ledger.is_visible_in_tree())
		assert(s.expedition_walls_opened() == (-1 if kind=="legacy_failure" else 0 if kind in ["fresh_failure","no_fog"] else 3))
		var area_expected:int={"fresh_failure":0,"fresh_win":2,"legacy_failure":-1,"walls_only":-1,"no_fog":-2,"finale":2}[kind]
		assert(s.expedition_areas_discovered()==area_expected)
		var area_caption:="Новых сухих областей: %d"%area_expected if area_expected>=0 else ("Сухие области: без тумана" if area_expected==-2 else "Сухие области: не записано")
		assert(area_caption in h._ledger.text and h._ledger.tooltip_text.contains("авторский показатель Deep Shift") and h._ledger.tooltip_text.contains("не оценка оригинальной игры"))
		if kind=="legacy_failure":
			assert(not h._ledger.text.contains("Стен вскрыто работами: 0") and h._ledger.tooltip_text.contains("неизвестно"))
		else:
			assert(h._ledger.tooltip_text.contains("Обвалы, расчистка") and h._ledger.tooltip_text.contains("промежуточная"))
		if area_expected<0:
			assert(not h._ledger.text.contains("Новых сухих областей: 0"))
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size
			await process_frame
			for density in ["compact","auto","large"]:
				h.set_ui_scale(density)
				await process_frame
				var pane:Rect2=h._victory.get_global_rect()
				var used:Array[Rect2]=[]
				assert(root.get_visible_rect().encloses(pane),str([kind,size,density,pane]))
				for c in [h._ledger_button,h._report_badge,h._report_heading,h._result,h._ledger,h._report_runtime,h._report_survey,h._report_replay,h._report_menu,h._finale_epilogue,h._report_scene,h._profile_retry]:
					if not c.is_visible_in_tree():continue
					var box:Rect2=c.get_global_rect()
					assert(pane.encloses(box) and used.all(func(r):return not r.intersects(box)),str([kind,size,density,c.name,c.text,box,used]))
					used.append(box)
				assert(h._ledger.get_visible_line_count()==h._ledger.get_line_count(),str([kind,size,density,h._ledger.text,h._ledger.size]))
				for line in h._ledger.text.split("\n"):
					var width:=h._ledger.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,h._ledger.get_theme_font_size("font_size")).x
					assert(width<=h._ledger.size.x)
		h._ledger_button.pressed.emit()
		assert(not h._ledger.visible)
		print("AREA_HISTORY_REPORT_LAYOUT ",kind,": 18 layouts")
	print("AREA_HISTORY_REPORT_LAYOUT_OK: 108 report-layout fixtures")
	quit()
