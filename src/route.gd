extends Node3D

const LENGTH := 7500.0
const STEP := 25.0
const SEGMENTS := 300
const LOCAL_END := 1200.0
const HIGHWAY_END := 6300.0
const LANE_WIDTH := 3.6
const MEDIAN_WIDTH := 5.2
const CARRIAGE_OFFSET := (LANE_WIDTH * 3.0 + MEDIAN_WIDTH) / 2.0
const RouteMap = preload("res://src/route_map.gd")
const TURNS := RouteMap.TURNS
const EXITS := RouteMap.EXITS
const CROSSROADS := [625.0, 7025.0]
const HOME_NAME := "Collingwood Park"
const WORK_NAME := "Newstead"
# An office building, where the rider walks in to work.
const WORK_STYLE := 7
const TUNNEL_INNER := 1.9
const TUNNEL_OUTER := 14.3
const TUNNEL_HEIGHT := 6.2
const RIDGE_HEIGHT := 10.0
const RIDGE_CREST := 22.0
const RIDGE_FOOT := 72.0
# The city centre stands south-east of the Inner City Bypass.
const SKYLINE_AT := 5500.0
const SKYLINE_OFFSET := 420.0
const SKYLINE_VIEW_START := 4950.0
const ON_RAMP_START := 1100.0
const ON_RAMP_LENGTH := 500.0
const ON_RAMP_OFFSET := 7.5
const CAR_MODEL = preload("res://assets/models/car.glb")
const Models = preload("res://src/models.gd")
const Surfaces = preload("res://src/surfaces.gd")
const SIGNAL_CYCLE := 16.0
const SIGNAL_GREEN := 10.0
const HOME_DRIVEWAY_LENGTH := 20.0
const HOME_DRIVEWAY_START := -5.0
const HOME_DRIVEWAY_LEFT := -6.0
const SECTION_VIEW_DISTANCE := 700.0
const HOUSE_VIEW_DISTANCE := 350.0
const RESERVE_CELL := 2.0
const DRIVEWAY_OFFSET := 5.7
const SIGN_GREEN := Color(0.0, 0.36, 0.2)
const PATROL_END_MARGIN := 150.0
# The sharpest change of heading between neighbouring sections that still counts as open road.
const PATROL_MAX_BEND := 0.12
# How far a patrol keeps from the middle of an exit or on-ramp road.
const PATROL_LANE_CLEARANCE := 4.5
# Across the road from its centre: on the kerbside verge, or the motorway shoulder.
const PATROL_VERGE := 4.7
const PATROL_SHOULDER := 6.85

var points: Array[Vector3] = []
var headings: Array[float] = []
var limits: PackedInt32Array = []
var road_names: PackedStringArray = []
var sections: Array[Node3D] = []
var light_red: Array[MeshInstance3D] = []
var light_green: Array[MeshInstance3D] = []
var light_time := 0.0
var cross_cars: Array[Node3D] = []
var materials: Dictionary = {}
var meshes: Dictionary = {}
var visible_first := -1
var visible_last := -1
var house_first := -1
var house_last := -1
var house_plots: Array[bool] = []
var city_plots: Array[bool] = []
var skyline: MeshInstance3D
var available_left: Array[Node3D] = []
var available_right: Array[Node3D] = []
var industrial_random := RandomNumberGenerator.new()
var industrial_deck: Array[int] = []
var night := false
var light_pools: Array[MeshInstance3D] = []
var reserved: Dictionary = {}
# Route-space positions; the headless renderer does not keep instance transforms.
var tree_positions: Array[Vector3] = []
var verge_meshes: Dictionary = {}
var patrol_spot_cache: Dictionary = {}


func _init() -> void:
	industrial_random.seed = 481516
	var position := Vector3.ZERO
	points.append(position)
	for i in SEGMENTS:
		# Compass bearings run clockwise; rotations about Y run anticlockwise.
		var heading := -deg_to_rad(RouteMap.HEADINGS[i])
		headings.append(heading)
		position += Basis(Vector3.UP, heading) * Vector3(0, 0, -STEP)
		points.append(position)
		for road in RouteMap.ROADS:
			if i * STEP >= road.start:
				if road_names.size() <= i:
					road_names.append("")
					limits.append(0)
				road_names[i] = road.name
				limits[i] = road.limit


func build() -> void:
	for i in SEGMENTS:
		var start := i * STEP
		var section := Node3D.new()
		section.position = points[i]
		section.rotation.y = headings[i]
		add_child(section)
		sections.append(section)
		house_plots.append(false)
		city_plots.append(false)
		var highway := start >= LOCAL_END and start < HIGHWAY_END
		_build_section(section, start, highway)
	_build_scenery()
	_create_house_pool()
	skyline = _prop(self, Models.skyline_mesh(), road_position(SKYLINE_AT, SKYLINE_OFFSET) + Vector3(0, -0.6, 0))
	skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _index_at(distance: float) -> int:
	return clampi(floori(distance / STEP), 0, SEGMENTS - 1)


func road_name_at(distance: float) -> String:
	return road_names[_index_at(distance)]


func speed_limit_at(distance: float) -> int:
	return limits[_index_at(distance)]


func in_tunnel(distance: float) -> bool:
	return distance >= RouteMap.TUNNEL.x and distance < RouteMap.TUNNEL.y


func on_bridge(distance: float) -> bool:
	return distance >= RouteMap.BRIDGE.x and distance < RouteMap.BRIDGE.y


func point_at(distance: float) -> Vector3:
	var d := clampf(distance, 0.0, LENGTH)
	var index := mini(floori(d / STEP), SEGMENTS - 1)
	return points[index] + Basis(Vector3.UP, headings[index]) * Vector3(0, 0, -(d - index * STEP))


func heading_at(distance: float) -> float:
	return headings[mini(floori(clampf(distance, 0.0, LENGTH) / STEP), SEGMENTS - 1)]


func view_heading_at(distance: float) -> float:
	var d := clampf(distance, 0.0, LENGTH)
	var index := mini(floori(d / STEP), SEGMENTS - 1)
	var previous := maxi(index - 1, 0)
	return lerp_angle(headings[previous], headings[index], clampf((d - index * STEP) / STEP, 0.0, 1.0))


func carriage_offset(distance: float, is_returning: bool) -> float:
	var motorway_blend := minf(clampf((distance - 1100.0) / 200.0, 0.0, 1.0), clampf((6400.0 - distance) / 200.0, 0.0, 1.0))
	return lerpf(1.8, CARRIAGE_OFFSET, motorway_blend) * (1.0 if is_returning else -1.0)


func exit_lane_center(distance: float, is_returning: bool) -> Variant:
	for exit in EXITS:
		var center: Variant = _exit_center(exit.at, distance, is_returning)
		if center != null:
			return center
	return null


func _exit_center(exit_distance: float, distance: float, is_returning: bool) -> Variant:
	var travel: float = exit_distance + 100.0 - distance if is_returning else distance - (exit_distance - 50.0)
	if travel >= 0.0 and travel <= 500.0:
		return -4.0 - 12.0 * minf(clampf(travel / 150.0, 0.0, 1.0), clampf((500.0 - travel) / 150.0, 0.0, 1.0))
	return null


func on_ramp_center(distance: float, is_returning: bool) -> Variant:
	var travel := (LENGTH - distance if is_returning else distance) - ON_RAMP_START
	if travel < 0.0 or travel > ON_RAMP_LENGTH:
		return null
	var progress := travel / ON_RAMP_LENGTH
	return -LANE_WIDTH * smoothstep(0.0, 1.0, progress) - ON_RAMP_OFFSET * sin(PI * progress)


## Distances along a leg where a patrol car may wait: the middles of straight,
## open stretches, clear of junctions, ramps, exits, bridges, the tunnel and the
## ends of the leg.
func patrol_spots(is_returning: bool) -> Array[float]:
	if patrol_spot_cache.has(is_returning):
		return patrol_spot_cache[is_returning].duplicate()
	var spots: Array[float] = []
	for index in SEGMENTS:
		var start := index * STEP
		var middle := start + STEP / 2.0
		var travelled := LENGTH - middle if is_returning else middle
		if travelled < PATROL_END_MARGIN or travelled > LENGTH - PATROL_END_MARGIN:
			continue
		if _bend_at(index) > PATROL_MAX_BEND or _patrol_blocked(start, is_returning):
			continue
		spots.append(travelled)
	if is_returning:
		spots.reverse()
	patrol_spot_cache[is_returning] = spots
	return spots.duplicate()


func _patrol_blocked(start: float, is_returning: bool) -> bool:
	for turn in TURNS:
		if start > turn.start - 75.0 and start < turn.start + turn.length + 75.0:
			return true
	for crossroad in CROSSROADS:
		if absf(start - crossroad) < 75.0:
			return true
	if _near_exit_crossroad(start):
		return true
	var lateral := patrol_rider_lateral(start + STEP / 2.0, is_returning)
	for at: float in [start - STEP, start, start + STEP, start + 2.0 * STEP]:
		if in_tunnel(at) or on_bridge(at):
			return true
		# Exit and ramp roads fan out across much of the highway; only the ones
		# that pass the patrol's own spot beside the road matter.
		for lane: Variant in [exit_lane_center(at, is_returning), on_ramp_center(at, is_returning)]:
			if lane != null and absf(float(lane) - lateral) < PATROL_LANE_CLEARANCE:
				return true
	return false


## Where a patrol car waits beside the road, across the player's side of it.
func patrol_lateral(distance: float, is_returning: bool) -> float:
	var offset := absf(carriage_offset(distance, is_returning))
	var blend := clampf((offset - 1.8) / (CARRIAGE_OFFSET - 1.8), 0.0, 1.0)
	return (1.0 if is_returning else -1.0) * lerpf(PATROL_VERGE, CARRIAGE_OFFSET + PATROL_SHOULDER, blend)


## The same place measured across the rider's carriageway, like `player_x`:
## negative is to the rider's left, where the exits and on-ramps are.
func patrol_rider_lateral(distance: float, is_returning: bool) -> float:
	return (patrol_lateral(distance, is_returning) - carriage_offset(distance, is_returning)) * (-1.0 if is_returning else 1.0)


func road_position(distance: float, lateral: float) -> Vector3:
	return point_at(distance) + Basis(Vector3.UP, heading_at(distance)) * Vector3(lateral, 0, 0)


func signal_is_red() -> bool:
	return light_time >= SIGNAL_GREEN


func stop_at_red(previous_distance: float, next_distance: float, is_returning: bool) -> float:
	if not signal_is_red():
		return next_distance
	for turn in TURNS:
		if not turn.signal:
			continue
		var stop_line: float = turn.start + STEP / 2.0 + (8.0 if is_returning else -8.0)
		if (not is_returning and previous_distance <= stop_line and next_distance > stop_line) or (is_returning and previous_distance >= stop_line and next_distance < stop_line):
			return stop_line
	return next_distance


func update_view(distance: float, is_returning: bool, delta: float) -> void:
	var heading := view_heading_at(distance) + (PI if is_returning else 0.0)
	var origin := road_position(distance, carriage_offset(distance, is_returning))
	var rider := Transform3D(Basis(Vector3.UP, heading), origin)
	get_parent_node_3d().transform = rider.affine_inverse()
	Surfaces.set_route_transform(rider)
	_update_visibility(distance)
	light_time = fposmod(light_time + delta, SIGNAL_CYCLE)
	var green := not signal_is_red()
	for light in light_green:
		light.material_override = _material(Color(0.1, 0.95, 0.35) if green else Color(0.02, 0.12, 0.05), green)
	for light in light_red:
		light.material_override = _material(Color(0.12, 0.02, 0.02) if green else Color(1.0, 0.06, 0.04), not green)
	for car in cross_cars:
		car.visible = not green
		if not green:
			var direction: float = car.get_meta("direction")
			var progress := (light_time - SIGNAL_GREEN) / (SIGNAL_CYCLE - SIGNAL_GREEN)
			car.position.x = direction * lerpf(-28.0, 28.0, progress)


func _update_visibility(distance: float) -> void:
	var first := clampi(floori((distance - SECTION_VIEW_DISTANCE) / STEP) + 1, 0, sections.size())
	var last := clampi(ceili((distance + SECTION_VIEW_DISTANCE) / STEP) - 1, -1, sections.size() - 1)
	if first != visible_first or last != visible_last:
		if visible_first < 0:
			for section in sections:
				section.visible = false
		else:
			for i in range(visible_first, visible_last + 1):
				if i < first or i > last:
					sections[i].visible = false
		for i in range(first, last + 1):
			if visible_first < 0 or i < visible_first or i > visible_last:
				sections[i].visible = true
		visible_first = first
		visible_last = last
		skyline.visible = distance >= SKYLINE_VIEW_START
	var first_house := clampi(floori((distance - HOUSE_VIEW_DISTANCE) / STEP) + 1, 0, sections.size())
	var last_house := clampi(ceili((distance + HOUSE_VIEW_DISTANCE) / STEP) - 1, -1, sections.size() - 1)
	if first_house != house_first or last_house != house_last:
		if house_first >= 0:
			for i in range(house_first, house_last + 1):
				if i < first_house or i > last_house:
					_set_houses_visible(i, false)
		for i in range(first_house, last_house + 1):
			if house_first < 0 or i < house_first or i > house_last:
				_set_houses_visible(i, true)
		house_first = first_house
		house_last = last_house


func _set_houses_visible(index: int, is_visible: bool) -> void:
	if not house_plots[index]:
		return
	for side in [-1, 1]:
		var house_name := "HouseLeft" if side < 0 else "HouseRight"
		var available: Array[Node3D] = available_left if side < 0 else available_right
		if is_visible:
			if available.is_empty():
				push_error("No house available for section %d" % index)
				return
			var house: MeshInstance3D = available.pop_back()
			house.reparent(sections[index], false)
			house.name = house_name
			house.position = Vector3(side * 11.0, 0, -STEP / 2.0)
			house.rotation.y = PI if side > 0 else 0.0
			var style_index: int = (index * 3 + (0 if side < 0 else 7)) % Models.HOUSE_DESIGNS.size()
			house.mesh = Models.house_mesh(style_index)
			house.visible = true
		else:
			var house: Node3D = sections[index].get_node_or_null(house_name)
			if house == null:
				push_error("Missing house in section %d" % index)
				return
			house.visible = false
			house.reparent(self, false)
			available.append(house)


func _create_house_pool() -> void:
	var pool_size := ceili(HOUSE_VIEW_DISTANCE * 2.0 / STEP)
	for i in Models.HOUSE_DESIGNS.size():
		Models.house_mesh(i)
	for side in [-1, 1]:
		var available: Array[Node3D] = available_left if side < 0 else available_right
		for i in pool_size:
			var house := MeshInstance3D.new()
			house.visible = false
			add_child(house)
			available.append(house)


func guidance(distance: float, is_returning: bool) -> String:
	var next_distance := INF
	var destination := HOME_NAME if is_returning else WORK_NAME
	var instruction := ""
	for turn in TURNS:
		if distance >= turn.start and distance < turn.start + turn.length:
			var turn_left: bool = turn.angle > 0.0
			if is_returning:
				turn_left = not turn_left
			return "FOLLOW THE %s TURN - %s" % ["LEFT" if turn_left else "RIGHT", turn.to_home if is_returning else turn.to_work]
		var location: float = turn.start + (turn.length if is_returning else 0.0)
		var ahead := (distance - location) if is_returning else (location - distance)
		if ahead >= 0.0 and ahead < next_distance:
			next_distance = ahead
			var left: bool = turn.angle > 0.0
			if is_returning:
				left = not left
			instruction = "TURN %s in %d m - %s" % ["LEFT" if left else "RIGHT", roundi(ahead / 10.0) * 10, turn.to_home if is_returning else turn.to_work]
	if next_distance <= 350.0:
		return instruction
	var leg_distance := LENGTH - distance if is_returning else distance
	if leg_distance >= ON_RAMP_START and leg_distance <= ON_RAMP_START + ON_RAMP_LENGTH:
		return "ON RAMP - FOLLOW TO MERGE"
	if leg_distance >= ON_RAMP_START - 200.0 and leg_distance < ON_RAMP_START:
		return "HIGHWAY ON RAMP AHEAD"
	if distance > LOCAL_END and distance < HIGHWAY_END:
		for exit in EXITS:
			var entry: float = exit.at + 100.0 if is_returning else exit.at - 50.0
			var ahead: float = distance - entry if is_returning else entry - distance
			if ahead >= 0.0 and ahead <= 200.0:
				return "EXIT LEFT in %d m - steer left to leave" % (roundi(ahead / 10.0) * 10)
		return "%s to %s" % [road_name_at(distance), destination]
	return "Continue to " + destination


func _build_section(section: Node3D, start: float, highway: bool) -> void:
	var road := Surfaces.ground_material(Surfaces.Ground.ASPHALT, 0.0, 1.0 if highway else 0.0)
	var line := Surfaces.ground_material(Surfaces.Ground.MARKING)
	var grass := Surfaces.ground_material(Surfaces.Ground.GRASS)
	var transition := (start >= 1100.0 and start < 1300.0) or (start >= 6200.0 and start < 6400.0)
	var bridge := on_bridge(start)
	var tunnel := in_tunnel(start)
	if bridge:
		_bridge(section)
	else:
		_box(section, Vector3(0, -0.3, -STEP / 2.0), Vector3(100, 0.25, STEP + 0.5), grass)
	if tunnel:
		_tunnel(section, start)
	if is_zero_approx(start):
		_box(section, Vector3(0, -0.3, 4), Vector3(100, 0.25, 8), grass)
		_box(section, Vector3(-6, -0.12, -6), Vector3(6, 0.18, 28), Surfaces.ground_material(Surfaces.Ground.CONCRETE))
	if highway and not transition:
		for side in [-1, 1]:
			_box(section, Vector3(side * CARRIAGE_OFFSET, -0.1, -STEP / 2), Vector3(3.0 * LANE_WIDTH, 0.2, STEP + 1.0), road)
			_box(section, Vector3(side * CARRIAGE_OFFSET, -0.13, -STEP / 2), Vector3(3.0 * LANE_WIDTH + 2.4, 0.2, STEP + 1.0), Surfaces.ground_material(Surfaces.Ground.ASPHALT, 0.0, 0.0))
			for lane in [-1, 1]:
				_box(section, Vector3(side * CARRIAGE_OFFSET + lane * LANE_WIDTH / 2.0, 0.02, -STEP / 2), Vector3(0.12, 0.04, 12.0), line)
			for edge in [-1, 1]:
				_box(section, Vector3(side * CARRIAGE_OFFSET + edge * LANE_WIDTH * 1.5, 0.02, -STEP / 2), Vector3(0.14, 0.04, STEP), line)
	else:
		var width := CARRIAGE_OFFSET * 2.0 + 3.0 * LANE_WIDTH if transition else 7.2
		_box(section, Vector3(0, -0.1, -STEP / 2), Vector3(width, 0.2, STEP + 0.35), road if transition else Surfaces.ground_material(Surfaces.Ground.ASPHALT, LANE_WIDTH / 2.0))
		_box(section, Vector3(0, 0.02, -STEP / 2), Vector3(0.12, 0.04, 12), line)
		if not transition:
			for side in [-1, 1]:
				_box(section, Vector3(side * 3.55, 0.02, -STEP / 2), Vector3(0.1, 0.04, STEP), line)
			# Fill the outer edge where a bend opens a wedge between sections.
			var index := int(start / STEP)
			if index > 0 and absf(headings[index] - headings[index - 1]) > 0.05:
				_box(section, Vector3(0, -0.104, 0), Vector3(7.2, 0.2, 2.4), Surfaces.ground_material(Surfaces.Ground.ASPHALT, LANE_WIDTH / 2.0))
	var intersection := false
	for turn in TURNS:
		if is_equal_approx(start, turn.start):
			_intersection(section, bool(turn.signal), road, line)
			intersection = true
		if turn.length < 150.0 and start >= turn.start and start <= turn.start + turn.length:
			_box(section, Vector3(0, -0.1, 0), Vector3(11, 0.2, 11), road)
	if start in CROSSROADS:
		_intersection(section, false, road, line)
		intersection = true
	for exit in EXITS:
		if start >= exit.at - 400.0 and start < exit.at + 450.0:
			_exit(section, start, exit, road)
	if (start >= ON_RAMP_START and start < ON_RAMP_START + ON_RAMP_LENGTH) or (start >= LENGTH - ON_RAMP_START - ON_RAMP_LENGTH and start < LENGTH - ON_RAMP_START):
		_on_ramp(section, start, road, line)
	if highway and not transition and not bridge and not in_tunnel(start - STEP) and not in_tunnel(start + STEP) and int(start) % 100 == 0 and not _near_exit_crossroad(start):
		_industrial_buildings(section)
	if not highway and not transition and not intersection and _plot_is_clear(int(start / STEP)):
		if start >= HIGHWAY_END:
			city_plots[int(start / STEP)] = true
			_city_buildings(section, start)
		elif start < RouteMap.START_PARK.x or start >= RouteMap.START_PARK.y:
			house_plots[int(start / STEP)] = true


## Whether buildings on both sides would stay clear of the rest of the winding road.
func _plot_is_clear(index: int) -> bool:
	for side: int in [-1, 1]:
		var center := points[index] + Basis(Vector3.UP, headings[index]) * Vector3(side * 13.0, 0, -STEP / 2.0)
		for i in points.size():
			if (i < index or i > index + 1) and points[i].distance_to(center) < 13.5:
				return false
	return true


func _city_buildings(section: Node3D, start: float) -> void:
	var index := int(start / STEP)
	for side: int in [-1, 1]:
		if side > 0 and start >= RouteMap.END_PARK.x:
			continue
		var style := (index * 3 + (0 if side < 0 else 5)) % 8
		if index == SEGMENTS - 1:
			style = WORK_STYLE
			_box(section, Vector3(-9.9, -0.12, -15.0), Vector3(8.2, 0.18, 9.4), Surfaces.ground_material(Surfaces.Ground.CONCRETE))
		var building := _prop(section, Models.industrial_mesh(style) if style < 3 else Models.city_mesh(style), Vector3(side * 19.5, 0, -STEP / 2.0), side > 0)
		building.name = "CityLeft" if side < 0 else "CityRight"


func _bridge(section: Node3D) -> void:
	_box(section, Vector3(0, -0.6, -STEP / 2.0), Vector3(500, 0.25, STEP + 0.5), Surfaces.ground_material(Surfaces.Ground.WATER))
	_box(section, Vector3(0, -0.24, -STEP / 2.0), Vector3(33, 0.3, STEP + 1.0), Surfaces.ground_material(Surfaces.Ground.CONCRETE))
	for side: int in [-1, 1]:
		_prop(section, Models.parapet_mesh(STEP), Vector3(side * 16.2, 0, 0))


func _tunnel(section: Node3D, start: float) -> void:
	_prop(section, Models.tunnel_mesh(STEP, TUNNEL_INNER, TUNNEL_OUTER, TUNNEL_HEIGHT), Vector3.ZERO)
	var ridge := _prop(section, Models.ridge_mesh(STEP, RIDGE_CREST, RIDGE_FOOT, RIDGE_HEIGHT, -0.4), Vector3.ZERO)
	ridge.material_override = Surfaces.ground_material(Surfaces.Ground.GRASS)
	for side: int in [-1, 1]:
		for lamp: int in [-1, 1]:
			for along in [0.25, 0.75]:
				var strip := _box(section, Vector3(side * CARRIAGE_OFFSET + lamp * 2.7, TUNNEL_HEIGHT - 0.05, -STEP * along), Vector3(0.35, 0.1, 5.0), _material(Color(1.0, 0.93, 0.78), true))
				strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_light_pool(section, Vector3(side * CARRIAGE_OFFSET, 0.07, -STEP / 2.0), 22.0)
	for entrance: int in [0, 1]:
		if not is_equal_approx(start, RouteMap.TUNNEL.x if entrance == 0 else RouteMap.TUNNEL.y - STEP):
			continue
		var portal := _prop(section, Models.tunnel_portal_mesh(TUNNEL_INNER, TUNNEL_OUTER, TUNNEL_HEIGHT, RIDGE_HEIGHT + 0.8, RIDGE_FOOT), Vector3(0, 0, 0.6 if entrance == 0 else -STEP - 0.6), entrance == 1)
		_sign_text(portal, "LEGACY WAY", Vector3(-CARRIAGE_OFFSET, 8.4, 0.66), 190, Color.WHITE)


func _intersection(section: Node3D, has_signal: bool, road: Material, line: Material) -> void:
	_box(section, Vector3(0, -0.04, -STEP / 2), Vector3(65, 0.16, 8), Surfaces.ground_material(Surfaces.Ground.ASPHALT, 0.0, 0.0))
	for side in [-1, 1]:
		_box(section, Vector3(side * 5.1, 0.06, -STEP / 2), Vector3(0.3, 0.04, 7.2), line)
		if has_signal:
			_box(section, Vector3(side * 5.0, 2.5, -STEP / 2 - 4.5), Vector3(0.18, 5, 0.18), Color(0.27, 0.28, 0.27))
			_box(section, Vector3(side * 5.0, 4.5, -STEP / 2 - 4.5), Vector3(0.6, 1.5, 0.5), Color(0.08, 0.08, 0.08))
			for face in [-4.2, -4.8]:
				light_red.append(_lens(section, Vector3(side * 5.0, 4.85, -STEP / 2 + face)))
				light_green.append(_lens(section, Vector3(side * 5.0, 4.15, -STEP / 2 + face)))
			var car := Node3D.new()
			car.position = Vector3(0, 0, -STEP / 2 + side * 1.8)
			car.rotation.y = -side * PI / 2.0
			car.set_meta("direction", float(side))
			car.add_child(CAR_MODEL.instantiate())
			Models.paint_car(car, cross_cars.size() + 2)
			car.visible = false
			section.add_child(car)
			cross_cars.append(car)


func _exit(section: Node3D, start: float, exit: Dictionary, road: Material) -> void:
	var exit_distance: float = exit.at
	for side in [-1, 1]:
		var inbound: bool = side > 0
		var lane_start: Variant = _exit_center(exit_distance, start, inbound)
		var lane_end: Variant = _exit_center(exit_distance, start + STEP, inbound)
		if lane_start == null or lane_end == null:
			continue
		var x_start: float = side * (CARRIAGE_OFFSET - float(lane_start))
		var x_end: float = side * (CARRIAGE_OFFSET - float(lane_end))
		var ramp := _box(section, Vector3((x_start + x_end) / 2.0, -0.069, -STEP / 2), Vector3(4.0, 0.15, sqrt(STEP * STEP + pow(x_end - x_start, 2)) + 0.4), road)
		ramp.rotation.y = -atan2(x_end - x_start, STEP)
		ramp.set_meta("exit_distance", exit_distance)
		ramp.set_meta("inbound", inbound)
		var travel: float = exit_distance + 100.0 - (start + STEP / 2.0) if inbound else start + STEP / 2.0 - (exit_distance - 50.0)
		if travel >= 200.0 and travel < 225.0:
			_box(section, Vector3(side * 33.0, -0.04, -STEP / 2), Vector3(22, 0.15, 7.2), road)
		if (not inbound and is_equal_approx(start, exit_distance - 50.0)) or (inbound and is_equal_approx(start, exit_distance + 75.0)):
			_sign(section, "EXIT\n%s" % exit.to, Vector3(side * 19.0, 0, -STEP / 2), inbound)


func _on_ramp(section: Node3D, start: float, road: Material, line: Material) -> void:
	for side in [-1, 1]:
		var inbound: bool = side > 0
		var center_start: Variant = on_ramp_center(start, inbound)
		var center_end: Variant = on_ramp_center(start + STEP, inbound)
		if center_start == null or center_end == null:
			continue
		var x_start: float = carriage_offset(start, inbound) + float(center_start) * (-1.0 if inbound else 1.0)
		var x_end: float = carriage_offset(start + STEP, inbound) + float(center_end) * (-1.0 if inbound else 1.0)
		var angle := -atan2(x_end - x_start, STEP)
		var length := sqrt(STEP * STEP + pow(x_end - x_start, 2)) + 0.6
		var center := (x_start + x_end) / 2.0
		var ramp := _box(section, Vector3(center, -0.04, -STEP / 2), Vector3(4.0, 0.2, length), road)
		ramp.name = "OnRamp"
		ramp.rotation.y = angle
		for edge in [-1, 1]:
			var marking := _box(section, Vector3(center + edge * 1.95, 0.08, -STEP / 2), Vector3(0.12, 0.04, length), line)
			marking.rotation.y = angle
		if (not inbound and is_equal_approx(start, ON_RAMP_START)) or (inbound and is_equal_approx(start + STEP, LENGTH - ON_RAMP_START)):
			_sign(section, "MOTORWAY\n%s" % ("Ipswich" if inbound else "Brisbane"), Vector3(side * 16.5, 0, -STEP / 2), inbound)


func _near_exit_crossroad(start: float) -> bool:
	for exit in EXITS:
		if absf(start - (exit.at + 150.0)) < STEP or absf(start - (exit.at - 125.0)) < STEP:
			return true
	return false


func _next_industrial_style() -> int:
	if industrial_deck.is_empty():
		for i in Models.INDUSTRIAL_DESIGN_COUNT:
			industrial_deck.append(i)
		for i in range(industrial_deck.size() - 1, 0, -1):
			var j := industrial_random.randi_range(0, i)
			var previous := industrial_deck[i]
			industrial_deck[i] = industrial_deck[j]
			industrial_deck[j] = previous
	return industrial_deck.pop_back()


func _industrial_buildings(section: Node3D) -> void:
	for side in [-1, 1]:
		var building := MeshInstance3D.new()
		building.name = "IndustrialLeft" if side < 0 else "IndustrialRight"
		building.position = Vector3(side * 40.0, 0, -STEP / 2.0)
		building.rotation.y = PI if side > 0 else 0.0
		var style := _next_industrial_style()
		building.mesh = Models.industrial_mesh(style)
		building.set_meta("design_index", style)
		section.add_child(building)


func _material(color: Color, lit: bool = false) -> StandardMaterial3D:
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.6
		if lit:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 2.5
		materials[color] = mat
	return materials[color]


func _box(parent: Node3D, at: Vector3, size: Vector3, finish: Variant) -> MeshInstance3D:
	if not meshes.has(size):
		var mesh := BoxMesh.new()
		mesh.size = size
		meshes[size] = mesh
	var instance := MeshInstance3D.new()
	instance.mesh = meshes[size]
	instance.material_override = finish if finish is Material else _material(finish)
	# Flat paving would only shadow the ground directly beneath it.
	if size.y <= 0.3:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	parent.add_child(instance)
	return instance


func _prop(parent: Node3D, mesh: Mesh, at: Vector3, turned: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.rotation.y = PI if turned else 0.0
	parent.add_child(instance)
	return instance


func _lens(parent: Node3D, at: Vector3) -> MeshInstance3D:
	if not meshes.has("lens"):
		var mesh := SphereMesh.new()
		mesh.radius = 0.17
		mesh.height = 0.2
		mesh.radial_segments = 16
		mesh.rings = 8
		meshes["lens"] = mesh
	return _prop(parent, meshes["lens"], at)


func _sign(section: Node3D, text: String, at: Vector3, inbound: bool) -> void:
	var board := _prop(section, Models.sign_mesh(Vector2(4.2, 1.7), SIGN_GREEN), at, inbound)
	_sign_text(board, text, Vector3(0, Models.SIGN_HEIGHT, 0.06), 64, Color.WHITE)


func _speed_sign(section: Node3D, limit: int, at: Vector3, inbound: bool) -> void:
	var board := _prop(section, Models.speed_sign_mesh(), at, inbound)
	_sign_text(board, str(limit), Vector3(0, 2.3, 0.06), 42, Color(0.03, 0.03, 0.03))


func _sign_text(board: Node3D, text: String, at: Vector3, font_size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.0085
	label.modulate = color
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.position = at
	board.add_child(label)


func set_night(is_night: bool) -> void:
	night = is_night
	for light in light_pools:
		light.visible = night


## Adds visual-only roadside detail after every road is known, so that trees
## never grow through a road, building or another part of the winding route.
func _build_scenery() -> void:
	for i in SEGMENTS:
		_reserve_section(i)
	var random := RandomNumberGenerator.new()
	random.seed = 73421
	for i in SEGMENTS:
		var start := i * STEP
		if house_plots[i] or city_plots[i]:
			_build_verge(i)
		elif start >= LOCAL_END and start < HIGHWAY_END and not in_tunnel(start):
			_highway_lamps(i)
		_plant_trees(i, random)
	_build_signs()
	_build_parks()
	reserved.clear()


func _build_signs() -> void:
	_speed_sign(sections[6], limits[6], Vector3(-5.8, 0, -2.0), false)
	_speed_sign(sections[SEGMENTS - 7], limits[SEGMENTS - 7], Vector3(5.8, 0, -23.0), true)
	for i in range(1, SEGMENTS):
		if limits[i] != limits[i - 1]:
			_speed_sign(sections[i], limits[i], Vector3(_verge_offset(i, false), 0, -2.0), false)
			_speed_sign(sections[i - 1], limits[i - 1], Vector3(_verge_offset(i - 1, true), 0, -23.0), true)
	for place in RouteMap.PLACES:
		var index := _index_at(place.at)
		for inbound: bool in [false, true]:
			_sign(sections[index], place.name.replace(" ", "\n"), Vector3(_verge_offset(index, inbound) * (1.0 if index * STEP > ON_RAMP_START and index * STEP < LENGTH - ON_RAMP_START else 1.25), 0, -STEP / 2.0), inbound)


## Where a roadside sign stands clear of the lanes, ramps and exit roads.
func _verge_offset(index: int, inbound: bool) -> float:
	var start := index * STEP
	var side := 1.0 if inbound else -1.0
	if start < ON_RAMP_START or start >= LENGTH - ON_RAMP_START:
		return side * 5.8
	for at: float in [start, start + STEP]:
		if exit_lane_center(at, inbound) != null or on_ramp_center(at, inbound) != null:
			return side * 28.5
	return side * 16.0


func _build_parks() -> void:
	var start_park := sections[_index_at(RouteMap.START_PARK.x)]
	_sign(start_park, "O'Connell\nFamily Park", Vector3(9.5, 0, -6.0), false)
	_prop(start_park, Models.playground_mesh(), Vector3(16.0, -0.12, -STEP - 8.0))
	var end_park := sections[_index_at(RouteMap.END_PARK.x)]
	_sign(end_park, "Newstead\nPark", Vector3(9.5, 0, -6.0), false)
	# The Brisbane River beyond Newstead Park.
	for i in range(_index_at(RouteMap.END_PARK.x) - 4, SEGMENTS):
		_box(sections[i], Vector3(176.0, -0.6, -STEP / 2.0), Vector3(250, 0.25, STEP + 0.5), Surfaces.ground_material(Surfaces.Ground.WATER))


func _reserve_section(index: int) -> void:
	var start := index * STEP
	var highway := start >= ON_RAMP_START and start < LENGTH - ON_RAMP_START
	_reserve(index, Rect2(-27.0 if highway else -7.0, -STEP, 54.0 if highway else 14.0, STEP))
	if house_plots[index]:
		for side in [-1, 1]:
			_reserve(index, Rect2(-18.0 if side < 0 else 6.0, -STEP / 2.0 - 7.0, 12.0, 14.0))
	for side_name in ["CityLeft", "CityRight"]:
		if sections[index].has_node(side_name):
			_reserve(index, Rect2(-26.0 if side_name == "CityLeft" else 12.0, -STEP / 2.0 - 10.0, 14.0, 20.0))
	if on_bridge(start):
		_reserve(index, Rect2(-100.0, -STEP, 200.0, STEP))
	if start >= RouteMap.END_PARK.x - 100.0:
		_reserve(index, Rect2(50.0, -STEP, 60.0, STEP))
	if is_equal_approx(start, RouteMap.START_PARK.x) or is_equal_approx(start, RouteMap.START_PARK.x + STEP) or is_equal_approx(start, RouteMap.END_PARK.x):
		_reserve(index, Rect2(6.5, -STEP, 17.0, STEP))
	if sections[index].has_node("IndustrialLeft"):
		_reserve(index, Rect2(-50.0, -STEP / 2.0 - 11.0, 100.0, 22.0))
	for turn in TURNS:
		if is_equal_approx(start, turn.start):
			_reserve(index, Rect2(-34.0, -STEP / 2.0 - 6.0, 68.0, 12.0))
	if start in CROSSROADS or (highway and _near_exit_crossroad(start)):
		_reserve(index, Rect2(-46.0, -STEP, 92.0, STEP))


func _reserve(index: int, area: Rect2) -> void:
	var transform_2d := sections[index].transform
	var x := area.position.x
	while x <= area.end.x:
		var z := area.position.y
		while z <= area.end.y:
			var at := transform_2d * Vector3(x, 0, z)
			reserved[Vector2i(floori(at.x / RESERVE_CELL), floori(at.z / RESERVE_CELL))] = true
			z += 1.4
		x += 1.4


func _is_reserved(at: Vector3) -> bool:
	var cell := Vector2i(floori(at.x / RESERVE_CELL), floori(at.z / RESERVE_CELL))
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			if reserved.has(cell + Vector2i(x, z)):
				return true
	return false


## The largest change of heading between a section and its neighbours.
func _bend_at(index: int) -> float:
	var bend := 0.0
	for neighbour in [index - 1, index + 1]:
		if neighbour >= 0 and neighbour < SEGMENTS:
			bend = maxf(bend, absf(headings[neighbour] - headings[index]))
	return bend


func _build_verge(index: int) -> void:
	if _bend_at(index) > 0.3:
		return
	var section := sections[index]
	var verge := MeshInstance3D.new()
	verge.name = "Verge"
	verge.mesh = _verge_mesh(index > 0)
	verge.material_override = Surfaces.ground_material(Surfaces.Ground.CONCRETE)
	verge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	section.add_child(verge)
	if _bend_at(index) > 0.001:
		return
	for side in [-1, 1]:
		if index == 0 and side < 0:
			continue
		if house_plots[index]:
			_prop(section, Models.fence_mesh(STEP), Vector3(side * 18.0, 0, -STEP / 2.0), side > 0)
		if index > 0 and (index * 5 + side) % 4 == 0:
			var car := Node3D.new()
			car.name = "ParkedLeft" if side < 0 else "ParkedRight"
			car.position = Vector3(side * 9.0, -0.03, -STEP / 2.0 + side * DRIVEWAY_OFFSET)
			car.rotation.y = -side * PI / 2.0
			car.add_child(CAR_MODEL.instantiate())
			section.add_child(car)
			Models.paint_car(car, index)
	if index > 0:
		var has_lamp := index % 2 == 0
		_prop(section, Models.power_pole_mesh(has_lamp), Vector3(-5.75, 0, 0))
		var next := mini(index + 1, SEGMENTS - 1)
		if (house_plots[next] or city_plots[next]) and _bend_at(mini(index + 1, SEGMENTS - 1)) <= 0.001:
			var wires := _prop(section, Models.power_line_mesh(STEP), Vector3(-5.75, 0, 0))
			wires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Too thin for the low-resolution mirrors, which only draw layer 1.
			wires.layers = 2
		if has_lamp:
			_light_pool(section, Vector3(-2.6, 0.07, 0), 15.0)


## Kerbs, footpaths and driveways merged into one mesh for each layout.
func _verge_mesh(left_side: bool) -> ArrayMesh:
	if verge_meshes.has(left_side):
		return verge_meshes[left_side]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in ([-1, 1] if left_side else [1]):
		var drive := -STEP / 2.0 + side * DRIVEWAY_OFFSET
		_append_box(surface, Vector3(side * 4.85, -0.11, -STEP / 2.0), Vector3(1.1, 0.2, STEP + 0.3))
		_append_box(surface, Vector3(side * 8.2, -0.13, drive), Vector3(9.0, 0.2, 3.0))
		for span in [[-STEP - 0.15, drive - 1.5], [drive + 1.5, 0.15]]:
			_append_box(surface, Vector3(side * 3.73, -0.06, (span[0] + span[1]) / 2.0), Vector3(0.18, 0.26, span[1] - span[0]))
	verge_meshes[left_side] = surface.commit()
	return verge_meshes[left_side]


func _append_box(surface: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	surface.append_from(box, 0, Transform3D(Basis.IDENTITY, at))


func _highway_lamps(index: int) -> void:
	var start := index * STEP
	if index % 2 != 0:
		return
	for side in [-1, 1]:
		var inbound: bool = side > 0
		var clear := true
		for at: float in [start - STEP, start, start + STEP]:
			if exit_lane_center(at, inbound) != null or on_ramp_center(at, inbound) != null or on_ramp_center(at, not inbound) != null:
				clear = false
		if clear:
			_prop(sections[index], Models.highway_lamp_mesh(), Vector3(side * 15.6, 0, 0), inbound)
			_light_pool(sections[index], Vector3(side * 10.5, 0.07, 0), 24.0)


func _light_pool(section: Node3D, at: Vector3, size: float) -> void:
	if not meshes.has(size):
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(size, size)
		meshes[size] = mesh
	var light := _prop(section, meshes[size], at)
	light.material_override = Surfaces.light_pool_material()
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.visible = night
	light_pools.append(light)


func _plant_trees(index: int, random: RandomNumberGenerator) -> void:
	var highway := index * STEP >= ON_RAMP_START and index * STEP < LENGTH - ON_RAMP_START
	var planted: Dictionary = {}
	var main_variant := random.randi_range(0, 2)
	for side in [-1, 1]:
		for i in 9:
			# Trees thin out with distance from the road, with shrubs beneath.
			var near := 28.0 if highway else 20.0
			var at := Vector3(side * (near + pow(random.randf(), 1.6) * 62.0), -0.18, -random.randf() * STEP)
			var variant := main_variant if i % 3 != 2 else 4
			if i == 0 and not highway:
				at = Vector3(side * random.randf_range(8.5, 11.0), -0.18, -random.randf_range(0.5, 2.5))
				variant = 3
			elif i == 1 and not highway:
				at = Vector3(side * random.randf_range(7.5, 8.2), -0.18, -random.randf_range(22.0, 24.5))
				variant = 4
			if in_tunnel(index * STEP):
				at.y += RIDGE_HEIGHT * clampf((RIDGE_FOOT - absf(at.x)) / (RIDGE_FOOT - RIDGE_CREST), 0.0, 1.0)
			var size := random.randf_range(0.8, 1.35)
			var turn := random.randf() * TAU
			if _is_reserved(sections[index].transform * at):
				continue
			tree_positions.append(sections[index].transform * at)
			if not planted.has(variant):
				planted[variant] = []
			planted[variant].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at))
	for variant: int in planted:
		var transforms: Array = planted[variant]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = Models.tree_mesh(variant)
		multimesh.instance_count = transforms.size()
		for i in transforms.size():
			multimesh.set_instance_transform(i, transforms[i])
		if OS.has_feature("mobile"):
			multimesh.visible_instance_count = ceili(transforms.size() / 2.0)
		var trees := MultiMeshInstance3D.new()
		trees.name = "Trees%d" % variant
		trees.multimesh = multimesh
		sections[index].add_child(trees)
