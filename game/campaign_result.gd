extends RefCounted
## The last earned success, not the best score or an inferred retail percentage.
const Sim=preload("res://game/mine_sim.gd")
const MAX_COUNT:=Sim.MAX_ELAPSED_TICKS
const MAX_CELLS:=128*128 # MissionSave accepts at most this map area.
const KEYS:=["ticks","crystals","delivered","ore","crew","buildings","oxygen_kind","oxygen","walls","areas","ore_delivered","built"]

static func capture(sim)->Dictionary:
	var standing:=0
	for cell in sim.structures:
		if sim.fog_enabled and not sim.revealed.has(cell):continue
		if sim.structures[cell].kind in Sim.BUILDINGS:standing+=1
	var oxygen_kind:="none"
	var oxygen:=-1
	if sim.oxygen_remaining>=0:
		if sim.oxygen_capacity>0:
			oxygen_kind="percent"
			oxygen=clampi(roundi(100.*sim.oxygen_remaining/sim.oxygen_capacity),1 if sim.oxygen_remaining>0 else 0,100)
		else:
			oxygen_kind="seconds"
			oxygen=ceili(sim.oxygen_remaining)
	return {"ticks":sim.elapsed_ticks,"crystals":sim.crystals,"delivered":sim.delivered_crystals,"ore":sim.ore,
		"crew":sim.active_worker_count(),"buildings":standing,"oxygen_kind":oxygen_kind,"oxygen":oxygen,
		"walls":sim.expedition_walls_opened(),"areas":sim.expedition_areas_discovered(),
		"ore_delivered":sim.expedition_ore_delivered(),"built":sim.expedition_buildings_completed()}

static func _integer(value:Variant,low:int,high:int)->bool:
	return value is int and value>=low and value<=high

static func valid(record:Variant)->bool:
	if not record is Dictionary or record.size()!=KEYS.size() or not KEYS.all(func(key):return record.has(key)):return false
	if not _integer(record.ticks,-1,Sim.MAX_ELAPSED_TICKS):return false
	for key in ["crystals","delivered","ore"]:
		if not _integer(record[key],0,MAX_COUNT):return false
	if not _integer(record.crew,0,256) or not _integer(record.buildings,0,MAX_CELLS):return false
	if not _integer(record.walls,-1,MAX_CELLS):return false
	for key in ["ore_delivered","built"]:
		if not _integer(record[key],-1,MAX_COUNT):return false
	if not _integer(record.areas,-2,MAX_CELLS) or not record.oxygen_kind is String:return false
	match record.oxygen_kind:
		"none":return _integer(record.oxygen,-1,-1)
		"percent":return _integer(record.oxygen,0,100)
		"seconds":return _integer(record.oxygen,0,MAX_COUNT)
	return false

static func _known(n:int)->String:
	return str(n) if n>=0 else "не записано"

static func _elapsed(ticks:int)->String:
	if ticks<0:return "не записано"
	var seconds:=floori(ticks*Sim.STEP)
	return ("%d:%02d:%02d"%[floori(seconds/3600.),floori(seconds/60.)%60,seconds%60]) if seconds>=3600 else "%02d:%02d"%[floori(seconds/60.),seconds%60]

static func format_record(record:Dictionary)->String:
	if not valid(record):return "Итог не записан"
	var air:="без ограничения" if record.oxygen_kind=="none" else "%d%%"%record.oxygen if record.oxygen_kind=="percent" else "%d с"%record.oxygen
	return "\n".join(PackedStringArray([
		"Время вылазки: "+_elapsed(record.ticks),
		"Склад: ЭК %d · Руда %d"%[record.crystals,record.ore],
		"Доставлено добычи: %d ЭК"%record.delivered,
		"В строю: %d · Сооружений: %d"%[record.crew,record.buildings],
		"Воздух: "+air,
		"Вскрыто стен: "+_known(record.walls)+" · Новых областей: "+("без тумана" if record.areas==-2 else _known(record.areas)),
		"Руды принято: "+_known(record.ore_delivered)+" · Строек: "+_known(record.built)]))
