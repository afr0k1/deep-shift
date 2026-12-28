extends RefCounted
# Authored local contact envelope. No homing, random damage, instant damage
# from discovering a cave, or changes to the monster's ordinary route.
const RADIUS:=.85
const DWELL_TICKS:=12
const HIT:=25

static func eligible(record:Dictionary,parked:bool)->bool:
	return record.get("kind" if parked else "vehicle")=="small_truck" and is_same(record.get("independent_driver"),true) and is_same(record.get("vehicle_paid_crystals"),2)

static func attacker(sim,pos:Vector2):
	var nearest=null
	var best:=RADIUS*RADIUS
	for monster in sim.monsters:
		if monster.kind!="lava" or monster.state!="roaming" or monster.repelled or monster.has("lava_meal_remaining") or monster.has("defense_frozen") or monster.has("pusher_recovery") or monster.has("sonic_retreat"):continue
		var distance:=pos.distance_squared_to(monster.pos)
		if distance<=best:
			best=distance;nearest=monster
	return nearest

static func tick(sim,record:Dictionary,pos:Vector2,moved:bool,parked:bool)->void:
	if not eligible(record,parked):return
	var m=attacker(sim,pos) if not moved else null
	if m==null:
		record.erase("lava_contact");return
	var last:Dictionary=record.get("lava_contact",{})
	var count:int=int(last.get("ticks",0))+1 if last.get("den")==m.den else 1
	if count<DWELL_TICKS:
		record["lava_contact"]={"den":m.den,"ticks":count}
		return
	record.erase("lava_contact")
	var at:=Vector2i(pos.round())
	var hp:=maxi(0,int(record.get("chassis_integrity",100))-HIT)
	if sim.defense_alert_enabled and not sim.defense_alert_active:
		sim.defense_alert_active=true;sim.defense_alarm_changed.emit(true)
	if hp==0:
		# Normal chassis refund rules: there must be actual room for the
		# load and powering crystals, and neither credits the bank here.
		var left:bool=sim.request_return_empty_vehicle(at) if parked and sim.can_return_empty_vehicle(at) else false
		if not parked:
			for d in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var deposits:Dictionary=sim._truck_bed_deposits(record,at+d,2)
				if deposits.is_empty():continue
				sim._put_truck_deposits(deposits)
				record.cargo="";record.cargo_units=[];record.pile_cell=sim.NONE;record.pile_kind=""
				record.erase("refund_crystals");sim._remove_land_vehicle(record)
				sim.vehicle_teleported.emit("teleport_depart",at)
				left=true;break
		if left:
			sim.message="Повреждённый самосвал эвакуирован. Возвратные кристаллы остались в шахте."
			return
		# Occupied landing/blocked refund floor: never erase a real load.
		hp=1
	record["chassis_integrity"]=hp
	sim.message="Лавовый монстр повредил самосвал. Корпус %d%%. Уведите машину!"%hp

static func valid(state:Dictionary,record:Dictionary,parked:bool)->bool:
	if not record.has("chassis_integrity") and not record.has("lava_contact"):return true
	if not is_same(state.resource_priority.get("lava_truck_contact"),true) or not eligible(record,parked):return false
	if record.has("chassis_integrity") and (not record.chassis_integrity is int or record.chassis_integrity not in [1,25,50,75]):return false
	if record.has("lava_contact"):
		var c=record.lava_contact
		if not c is Dictionary or c.size()!=2 or not c.get("den") is Vector2i or not c.get("ticks") is int or c.ticks<=0 or c.ticks>=DWELL_TICKS:return false
		if not state.get("monsters") is Array or not state.monsters.any(func(m):return m is Dictionary and m.get("kind")=="lava" and m.get("den")==c.den):return false
	return true
