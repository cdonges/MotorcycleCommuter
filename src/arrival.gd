extends Node3D
## The short scene at the end of each leg: the rider parks and walks inside.

const Models = preload("res://src/models.gd")
const Surfaces = preload("res://src/surfaces.gd")
const RIDER_MODEL = preload("res://assets/models/walking_rider.glb")
const BIKE_MODEL = preload("res://assets/models/wreck_bike.glb")
const WALK_SPEED := 1.5
const PAUSE := 0.9
const STRIDE := 1.45
const HIP_HEIGHT := 0.92
const DOOR_SIZE := Vector2(1.1, 2.15)
const DOOR_OPEN_DISTANCE := 2.6
const DOOR_TIME := 0.6
# How long the closed door stays in view once the rider is inside.
const LINGER := 0.8
# Positions within the section holding the building. Paths end inside the door.
const HOME := {
	"path": [Vector3(-5.35, -0.03, -7.3), Vector3(-5.9, -0.03, -9.8), Vector3(-6.5, -0.03, -12.5), Vector3(-9.0, -0.03, -12.5)],
	"bike": Vector3(-4.6, -0.03, -7.2), "bike_turn": -0.5,
	"door": Vector3(-7.84, -0.03, -12.5), "camera": Vector3(1.2, 2.0, -3.2)
}
const WORK := {
	"path": [Vector3(-8.5, -0.03, -17.3), Vector3(-10.4, -0.03, -14.6), Vector3(-12.0, -0.03, -12.5), Vector3(-15.2, -0.03, -12.5)],
	"bike": Vector3(-7.9, -0.03, -18.1), "bike_turn": 1.2,
	"door": Vector3(-13.9, -0.03, -12.5), "camera": Vector3(-1.2, 2.0, -20.6)
}

var camera := Camera3D.new()
var rider: Node3D
var bike := Node3D.new()
var door := Node3D.new()
var hinge := Node3D.new()
var porch_light := OmniLight3D.new()
var limbs: Dictionary = {}
var site: Dictionary = WORK
var elapsed := 0.0
var length := 0.0


func _init() -> void:
	rider = RIDER_MODEL.instantiate()
	add_child(rider)
	for limb in ["Body", "ThighLeft", "ThighRight", "ShinLeft", "ShinRight", "UpperArmLeft", "UpperArmRight", "ForearmLeft", "ForearmRight"]:
		limbs[limb] = rider.find_child(limb, true, false)
	bike.add_child(BIKE_MODEL.instantiate())
	add_child(bike)
	_build_door()
	camera.fov = 42.0
	camera.near = 0.3
	camera.far = 1800.0
	add_child(camera)
	hide()


func _build_door() -> void:
	add_child(door)
	door.add_child(_panel(Vector3(0.04, DOOR_SIZE.y, DOOR_SIZE.x), Color(0.05, 0.045, 0.04)))
	var frame := Color(0.82, 0.81, 0.76)
	for side in [-1, 1]:
		var post := _panel(Vector3(0.12, DOOR_SIZE.y + 0.1, 0.1), frame)
		post.position.z = side * (DOOR_SIZE.x / 2.0 + 0.05)
		door.add_child(post)
	var lintel := _panel(Vector3(0.12, 0.1, DOOR_SIZE.x + 0.2), frame)
	lintel.position.y = DOOR_SIZE.y + 0.05
	door.add_child(lintel)
	hinge.position = Vector3(0.05, 0, -DOOR_SIZE.x / 2.0)
	door.add_child(hinge)
	var leaf := _panel(Vector3(0.05, DOOR_SIZE.y - 0.03, DOOR_SIZE.x - 0.03), Color(0.30, 0.13, 0.08))
	leaf.position.z = DOOR_SIZE.x / 2.0
	hinge.add_child(leaf)
	var handle := _panel(Vector3(0.12, 0.04, 0.14), Color(0.75, 0.75, 0.72))
	handle.position = Vector3(0.05, 1.02, DOOR_SIZE.x - 0.15)
	hinge.add_child(handle)
	porch_light.position = Vector3(1.5, 2.6, 0)
	porch_light.omni_range = 9.0
	porch_light.light_energy = 2.5
	porch_light.light_color = Color(1.0, 0.80, 0.55)
	door.add_child(porch_light)


func _panel(size: Vector3, color: Color) -> MeshInstance3D:
	var panel := MeshInstance3D.new()
	panel.mesh = BoxMesh.new()
	panel.mesh.size = size
	panel.position.y = size.y / 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	panel.material_override = material
	return panel


## Sets the scene within `section`, ready to be played with advance().
## Repaints the parked bike, or restores its original colour when `color` is null.
func paint_bike(color: Variant) -> void:
	Models.paint_vehicle(bike, Models.BIKE_PAINT, color)


func begin(section: Transform3D, at_home: bool, night: bool) -> void:
	site = HOME if at_home else WORK
	transform = section
	elapsed = 0.0
	length = 0.0
	for i in site.path.size() - 1:
		length += site.path[i].distance_to(site.path[i + 1])
	bike.position = site.bike
	# Leaning on its side stand.
	bike.rotation = Vector3(0, site.bike_turn, 0.12)
	door.position = site.door
	porch_light.visible = night
	camera.position = site.camera
	show()
	_pose()


func duration() -> float:
	return PAUSE + length / WALK_SPEED + DOOR_TIME + LINGER


func is_done() -> bool:
	return elapsed >= duration()


func advance(delta: float) -> void:
	elapsed = minf(elapsed + delta, duration())
	_pose()


func _pose() -> void:
	var walked := clampf((elapsed - PAUSE) * WALK_SPEED, 0.0, length)
	var remaining: float = walked
	var at: Vector3 = site.path[0]
	var forward := Vector3.FORWARD
	for i in site.path.size() - 1:
		var from: Vector3 = site.path[i]
		var to: Vector3 = site.path[i + 1]
		var leg := from.distance_to(to)
		forward = (to - from).normalized()
		at = from + forward * minf(remaining, leg)
		if remaining <= leg:
			# Ease into the next direction instead of turning on the spot.
			if i + 2 < site.path.size():
				var next: Vector3 = (site.path[i + 2] - to).normalized()
				forward = forward.slerp(next, smoothstep(leg - 0.7, leg, remaining)).normalized()
			break
		remaining -= leg
	rider.position = at
	rider.rotation.y = atan2(-forward.x, -forward.z)
	rider.visible = walked < length
	# The stride fades in and out so that the rider starts and stops standing.
	var effort := smoothstep(0.0, 0.5, walked)
	var phase := walked / STRIDE * TAU
	for side in ["Left", "Right"]:
		var swing := phase if side == "Left" else phase + PI
		limbs["Thigh" + side].rotation.x = sin(swing) * 0.46 * effort
		limbs["Shin" + side].rotation.x = -(0.08 + 0.85 * maxf(0.0, cos(swing))) * effort
		limbs["UpperArm" + side].rotation.x = -sin(swing) * 0.40 * effort
		limbs["Forearm" + side].rotation.x = (0.28 + 0.12 * maxf(0.0, -sin(swing))) * effort + 0.06
	# Hips drop as the legs spread, keeping the feet on the ground.
	limbs["Body"].position.y = HIP_HEIGHT * cos(sin(phase) * 0.46 * effort)

	var opening := smoothstep(length - DOOR_OPEN_DISTANCE, length - DOOR_OPEN_DISTANCE + DOOR_TIME * WALK_SPEED, walked)
	var closing := smoothstep(0.0, DOOR_TIME, elapsed - PAUSE - length / WALK_SPEED)
	hinge.rotation.y = 1.75 * opening * (1.0 - closing)
	# The view follows the rider and settles on the door.
	var target: Vector3 = (site.bike as Vector3).lerp(site.door, 0.35 + 0.5 * walked / length) + Vector3(0, 1.05, 0)
	camera.basis = Basis.looking_at(target - camera.position)
