extends Node3D

## Patrol cars and motorcycles waiting along a leg, and the pursuit of a rider caught speeding.
## Distances are measured along the rider's leg, so they count up in both
## directions of travel. The game owns the money; this only reports the fine.

## A patrol has seen the rider speeding. `fine` is for stopping at once.
signal chase_started(fine: int)
## The rider got away. Nothing is owed.
signal escaped
## The police have the rider. `evaded` means the rider did not stop willingly.
signal caught(fine: int, evaded: bool)

const Models = preload("res://src/models.gd")

enum State { PARKED, CHASING, STOPPED, GONE }

const MAX_PATROLS := 2
# How far over the limit a rider may go before a patrol takes notice.
const SPEED_TOLERANCE := 10.0
# Fines by how far over the limit the rider was, in km/h: up to 20, up to 40, beyond.
const FINES := [50, 100, 200]
# How a patrol rides in pursuit: top speed in km/h, acceleration in m/s per second.
# The motorcycle catches a 250 cc, and a 600 cc unless it is ridden flat out;
# only the 1 L can pull clear of it.
const CAR_PURSUIT := {"top_speed": 140.0, "acceleration": 10.0}
const MOTORCYCLE_PURSUIT := {"top_speed": 175.0, "acceleration": 12.0}
const PULL_OUT_SPEED := 4.5
const PULL_OUT_TIME := 1.5
const FOLLOW_GAP := 8.0
const CATCH_RANGE := 12.0
const STOP_SPEED := 5.0
# How long the rider can stay within reach without stopping.
const EVADE_TIME := 4.0
const ESCAPE_TIME := 30.0
const ESCAPE_GAP := 250.0
# Patrols are spaced out, and kept clear of the start of the leg.
const MIN_SEPARATION := 800.0
# New patrols appear no nearer than this ahead of the rider.
const PATROL_LEAD := 200.0
# A bigger jump than any real step is a teleport, such as a cheat code; it passes nobody.
const MAX_STEP := 100.0
const VIEW_DISTANCE := 700.0
const DETAIL_DISTANCE := 45.0
const FLASH_PERIOD := 0.5
const LIGHT_ENERGY := 4.0
# How often a patrol rides a motorcycle instead of driving a car.
const MOTORCYCLE_CHANCE := 0.5

var route: Node3D
# The chance of 0, 1 or 2 patrols on a leg; most legs have none.
var chances: Array = [0.5, 0.35, 0.15]
var random := RandomNumberGenerator.new()
var returning := false
var chasing := false
var fine := 0
var chase_time := 0.0
var patrols: Array[Dictionary] = []
var _chaser := -1
var _in_range_time := 0.0
var _last_travel := 0.0
var _flash_time := 0.0


## The fine for being `excess` km/h over the limit.
static func fine_for(excess: float) -> int:
	if excess <= 20.0:
		return FINES[0]
	return FINES[1] if excess <= 40.0 else FINES[2]


func build() -> void:
	for i in MAX_PATROLS:
		var vehicles: Array[Dictionary] = []
		for motorcycle in [false, true]:
			var lights: Array[StandardMaterial3D] = []
			var vehicle := Models.police_motorcycle(lights) if motorcycle else Models.police_car(lights)
			vehicle.hide()
			add_child(vehicle)
			vehicles.append({"vehicle": vehicle, "lights": lights})
		patrols.append({"vehicles": vehicles, "motorcycle": false, "vehicle": vehicles[0].vehicle, "lights": vehicles[0].lights, "state": State.GONE, "position": 0.0, "speed": 0.0, "lateral": 0.0})


## Places a new set of patrols ahead of `travel` and ends any pursuit.
func reset(is_returning: bool, travel: float) -> void:
	returning = is_returning
	chasing = false
	_chaser = -1
	chase_time = 0.0
	_in_range_time = 0.0
	_last_travel = travel
	for patrol in patrols:
		patrol.state = State.GONE
		patrol.vehicle.hide()
	var spots: Array = route.patrol_spots(returning).filter(func(spot: float) -> bool: return spot >= travel + PATROL_LEAD)
	var count := _roll_count()
	var placed: Array[float] = []
	while placed.size() < count and not spots.is_empty():
		var spot: float = spots[random.randi_range(0, spots.size() - 1)]
		spots = spots.filter(func(other: float) -> bool: return absf(other - spot) >= MIN_SEPARATION)
		placed.append(spot)
	for i in placed.size():
		var patrol := patrols[i]
		_set_vehicle(patrol, random.randf() < MOTORCYCLE_CHANCE)
		patrol.state = State.PARKED
		patrol.position = placed[i]
		patrol.speed = 0.0
		patrol.lateral = _parked_lateral(placed[i])
	_show(travel, 0.0)


## Puts a patrol in its car or on its motorcycle.
func _set_vehicle(patrol: Dictionary, motorcycle: bool) -> void:
	patrol.vehicle.hide()
	patrol.motorcycle = motorcycle
	patrol.merge(patrol.vehicles[int(motorcycle)], true)
	patrol.merge(MOTORCYCLE_PURSUIT if motorcycle else CAR_PURSUIT, true)


func _roll_count() -> int:
	var roll := random.randf()
	for count in chances.size():
		if roll < chances[count]:
			return mini(count, MAX_PATROLS)
		roll -= chances[count]
	return 0


## The rider's side of the road, measured as the rider sees it.
func _parked_lateral(travelled: float) -> float:
	var route_distance := _route_distance(travelled)
	return route.patrol_rider_lateral(route_distance, returning)


func _route_distance(travelled: float) -> float:
	return route.LENGTH - travelled if returning else travelled


## Advances the patrols. `speed_kmh` is the rider's speed and `player_x` their
## position across the carriageway. Emits the signals as things happen.
func update(delta: float, travel: float, speed_kmh: float, player_x: float) -> void:
	var previous := _last_travel if travel - _last_travel <= MAX_STEP else travel
	_last_travel = travel
	if chasing:
		_update_chase(delta, travel, speed_kmh, player_x)
	else:
		for i in patrols.size():
			var patrol := patrols[i]
			if patrol.state != State.PARKED or previous >= patrol.position or travel < patrol.position:
				continue
			var excess: float = speed_kmh - route.speed_limit_at(_route_distance(patrol.position))
			if excess > SPEED_TOLERANCE:
				_start_chase(i, excess)
				break
	_flash_time += delta
	_show(travel, player_x)


func _start_chase(index: int, excess: float) -> void:
	chasing = true
	_chaser = index
	chase_time = 0.0
	_in_range_time = 0.0
	fine = fine_for(excess)
	patrols[index].state = State.CHASING
	patrols[index].speed = 0.0
	chase_started.emit(fine)


func _update_chase(delta: float, travel: float, speed_kmh: float, player_x: float) -> void:
	var patrol := patrols[_chaser]
	chase_time += delta
	patrol.speed = move_toward(patrol.speed, patrol.top_speed / 3.6, patrol.acceleration * delta)
	patrol.lateral = move_toward(patrol.lateral, player_x, PULL_OUT_SPEED * delta)
	# The patrol never drives through the rider; it holds back at a following distance.
	var next: float = patrol.position + patrol.speed * delta
	var limit := maxf(patrol.position, travel - FOLLOW_GAP)
	if next > limit:
		next = limit
		patrol.speed = minf(patrol.speed, speed_kmh / 3.6)
	patrol.position = next
	var gap: float = travel - patrol.position
	if gap <= CATCH_RANGE and chase_time >= PULL_OUT_TIME:
		if speed_kmh < STOP_SPEED:
			_arrest(false)
			return
		_in_range_time += delta
		if _in_range_time >= EVADE_TIME:
			_arrest(true)
			return
	else:
		_in_range_time = 0.0
	# Time runs out only for a rider the police have not caught up with.
	if gap >= ESCAPE_GAP or (chase_time >= ESCAPE_TIME and gap > CATCH_RANGE):
		end_chase()
		escaped.emit()


func _arrest(evaded: bool) -> void:
	patrols[_chaser].state = State.STOPPED
	patrols[_chaser].speed = 0.0
	chasing = false
	caught.emit(fine * 2 if evaded else fine, evaded)


## Ends a pursuit without a result, such as when the rider crashes.
func end_chase() -> void:
	if _chaser >= 0:
		patrols[_chaser].state = State.GONE
		patrols[_chaser].vehicle.hide()
	chasing = false
	_chaser = -1


## Sends away the patrol that made an arrest, once the stop is over.
func dismiss() -> void:
	for patrol in patrols:
		if patrol.state == State.STOPPED:
			patrol.state = State.GONE
			patrol.vehicle.hide()


func parked_count() -> int:
	var count := 0
	for patrol in patrols:
		if patrol.state == State.PARKED:
			count += 1
	return count


func _show(travel: float, player_x: float) -> void:
	var blue_phase := fposmod(_flash_time, FLASH_PERIOD) < FLASH_PERIOD / 2.0
	for patrol in patrols:
		var vehicle: Node3D = patrol.vehicle
		var offset: float = patrol.position - travel
		var route_distance := _route_distance(patrol.position)
		vehicle.visible = patrol.state != State.GONE and absf(offset) < VIEW_DISTANCE and route_distance >= 0.0 and route_distance <= route.LENGTH
		if not vehicle.visible:
			continue
		var lateral: float = patrol.lateral
		var side: float = route.carriage_offset(route_distance, returning) + lateral * (-1.0 if returning else 1.0)
		vehicle.position = route.road_position(route_distance, side)
		vehicle.rotation.y = route.heading_at(route_distance) + (PI if returning else 0.0)
		var detailed := absf(offset) < DETAIL_DISTANCE
		vehicle.get_child(0).visible = detailed
		vehicle.get_child(1).visible = not detailed
		var flashing: bool = patrol.state == State.CHASING or patrol.state == State.STOPPED
		# The bar's lights are listed red first, then blue.
		patrol.lights[0].emission_energy_multiplier = LIGHT_ENERGY if flashing and not blue_phase else 0.0
		patrol.lights[1].emission_energy_multiplier = LIGHT_ENERGY if flashing and blue_phase else 0.0
