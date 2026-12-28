extends RefCounted
## Shared read-only status for the selected and transient hover cards.
const PcTempo=preload("res://game/pc_tempo.gd")

static func describe(sim,miner:Dictionary,index:int)->String:
	if index>=0 and sim.is_classic_worker_held(index):return "Выбран · ждёт приказа"
	if index>=0 and sim.is_selected_driller_held(index):return "Ждёт приказа"
	if float(miner.get("stun",0.0)) > 0.0: return "Оглушён"
	if sim.exhaustion_breather_phase(miner,index)>=0.:return "Переводит дух"
	# An assigned helper is not a second drill until both actually reach a face.
	if miner.state in ["moving", "digging"] and (not sim.fog_enabled or sim.revealed.has(miner.target)) and sim.assisted_drill_work.has(miner.target):
		if miner.state == "moving" or not miner.path.is_empty():
			return "Идёт к стене"
		var driller_count := 0
		for other_index in sim.workers.size():
			var worker:Dictionary=sim.workers[other_index]
			if worker.target == miner.target and worker.state == "digging" and worker.path.is_empty() and float(worker.get("stun", 0.0)) <= 0.0 and sim.exhaustion_breather_phase(worker,other_index)<0.:
				driller_count += 1
				if driller_count >= 2:
					break
		var common := float(sim.assisted_drill_work.get(miner.target, miner.progress))
		var rendered_step := clampi(floori(common * 10.0), 0, 9) * 10
		return "%s · %d%%" % ["Бурят вдвоём" if driller_count >= 2 else "Бурит", rendered_step]
	var state:String=miner.state
	var arrived:bool=miner.path.is_empty()
	var cell:Vector2i=miner.cell
	var target:Vector2i=miner.target
	var known:bool=not sim.fog_enabled or sim.revealed.has(target)
	var building:Dictionary=sim.structures.get(target,{}) if known else {}
	var bay:bool=arrived and known and sim._is_refinery_work_tile(cell,target) if state.begins_with("training_") or state in ["refinery_input","refinery_processing","auto_refine_cast","auto_refine_deliver","recharge_deliver","recharging","fuel_deliver","spent_pickup","feeding"] else false
	match state:
		"moving":
			return "Идёт к стене"
		"digging":
			if not arrived:return "Идёт к стене"
			if not known:return "Работает"
			if sim.cells.get(target)=="rubble":return "Расчищает"
			if sim.work_tempo==PcTempo.STANDARD or sim.staged_seam_remaining(target)>0 or (PcTempo.uses_selective_hand_drilling(sim.work_tempo) and sim._hand_drill_pc_time(miner)>0.0):
				var rendered_step:=clampi(floori(float(miner.progress)*10.0),0,9)*10
				return "Бурит · %d%%"%rendered_step
			return "Бурит"
		"blasting":return "Готовит подрыв"
		"collect_quarry_kit":return "Получает комплект" if arrived and cell==sim.base else "Идёт за комплектом"
		"carry_quarry_kit":return "Несёт комплект к стене"
		"return_quarry_kit":return "Возвращает комплект"
		"supply_pickup":
			var site:Dictionary=sim.construction_sites.get(miner.supply_site,{})
			var source:Vector2i=miner.get("field_bill_source",target if miner.has("patch_depot") or site.get("shore_road",false) else sim.primary_depot_door())
			return "Получает груз" if arrived and cell==source else "Идёт за грузом"
		"supply_deliver":
			return "Кладёт груз" if arrived and cell==miner.supply_site and not miner.cargo.is_empty() else "Несёт на стройку"
		"building_field_store":
			var site:Dictionary=sim.construction_sites.get(target,{}) if known else {}
			return "Собирает склад" if arrived and site.has("field_store_front") and cell==target+site.field_store_front else "Идёт строить склад"
		"patching_erosion":return "Заделывает трещину" if arrived and cell==target else "Идёт на ремонт"
		"idle":
			if sim._guard_on_duty(miner):return "На посту"
			if not miner.cargo.is_empty() or not miner.cargo_units.is_empty():return "Ждёт с грузом"
			if sim.food_enabled and float(miner.get("nutrition",1.))<=.18:return "Голоден"
			return "Свободен"
		"collecting":return "Берёт добычу" if arrived and cell==miner.pile_cell else "Идёт за добычей"
		"hauling":
			if miner.has("field_store_receipt"):
				var depot:Vector2i=miner.field_store_receipt
				var local:Dictionary=sim.structures.get(depot,{}) if not sim.fog_enabled or sim.revealed.has(depot) else {}
				if arrived and local.has("field_store_front") and cell==depot+local.field_store_front:return "Сдаёт груз" if local.get("powered",false) else "Ждёт приёмки"
				return "Несёт на склад"
			var destination:Vector2i=cell if arrived else miner.path.back()
			if miner.has("intake_landing") or (sim._field_crystal_carrier(miner) and destination!=sim.base and sim._crystal_intake_open(destination)):
				return "Сдаёт ЭК станции" if arrived and sim._crystal_intake_open(cell) else "Несёт к станции"
			return "Сдаёт груз" if arrived and cell==sim.primary_depot_door() else "Несёт на склад"
		"cargo_waiting","rapid_cargo_wait":return "Ждёт с грузом"
		"repairing":return "Ремонтирует" if arrived and known and not building.is_empty() else "Идёт на ремонт"
		"reinforcing":return "Укрепляет стену" if arrived and known else "Идёт укреплять"
		"fetching_tool":
			if miner.has("personal_rubble_target"):
				var destination:Vector2i=miner.personal_rubble_target
				return "За лопатой (%d,%d)"%[destination.x,destination.y] if not sim.fog_enabled or sim.revealed.has(destination) else "Идёт за лопатой"
			var at_store:bool=arrived and known and cell==target+building.get("field_store_front",Vector2i.ZERO)
			return "Получает ключ" if at_store and miner.get("tool_pending","")=="spanner" else "Идёт за ключом" if miner.get("tool_pending","")=="spanner" else "Получает инструмент" if at_store else "Идёт за инструментом"
		"direct_move","rider_manual_move":return "Идёт"
		"feeding":return "Ест" if bay and building.get("powered",false) else "Ждёт питания" if bay else "Идёт за едой"
		"upgrading_belt":return "Тренируется" if arrived and cell==sim.primary_depot_door() else "Идёт на тренировку"
		"training_driver","training_sailor","training_geologist","training_pilot","training_explosives","training_engineer":
			var course:String={"training_driver":"вождению","training_sailor":"морскому делу","training_geologist":"геологии","training_pilot":"полётам","training_explosives":"подрыву","training_engineer":"ремонту"}[state]
			if state=="training_engineer":
				bay=arrived and known and (cell==miner.course_bay if miner.has("course_bay") else cell==target)
				if bay and miner.has("course_bay") and sim._service_bay_blocked(miner,target,miner.course_bay):return "Ждёт свободного места"
			if not bay:return "Идёт учиться "+course
			return "Учится "+course if building.get("powered",false) else "Ждёт питания"
		"battery_pickup":return "Получает кристалл" if arrived and cell==sim.base else "Идёт за кристаллом"
		"fuel_deliver":return "Заправляет станцию" if bay and sim._connected.has(target) else "Ждёт подключения" if bay else "Несёт к станции"
		"recharge_deliver":return "Подносит к жиле" if bay else "Несёт на зарядку"
		"recharging":return "Заряжает кристалл" if bay else "Идёт к жиле"
		"recharge_return":return "Сдаёт заряженный ЭК" if arrived and cell==sim.base else "Несёт заряженный ЭК"
		"spent_pickup":return "Берёт разряженный ЭК" if bay else "Идёт за разряженным ЭК"
		"spent_return":return "Сдаёт разряженный ЭК" if arrived and cell==sim.base else "Несёт разряженный ЭК"
		"refinery_pickup":return "Получает руду" if arrived and cell==sim.base else "Идёт за рудой"
		"refinery_input","auto_refine_deliver":return "Подаёт руду" if bay else "Несёт в переработчик"
		"refinery_processing","auto_refine_cast":return "Перерабатывает руду" if bay and building.get("powered",false) else "Ждёт питания" if bay else "Идёт к переработчику"
		"refinery_output","auto_refine_return":return "Сдаёт блок" if arrived and cell==sim.base else "Несёт строительный блок"
		"boarding","boarding_parked","launching":return "У места посадки" if arrived else "Идёт на посадку"
		"recovering":return "У находки" if arrived and cell==target else "Идёт к находке"
		"recovery_return":return "Возвращает технику"
		"ferry_pickup":return "Идёт за пассажиром"
		"ferry_return":return "Везёт пассажира"
		"carrier_stowed":return "На борту"
		"truck_field_unload","truck_field_tipping":return "Разгружает"
		"truck_loaded_departure":return "Возвращает груз"
		"truck_pickup_stop":return "Грузит"
		"upgrading_vehicle":return "Улучшает машину" if arrived else "Едет на улучшение"
		"dozer_clearing":return "Расчищает"
		"sonic_fetch":return "Идёт за комплектом"
		"sonic_place":return "Несёт отпугиватель"
		"sonic_arming":return "Ставит отпугиватель"
		"queued","arriving","teleporting":return "Прибывает"
		"evacuated":return "Эвакуирован"
	return "Занят"

# Eligibility only, no route search or promise that a destination is reachable.
static func command_hint(sim,miner:Dictionary,index:int)->String:
	if sim.finished or sim.failed or miner.get("stun",0.)>0. or not miner.vehicle.is_empty() or miner.get("ferry_passenger",false):return ""
	if index>=0 and sim.is_classic_worker_held(index):
		# A held laden carrier resumes its prior receipt; the new click
		# cannot divert it. Empty claimed collectors can be redirected.
		if miner.state=="hauling":return "ПКМ — продолжить доставку, не менять путь."
		return "ПКМ по разведанному полу — направить."
	if index>=0 and sim.is_selected_driller_held(index):return "ПКМ по разведанному полу — направить."
	var wall:Vector2i=miner.target
	var leave_drill:bool=miner.state in ["moving","digging"] and (not sim.fog_enabled or sim.revealed.has(wall)) and sim.queued.has(wall) and sim.cells.get(wall,"") in ["dirt","wall"] and not sim.blast_cells.has(wall) and not sim.reinforced_walls.has(wall) and sim.staged_seam_remaining(wall)==0 and miner.cargo_units.is_empty()
	if (not leave_drill and miner.state not in ["idle","direct_move","rapid_cargo_wait"]) or (not miner.cargo.is_empty() and not (miner.has("rapid_berth") and miner.get("rapid_cargo","")==miner.cargo)):return ""
	var hint:="ПКМ по разведанному полу — задать путь."
	if sim.can_order_pickup(miner):hint+=" Shift+ПКМ — взять добычу."
	if miner.state=="idle" and sim.resource_priority.get("personal_rubble_order",false) and not sim._guard_on_duty(miner) and not miner.has("rapid_berth") and miner.cargo_units.is_empty() and miner.path.is_empty() and miner.target==sim.NONE:hint+=" Ctrl+ПКМ — расчистка."
	return hint
