extends Node3D

const SaveGame = preload("res://src/save_game.gd")
const Route = preload("res://src/route.gd")
const Models = preload("res://src/models.gd")
const Arrival = preload("res://src/arrival.gd")
const Surfaces = preload("res://src/surfaces.gd")
const Sounds = preload("res://src/sounds.gd")
const Police = preload("res://src/police.gd")
const Speedometer = preload("res://src/speedometer.gd")
const MOTORCYCLE_MODEL = preload("res://assets/models/motorcycle.glb")
const WRECK_BIKE_MODEL = preload("res://assets/models/wreck_bike.glb")
const FALLEN_RIDER_MODEL = preload("res://assets/models/fallen_rider.glb")
const CAR_MODEL = preload("res://assets/models/car.glb")
const ROUTE_LENGTH := 7500.0
const LOCAL_LENGTH := 1200.0
const LOCAL_HALF_LANE := 1.65
# The ambulance arrives, collects the rider and leaves within this time.
const CRASH_DURATION := 8.0
const AMBULANCE_ARRIVES := 1.0
const AMBULANCE_STOPS := 3.5
const AMBULANCE_LOADS := 4.5
const AMBULANCE_LEAVES := 6.0
const AMBULANCE_START_Z := 70.0
# Beside the wreck, towards the middle of the road.
const AMBULANCE_STOP_Z := -1.5
const AMBULANCE_OFFSET := 3.0
const AMBULANCE_FLASH_PERIOD := 0.5
const AMBULANCE_LATERAL_SPEED := 4.5
const AMBULANCE_TRAFFIC_CLEARANCE := 5.0
# Money, in dollars. Wages need a whole crash-free round trip.
const WAGE := 300
const CRASH_REPAIR_COST := 100
const POLICE_STOP_DURATION := 3.0
# How long a passing notice, such as an escape, stays on screen.
const NOTICE_DURATION := 4.0
# The bikes, in the order they are bought.
const BIKES := [
	{"name": "250 cc", "price": 0, "top_speed": 130.0, "acceleration": 40.0, "dial": 140.0},
	{"name": "600 cc", "price": 900, "top_speed": 170.0, "acceleration": 50.0, "dial": 180.0},
	{"name": "1 L", "price": 1800, "top_speed": 210.0, "acceleration": 60.0, "dial": 220.0}
]
# The paints to choose from at the start. The first, with a null colour, keeps the
# model's own red. SaveGame.BIKE_COLORS must match the length.
const BIKE_COLORS := [
	{"name": "Red", "color": null},
	{"name": "Blue", "color": Color(0.12, 0.28, 0.70)},
	{"name": "Yellow", "color": Color(0.88, 0.68, 0.06)},
	{"name": "Green", "color": Color(0.08, 0.42, 0.18)},
	{"name": "Orange", "color": Color(0.90, 0.36, 0.05)},
	{"name": "White", "color": Color(0.88, 0.89, 0.90)},
	{"name": "Black", "color": Color(0.05, 0.05, 0.06)},
	{"name": "Purple", "color": Color(0.38, 0.14, 0.58)}
]
const PAINT_PREVIEW_SIZE := Vector2i(200, 130)
const HIGHWAY_CHEAT := "highway"
# Avoids the letters of the riding keys, especially R, which restarts the commute.
const INVINCIBLE_CHEAT := "invincible"
# Just before the on-ramp, measured from the start of either leg.
const HIGHWAY_CHEAT_DISTANCE := 1050.0
# Directions towards the sun and moon in route space, where +X is east.
const SUN_DIRECTION := Vector3(0.72, 0.50, -0.52)
const MOON_DIRECTION := Vector3(-0.62, 0.60, -0.50)
# Gear changes for the starting bike; faster bikes shift at proportionally higher speeds.
const GEAR_UP_SPEEDS := [24.0, 48.0, 72.0, 96.0, 120.0]
const BASE_TOP_SPEED := 130.0
const GEAR_DOWNSHIFT_MARGIN := 5.0
const GEAR_SHIFT_DURATION := 0.24
# Speed lost while the clutch is in on each upshift. Below GEAR_DOWNSHIFT_MARGIN,
# so the bike never shifts straight back down.
const GEAR_SHIFT_SPEED_LOSS := 2.0
const HIGHWAY_SPEED_INCREASE := 24.0
const TRUCK_TOP_SPEED := 85.0
# How far above the speed limit other traffic will travel.
const TRAFFIC_LIMIT_MARGIN := 8.0
# Extra vehicles wait off-screen, at an infinite offset, until the highway needs them.
const HIGHWAY_VEHICLES := 72
const HIGHWAY_VEHICLES_MOBILE := 36
# The multi-lane part of the highway, measured from the start of either leg.
const HIGHWAY_TRAFFIC_START := 1350.0
const HIGHWAY_TRAFFIC_END := ROUTE_LENGTH - HIGHWAY_TRAFFIC_START
const TRAFFIC_AHEAD := 600.0
const TRAFFIC_BEHIND := -200.0
const TRAFFIC_HOLD_DISTANCE := 900.0
const JAM_CHANCE := 0.6
const VEHICLE_DETAIL_DISTANCE := 45.0
enum VehicleType { CAR, MOTORCYCLE, TRUCK }
const TRAFFIC_TYPES := [
	VehicleType.CAR, VehicleType.CAR, VehicleType.MOTORCYCLE, VehicleType.TRUCK,
	VehicleType.CAR, VehicleType.MOTORCYCLE, VehicleType.TRUCK, VehicleType.CAR,
	VehicleType.MOTORCYCLE, VehicleType.TRUCK, VehicleType.CAR, VehicleType.MOTORCYCLE,
	VehicleType.TRUCK, VehicleType.MOTORCYCLE
]
const TRAFFIC_COLLISION_LIMITS := [Vector2(1.5, 2.3), Vector2(1.0, 1.8), Vector2(1.65, 4.5)]
const TRAFFIC_HALF_LENGTHS := [2.2, 1.1, 3.6]

var distance := 0.0
var speed := 0.0
var player_x := 0.0
var returning := false
var finished := false
var crashes := 0
var money := 0
# The best bike owned, and the one being ridden; both index BIKES.
var bikes_owned := 0
var bike_tier := 0
# The paint chosen at the start, an index into BIKE_COLORS, used by every bike.
var bike_color := 0
var police: Node3D
var police_stop_remaining := 0.0
var siren_audio: AudioStreamPlayer
var cars: Array[Node3D] = []
var car_speeds: Array[float] = []
var car_offsets: Array[float] = []
var car_lane_offsets: Array[float] = []
var traffic_random := RandomNumberGenerator.new()
var traffic_time := 0.0
var traffic_filled := false
# Slow zones for the player's direction and for oncoming traffic. Each has a start,
# end and crawl speed, measured along that direction of travel; empty means clear.
var jams: Array[Dictionary] = [{}, {}]
var touch_inputs := {"accelerate": false, "brake": false, "left": false, "right": false}
var bike: Node3D
var wreck: Node3D
var fallen_rider: Node3D
var ambulance: Node3D
var ambulance_flash := 0.0
var ambulance_lateral := 0.0
var ambulance_lights: Array[StandardMaterial3D] = []
var crash_remaining := 0.0
# Plays as the rider walks into work or home, after the ride and before the next leg.
var arrival: Node3D
var arriving := false
var riding_displays: Array[Control] = []
var engine_audio: AudioStreamPlayer
var brake_audio: AudioStreamPlayer
var crash_audio: AudioStreamPlayer
var gear := 1
var gear_shift_remaining := 0.0
var gear_shift_pitch := 0.0
var sun: DirectionalLight3D
var headlight: SpotLight3D
var tunnel_light: OmniLight3D
var environment: WorldEnvironment
var hud: Label
var message: Label
# The notice that clears itself, and how long it has left.
var notice := ""
var notice_remaining := 0.0
var game_layer: CanvasLayer
var menu_layer: CanvasLayer
var menu_buttons: VBoxContainer
var help_panel: VBoxContainer
var typed_cheat := ""
var invincible := false
var playing := false
var has_game := false
var resume_button: Button
var restart_button: Button
var bikes_button: Button
var new_game_button: Button
var bike_panel: VBoxContainer
var bike_money: Label
var bike_labels: Array[Label] = []
var bike_buttons: Array[Button] = []
var paint_panel: VBoxContainer
var paint_buttons: Array[Button] = []
var paint_previews: Array[SubViewport] = []
# The paint highlighted in the paint panel, before the game starts with it.
var paint_choice := 0
var load_button: Button
var menu_status: Label
var save_game = SaveGame.new()
var save_timer := 0.0
var world: Node3D
var route: Node3D
var speedometer: Control
var navigation: Label
var mirror_views: Array[SubViewport] = []
var mirror_cameras: Array[Camera3D] = []
var mirror_timer := 0.0
var main_camera: Camera3D


func _ready() -> void:
	save_game.background_save_finished.connect(_show_save_result)
	_create_world()
	_create_interface()
	_create_audio()
	_update_lighting()
	_reset_traffic()


func _process(_delta: float) -> void:
	save_game.poll()


func _exit_tree() -> void:
	save_game.finish()


func _physics_process(delta: float) -> void:
	if not playing:
		return
	if Input.is_key_pressed(KEY_R):
		restart()
	_update_notice(delta)
	if crash_remaining > 0.0:
		crash_remaining = maxf(0.0, crash_remaining - delta)
		if is_zero_approx(crash_remaining):
			_finish_crash()
		else:
			_update_ambulance(delta)
		return
	if police_stop_remaining > 0.0:
		police_stop_remaining = maxf(0.0, police_stop_remaining - delta)
		police.update(delta, distance, 0.0, player_x)
		if is_zero_approx(police_stop_remaining):
			_finish_police_stop()
		return
	if arriving:
		arrival.advance(delta)
		_update_chunks(delta)
		if arrival.is_done():
			_finish_arrival()
		return
	if finished:
		return

	var accelerating: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch_inputs["accelerate"]
	var braking: bool = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch_inputs["brake"]
	var steering := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or touch_inputs["right"]) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or touch_inputs["left"])
	if accelerating:
		speed = move_toward(speed, top_speed(), BIKES[bike_tier].acceleration * delta)
	else:
		speed = move_toward(speed, 0.0, 7.0 * delta)
	if braking:
		speed = move_toward(speed, 0.0, 48.0 * delta)
	var old_ramp: Variant = route.on_ramp_center(_route_position(), returning)
	var on_ramp := old_ramp != null and absf(player_x - float(old_ramp)) <= 1.65
	var old_exit: Variant = route.exit_lane_center(_route_position(), returning)
	var on_exit := old_exit != null and player_x < -5.0
	var at_driveway := not returning and distance <= Route.HOME_DRIVEWAY_LENGTH
	var steer_factor := minf(speed / 25.0, 1.0)
	if at_driveway and distance >= Route.HOME_DRIVEWAY_LENGTH and player_x < -LOCAL_HALF_LANE and accelerating:
		steer_factor = maxf(steer_factor, 0.6)
	var movement := steering * 5.5 * delta * steer_factor
	var next_distance := distance + speed / 3.6 * delta
	if at_driveway and player_x + movement < -LOCAL_HALF_LANE and next_distance > Route.HOME_DRIVEWAY_LENGTH:
		distance = Route.HOME_DRIVEWAY_LENGTH
		speed = 0.0
	else:
		distance = next_distance
	if distance >= ROUTE_LENGTH:
		_start_arrival()
		return
	_update_gear()
	_update_riding_audio(braking, delta)
	var new_ramp: Variant = route.on_ramp_center(_route_position(), returning)
	var new_exit: Variant = route.exit_lane_center(_route_position(), returning)
	var entering_ramp := old_ramp == null and new_ramp != null and absf(player_x - float(new_ramp)) <= 1.65
	if (on_ramp or entering_ramp) and new_ramp != null:
		var old_center := float(old_ramp) if old_ramp != null else 0.0
		player_x = clampf(player_x + float(new_ramp) - old_center + movement, float(new_ramp) - 1.65, float(new_ramp) + 1.65)
	elif on_exit and new_exit != null:
		player_x = clampf(player_x + float(new_exit) - float(old_exit) + movement, float(new_exit) - 1.5, float(new_exit) + 1.5)
	elif new_exit != null and player_x + movement < -5.0 and absf(player_x + movement - float(new_exit)) <= 2.0:
		player_x = clampf(player_x + movement, float(new_exit) - 1.5, float(new_exit) + 1.5)
	else:
		var road_offset: float = absf(route.carriage_offset(_route_position(), returning))
		var blend := clampf((road_offset - 1.8) / (Route.CARRIAGE_OFFSET - 1.8), 0.0, 1.0)
		var lateral_limit := lerpf(LOCAL_HALF_LANE, 5.0, blend)
		var opposite_limit: float = 2.0 * absf(route.carriage_offset(_route_position(), returning)) + lateral_limit
		var left_limit := Route.HOME_DRIVEWAY_LEFT if at_driveway else -lateral_limit
		if route.in_tunnel(_route_position()):
			# A wall divides the tunnel, so stay in whichever tube was entered.
			if player_x > road_offset:
				left_limit = 2.0 * road_offset - lateral_limit
			else:
				opposite_limit = lateral_limit
		player_x = clampf(player_x + movement, left_limit, opposite_limit)
	bike.position.x = player_x
	bike.rotation.z = -steering * 0.2
	main_camera.position.x = player_x
	_update_chunks(delta)
	if not finished:
		_update_traffic(delta)
		if crash_remaining > 0.0:
			return
		_update_cross_traffic()
		if crash_remaining > 0.0:
			return
	police.update(delta, distance, speed, player_x)
	_update_hud()
	for i in mirror_cameras.size():
		mirror_cameras[i].position.x = player_x + (-0.5 if i == 0 else 0.5)
	mirror_timer += delta
	if mirror_timer >= 1.0 / 30.0:
		mirror_timer = fposmod(mirror_timer, 1.0 / 30.0)
		for mirror in mirror_views:
			mirror.render_target_update_mode = SubViewport.UPDATE_ONCE
	save_timer += delta
	if save_timer >= 10.0:
		save_timer = 0.0
		_save_in_background()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if playing:
			_show_menu()
		elif help_panel.visible:
			_show_help(false)
		get_viewport().set_input_as_handled()
	elif playing and arriving and (event.is_action_pressed("ui_accept") or (event is InputEventScreenTouch and event.pressed)):
		_finish_arrival()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.unicode > 0:
		typed_cheat = (typed_cheat + char(event.unicode).to_lower()).right(INVINCIBLE_CHEAT.length())
		if typed_cheat.ends_with(HIGHWAY_CHEAT):
			typed_cheat = ""
			_skip_to_highway()
		elif typed_cheat.ends_with(INVINCIBLE_CHEAT):
			typed_cheat = ""
			_toggle_invincible()


## Lasts until the code is typed again or the game is closed; it is never saved.
func _toggle_invincible() -> void:
	if not playing or arriving or finished or crash_remaining > 0.0 or police_stop_remaining > 0.0:
		return
	invincible = not invincible
	_update_hud()


func _skip_to_highway() -> void:
	if not playing or arriving or finished or crash_remaining > 0.0 or police_stop_remaining > 0.0:
		return
	distance = HIGHWAY_CHEAT_DISTANCE
	player_x = 0.0
	bike.position.x = player_x
	main_camera.position.x = player_x
	_reset_traffic()
	_update_chunks()
	_update_hud()


## Starts again from nothing, with no money and only the first bike, in the
## chosen paint.
func _new_game(color: int = 0) -> void:
	# Everything is wiped, so an unfinished chase is simply dropped.
	police.end_chase()
	money = 0
	bikes_owned = 0
	bike_tier = 0
	bike_color = clampi(color, 0, BIKE_COLORS.size() - 1)
	_apply_bike()
	_restart_commute()


## Starts a new commute, keeping the money and bikes already earned.
func _restart_commute() -> void:
	restart()
	has_game = true
	_resume_game()
	_save_in_background()


func _resume_game() -> void:
	playing = true
	menu_layer.hide()
	game_layer.show()
	mirror_timer = 0.0
	for mirror in mirror_views:
		mirror.render_target_update_mode = SubViewport.UPDATE_ONCE
	_sync_gear()
	_update_riding_audio(false)
	_update_siren()


func _show_menu() -> void:
	if has_game:
		_save_progress()
	playing = false
	engine_audio.stop()
	brake_audio.stop()
	crash_audio.stop()
	siren_audio.stop()
	gear_shift_remaining = 0.0
	for mirror in mirror_views:
		mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for action in touch_inputs:
		touch_inputs[action] = false
	game_layer.hide()
	menu_layer.show()
	resume_button.visible = has_game
	restart_button.visible = has_game
	restart_button.text = "Next day" if finished else "Restart commute"
	# Buying saves the whole game, which only makes sense once there is one to save.
	bikes_button.disabled = not has_game
	load_button.disabled = not save_game.exists()
	_show_help(false)


func _show_help(show_help: bool) -> void:
	menu_buttons.visible = not show_help
	help_panel.visible = show_help
	bike_panel.visible = false
	paint_panel.visible = false


## Shows the paint choice that comes before a new game starts.
func _show_paint(show_paint: bool) -> void:
	menu_buttons.visible = not show_paint
	help_panel.visible = false
	bike_panel.visible = false
	paint_panel.visible = show_paint
	if show_paint:
		_create_paint_previews()
		_select_paint(paint_choice)


func _select_paint(index: int) -> void:
	paint_choice = index
	for i in paint_buttons.size():
		paint_buttons[i].set_pressed_no_signal(i == index)


func _show_bikes(show_bikes: bool) -> void:
	menu_buttons.visible = not show_bikes
	help_panel.visible = false
	paint_panel.visible = false
	bike_panel.visible = show_bikes
	if show_bikes:
		_refresh_bike_panel()


func _refresh_bike_panel() -> void:
	bike_money.text = "Money: $%d" % money
	for tier in BIKES.size():
		var data: Dictionary = BIKES[tier]
		bike_labels[tier].text = "%s  |  %d km/h" % [data.name, int(data.top_speed)]
		var button := bike_buttons[tier]
		if tier == bike_tier:
			button.text = "Riding"
			button.disabled = true
		elif tier <= bikes_owned:
			button.text = "Ride"
			button.disabled = false
		elif tier == bikes_owned + 1:
			button.text = "Buy $%d" % data.price
			button.disabled = money < data.price
		else:
			button.text = "Locked"
			button.disabled = true
		# Changing bikes mid-chase would be a way to escape.
		button.disabled = button.disabled or police.chasing


## Buys the next bike up and rides it. Returns false, and keeps the money, if it
## cannot be bought or the purchase cannot be saved.
func _buy_bike(tier: int) -> bool:
	if police.chasing or tier != bikes_owned + 1 or tier >= BIKES.size() or money < BIKES[tier].price:
		return false
	var previous := [money, bikes_owned, bike_tier]
	money -= BIKES[tier].price
	bikes_owned = tier
	bike_tier = tier
	if not _save_progress():
		money = previous[0]
		bikes_owned = previous[1]
		bike_tier = previous[2]
		_refresh_bike_panel()
		return false
	_apply_bike()
	_refresh_bike_panel()
	return true


## Rides a bike that is already owned.
func _ride_bike(tier: int) -> bool:
	if police.chasing or tier < 0 or tier > bikes_owned:
		return false
	var previous := bike_tier
	bike_tier = tier
	if not _save_progress():
		bike_tier = previous
		_refresh_bike_panel()
		return false
	_apply_bike()
	_refresh_bike_panel()
	return true


func _on_bike_button(tier: int) -> void:
	if tier <= bikes_owned:
		_ride_bike(tier)
	else:
		_buy_bike(tier)


func _progress() -> Dictionary:
	var data := {"money": money, "bikes_owned": bikes_owned, "bike": bike_tier, "color": bike_color}
	if arriving:
		# The leg is already complete, whether or not the scene is watched.
		data.merge({"distance": 0.0, "speed": 0.0, "player_x": 0.0, "returning": true, "finished": returning, "crashes": crashes})
		return data
	var crashed := crash_remaining > 0.0
	data.merge({
		"distance": 0.0 if crashed else distance,
		"speed": 0.0 if crashed else speed,
		"player_x": (0.0 if returning else Route.HOME_DRIVEWAY_START) if crashed else player_x,
		"returning": returning, "finished": finished, "crashes": crashes
	})
	return data


## Saves at once, for when the ride is paused.
func _save_progress() -> bool:
	var saved: bool = save_game.save(_progress())
	_show_save_result("" if saved else save_game.error)
	return saved


## Saves during the ride, where waiting for the disk would cause a stutter.
func _save_in_background() -> void:
	if not save_game.save_in_background(_progress()):
		_show_save_result(save_game.error)


func _show_save_result(error_text: String) -> void:
	if not error_text.is_empty():
		error_text = "Save failed: " + error_text
		push_error(error_text)
		message.text = error_text
		menu_status.text = error_text
		return
	if message.text.begins_with("Save failed: "):
		message.text = "Progress saved."
	menu_status.text = ""


func _load_game() -> void:
	var data: Dictionary = save_game.load_game()
	if not save_game.error.is_empty():
		menu_status.text = "Load failed: " + save_game.error
		push_error(menu_status.text)
		return
	distance = float(data.distance)
	speed = float(data.speed)
	player_x = float(data.player_x)
	returning = data.returning
	finished = data.finished
	crashes = int(data.crashes)
	money = int(data.money)
	bikes_owned = int(data.bikes_owned)
	bike_tier = int(data.bike)
	bike_color = int(data.color)
	police_stop_remaining = 0.0
	_apply_bike()
	_clear_crash()
	_end_arrival()
	bike.position.x = player_x
	main_camera.position.x = player_x
	bike.rotation.z = 0.0
	_update_lighting()
	_reset_traffic()
	_update_chunks()
	_update_hud()
	message.text = "Home! Commute complete.\nPress R to ride again." if finished else "Game loaded."
	if finished:
		_show_home()
	has_game = true
	_resume_game()


func section_at(route_distance: float) -> String:
	if route_distance < LOCAL_LENGTH:
		return "Local roads"
	if route_distance >= ROUTE_LENGTH - LOCAL_LENGTH:
		return "Commercial area"
	return "Highway"


func speed_limit_at(route_distance: float) -> int:
	return route.speed_limit_at(route_distance)


func _route_position() -> float:
	if finished:
		return 0.0
	return ROUTE_LENGTH - distance if returning else distance


## Cuts from the ride to the rider walking into the building.
func _start_arrival() -> void:
	distance = ROUTE_LENGTH
	speed = 0.0
	arriving = true
	for action in touch_inputs:
		touch_inputs[action] = false
	engine_audio.stop()
	brake_audio.stop()
	_sync_gear()
	var report := ""
	if police.chasing:
		# Reaching the destination does not end a pursuit; the police wait at the door.
		var evasion_fine: int = police.fine * 2
		police.end_chase()
		report += "Police caught up with you. Fined $%d.\n" % _charge(evasion_fine)
	if returning and crashes == 0:
		money = mini(money + WAGE, SaveGame.MAX_MONEY)
		report += "Paid $%d for a crash-free commute.\n" % WAGE
	_update_siren()
	message.text = report + "%s\n%s to skip" % ["Home at last." if returning else "You made it to work.", "Tap" if OS.has_feature("mobile") else "Press Space"]
	_show_arrival_scene()
	_update_hud()
	_save_in_background()


func _finish_arrival() -> void:
	_end_arrival()
	_complete_leg()


func _show_arrival_scene() -> void:
	police.hide()
	bike.hide()
	for car in cars:
		car.hide()
	for display in riding_displays:
		display.hide()
	navigation.hide()
	_update_chunks()
	arrival.begin(route.sections[0 if returning else Route.SEGMENTS - 1].transform, returning, returning)
	arrival.camera.make_current()


## The finished commute rests on the parked bike outside the house.
func _show_home() -> void:
	_show_arrival_scene()
	arrival.advance(INF)


func _end_arrival() -> void:
	arriving = false
	arrival.hide()
	main_camera.make_current()
	police.show()
	bike.show()
	for display in riding_displays:
		display.show()
	navigation.show()


func _complete_leg() -> void:
	distance = 0.0
	speed = 0.0
	_sync_gear()
	player_x = 0.0
	bike.position.x = 0.0
	main_camera.position.x = 0.0
	if returning:
		finished = true
		message.text = "Home! Commute complete.\nPress R to ride again."
		_update_riding_audio(false)
		_show_home()
	else:
		returning = true
		message.text = "Work reached. Ride home at night!"
		_update_lighting()
		_reset_traffic()
	_update_chunks()
	_update_hud()
	_save_in_background()


func restart() -> void:
	# Restarting cannot shake off a pursuit: it costs the same as being caught evading.
	var evasion_fine := 0
	var fined: bool = police.chasing
	if fined:
		evasion_fine = _charge(police.fine * 2)
		police.end_chase()
	_clear_crash()
	_end_arrival()
	police_stop_remaining = 0.0
	distance = 0.0
	speed = 0.0
	_sync_gear()
	player_x = Route.HOME_DRIVEWAY_START
	returning = false
	finished = false
	crashes = 0
	bike.position.x = player_x
	main_camera.position.x = player_x
	message.text = "Fined $%d for evading the police." % evasion_fine if fined else ""
	notice_remaining = 0.0
	_update_lighting()
	_reset_traffic()
	_update_chunks()
	_update_hud()
	_update_riding_audio(false)
	_update_siren()
	if fined:
		_save_in_background()


func _crash() -> void:
	if crash_remaining > 0.0:
		return
	crashes += 1
	var repair := _charge(CRASH_REPAIR_COST)
	police.end_chase()
	speed = 0.0
	crash_remaining = CRASH_DURATION
	ambulance_flash = 0.0
	ambulance.hide()
	fallen_rider.show()
	bike.hide()
	wreck.position = Vector3(player_x, 0.0, 0.0)
	ambulance_lateral = player_x
	wreck.show()
	for action in touch_inputs:
		touch_inputs[action] = false
	engine_audio.stop()
	brake_audio.stop()
	_sync_gear()
	crash_audio.play()
	_update_siren()
	message.text = "Crash! Repairs cost $%d.\nThe ride will restart shortly." % repair
	_update_hud()
	_save_in_background()


func _ambulance_traffic_clear(lateral: float, z: float) -> bool:
	for i in cars.size():
		if is_inf(car_offsets[i]) or absf(car_offsets[i] - z) > AMBULANCE_TRAFFIC_CLEARANCE:
			continue
		var oncoming := _is_oncoming(i)
		var travel := distance + car_offsets[i]
		var car_route_distance := ROUTE_LENGTH - travel if returning else travel
		var car_returning := not returning if oncoming else returning
		var car_lateral := _vehicle_lateral(i, car_route_distance, car_returning)
		var half_width: float = TRAFFIC_COLLISION_LIMITS[_vehicle_type(i)].x + 1.2
		if absf(car_lateral - lateral) < half_width:
			return false
	return true


func _ambulance_target_lateral(z: float) -> float:
	var desired := wreck.position.x + AMBULANCE_OFFSET
	var candidates: Array[float] = [
		desired,
		desired - 3.6,
		desired + 3.6,
		wreck.position.x,
		desired - 7.2,
		desired + 7.2
	]
	for lateral in candidates:
		if _ambulance_traffic_clear(lateral, z):
			return lateral
	return desired


## Brings an ambulance in from behind, stops it beside the wreck, takes the rider
## away and drives off, following the time since the crash.
func _update_ambulance(delta: float) -> void:
	var elapsed := CRASH_DURATION - crash_remaining
	ambulance_flash += delta
	var z: float
	if elapsed < AMBULANCE_ARRIVES:
		ambulance.hide()
		_update_siren()
		return
	elif elapsed < AMBULANCE_STOPS:
		# Slows to a halt: fast at first, then gently.
		var u := (elapsed - AMBULANCE_ARRIVES) / (AMBULANCE_STOPS - AMBULANCE_ARRIVES)
		z = lerpf(AMBULANCE_START_Z, AMBULANCE_STOP_Z, 1.0 - (1.0 - u) * (1.0 - u))
	elif elapsed < AMBULANCE_LEAVES:
		z = AMBULANCE_STOP_Z
	else:
		var u := (elapsed - AMBULANCE_LEAVES) / (CRASH_DURATION - AMBULANCE_LEAVES)
		z = AMBULANCE_STOP_Z - 90.0 * u * u
	if elapsed >= AMBULANCE_LOADS and fallen_rider.visible:
		fallen_rider.hide()
		if not message.text.begins_with("Save failed: "):
			message.text = message.text.replace("The ride will restart shortly.", "The ambulance has taken the rider away.")
	# Stay in a road lane and move aside if a nearby vehicle blocks the desired lane.
	var target_lateral := _ambulance_target_lateral(z)
	ambulance_lateral = move_toward(ambulance_lateral, target_lateral, AMBULANCE_LATERAL_SPEED * delta)
	ambulance.position = Vector3(ambulance_lateral, 0.0, z)
	ambulance.rotation.y = route.heading_at(_route_position()) + (PI if returning else 0.0)
	ambulance.show()
	var blue_phase := fposmod(ambulance_flash, AMBULANCE_FLASH_PERIOD) < AMBULANCE_FLASH_PERIOD / 2.0
	ambulance_lights[0].emission_energy_multiplier = 0.0 if blue_phase else 3.0
	ambulance_lights[1].emission_energy_multiplier = 3.0 if blue_phase else 0.0
	_update_siren()


func _finish_crash() -> void:
	_clear_crash()
	distance = 0.0
	speed = 0.0
	player_x = 0.0 if returning else Route.HOME_DRIVEWAY_START
	bike.position.x = player_x
	main_camera.position.x = player_x
	bike.rotation.z = 0.0
	if not message.text.begins_with("Save failed: "):
		message.text = "Crash! This leg has restarted."
	_reset_traffic()
	_update_chunks()
	_update_hud()
	_update_riding_audio(false)


## Takes up to `amount` from the player's money, which never goes below zero.
## Returns what was actually taken.
func _charge(amount: int) -> int:
	var taken := mini(amount, money)
	money -= taken
	return taken


## The speed the selected bike can reach, in km/h.
func top_speed() -> float:
	return BIKES[bike_tier].top_speed


## Paints the bikes in the selected colour and sets the speedometer to match.
func _apply_bike() -> void:
	var color: Variant = BIKE_COLORS[bike_color].color
	Models.paint_vehicle(bike, Models.BIKE_PAINT, color)
	Models.paint_vehicle(wreck, Models.BIKE_PAINT, color)
	arrival.paint_bike(color)
	speedometer.max_speed = BIKES[bike_tier].dial
	speed = minf(speed, top_speed())
	_update_hud()


func _on_chase_started(fine: int) -> void:
	message.text = "Police! Pull over to pay a $%d fine, or try to lose them." % fine
	_update_siren()


func _on_police_escaped() -> void:
	_show_notice("You lost the police.")
	_update_siren()


## Shows `text` for a few seconds, unless something else replaces it first.
func _show_notice(text: String) -> void:
	message.text = text
	notice = text
	notice_remaining = NOTICE_DURATION


func _update_notice(delta: float) -> void:
	if notice_remaining <= 0.0:
		return
	notice_remaining = maxf(0.0, notice_remaining - delta)
	if is_zero_approx(notice_remaining) and message.text == notice:
		message.text = ""


## The police have stopped the rider: the fine is paid and the ride waits a moment.
func _on_police_caught(fine: int, evaded: bool) -> void:
	var charged := _charge(fine)
	speed = 0.0
	police_stop_remaining = POLICE_STOP_DURATION
	for action in touch_inputs:
		touch_inputs[action] = false
	_sync_gear()
	_update_riding_audio(false)
	_update_siren()
	var owed := "" if charged == fine else " (all you had)"
	message.text = ("Caught evading the police. Fined $%d%s." if evaded else "Pulled over by the police. Fined $%d%s.") % [charged, owed]
	_update_hud()
	_save_in_background()


func _finish_police_stop() -> void:
	police.dismiss()
	if not message.text.begins_with("Save failed: "):
		message.text = ""
	_update_riding_audio(false)
	_update_siren()


## The siren sounds while the police are chasing a rider who can hear it, and
## while an ambulance is at the crash.
func _update_siren() -> void:
	var chased: bool = police.chasing and crash_remaining <= 0.0 and not arriving and police_stop_remaining <= 0.0
	var wanted: bool = playing and (chased or (crash_remaining > 0.0 and ambulance.visible))
	if wanted and not siren_audio.playing:
		siren_audio.play()
	elif not wanted:
		siren_audio.stop()


func _clear_crash() -> void:
	crash_remaining = 0.0
	ambulance.hide()
	fallen_rider.show()
	wreck.hide()
	bike.show()
	crash_audio.stop()


func _is_oncoming(index: int) -> bool:
	return index % 4 == 3


func _vehicle_type(index: int) -> int:
	return TRAFFIC_TYPES[index % TRAFFIC_TYPES.size()]


## 0 on two-way streets, rising to 1 where the highway has three full lanes.
func _highway_blend(route_distance: float) -> float:
	return clampf((absf(route.carriage_offset(route_distance, false)) - 1.8) / (Route.CARRIAGE_OFFSET - 1.8), 0.0, 1.0)


## How congested the road is, from 0 to 1, easing in and out of a slow zone.
func _jam_amount(route_distance: float, car_returning: bool) -> float:
	var jam: Dictionary = jams[0 if car_returning == returning else 1]
	if jam.is_empty():
		return 0.0
	var travel := ROUTE_LENGTH - route_distance if car_returning else route_distance
	return smoothstep(jam.start - 180.0, jam.start, travel) * (1.0 - smoothstep(jam.end, jam.end + 150.0, travel))


func _traffic_speed(index: int, route_distance: float, car_returning: bool) -> float:
	var cruising := car_speeds[index] + HIGHWAY_SPEED_INCREASE * _highway_blend(route_distance)
	if _vehicle_type(index) == VehicleType.TRUCK:
		cruising = minf(cruising, TRUCK_TOP_SPEED)
	cruising = minf(cruising, route.speed_limit_at(route_distance) + TRAFFIC_LIMIT_MARGIN)
	var congestion := _jam_amount(route_distance, car_returning)
	if congestion <= 0.0:
		return cruising
	# Waves of braking make the queue bunch up and stretch out.
	var crawl: float = jams[0 if car_returning == returning else 1].speed
	crawl *= 1.0 + 0.6 * sin(traffic_time * 0.6 + route_distance / 45.0)
	return lerpf(cruising, crawl, congestion)


func _roll_jams() -> void:
	for i in jams.size():
		jams[i] = {}
		if traffic_random.randf() < JAM_CHANCE:
			var start := traffic_random.randf_range(1900.0, 4700.0)
			jams[i] = {"start": start, "end": start + traffic_random.randf_range(500.0, 900.0), "speed": traffic_random.randf_range(7.0, 14.0)}


## Offsets of the furthest (or nearest) vehicle sharing a lane and direction.
func _lane_extent(index: int, furthest: bool) -> float:
	var extent := -INF if furthest else INF
	for i in cars.size():
		if i != index and i % 3 == index % 3 and _is_oncoming(i) == _is_oncoming(index) and not is_inf(car_offsets[i]):
			extent = maxf(extent, car_offsets[i]) if furthest else minf(extent, car_offsets[i])
	return extent


## Brings waiting vehicles into gaps in the highway traffic, away from the player.
func _spawn_highway_traffic() -> void:
	if distance + TRAFFIC_AHEAD < HIGHWAY_TRAFFIC_START or distance + TRAFFIC_BEHIND > HIGHWAY_TRAFFIC_END:
		traffic_filled = true
		return
	# New arrivals stay distant, except when the whole road is first filled.
	var nearest := 300.0 if traffic_filled else 50.0
	traffic_filled = true
	var full_lanes: Dictionary = {}
	for i in range(TRAFFIC_TYPES.size(), cars.size()):
		var lane_key := Vector2i(i % 3, int(_is_oncoming(i)))
		if not is_inf(car_offsets[i]) or full_lanes.has(lane_key):
			continue
		var offset := _find_gap(i, maxf(nearest, HIGHWAY_TRAFFIC_START - distance))
		if offset <= TRAFFIC_AHEAD and distance + offset <= HIGHWAY_TRAFFIC_END:
			car_offsets[i] = offset
			continue
		full_lanes[lane_key] = true
		# Riders slower than the traffic are caught up from behind instead.
		var behind := distance + TRAFFIC_BEHIND + 5.0
		if _is_oncoming(i) or behind < HIGHWAY_TRAFFIC_START or behind > HIGHWAY_TRAFFIC_END:
			continue
		var route_distance := ROUTE_LENGTH - behind if returning else behind
		if _traffic_speed(i, route_distance, returning) > speed + 5.0 and _lane_extent(i, false) > TRAFFIC_BEHIND + 70.0:
			car_offsets[i] = TRAFFIC_BEHIND + 5.0


## The first offset from `start` with enough clear road in the vehicle's lane.
func _find_gap(index: int, start: float) -> float:
	var occupied: Array[float] = []
	for i in cars.size():
		if i % 3 == index % 3 and _is_oncoming(i) == _is_oncoming(index) and not is_inf(car_offsets[i]):
			occupied.append(car_offsets[i])
	occupied.sort()
	var car_returning := not returning if _is_oncoming(index) else returning
	var offset := start
	for other in occupied:
		var travel := distance + maxf(offset, other)
		var jammed := _jam_amount(ROUTE_LENGTH - travel if returning else travel, car_returning) > 0.5
		var spacing: float = 3.6 + TRAFFIC_HALF_LENGTHS[_vehicle_type(index)] + (traffic_random.randf_range(4.0, 9.0) if jammed else traffic_random.randf_range(18.0, 45.0))
		if other - offset >= spacing:
			break
		offset = maxf(offset, other + spacing)
	return offset


func _update_traffic(delta: float) -> void:
	traffic_time += delta
	_spawn_highway_traffic()
	for oncoming in [false, true]:
		# Work from the front of each stream so vehicles can follow the one ahead.
		var order: Array[int] = []
		for i in cars.size():
			if is_inf(car_offsets[i]):
				cars[i].visible = false
			elif _is_oncoming(i) == oncoming:
				order.append(i)
		if oncoming:
			order.sort_custom(func(a: int, b: int) -> bool: return car_offsets[a] < car_offsets[b])
		else:
			order.sort_custom(func(a: int, b: int) -> bool: return car_offsets[a] > car_offsets[b])
		var leaders: Array[Dictionary] = []
		for i in order:
			_move_vehicle(i, oncoming, delta, leaders)
			if crash_remaining > 0.0:
				return


func _move_vehicle(i: int, oncoming: bool, delta: float, leaders: Array[Dictionary]) -> void:
	var car := cars[i]
	var car_returning := not returning if oncoming else returning
	var direction := -1.0 if oncoming else 1.0
	var vehicle_type := _vehicle_type(i)
	var half_length: float = TRAFFIC_HALF_LENGTHS[vehicle_type]
	var player_before := distance - speed / 3.6 * delta
	var previous_offset := car_offsets[i]
	var previous_travel := player_before + previous_offset
	var previous_route := ROUTE_LENGTH - previous_travel if returning else previous_travel

	var target := _traffic_speed(i, previous_route, car_returning)
	# Look ahead so that merging vehicles give way before their lanes join.
	var ahead_route := previous_route + (-60.0 if car_returning else 60.0)
	var following_lane := float((i % 3) - 1) * 3.6 * minf(_highway_blend(previous_route), _highway_blend(ahead_route))
	for k in range(leaders.size() - 1, -1, -1):
		var leader := leaders[k]
		var apart: float = (leader.travel - previous_travel) * direction
		if apart > 120.0:
			break
		if absf(leader.lane - following_lane) < 2.0:
			target = minf(target, leader.speed + (apart - leader.half_length - half_length - 3.0) * 1.8)
			break
	if not oncoming and previous_offset < 0.0 and absf(_vehicle_lateral(i, previous_route, car_returning) - player_x) < TRAFFIC_COLLISION_LIMITS[vehicle_type].x + 0.2:
		target = minf(target, speed + (-previous_offset - half_length - 4.0) * 1.8)
	target = maxf(target, 0.0)

	var travel := previous_travel + direction * target / 3.6 * delta
	var route_distance := ROUTE_LENGTH - travel if returning else travel
	route_distance = route.stop_at_red(previous_route, route_distance, car_returning)
	travel = ROUTE_LENGTH - route_distance if returning else route_distance
	car_offsets[i] = travel - distance
	if route_distance >= 0.0 and route_distance <= ROUTE_LENGTH:
		var actual_speed := absf(travel - previous_travel) / delta * 3.6 if delta > 0.0 else target
		leaders.append({"travel": travel, "lane": following_lane, "half_length": half_length, "speed": actual_speed})

	if i >= TRAFFIC_TYPES.size():
		if car_offsets[i] < TRAFFIC_BEHIND or (car_offsets[i] > TRAFFIC_AHEAD + 100.0 and previous_offset <= TRAFFIC_AHEAD + 100.0):
			car_offsets[i] = INF
			car.visible = false
			return
	elif car_offsets[i] < -100.0:
		car_offsets[i] = maxf(550.0 + i * 22.0, _lane_extent(i, true) + 20.0)
	elif car_offsets[i] > TRAFFIC_HOLD_DISTANCE and previous_offset <= TRAFFIC_HOLD_DISTANCE:
		# Faster vehicles wait out of sight instead of leaving for good.
		car_offsets[i] = TRAFFIC_HOLD_DISTANCE
	travel = distance + car_offsets[i]
	route_distance = ROUTE_LENGTH - travel if returning else travel

	var collision_limits: Vector2 = TRAFFIC_COLLISION_LIMITS[vehicle_type]
	if not invincible and absf(car_offsets[i]) < collision_limits.y and absf(_vehicle_lateral(i, route_distance, car_returning) - player_x) < collision_limits.x:
		_crash()
		return
	car.visible = route_distance >= 0.0 and route_distance <= ROUTE_LENGTH and absf(car_offsets[i]) < 700.0
	if not car.visible:
		return
	if car.get_child_count() > 1:
		var detailed := absf(car_offsets[i]) < VEHICLE_DETAIL_DISTANCE
		car.get_child(0).visible = detailed
		car.get_child(1).visible = not detailed
	var road_offset: float = route.carriage_offset(route_distance, car_returning)
	road_offset += _vehicle_lane(i, route_distance, car_returning) * (-1.0 if car_returning else 1.0)
	car.position = route.road_position(route_distance, road_offset)
	car.rotation.y = route.heading_at(route_distance) + (PI if car_returning else 0.0)


## Position across the carriageway, positive towards the centre of the road.
func _vehicle_lane(index: int, route_distance: float, car_returning: bool) -> float:
	var lane := index % 3 - 1
	# Queued drivers edge apart, leaving a gap to ride between the right-hand lanes.
	var within_lane := lerpf(car_lane_offsets[index], 0.3 if lane == 1 else -0.3, _jam_amount(route_distance, car_returning))
	return within_lane + lane * 3.6 * _highway_blend(route_distance)


## Position relative to the centre of the player's carriageway.
func _vehicle_lateral(index: int, route_distance: float, car_returning: bool) -> float:
	var separation: float = (route.carriage_offset(route_distance, car_returning) - route.carriage_offset(route_distance, returning)) * (-1.0 if returning else 1.0)
	return separation + _vehicle_lane(index, route_distance, car_returning) * (1.0 if car_returning == returning else -1.0)


func _update_cross_traffic() -> void:
	if invincible:
		return
	for car in route.cross_cars:
		if not car.is_visible_in_tree():
			continue
		var relative: Vector3 = car.to_local(bike.global_position)
		if absf(relative.x) < 1.3 and absf(relative.z) < 2.4:
			_crash()
			return


func _reset_traffic() -> void:
	_roll_jams()
	traffic_filled = false
	for i in cars.size():
		car_offsets[i] = 60.0 + i * 45.0 if i < TRAFFIC_TYPES.size() else INF
	_update_traffic(0.0)
	police.reset(returning, distance)
	_update_siren()


func _update_chunks(delta: float = 0.0) -> void:
	route.update_view(_route_position(), returning, delta)
	tunnel_light.visible = route.in_tunnel(_route_position())
	_orient_sky()


func _update_hud() -> void:
	var location: String = route.road_name_at(_route_position())
	var destination := "Home" if returning else "Work"
	hud.text = "%s\nLimit %d km/h  |  %s  |  $%d\nTo %s: %.1f km" % [location, speed_limit_at(_route_position()), "INVINCIBLE" if invincible else "Crashes: %d" % crashes, money, destination, 0.0 if finished else maxf(0.0, ROUTE_LENGTH - distance) / 1000.0]
	speedometer.speed = speed
	navigation.text = route.guidance(_route_position(), returning)
	if not returning and distance <= Route.HOME_DRIVEWAY_LENGTH and player_x < -LOCAL_HALF_LANE:
		navigation.text = "STEER RIGHT TO JOIN THE ROAD"
	if player_x < -5.0 and route.exit_lane_center(_route_position(), returning) != null:
		navigation.text = "EXIT ROAD - FOLLOW TO REJOIN HIGHWAY"
	if police.chasing:
		navigation.text = "POLICE - PULL OVER"


func _update_lighting() -> void:
	var settings := environment.environment
	var night := 1.0 if returning else 0.0
	Surfaces.sky_material().set_shader_parameter("night", night)
	Surfaces.sky_material().set_shader_parameter("sun_direction", (MOON_DIRECTION if returning else SUN_DIRECTION).normalized())
	Surfaces.building_material().set_shader_parameter("night", night)
	Models.set_vehicle_lights([CAR_MODEL, MOTORCYCLE_MODEL, Models.AMBULANCE_MODEL, Models.POLICE_CAR_MODEL, Models.POLICE_MOTORCYCLE_MODEL], returning)
	route.set_night(returning)
	headlight.visible = returning
	if returning:
		settings.ambient_light_color = Color(0.32, 0.38, 0.55)
		settings.ambient_light_energy = 0.55
		settings.fog_light_color = Color(0.055, 0.055, 0.072)
		settings.tonemap_exposure = 1.5
		sun.light_color = Color(0.62, 0.72, 1.0)
		sun.light_energy = 0.40
	else:
		settings.ambient_light_color = Color(0.62, 0.74, 0.92)
		settings.ambient_light_energy = 0.95
		settings.fog_light_color = Color(0.60, 0.70, 0.80)
		settings.tonemap_exposure = 1.0
		sun.light_color = Color(1.0, 0.91, 0.76)
		sun.light_energy = 2.3
	_orient_sky()


## The world turns around a fixed camera, so the sky and sun must turn with it.
func _orient_sky() -> void:
	var toward_light := (MOON_DIRECTION if returning else SUN_DIRECTION).normalized()
	sun.basis = world.basis * Basis.looking_at(-toward_light)
	environment.environment.sky_rotation = world.basis.get_euler()


func _create_world() -> void:
	environment = WorldEnvironment.new()
	environment.environment = Environment.new()
	var settings := environment.environment
	settings.background_mode = Environment.BG_SKY
	settings.sky = Sky.new()
	settings.sky.sky_material = Surfaces.sky_material()
	settings.sky.radiance_size = Sky.RADIANCE_SIZE_128
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	settings.tonemap_white = 4.0
	settings.fog_enabled = true
	settings.fog_density = 0.0011
	settings.fog_sky_affect = 0.0
	settings.glow_enabled = not OS.has_feature("mobile")
	settings.glow_intensity = 0.5
	settings.glow_bloom = 0.02
	add_child(environment)

	sun = DirectionalLight3D.new()
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 160.0
	sun.shadow_blur = 1.2
	sun.shadow_enabled = not OS.has_feature("mobile")
	add_child(sun)

	main_camera = Camera3D.new()
	main_camera.position = Vector3(0, 3.6, 6.5)
	add_child(main_camera)
	main_camera.look_at(Vector3(0, 1, -25))
	main_camera.near = 0.3
	main_camera.far = 1800
	main_camera.current = true

	bike = Node3D.new()
	add_child(bike)
	bike.add_child(MOTORCYCLE_MODEL.instantiate())
	_set_model_layers(bike, 2)
	headlight = SpotLight3D.new()
	headlight.position = Vector3(0, 1.0, -1.1)
	headlight.rotation_degrees.x = -2.0
	headlight.spot_range = 80.0
	headlight.spot_angle = 32.0
	headlight.spot_angle_attenuation = 1.6
	headlight.spot_attenuation = 0.5
	headlight.light_energy = 11.0
	headlight.light_color = Color(1.0, 0.93, 0.8)
	bike.add_child(headlight)
	# One light travels with the bike to stand in for the tunnel lamps around it.
	tunnel_light = OmniLight3D.new()
	tunnel_light.position = Vector3(0, 4.6, -9.0)
	tunnel_light.omni_range = 48.0
	tunnel_light.omni_attenuation = 0.7
	tunnel_light.light_energy = 2.2
	tunnel_light.light_color = Color(1.0, 0.86, 0.66)
	tunnel_light.light_specular = 0.3
	tunnel_light.hide()
	add_child(tunnel_light)
	wreck = Node3D.new()
	add_child(wreck)
	var wreck_bike := Node3D.new()
	wreck_bike.position = Vector3(-0.15, 0.5, -0.2)
	wreck_bike.rotation.z = PI / 2.0
	wreck_bike.add_child(WRECK_BIKE_MODEL.instantiate())
	wreck.add_child(wreck_bike)
	fallen_rider = FALLEN_RIDER_MODEL.instantiate()
	fallen_rider.position = Vector3(1.0, 0, -0.3)
	wreck.add_child(fallen_rider)
	for fragment in [
		{"position": Vector3(-1.35, 0.06, 0.65), "size": Vector3(0.35, 0.1, 0.2), "color": Color(0.32, 0.012, 0.009)},
		{"position": Vector3(-0.9, 0.04, -1.2), "size": Vector3(0.28, 0.06, 0.12), "color": Color(0.42, 0.44, 0.46)},
		{"position": Vector3(0.0, 0.04, 0.85), "size": Vector3(0.18, 0.06, 0.24), "color": Color(0.065, 0.068, 0.075)}
	]:
		var debris := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = fragment.size
		debris.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = fragment.color
		debris.material_override = material
		debris.position = fragment.position
		wreck.add_child(debris)
	_set_model_layers(wreck, 2)
	wreck.hide()
	ambulance = Models.ambulance(ambulance_lights)
	ambulance.hide()
	add_child(ambulance)
	world = Node3D.new()
	add_child(world)
	route = Route.new()
	world.add_child(route)
	route.build()
	arrival = Arrival.new()
	world.add_child(arrival)
	police = Police.new()
	police.route = route
	world.add_child(police)
	police.build()
	police.chase_started.connect(_on_chase_started)
	police.escaped.connect(_on_police_escaped)
	police.caught.connect(_on_police_caught)
	# Distant ground continues to the hazy horizon beyond the route sections.
	var horizon := MeshInstance3D.new()
	horizon.name = "Horizon"
	horizon.mesh = PlaneMesh.new()
	horizon.mesh.size = Vector2(4000, 4000)
	horizon.material_override = Surfaces.ground_material(Surfaces.Ground.GRASS)
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.position.y = -0.6
	add_child(horizon)

	var highway_vehicles := HIGHWAY_VEHICLES_MOBILE if OS.has_feature("mobile") else HIGHWAY_VEHICLES
	for i in TRAFFIC_TYPES.size() + highway_vehicles:
		var car := Node3D.new()
		world.add_child(car)
		var vehicle_type := _vehicle_type(i)
		car.set_meta("vehicle_type", vehicle_type)
		match vehicle_type:
			VehicleType.MOTORCYCLE:
				car.add_child(MOTORCYCLE_MODEL.instantiate())
			VehicleType.TRUCK:
				var truck := MeshInstance3D.new()
				truck.mesh = Models.truck_mesh()
				car.add_child(truck)
			_:
				car.add_child(CAR_MODEL.instantiate())
				Models.paint_car(car, i)
		if vehicle_type != VehicleType.TRUCK:
			var distant := MeshInstance3D.new()
			distant.name = "Distant"
			distant.mesh = Models.distant_vehicle_mesh(car.get_child(0), "motorcycle" if vehicle_type == VehicleType.MOTORCYCLE else "car%d" % (i % Models.CAR_COLORS.size()))
			distant.hide()
			car.add_child(distant)
		cars.append(car)
		car_speeds.append(48.0 + (i % 5) * 5.0)
		car_offsets.append(0.0)
		var lane_offset := float((i * 7) % 9 - 4) * 0.13
		car_lane_offsets.append(clampf(lane_offset, -0.45, 0.45) if vehicle_type == VehicleType.TRUCK else lane_offset)
	_update_chunks()


func _create_audio() -> void:
	engine_audio = AudioStreamPlayer.new()
	engine_audio.stream = Sounds.engine()
	engine_audio.volume_db = -20.0
	add_child(engine_audio)
	brake_audio = AudioStreamPlayer.new()
	brake_audio.stream = Sounds.brake()
	brake_audio.volume_db = -18.0
	add_child(brake_audio)
	crash_audio = AudioStreamPlayer.new()
	crash_audio.stream = Sounds.crash()
	crash_audio.volume_db = -10.0
	add_child(crash_audio)
	siren_audio = AudioStreamPlayer.new()
	siren_audio.stream = Sounds.siren()
	siren_audio.volume_db = -16.0
	add_child(siren_audio)


## The speed at which the bike shifts up from gear `index` + 1.
func _gear_up_speed(index: int) -> float:
	return GEAR_UP_SPEEDS[index] * top_speed() / BASE_TOP_SPEED


func _sync_gear() -> void:
	gear = 1
	gear_shift_remaining = 0.0
	for index in GEAR_UP_SPEEDS.size():
		if speed >= _gear_up_speed(index):
			gear += 1


func _update_gear() -> void:
	if not playing or finished or crash_remaining > 0.0:
		return
	var previous := gear
	while gear <= GEAR_UP_SPEEDS.size() and speed >= _gear_up_speed(gear - 1):
		gear += 1
	while gear > 1 and speed < _gear_up_speed(gear - 2) - GEAR_DOWNSHIFT_MARGIN:
		gear -= 1
	if gear > previous:
		speed = maxf(0.0, speed - GEAR_SHIFT_SPEED_LOSS * top_speed() / BASE_TOP_SPEED)
	if gear != previous:
		gear_shift_pitch = -0.15 if gear > previous else 0.15
		gear_shift_remaining = GEAR_SHIFT_DURATION


func _update_riding_audio(braking: bool, delta: float = 0.0) -> void:
	if not playing or finished or crash_remaining > 0.0 or police_stop_remaining > 0.0:
		engine_audio.stop()
		brake_audio.stop()
		return
	gear_shift_remaining = maxf(0.0, gear_shift_remaining - delta)
	var shift_progress := 1.0 - gear_shift_remaining / GEAR_SHIFT_DURATION
	var shift_factor := 1.0 + gear_shift_pitch * sin(PI * shift_progress)
	engine_audio.pitch_scale = lerpf(0.75, 2.3, clampf(speed / top_speed(), 0.0, 1.0)) * shift_factor
	if not engine_audio.playing:
		engine_audio.play()
	if braking and speed > 10.0:
		if not brake_audio.playing:
			brake_audio.play()
	else:
		brake_audio.stop()


func _set_model_layers(node: Node, layers: int) -> void:
	if node is VisualInstance3D:
		node.layers = layers
	for child in node.get_children():
		_set_model_layers(child, layers)


func _create_interface() -> void:
	game_layer = CanvasLayer.new()
	add_child(game_layer)
	hud = Label.new()
	hud.position = Vector2(24, 20)
	hud.add_theme_font_size_override("font_size", 24)
	game_layer.add_child(hud)
	message = Label.new()
	message.position = Vector2(24, 128)
	message.add_theme_font_size_override("font_size", 22)
	game_layer.add_child(message)
	navigation = Label.new()
	navigation.position = Vector2(360, 20)
	navigation.size = Vector2(550, 44)
	navigation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	navigation.add_theme_font_size_override("font_size", 25)
	game_layer.add_child(navigation)
	speedometer = Speedometer.new()
	speedometer.position = Vector2(550, 525)
	speedometer.size = Vector2(180, 180)
	speedometer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_layer.add_child(speedometer)
	riding_displays.append(speedometer)
	var mobile := OS.has_feature("mobile")
	var mirror_rects := _mirror_layout(mobile)
	_create_mirror(mirror_rects[0], -0.5)
	_create_mirror(mirror_rects[1], 0.5)
	if mobile:
		_create_touch_controls(game_layer)
	var menu_button := Button.new()
	menu_button.text = "Menu"
	menu_button.position = Vector2(1100, 20)
	menu_button.size = Vector2(150, 60)
	menu_button.pressed.connect(_show_menu)
	game_layer.add_child(menu_button)
	_create_menu()
	for label: Label in [hud, message, navigation]:
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.75))
		label.add_theme_constant_override("outline_size", 6)
	game_layer.hide()
	_update_hud()


func _mirror_layout(mobile: bool) -> Array[Rect2]:
	var size := Vector2(190, 71.25) if mobile else Vector2(320, 120)
	var y := 708.0 - size.y
	return [
		Rect2(Vector2(355.0 if mobile else 190.0, y), size),
		Rect2(Vector2(735.0 if mobile else 770.0, y), size)
	]


func _create_mirror(rect: Rect2, camera_x: float) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(192, 72)
	viewport.world_3d = get_viewport().world_3d
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.position = Vector3(camera_x, 1.8, 0.4)
	camera.look_at(Vector3(camera_x, 1.2, 30))
	camera.fov = 70
	camera.far = 350.0
	camera.cull_mask = 1
	camera.current = true
	mirror_views.append(viewport)
	mirror_cameras.append(camera)
	var frame := ColorRect.new()
	frame.position = rect.position - Vector2(4, 4)
	frame.size = rect.size + Vector2(8, 8)
	frame.color = Color(0.08, 0.09, 0.1)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_layer.add_child(frame)
	riding_displays.append(frame)
	var display := TextureRect.new()
	display.name = "LeftMirror" if camera_x < 0.0 else "RightMirror"
	display.position = rect.position
	display.size = rect.size
	display.texture = viewport.get_texture()
	display.flip_h = true
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_layer.add_child(display)
	riding_displays.append(display)


func _create_menu() -> void:
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var background := ColorRect.new()
	background.color = Color(0.025, 0.04, 0.055, 0.88)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var layout := VBoxContainer.new()
	layout.custom_minimum_size = Vector2(440, 0)
	layout.add_theme_constant_override("separation", 18)
	center.add_child(layout)
	var title := Label.new()
	title.text = "MOTORCYCLE COMMUTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "COLLINGWOOD PARK  /  NEWSTEAD"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(subtitle)
	menu_buttons = VBoxContainer.new()
	menu_buttons.add_theme_constant_override("separation", 12)
	layout.add_child(menu_buttons)
	resume_button = _menu_button(menu_buttons, "Resume")
	resume_button.visible = false
	resume_button.pressed.connect(_resume_game)
	restart_button = _menu_button(menu_buttons, "Restart commute")
	restart_button.visible = false
	restart_button.pressed.connect(_restart_commute)
	bikes_button = _menu_button(menu_buttons, "Motorcycles")
	bikes_button.disabled = true
	bikes_button.pressed.connect(func() -> void: _show_bikes(true))
	new_game_button = _menu_button(menu_buttons, "New game")
	var confirm := ConfirmationDialog.new()
	confirm.title = "Start a new game?"
	confirm.dialog_text = "The current commute, your money and your motorcycles will be lost."
	menu_layer.add_child(confirm)
	confirm.confirmed.connect(func() -> void: _show_paint(true))
	new_game_button.pressed.connect(func() -> void:
		if has_game or save_game.exists():
			confirm.popup_centered()
		else:
			_show_paint(true)
	)
	load_button = _menu_button(menu_buttons, "Load game")
	load_button.disabled = not save_game.exists()
	load_button.pressed.connect(_load_game)
	menu_status = Label.new()
	menu_status.text = "Progress is saved on this device."
	menu_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_buttons.add_child(menu_status)
	var help_button := _menu_button(menu_buttons, "Help")
	help_button.pressed.connect(func() -> void: _show_help(true))
	help_panel = VBoxContainer.new()
	help_panel.add_theme_constant_override("separation", 16)
	layout.add_child(help_panel)
	var help_text := Label.new()
	help_text.text = "Ride to work and back without crashing.\n\nW / Up: accelerate    S / Down: brake\nA / D or Left / Right: steer\nR: restart the commute    Esc: menu\n\nA crash-free round trip pays $300; each crash costs $100.\nSpeeding past a patrol starts a chase: stop to pay the fine,\nor flee, but evading costs double.\n\nSteer right out of the driveway to join the road.\nFollow turn guidance; corners are automatic.\nYou can cross into oncoming lanes: watch for traffic.\nAt red lights, watch for cars crossing the road.\nHighway traffic sometimes slows to a crawl: ride between the lanes.\nSteer left at a highway exit to take the frontage road.\nSpace or Enter skips the arrival scene.\nProgress saves every 10 seconds and at the menu.\nOn Android, use the on-screen controls.\n\nMap data © OpenStreetMap contributors (ODbL)\nopenstreetmap.org/copyright"
	help_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_panel.add_child(help_text)
	var back := _menu_button(help_panel, "Back")
	back.pressed.connect(func() -> void: _show_help(false))
	_create_bike_panel(layout)
	_create_paint_panel(layout)
	_show_help(false)


func _create_paint_panel(layout: VBoxContainer) -> void:
	paint_panel = VBoxContainer.new()
	paint_panel.add_theme_constant_override("separation", 12)
	layout.add_child(paint_panel)
	var heading := Label.new()
	heading.text = "Choose your motorcycle"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	paint_panel.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	paint_panel.add_child(grid)
	for index in BIKE_COLORS.size():
		var button := Button.new()
		button.text = BIKE_COLORS[index].name
		button.toggle_mode = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.custom_minimum_size = Vector2(PAINT_PREVIEW_SIZE) + Vector2(16, 40)
		# The chosen bike gets a white border and a lighter background.
		button.add_theme_stylebox_override("normal", _paint_style(Color(0.30, 0.35, 0.40), 0))
		button.add_theme_stylebox_override("hover", _paint_style(Color(0.38, 0.44, 0.50), 0))
		button.add_theme_stylebox_override("pressed", _paint_style(Color(0.46, 0.53, 0.60), 4))
		button.add_theme_stylebox_override("hover_pressed", _paint_style(Color(0.46, 0.53, 0.60), 4))
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(_select_paint.bind(index))
		grid.add_child(button)
		paint_buttons.append(button)
	var start := _menu_button(paint_panel, "Start")
	start.pressed.connect(func() -> void: _new_game(paint_choice))
	var back := _menu_button(paint_panel, "Back")
	back.pressed.connect(func() -> void: _show_paint(false))


func _paint_style(color: Color, border: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color.WHITE
	style.set_border_width_all(border)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	return style


## Puts a picture of the bike in each paint on its button. Each is drawn once, in
## a small world of its own, the first time that the choice is shown.
func _create_paint_previews() -> void:
	if not paint_previews.is_empty():
		return
	for index in BIKE_COLORS.size():
		var viewport := SubViewport.new()
		viewport.size = PAINT_PREVIEW_SIZE
		viewport.own_world_3d = true
		viewport.transparent_bg = true
		viewport.msaa_3d = Viewport.MSAA_4X
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		# The wreck's model is the bike without its rider.
		var model: Node3D = WRECK_BIKE_MODEL.instantiate()
		Models.paint_vehicle(model, Models.BIKE_PAINT, BIKE_COLORS[index].color)
		viewport.add_child(model)
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-40, -50, 0)
		light.light_energy = 1.3
		viewport.add_child(light)
		var camera := Camera3D.new()
		camera.environment = Environment.new()
		camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		camera.environment.ambient_light_color = Color(0.85, 0.90, 1.0)
		camera.environment.ambient_light_energy = 0.8
		camera.fov = 17.5
		camera.look_at_from_position(Vector3(-4.2, 1.5, -2.2), Vector3(0.0, 0.58, 0.0))
		viewport.add_child(camera)
		add_child(viewport)
		paint_previews.append(viewport)
		paint_buttons[index].icon = viewport.get_texture()


func _create_bike_panel(layout: VBoxContainer) -> void:
	bike_panel = VBoxContainer.new()
	bike_panel.add_theme_constant_override("separation", 16)
	layout.add_child(bike_panel)
	bike_money = Label.new()
	bike_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bike_money.add_theme_font_size_override("font_size", 24)
	bike_panel.add_child(bike_money)
	for tier in BIKES.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		bike_panel.add_child(row)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		bike_labels.append(label)
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 54)
		button.pressed.connect(_on_bike_button.bind(tier))
		row.add_child(button)
		bike_buttons.append(button)
	var back := _menu_button(bike_panel, "Back")
	back.pressed.connect(func() -> void: _show_bikes(false))


func _menu_button(container: VBoxContainer, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 54)
	container.add_child(button)
	return button


func _create_touch_controls(layer: CanvasLayer) -> void:
	_add_touch_button(layer, "Left", "left", Vector2(20, 600))
	_add_touch_button(layer, "Right", "right", Vector2(150, 600))
	_add_touch_button(layer, "Brake", "brake", Vector2(930, 600))
	_add_touch_button(layer, "Go", "accelerate", Vector2(1080, 600))


func _add_touch_button(layer: CanvasLayer, text: String, action: String, at: Vector2) -> void:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(120, 90)
	button.button_down.connect(func() -> void: touch_inputs[action] = true)
	button.button_up.connect(func() -> void: touch_inputs[action] = false)
	layer.add_child(button)
