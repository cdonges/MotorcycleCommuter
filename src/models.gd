extends RefCounted

const Surfaces = preload("res://src/surfaces.gd")
const Finish = Surfaces.Finish
const GLASS := Color(0.12, 0.19, 0.24)
const INDUSTRIAL_DESIGN_COUNT := 20
const TREE_VARIANTS := 5
const POWER_LINE_HEIGHT := 8.9
const POWER_LINE_OFFSETS := [-0.95, -0.35, 0.95]
const SIGN_HEIGHT := 3.2
const CAR_COLORS := [
	Color(0.82, 0.83, 0.83), Color(0.06, 0.065, 0.07), Color(0.50, 0.53, 0.55), Color(0.40, 0.03, 0.03),
	Color(0.07, 0.15, 0.34), Color(0.23, 0.25, 0.27), Color(0.78, 0.76, 0.70), Color(0.10, 0.22, 0.19)
]
const CAR_MODEL = preload("res://assets/models/car.glb")
const BIKE_PAINT := "Motorcycle red paint"
const POLICE_CAR_MODEL = preload("res://assets/models/police_car.glb")
const POLICE_MOTORCYCLE_MODEL = preload("res://assets/models/police_motorcycle.glb")
const AMBULANCE_MODEL = preload("res://assets/models/ambulance.glb")
const VEHICLE_LAMPS := {
	"Tail light": Color(1.0, 0.03, 0.02), "Rear lenses": Color(1.0, 0.03, 0.02),
	"Lamps": Color(1.0, 0.9, 0.7), "Headlights": Color(1.0, 0.93, 0.8)
}

const HOUSE_DESIGNS := [
	{"width": 6.0, "depth": 6.0, "height": 3.2, "raised": 0.0, "roof": "gable", "porch": false, "wing": false, "wall": Color(0.75, 0.71, 0.61)},
	{"width": 6.4, "depth": 7.0, "height": 2.8, "raised": 1.3, "roof": "gable", "porch": true, "wing": false, "wall": Color(0.70, 0.79, 0.76)},
	{"width": 6.2, "depth": 6.8, "height": 5.7, "raised": 0.0, "roof": "gable", "porch": false, "wing": false, "wall": Color(0.77, 0.70, 0.64)},
	{"width": 7.2, "depth": 6.5, "height": 3.0, "raised": 0.0, "roof": "flat", "porch": false, "wing": true, "wall": Color(0.77, 0.78, 0.75)},
	{"width": 5.6, "depth": 6.0, "height": 2.8, "raised": 0.3, "roof": "gable", "porch": true, "wing": false, "wall": Color(0.83, 0.75, 0.62)},
	{"width": 6.8, "depth": 6.2, "height": 3.5, "raised": 0.0, "roof": "skillion", "porch": false, "wing": false, "wall": Color(0.63, 0.70, 0.72)},
	{"width": 7.0, "depth": 7.0, "height": 3.0, "raised": 0.0, "roof": "hip", "porch": true, "wing": true, "wall": Color(0.71, 0.65, 0.58)},
	{"width": 5.8, "depth": 6.0, "height": 5.5, "raised": 0.0, "roof": "flat", "porch": true, "wing": false, "wall": Color(0.72, 0.74, 0.67)},
	{"width": 6.2, "depth": 7.6, "height": 3.0, "raised": 1.1, "roof": "skillion", "porch": true, "wing": false, "wall": Color(0.76, 0.78, 0.68)},
	{"width": 7.4, "depth": 7.0, "height": 5.6, "raised": 0.0, "roof": "hip", "porch": false, "wing": true, "wall": Color(0.69, 0.72, 0.78)},
	{"width": 5.4, "depth": 5.8, "height": 2.9, "raised": 1.4, "roof": "hip", "porch": true, "wing": false, "wall": Color(0.81, 0.76, 0.69)},
	{"width": 7.0, "depth": 7.4, "height": 3.2, "raised": 0.0, "roof": "gable", "porch": false, "wing": true, "wall": Color(0.66, 0.70, 0.64)},
	{"width": 6.6, "depth": 6.4, "height": 5.8, "raised": 0.0, "roof": "skillion", "porch": true, "wing": false, "wall": Color(0.74, 0.74, 0.70)},
	{"width": 6.4, "depth": 7.2, "height": 3.0, "raised": 0.2, "roof": "hip", "porch": false, "wing": false, "wall": Color(0.76, 0.67, 0.60)},
	{"width": 5.8, "depth": 6.6, "height": 3.1, "raised": 1.2, "roof": "gable", "porch": true, "wing": true, "wall": Color(0.72, 0.79, 0.80)},
	{"width": 7.6, "depth": 6.8, "height": 5.5, "raised": 0.0, "roof": "flat", "porch": false, "wing": true, "wall": Color(0.79, 0.77, 0.72)},
	{"width": 6.0, "depth": 7.8, "height": 2.9, "raised": 0.4, "roof": "skillion", "porch": true, "wing": true, "wall": Color(0.68, 0.73, 0.70)},
	{"width": 6.8, "depth": 6.6, "height": 5.4, "raised": 0.0, "roof": "gable", "porch": true, "wing": false, "wall": Color(0.80, 0.73, 0.66)},
	{"width": 7.2, "depth": 7.8, "height": 3.3, "raised": 0.0, "roof": "hip", "porch": false, "wing": true, "wall": Color(0.73, 0.69, 0.61)},
	{"width": 5.6, "depth": 7.2, "height": 3.0, "raised": 1.3, "roof": "flat", "porch": true, "wing": false, "wall": Color(0.77, 0.80, 0.75)}
]

static var house_meshes: Dictionary = {}
static var industrial_meshes: Dictionary = {}
static var truck_model: ArrayMesh
static var prop_meshes: Dictionary = {}
static var car_paints: Dictionary = {}
static var distant_meshes: Dictionary = {}
static var distant_materials: Dictionary = {}


static func house_mesh(style_index: int) -> ArrayMesh:
	if house_meshes.has(style_index):
		return house_meshes[style_index]
	var style: Dictionary = HOUSE_DESIGNS[style_index]
	var width: float = style.width
	var depth: float = style.depth
	var height: float = style.height
	var floor_height: float = style.raised
	# Raised Queenslanders are timber; slab-built houses are brick or rendered.
	var wall_finish := Finish.WEATHERBOARD if floor_height > 0.2 else (Finish.BRICK if style_index % 2 == 0 else Finish.RENDER)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_house_box(surface, Vector3(0, floor_height + height / 2.0, 0), Vector3(width, height, depth), style.wall, wall_finish)
	if floor_height > 0.5:
		for x in [-width / 2.0 + 0.35, width / 2.0 - 0.35]:
			for z in [-depth / 2.0 + 0.35, depth / 2.0 - 0.35]:
				_house_box(surface, Vector3(x, floor_height / 2.0, z), Vector3(0.35, floor_height, 0.35), Color(0.48, 0.46, 0.41))
	else:
		_house_box(surface, Vector3(0, floor_height / 2.0, 0), Vector3(width + 0.1, maxf(floor_height, 0.3), depth + 0.1), Color(0.45, 0.43, 0.4))
	var top := floor_height + height
	var roof_colors := [Color(0.44, 0.24, 0.18), Color(0.34, 0.36, 0.37), Color(0.52, 0.53, 0.50), Color(0.27, 0.33, 0.29), Color(0.42, 0.33, 0.27)]
	var roof_color: Color = roof_colors[(style_index * 3) % roof_colors.size()]
	var roof_finish := Finish.TILE if style.roof == "hip" or (style.roof == "gable" and floor_height == 0.0) else Finish.CORRUGATED
	match style.roof:
		"gable":
			var angle := deg_to_rad(22.0)
			var rise := tan(angle) * depth / 2.0
			for side in [-1, 1]:
				_house_box(surface, Vector3(0, top + rise / 2.0, side * depth / 4.0), Vector3(width + 0.7, 0.2, (depth / 2.0 + 0.7) / cos(angle)), roof_color, roof_finish, Vector3(side * angle, 0, 0))
			for x in [-width / 2.0, width / 2.0]:
				var a := Vector3(x, top, -depth / 2.0)
				var b := Vector3(x, top, depth / 2.0)
				var c := Vector3(x, top + rise, 0)
				_house_triangle(surface, a, b, c, style.wall, wall_finish)
				_house_triangle(surface, c, b, a, style.wall, wall_finish)
		"hip":
			var corners := [
				Vector3(-width / 2.0 - 0.3, top, -depth / 2.0 - 0.3),
				Vector3(-width / 2.0 - 0.3, top, depth / 2.0 + 0.3),
				Vector3(width / 2.0 + 0.3, top, depth / 2.0 + 0.3),
				Vector3(width / 2.0 + 0.3, top, -depth / 2.0 - 0.3)
			]
			var peak := Vector3(0, top + 1.3, 0)
			for i in corners.size():
				_house_triangle(surface, corners[i], corners[(i + 1) % corners.size()], peak, roof_color, roof_finish)
		"skillion":
			var angle := deg_to_rad(8.0)
			_house_box(surface, Vector3(0, top + 0.25 + sin(angle) * depth / 2.0, 0), Vector3(width + 0.7, 0.25, depth + 0.8), roof_color, roof_finish, Vector3(angle, 0, 0))
		_:
			_house_box(surface, Vector3(0, top + 0.15, 0), Vector3(width + 0.5, 0.3, depth + 0.5), roof_color, roof_finish)
	var trim := Color(0.85, 0.84, 0.78)
	for z in [-depth * 0.27, depth * 0.27]:
		_house_box(surface, Vector3(width / 2.0 + 0.04, floor_height + 1.8, z), Vector3(0.08, 1.2, 1.35), trim)
		_house_box(surface, Vector3(width / 2.0 + 0.09, floor_height + 1.8, z), Vector3(0.04, 1.0, 1.15), GLASS, Finish.GLASS)
		if height > 4.0:
			_house_box(surface, Vector3(width / 2.0 + 0.05, floor_height + 4.2, z), Vector3(0.08, 1.1, 1.3), trim)
			_house_box(surface, Vector3(width / 2.0 + 0.10, floor_height + 4.2, z), Vector3(0.04, 0.9, 1.1), GLASS, Finish.GLASS)
	_house_box(surface, Vector3(width / 2.0 + 0.08, floor_height + 1.05, 0), Vector3(0.12, 2.1, 0.95), Color(0.34, 0.23, 0.17), Finish.TIMBER)
	_house_box(surface, Vector3(0, floor_height + 1.8, depth / 2.0 + 0.05), Vector3(1.3, 1.0, 0.08), GLASS, Finish.GLASS)
	for z in [-depth * 0.27, depth * 0.27]:
		_house_box(surface, Vector3(width / 2.0 + 0.09, floor_height + 1.8, z), Vector3(0.07, 1.0, 0.05), trim)
		_house_box(surface, Vector3(width / 2.0 + 0.1, floor_height + 1.18, z), Vector3(0.2, 0.07, 1.5), trim)
	for x in [-width * 0.25, width * 0.2]:
		_house_box(surface, Vector3(x, floor_height + 1.8, -depth / 2.0 - 0.04), Vector3(1.4, 1.1, 0.08), trim)
		_house_box(surface, Vector3(x, floor_height + 1.8, -depth / 2.0 - 0.07), Vector3(1.2, 0.9, 0.06), GLASS, Finish.GLASS)
		if height > 4.0:
			for side in [-1, 1]:
				_house_box(surface, Vector3(x, floor_height + 4.2, side * (depth / 2.0 + 0.05)), Vector3(1.2, 1.0, 0.08), GLASS, Finish.GLASS)
	if style.roof != "gable":
		for side in [-1, 1]:
			_house_box(surface, Vector3(side * (width / 2.0 + 0.3), top - 0.06, 0), Vector3(0.12, 0.14, depth + 0.7), trim, Finish.METAL)
		_house_box(surface, Vector3(width / 2.0 + 0.05, floor_height + height / 2.0, depth / 2.0 - 0.15), Vector3(0.09, height, 0.09), trim, Finish.METAL)
	if style.porch:
		_house_box(surface, Vector3(width / 2.0 + 0.6, floor_height + 0.06, 0), Vector3(1.3, 0.2, depth * 0.8), trim)
		_house_box(surface, Vector3(width / 2.0 + 0.6, top - 0.25, 0), Vector3(1.4, 0.2, depth * 0.85), roof_color, roof_finish)
		for z in [-depth * 0.35, depth * 0.35]:
			_house_box(surface, Vector3(width / 2.0 + 1.15, floor_height + (height - 0.3) / 2.0, z), Vector3(0.12, height - 0.3, 0.12), trim)
		if floor_height > 0.5:
			for step in 3:
				var step_height := (step + 1) * floor_height / 3.0
				_house_box(surface, Vector3(width / 2.0 + 1.25 + (2 - step) * 0.4, step_height / 2.0, 0), Vector3(0.4, step_height, 1.3), trim)
	if style.wing:
		_house_box(surface, Vector3(-0.5, floor_height + 1.2, depth / 2.0 + 1.1), Vector3(3.2, 2.4, 2.3), style.wall, wall_finish)
		_house_box(surface, Vector3(-0.5, floor_height + 2.5, depth / 2.0 + 1.1), Vector3(3.5, 0.2, 2.6), roof_color, roof_finish)
		if floor_height > 0.5:
			for x in [-1.8, 0.8]:
				_house_box(surface, Vector3(x, floor_height / 2.0, depth / 2.0 + 1.9), Vector3(0.3, floor_height, 0.3), Color(0.48, 0.46, 0.41))
	surface.set_material(_model_material())
	var mesh := surface.commit()
	house_meshes[style_index] = mesh
	return mesh


static func _house_box(surface: SurfaceTool, at: Vector3, size: Vector3, color: Color, finish: int = Finish.RENDER, rotation: Vector3 = Vector3.ZERO) -> void:
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	_append_mesh(surface, box_mesh, at, color, finish, rotation)


static func _append_mesh(surface: SurfaceTool, mesh: PrimitiveMesh, at: Vector3, color: Color, finish: int = Finish.RENDER, rotation: Vector3 = Vector3.ZERO) -> void:
	var arrays := mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var basis := Basis.from_euler(rotation)
	var finish_data := Vector2(finish, fposmod(at.x * 3.71 + at.y * 1.93 + at.z * 2.37 + mesh.get_aabb().size.length(), 1.0))
	for index in indices:
		var mapped := vertices[index] + (at if rotation == Vector3.ZERO else Vector3.ZERO)
		surface.set_normal(basis * normals[index])
		surface.set_color(color)
		surface.set_uv(_planar_uv(mapped, normals[index]))
		surface.set_uv2(finish_data)
		surface.add_vertex(basis * vertices[index] + at)



## Maps metres straight onto each face so finishes keep a realistic scale.
static func _planar_uv(at: Vector3, normal: Vector3) -> Vector2:
	if absf(normal.y) > 0.7:
		return Vector2(at.x, at.z)
	return Vector2(at.z, at.y) if absf(normal.x) > absf(normal.z) else Vector2(at.x, at.y)


static func _model_material() -> ShaderMaterial:
	return Surfaces.building_material()


static func truck_mesh() -> ArrayMesh:
	if truck_model != null:
		return truck_model
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cab := Color(0.65, 0.68, 0.69)
	var cargo := Color(0.78, 0.79, 0.76)
	var dark := Color(0.10, 0.11, 0.12)
	_house_box(surface, Vector3(0, 0.7, 0.2), Vector3(2.1, 0.35, 6.4), dark, Finish.METAL)
	_house_box(surface, Vector3(0, 2.0, 1.25), Vector3(2.4, 2.4, 4.6), cargo, Finish.METAL)
	_house_box(surface, Vector3(0, 1.45, -2.05), Vector3(2.25, 1.9, 2.0), cab, Finish.METAL)
	_house_box(surface, Vector3(0, 1.85, -3.06), Vector3(1.95, 0.7, 0.05), GLASS, Finish.GLASS)
	_house_box(surface, Vector3(0, 0.95, -3.08), Vector3(1.2, 0.35, 0.08), dark, Finish.METAL)
	_house_box(surface, Vector3(0, 0.63, -3.12), Vector3(2.15, 0.18, 0.12), dark, Finish.METAL)
	# Rear doors, ribs, bumper and aerodynamic roof deflector.
	_house_box(surface, Vector3(0, 2.0, 3.56), Vector3(0.03, 2.3, 0.03), dark, Finish.METAL)
	for x in [-0.75, -0.25, 0.25, 0.75]:
		_house_box(surface, Vector3(x, 2.0, 3.58), Vector3(0.04, 2.2, 0.04), Color(0.55, 0.56, 0.56), Finish.METAL)
	_house_box(surface, Vector3(0, 0.55, 3.5), Vector3(2.2, 0.16, 0.12), Color(0.8, 0.2, 0.1), Finish.METAL)
	_house_box(surface, Vector3(0, 0.82, 3.58), Vector3(0.38, 0.13, 0.03), Color(0.9, 0.9, 0.86), Finish.METAL)
	_house_box(surface, Vector3(0, 2.65, -1.8), Vector3(1.9, 0.5, 1.2), cab, Finish.METAL, Vector3(-0.35, 0, 0))
	for side in [-1, 1]:
		_house_box(surface, Vector3(side * 1.17, 1.9, -2.95), Vector3(0.12, 0.45, 0.2), dark, Finish.METAL)
		_house_box(surface, Vector3(side * 1.14, 1.85, -2.05), Vector3(0.05, 0.65, 1.15), GLASS, Finish.GLASS)
		_house_box(surface, Vector3(side * 0.82, 0.94, -3.1), Vector3(0.35, 0.18, 0.06), Color(0.9, 0.86, 0.7), Finish.LAMP)
		_house_box(surface, Vector3(side * 0.84, 0.8, 3.57), Vector3(0.3, 0.2, 0.06), Color(0.75, 0.04, 0.03), Finish.LAMP)
		_house_box(surface, Vector3(side * 1.21, 1.3, 1.25), Vector3(0.04, 0.13, 4.4), Color(0.35, 0.40, 0.45), Finish.METAL)
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.43
		wheel.bottom_radius = 0.43
		wheel.height = 0.3
		wheel.radial_segments = 24
		var hub := CylinderMesh.new()
		hub.top_radius = 0.24
		hub.bottom_radius = 0.24
		hub.height = 0.32
		hub.radial_segments = 16
		for z in [-2.25, 1.65, 2.75]:
			_append_mesh(surface, wheel, Vector3(side * 1.16, 0.43, z), dark, Finish.RUBBER, Vector3(0, 0, PI / 2.0))
			_append_mesh(surface, hub, Vector3(side * 1.17, 0.43, z), Color(0.62, 0.63, 0.64), Finish.METAL, Vector3(0, 0, PI / 2.0))
	surface.set_material(_model_material())
	truck_model = surface.commit()
	return truck_model


static func industrial_mesh(style_index: int) -> ArrayMesh:
	if industrial_meshes.has(style_index):
		return industrial_meshes[style_index]
	var variant := style_index % 4
	var kind := floori(float(style_index) / 4.0)
	var width := 10.0 + variant * 0.6
	var depth := 14.0 + variant * 1.4
	var height := 4.8 + variant * 0.45
	var wall_colors := [
		Color(0.62, 0.65, 0.64), Color(0.59, 0.59, 0.55),
		Color(0.70, 0.72, 0.70), Color(0.57, 0.61, 0.62),
		Color(0.66, 0.65, 0.61)
	]
	var wall: Color = wall_colors[kind]
	var roof := Color(0.32, 0.35, 0.36)
	var metal := Color(0.46, 0.49, 0.49)
	var door := Color(0.27, 0.30, 0.31)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_house_box(surface, Vector3(0, height / 2.0, 0), Vector3(width, height, depth), wall, Finish.CORRUGATED if kind in [0, 2, 3] else Finish.RENDER)
	_house_box(surface, Vector3(0, height + 0.15, 0), Vector3(width + 0.5, 0.3, depth + 0.5), roof, Finish.CORRUGATED)
	var bays := 2 + variant % 3
	for bay in bays:
		var z := (float(bay) - float(bays - 1) / 2.0) * 3.6
		_house_box(surface, Vector3(width / 2.0 + 0.04, 1.55, z), Vector3(0.08, 3.1, 2.6), door, Finish.WEATHERBOARD)
		_house_box(surface, Vector3(width / 2.0 + 0.1, 3.45, z), Vector3(0.12, 0.25, 2.8), metal, Finish.METAL)
	_house_box(surface, Vector3(width / 2.0 + 0.06, height - 0.45, 0), Vector3(0.1, 0.45, depth * 0.8), GLASS, Finish.GLASS)
	match kind:
		0:
			for z in [-depth * 0.3, 0.0, depth * 0.3]:
				_house_box(surface, Vector3(0, height + 0.35, z), Vector3(width * 0.55, 0.14, 1.2), Color(0.51, 0.59, 0.61), Finish.CORRUGATED)
		1:
			for stack in 1 + variant % 3:
				var chimney := CylinderMesh.new()
				chimney.top_radius = 0.4
				chimney.bottom_radius = 0.5
				chimney.height = 3.0 + variant * 0.7
				chimney.radial_segments = 12
				_append_mesh(surface, chimney, Vector3(-width * 0.25, height + chimney.height / 2.0, (stack - 1) * 2.0), metal, Finish.METAL)
			_house_box(surface, Vector3(-width * 0.2, height + 0.7, depth * 0.25), Vector3(3.0, 1.4, 3.0), roof, Finish.CORRUGATED)
		2:
			_house_box(surface, Vector3(width / 2.0 + 0.8, 3.7, 0), Vector3(1.7, 0.25, depth * 0.9), roof, Finish.CORRUGATED)
			for z in [-depth * 0.35, depth * 0.35]:
				_house_box(surface, Vector3(width / 2.0 + 1.5, 1.85, z), Vector3(0.18, 3.7, 0.18), metal, Finish.METAL)
		3:
			for tank in 2 + variant % 2:
				var silo := CylinderMesh.new()
				silo.top_radius = 1.15
				silo.bottom_radius = 1.15
				silo.height = 3.5 + variant * 0.5
				silo.radial_segments = 16
				_append_mesh(surface, silo, Vector3(-width * 0.2, height + silo.height / 2.0, (tank - 0.5) * 3.0), metal, Finish.METAL)
		_:
			_house_box(surface, Vector3(-width * 0.2, height + 1.7, -depth * 0.2), Vector3(width * 0.55, 3.4, depth * 0.45), wall, Finish.CORRUGATED if kind in [0, 2, 3] else Finish.RENDER)
			_house_box(surface, Vector3(width * 0.08, height + 1.9, -depth * 0.2), Vector3(0.1, 1.3, depth * 0.35), GLASS, Finish.GLASS)
			_house_box(surface, Vector3(-width * 0.2, height + 3.5, -depth * 0.2), Vector3(width * 0.6, 0.2, depth * 0.5), roof, Finish.CORRUGATED)
	surface.set_material(_model_material())
	var mesh := surface.commit()
	industrial_meshes[style_index] = mesh
	return mesh


static func _house_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, finish: int = Finish.RENDER) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var along := Vector3.UP.cross(normal).normalized()
	var up := normal.cross(along)
	for vertex: Vector3 in [a, c, b]:
		surface.set_normal(normal)
		surface.set_color(color)
		surface.set_uv(Vector2(vertex.dot(along), vertex.dot(up)))
		surface.set_uv2(Vector2(finish, 0.0))
		surface.add_vertex(vertex)


static func _finish_mesh(surface: SurfaceTool) -> ArrayMesh:
	surface.set_material(_model_material())
	return surface.commit()


static func _begin() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


static func _post(surface: SurfaceTool, at: Vector3, radius: float, height: float, color: Color, finish: int, rotation: Vector3 = Vector3.ZERO) -> void:
	var post := CylinderMesh.new()
	post.top_radius = radius * 0.8
	post.bottom_radius = radius
	post.height = height
	post.radial_segments = 10
	post.rings = 0
	_append_mesh(surface, post, at, color, finish, rotation)


## Timber power pole with cross-arm and insulators. The lamp arm points along +X.
static func power_pole_mesh(has_lamp: bool) -> ArrayMesh:
	var key := "pole_lamp" if has_lamp else "pole"
	if prop_meshes.has(key):
		return prop_meshes[key]
	var surface := _begin()
	var timber := Color(0.46, 0.39, 0.32)
	_post(surface, Vector3(0, 4.6, 0), 0.16, 9.2, timber, Finish.TIMBER)
	_house_box(surface, Vector3(0, POWER_LINE_HEIGHT - 0.2, 0), Vector3(2.2, 0.12, 0.12), timber, Finish.TIMBER)
	for x in POWER_LINE_OFFSETS:
		_post(surface, Vector3(x, POWER_LINE_HEIGHT - 0.07, 0), 0.05, 0.16, Color(0.75, 0.75, 0.72), Finish.METAL)
	if has_lamp:
		_post(surface, Vector3(0.9, 7.1, 0), 0.045, 1.9, Color(0.5, 0.52, 0.53), Finish.METAL, Vector3(0, 0, -PI / 2.0 + 0.18))
		_house_box(surface, Vector3(1.95, 7.25, 0), Vector3(0.6, 0.12, 0.26), Color(0.5, 0.52, 0.53), Finish.METAL)
		_house_box(surface, Vector3(1.97, 7.17, 0), Vector3(0.45, 0.06, 0.2), Color(1.0, 0.86, 0.62), Finish.LAMP)
	prop_meshes[key] = _finish_mesh(surface)
	return prop_meshes[key]


## Sagging conductors spanning one straight route section along -Z.
static func power_line_mesh(length: float) -> ArrayMesh:
	if prop_meshes.has("wires"):
		return prop_meshes["wires"]
	var surface := _begin()
	const PIECES := 6
	for x in POWER_LINE_OFFSETS:
		for i in PIECES:
			var from := Vector3(x, _wire_height(float(i) / PIECES), -length * i / PIECES)
			var to := Vector3(x, _wire_height(float(i + 1) / PIECES), -length * (i + 1) / PIECES)
			_house_box(surface, (from + to) / 2.0, Vector3(0.025, 0.025, from.distance_to(to)), Color(0.12, 0.12, 0.12), Finish.RUBBER, Vector3(asin((to.y - from.y) / from.distance_to(to)), 0, 0))
	prop_meshes["wires"] = _finish_mesh(surface)
	return prop_meshes["wires"]


static func _wire_height(t: float) -> float:
	return POWER_LINE_HEIGHT - 1.6 * t * (1.0 - t)


## Steel highway light with its arm along +X.
static func highway_lamp_mesh() -> ArrayMesh:
	if prop_meshes.has("highway_lamp"):
		return prop_meshes["highway_lamp"]
	var surface := _begin()
	var steel := Color(0.60, 0.62, 0.63)
	_post(surface, Vector3(0, 5.0, 0), 0.13, 10.0, steel, Finish.METAL)
	_post(surface, Vector3(1.3, 10.1, 0), 0.06, 2.7, steel, Finish.METAL, Vector3(0, 0, -PI / 2.0 + 0.1))
	_house_box(surface, Vector3(2.8, 10.22, 0), Vector3(0.8, 0.12, 0.3), steel, Finish.METAL)
	_house_box(surface, Vector3(2.8, 10.14, 0), Vector3(0.6, 0.06, 0.24), Color(1.0, 0.86, 0.62), Finish.LAMP)
	prop_meshes["highway_lamp"] = _finish_mesh(surface)
	return prop_meshes["highway_lamp"]


## Paling fence behind a pair of house blocks: the rear run and one boundary.
static func fence_mesh(length: float) -> ArrayMesh:
	if prop_meshes.has("fence"):
		return prop_meshes["fence"]
	var surface := _begin()
	var timber := Color(0.56, 0.49, 0.41)
	_house_box(surface, Vector3(0, 0.75, 0), Vector3(0.05, 1.7, length), timber, Finish.TIMBER)
	_house_box(surface, Vector3(3.4, 0.75, length / 2.0), Vector3(6.8, 1.7, 0.05), timber, Finish.TIMBER)
	prop_meshes["fence"] = _finish_mesh(surface)
	return prop_meshes["fence"]


## Reflective sign board on two posts, facing +Z.
static func sign_mesh(size: Vector2, color: Color) -> ArrayMesh:
	var key := [size, color]
	if prop_meshes.has(key):
		return prop_meshes[key]
	var surface := _begin()
	var steel := Color(0.55, 0.57, 0.58)
	for side in [-1, 1]:
		_post(surface, Vector3(side * size.x * 0.32, SIGN_HEIGHT / 2.0, -0.08), 0.06, SIGN_HEIGHT, steel, Finish.METAL)
	_house_box(surface, Vector3(0, SIGN_HEIGHT, 0), Vector3(size.x, size.y, 0.05), Color(0.92, 0.93, 0.92))
	_house_box(surface, Vector3(0, SIGN_HEIGHT, 0.02), Vector3(size.x - 0.12, size.y - 0.12, 0.05), color)
	prop_meshes[key] = _finish_mesh(surface)
	return prop_meshes[key]


## Queensland speed sign: white board with a red ring, facing +Z.
static func speed_sign_mesh() -> ArrayMesh:
	if prop_meshes.has("speed"):
		return prop_meshes["speed"]
	var surface := _begin()
	_post(surface, Vector3(0, 1.3, -0.06), 0.04, 2.6, Color(0.55, 0.57, 0.58), Finish.METAL)
	_house_box(surface, Vector3(0, 2.3, 0), Vector3(0.8, 1.0, 0.04), Color(0.95, 0.95, 0.93))
	for ring in [[0.36, 0.05, Color(0.80, 0.04, 0.05)], [0.28, 0.06, Color(0.95, 0.95, 0.93)]]:
		var disc := CylinderMesh.new()
		disc.top_radius = ring[0]
		disc.bottom_radius = ring[0]
		disc.height = ring[1]
		disc.radial_segments = 28
		disc.rings = 0
		_append_mesh(surface, disc, Vector3(0, 2.3, 0.01), ring[2], Finish.RENDER, Vector3(PI / 2.0, 0, 0))
	prop_meshes["speed"] = _finish_mesh(surface)
	return prop_meshes["speed"]


## One length of twin-tube road tunnel, running along -Z from its origin.
static func tunnel_mesh(length: float, inner: float, outer: float, height: float) -> ArrayMesh:
	if prop_meshes.has("tunnel"):
		return prop_meshes["tunnel"]
	var surface := _begin()
	var concrete := Color(0.50, 0.50, 0.49)
	var panel := Color(0.80, 0.80, 0.77)
	var middle := -length / 2.0
	var span := length + 2.0
	_house_box(surface, Vector3(0, height / 2.0, middle), Vector3(inner * 2.0, height, span), concrete)
	_house_box(surface, Vector3(0, height + 0.4, middle), Vector3(outer * 2.0 + 2.0, 0.8, span), Color(0.30, 0.30, 0.30))
	for side: int in [-1, 1]:
		_house_box(surface, Vector3(side * (outer + 0.5), height / 2.0, middle), Vector3(1.0, height, span), concrete)
		# Pale panels line the lower walls, as in real tunnels.
		_house_box(surface, Vector3(side * (inner + 0.03), 1.7, middle), Vector3(0.06, 2.6, span), panel, Finish.METAL)
		_house_box(surface, Vector3(side * (outer - 0.03), 1.7, middle), Vector3(0.06, 2.6, span), panel, Finish.METAL)
	prop_meshes["tunnel"] = _finish_mesh(surface)
	return prop_meshes["tunnel"]


## Concrete wall above and beside the two openings of a tunnel, facing +Z.
static func tunnel_portal_mesh(inner: float, outer: float, height: float, top: float, wing: float) -> ArrayMesh:
	if prop_meshes.has("portal"):
		return prop_meshes["portal"]
	var surface := _begin()
	var concrete := Color(0.58, 0.57, 0.54)
	_house_box(surface, Vector3(0, (height + top) / 2.0, 0), Vector3(outer * 2.0, top - height, 1.2), concrete)
	_house_box(surface, Vector3(0, height / 2.0, 0), Vector3(inner * 2.0, height, 1.4), concrete)
	for side: int in [-1, 1]:
		# Retaining walls step down with the slope of the hill.
		for step in 4:
			var width := (wing - outer) / 4.0
			var wall := top * (1.0 - step / 4.0) + (0.9 if step > 0 else 0.0)
			_house_box(surface, Vector3(side * (outer + width * (step + 0.5)), wall / 2.0, 0), Vector3(width, wall, 1.2), concrete)
	prop_meshes["portal"] = _finish_mesh(surface)
	return prop_meshes["portal"]


## The ridge over one length of tunnel: level in the middle, sloping to the sides.
static func ridge_mesh(length: float, crest: float, foot: float, height: float, clearance: float) -> ArrayMesh:
	if prop_meshes.has("ridge"):
		return prop_meshes["ridge"]
	var surface := _begin()
	var back := -length - 0.5
	for side: int in [-1, 1]:
		var top := [Vector3(0, height, 0.5), Vector3(0, height, back)]
		var shoulder := [Vector3(side * crest, height, 0.5), Vector3(side * crest, height, back)]
		var bottom := [Vector3(side * foot, clearance, 0.5), Vector3(side * foot, clearance, back)]
		for strip: Array in [[top, shoulder], [shoulder, bottom]]:
			var a: Vector3 = strip[0][0]
			var b: Vector3 = strip[1][0]
			var c: Vector3 = strip[1][1]
			var d: Vector3 = strip[0][1]
			if side < 0:
				_house_triangle(surface, a, d, c, Color.WHITE)
				_house_triangle(surface, a, c, b, Color.WHITE)
			else:
				_house_triangle(surface, a, b, c, Color.WHITE)
				_house_triangle(surface, a, c, d, Color.WHITE)
	prop_meshes["ridge"] = surface.commit()
	return prop_meshes["ridge"]


## Parapet along one side of a bridge.
static func parapet_mesh(length: float) -> ArrayMesh:
	if prop_meshes.has("parapet"):
		return prop_meshes["parapet"]
	var surface := _begin()
	var steel := Color(0.62, 0.64, 0.65)
	_house_box(surface, Vector3(0, 0.35, -length / 2.0), Vector3(0.35, 0.8, length + 0.6), Color(0.66, 0.65, 0.62))
	_house_box(surface, Vector3(0, 1.15, -length / 2.0), Vector3(0.08, 0.08, length + 0.6), steel, Finish.METAL)
	for i in 5:
		_house_box(surface, Vector3(0, 0.95, -length * (i + 0.5) / 5.0), Vector3(0.08, 0.5, 0.08), steel, Finish.METAL)
	prop_meshes["parapet"] = _finish_mesh(surface)
	return prop_meshes["parapet"]


## Adds a tower with rows of windows. `cell` is the width and height of each window bay.
static func append_tower(surface: SurfaceTool, at: Vector3, size: Vector3, color: Color, cell: Vector2, random: RandomNumberGenerator) -> void:
	_house_box(surface, at + Vector3(0, size.y / 2.0, 0), size, color)
	_house_box(surface, at + Vector3(0, size.y + 1.0, 0), Vector3(size.x * 0.5, 2.0, size.z * 0.5), color.darkened(0.25))
	for face in 4:
		var turn := Basis(Vector3.UP, face * PI / 2.0)
		var width := size.x if face % 2 == 0 else size.z
		var depth := size.z if face % 2 == 0 else size.x
		var columns := maxi(1, floori((width - 1.0) / cell.x))
		var rows := maxi(1, floori((size.y - 3.5) / cell.y))
		for row in rows:
			for column in columns:
				var x := (column - (columns - 1) / 2.0) * cell.x
				var y := 3.5 + row * cell.y
				var corners: Array[Vector3] = []
				for corner in [Vector2(-0.42, 0.0), Vector2(0.42, 0.0), Vector2(0.42, 0.68), Vector2(-0.42, 0.68)]:
					corners.append(Vector3(x + corner.x * cell.x, y + corner.y * cell.y, depth / 2.0 + 0.05))
				var glass := Vector2(Finish.GLASS, random.randf())
				for index: int in [0, 2, 1, 0, 3, 2]:
					surface.set_normal(turn * Vector3.BACK)
					surface.set_color(GLASS)
					surface.set_uv(Vector2(corners[index].x, corners[index].y))
					surface.set_uv2(glass)
					surface.add_vertex(at + turn * corners[index])


## Apartments and offices lining the inner-city streets, fronted towards +X.
static func city_mesh(style_index: int) -> ArrayMesh:
	var key := "city%d" % style_index
	if prop_meshes.has(key):
		return prop_meshes[key]
	var random := RandomNumberGenerator.new()
	random.seed = 4006 + style_index
	var surface := _begin()
	var colors := [Color(0.72, 0.70, 0.66), Color(0.55, 0.36, 0.28), Color(0.60, 0.64, 0.67), Color(0.80, 0.78, 0.73)]
	var size := Vector3(11.0, 3.5 + 3.2 * (2 + style_index % 5), 19.0)
	append_tower(surface, Vector3.ZERO, size, colors[style_index % colors.size()], Vector2(3.0, 3.2), random)
	# Glazed shopfronts under an awning.
	_house_box(surface, Vector3(size.x / 2.0 + 0.03, 1.45, 0), Vector3(0.1, 2.5, size.z - 2.0), GLASS, Finish.GLASS)
	_house_box(surface, Vector3(size.x / 2.0 + 1.0, 3.05, 0), Vector3(2.0, 0.18, size.z), Color(0.25, 0.27, 0.28), Finish.METAL)
	prop_meshes[key] = _finish_mesh(surface)
	return prop_meshes[key]


## Brisbane's central towers in one mesh, for viewing from a distance.
static func skyline_mesh() -> ArrayMesh:
	if prop_meshes.has("skyline"):
		return prop_meshes["skyline"]
	var random := RandomNumberGenerator.new()
	random.seed = 4000
	var surface := _begin()
	var colors := [Color(0.60, 0.63, 0.66), Color(0.50, 0.54, 0.58), Color(0.70, 0.68, 0.64), Color(0.40, 0.46, 0.52)]
	for x in 6:
		for z in 5:
			var central := 1.0 - Vector2(x - 2.5, z - 2.0).length() / 3.6
			var height := 35.0 + maxf(central, 0.0) * random.randf_range(70.0, 190.0)
			var at := Vector3((x - 2.5) * 34.0 + random.randf_range(-5.0, 5.0), 0, (z - 2.0) * 34.0 + random.randf_range(-5.0, 5.0))
			var size := Vector3(random.randf_range(16.0, 24.0), height, random.randf_range(16.0, 24.0))
			append_tower(surface, at, size, colors[random.randi() % colors.size()], Vector2(5.0, 7.0), random)
	prop_meshes["skyline"] = _finish_mesh(surface)
	return prop_meshes["skyline"]


## A slide and swings for the park beside the start of the ride.
static func playground_mesh() -> ArrayMesh:
	if prop_meshes.has("playground"):
		return prop_meshes["playground"]
	var surface := _begin()
	var red := Color(0.80, 0.16, 0.10)
	var blue := Color(0.12, 0.34, 0.66)
	_house_box(surface, Vector3(0, 0.02, 0), Vector3(13, 0.08, 9), Color(0.62, 0.50, 0.34))
	for x in [-5.0, -3.4]:
		for z in [-0.8, 0.8]:
			_house_box(surface, Vector3(x, 1.5, z), Vector3(0.14, 3.0, 0.14), blue, Finish.METAL)
	_house_box(surface, Vector3(-4.2, 1.5, 0), Vector3(1.7, 0.12, 1.7), red, Finish.METAL)
	_house_box(surface, Vector3(-4.2, 3.1, 0), Vector3(2.2, 0.12, 2.2), red, Finish.METAL)
	_house_box(surface, Vector3(-2.1, 0.8, 0), Vector3(3.0, 0.1, 0.7), Color(0.90, 0.70, 0.10), Finish.METAL, Vector3(0, 0, -0.5))
	for x in [1.2, 5.2]:
		for z in [-1.0, 1.0]:
			_house_box(surface, Vector3(x, 1.25, z * 0.5), Vector3(0.1, 2.7, 0.1), blue, Finish.METAL, Vector3(-z * 0.38, 0, 0))
	_house_box(surface, Vector3(3.2, 2.45, 0), Vector3(4.2, 0.1, 0.1), blue, Finish.METAL)
	for x in [2.4, 4.0]:
		_house_box(surface, Vector3(x, 0.6, 0), Vector3(0.5, 0.06, 0.25), red, Finish.METAL)
		for side in [-0.22, 0.22]:
			_house_box(surface, Vector3(x + side, 1.5, 0), Vector3(0.03, 1.85, 0.03), Color(0.5, 0.5, 0.5), Finish.METAL)
	prop_meshes["playground"] = _finish_mesh(surface)
	return prop_meshes["playground"]


## Eucalypts (0-2), a rounder street tree (3) and a shrub (4).
static func tree_mesh(variant: int) -> ArrayMesh:
	var key := "tree%d" % variant
	if prop_meshes.has(key):
		return prop_meshes[key]
	var random := RandomNumberGenerator.new()
	random.seed = 310 + variant
	var surface := _begin()
	var bark := Color(0.42, 0.38, 0.32) if variant < 3 else Color(0.16, 0.12, 0.085)
	var leaf := [Color(0.125, 0.165, 0.075), Color(0.105, 0.150, 0.080), Color(0.150, 0.175, 0.080), Color(0.070, 0.135, 0.035), Color(0.085, 0.150, 0.045)][variant] as Color
	if variant == 4:
		for i in 3:
			_leaf_cluster(surface, random, Vector3(random.randf_range(-0.5, 0.5), 0.5, random.randf_range(-0.5, 0.5)), Vector3(0.65, 0.5, 0.65), 12, 0.95, leaf, 0.3)
	else:
		var trunk_height: float = [4.6, 3.6, 5.6, 2.2][variant]
		var lean := Vector3(random.randf_range(-0.5, 0.5), 0, random.randf_range(-0.5, 0.5))
		var fork := lean + Vector3.UP * trunk_height
		_limb(surface, Vector3(0, -0.4, 0), fork, 0.24, 0.15, bark)
		var limbs := 6 if variant < 3 else 5
		for i in limbs:
			var around := TAU * i / limbs + random.randf_range(-0.4, 0.4)
			var reach := random.randf_range(1.1, 2.5) if variant < 3 else random.randf_range(0.8, 1.4)
			var rise := random.randf_range(1.2, 4.0) if variant < 3 else random.randf_range(0.7, 2.0)
			var tip := fork + Vector3(cos(around) * reach, rise, sin(around) * reach)
			_limb(surface, fork - Vector3.UP * random.randf_range(0.0, 1.0), tip, 0.10, 0.04, bark)
			_leaf_cluster(surface, random, tip, Vector3(1.35, 0.9, 1.35), 15, 1.7, leaf.lerp(leaf * 1.35, random.randf()), 1.0)
		_leaf_cluster(surface, random, fork + Vector3(0, 2.6 if variant < 3 else 1.7, 0), Vector3(1.3, 1.1, 1.3), 15, 1.7, leaf, 1.0)
	surface.set_material(Surfaces.foliage_material())
	prop_meshes[key] = surface.commit()
	return prop_meshes[key]


static func _limb(surface: SurfaceTool, from: Vector3, to: Vector3, start_radius: float, end_radius: float, color: Color) -> void:
	const SIDES := 7
	var direction := (to - from).normalized()
	var right := direction.cross(Vector3.FORWARD if absf(direction.z) < 0.9 else Vector3.RIGHT).normalized()
	var forward := right.cross(direction)
	for i in SIDES:
		var corners: Array[Array] = []
		for step in [0, 1]:
			var normal := right.rotated(direction, TAU * (i + step) / SIDES)
			corners.append([from + normal * start_radius, normal, Vector2(float(i + step) / SIDES, 0)])
			corners.append([to + normal * end_radius, normal, Vector2(float(i + step) / SIDES, from.distance_to(to))])
		for index in [0, 1, 2, 2, 1, 3]:
			surface.set_normal(corners[index][1])
			surface.set_color(color)
			surface.set_uv(corners[index][2])
			surface.set_uv2(Vector2.ZERO)
			surface.add_vertex(corners[index][0])


static func _leaf_cluster(surface: SurfaceTool, random: RandomNumberGenerator, center: Vector3, radii: Vector3, count: int, size: float, color: Color, sway: float) -> void:
	for i in count:
		var offset := Vector3(random.randfn(), random.randfn(), random.randfn()).normalized() * pow(random.randf(), 0.4)
		var at := center + offset * radii
		var basis := Basis.from_euler(Vector3(random.randf_range(-0.6, 0.6), random.randf() * TAU, random.randf_range(-0.4, 0.4)))
		# Normals point out of the cluster so the crown is shaded as one volume.
		var normal := (offset + Vector3.UP * 0.45).normalized()
		var half := size * random.randf_range(0.4, 0.6)
		# Inner and lower leaves receive less light.
		var shade := color * (0.55 + 0.30 * offset.length() + 0.22 * offset.y)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			surface.set_normal(normal)
			surface.set_color(shade)
			surface.set_uv(Vector2(corner.x, -corner.y) * 0.5 + Vector2(0.5, 0.5))
			surface.set_uv2(Vector2(1.0, sway))
			surface.add_vertex(at + basis * Vector3(corner.x * half, corner.y * half, 0))


## Gives each car its own paint without duplicating the rest of the model.
static func paint_car(car: Node, index: int) -> void:
	paint_vehicle(car, "Car paint", CAR_COLORS[index % CAR_COLORS.size()])


## Repaints the surfaces called `paint_name`, or restores the original paint
## when `color` is null. The shared imported materials are never changed.
static func paint_vehicle(vehicle: Node, paint_name: String, color: Variant) -> void:
	for mesh: MeshInstance3D in vehicle.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if _base_name(source) != paint_name:
				continue
			if color == null:
				mesh.set_surface_override_material(surface, null)
				continue
			var key := "%s %s" % [paint_name, (color as Color).to_html()]
			if not car_paints.has(key):
				var paint: BaseMaterial3D = source.duplicate()
				paint.albedo_color = color
				car_paints[key] = paint
			mesh.set_surface_override_material(surface, car_paints[key])


## The box around a model's meshes, in the model's own space.
static func model_bounds(model: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var to_model := instance.transform
		var parent := instance.get_parent()
		while parent != model and parent is Node3D:
			to_model = (parent as Node3D).transform * to_model
			parent = parent.get_parent()
		var box := to_model * instance.mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


## Blender numbers repeated material names, so "Lamps.001" is also "Lamps".
static func _base_name(material: Material) -> String:
	return material.resource_name.get_slice(".", 0) if material != null else ""


static func police_car(lights: Array[StandardMaterial3D]) -> Node3D:
	return _patrol_vehicle(POLICE_CAR_MODEL, "police car", lights)


static func police_motorcycle(lights: Array[StandardMaterial3D]) -> Node3D:
	return _patrol_vehicle(POLICE_MOTORCYCLE_MODEL, "police motorcycle", lights)


## A police vehicle: the detailed model, then `Distant`, which stands in for it
## beyond a short range. The beacons flash on both.
static func _patrol_vehicle(scene: PackedScene, key: String, lights: Array[StandardMaterial3D]) -> Node3D:
	var vehicle := Node3D.new()
	var model: Node3D = scene.instantiate()
	vehicle.add_child(model)
	var distant := MeshInstance3D.new()
	distant.name = "Distant"
	distant.mesh = distant_vehicle_mesh(model, key)
	distant.hide()
	vehicle.add_child(distant)
	_light_beacons(model, lights, distant)
	return vehicle


static func ambulance(lights: Array[StandardMaterial3D]) -> Node3D:
	var van: Node3D = AMBULANCE_MODEL.instantiate()
	_light_beacons(van, lights)
	return van


## Gives a model's red and blue beacons materials of their own, returned in that
## order in `lights` so that they can flash. Copies of them go on `distant`.
static func _light_beacons(model: Node3D, lights: Array[StandardMaterial3D], distant: Node3D = null) -> void:
	var beacons := {
		"Beacon red": _lamp_material(Color(1.0, 0.05, 0.04), 0.0),
		"Beacon blue": _lamp_material(Color(0.1, 0.25, 1.0), 0.0)
	}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var beacon: StandardMaterial3D = beacons.get(_base_name(mesh.mesh.surface_get_material(surface)))
			if beacon == null:
				continue
			mesh.set_surface_override_material(surface, beacon)
			if distant != null:
				var copy := MeshInstance3D.new()
				var shape := ArrayMesh.new()
				shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.mesh.surface_get_arrays(surface))
				copy.mesh = shape
				copy.material_override = beacon
				copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				copy.transform = mesh.transform
				distant.add_child(copy)
	lights.append(beacons["Beacon red"])
	lights.append(beacons["Beacon blue"])


static func _lamp_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = 0.3
	return material


## A copy of a vehicle merged into at most three surfaces, for use at a distance.
## The detailed models need a draw call for every material.
static func distant_vehicle_mesh(model: Node3D, key: String) -> ArrayMesh:
	if distant_meshes.has(key):
		return distant_meshes[key]
	var groups: Dictionary = {}
	for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var to_model := instance.transform
		var parent := instance.get_parent()
		while parent != model and parent is Node3D:
			to_model = (parent as Node3D).transform * to_model
			parent = parent.get_parent()
		for surface in instance.mesh.get_surface_count():
			var source := instance.get_active_material(surface) as BaseMaterial3D
			var material_name := _base_name(instance.mesh.surface_get_material(surface))
			# These flash, so they are added separately.
			if material_name.begins_with("Beacon"):
				continue
			var lamp: Variant = VEHICLE_LAMPS.get(material_name)
			if not groups.has(lamp):
				groups[lamp] = SurfaceTool.new()
				groups[lamp].begin(Mesh.PRIMITIVE_TRIANGLES)
			var arrays := instance.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for index in arrays[Mesh.ARRAY_INDEX]:
				groups[lamp].set_color(source.albedo_color)
				groups[lamp].set_normal((to_model.basis * normals[index]).normalized())
				groups[lamp].add_vertex(to_model * vertices[index])
	# The importer class also builds the reduced levels of detail.
	var merged := ImporterMesh.new()
	for lamp: Variant in groups:
		groups[lamp].index()
		merged.add_surface(Mesh.PRIMITIVE_TRIANGLES, groups[lamp].commit_to_arrays(), [], {}, _distant_material(lamp))
	merged.generate_lods(60.0, 25.0, [])
	distant_meshes[key] = merged.get_mesh()
	return distant_meshes[key]


static func _distant_material(lamp: Variant) -> StandardMaterial3D:
	if not distant_materials.has(lamp):
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.35
		if lamp != null:
			material.emission_enabled = true
			material.emission = lamp
		distant_materials[lamp] = material
	return distant_materials[lamp]


## Makes imported lamp materials glow. They are shared, so this covers all traffic.
static func set_vehicle_lights(models: Array[PackedScene], night: bool) -> void:
	for scene in models:
		var model := scene.instantiate()
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
				if material != null and VEHICLE_LAMPS.has(_base_name(material)):
					material.emission_enabled = true
					material.emission = VEHICLE_LAMPS[_base_name(material)]
					material.emission_energy_multiplier = 3.0 if night else 0.25
		model.free()
	for lamp: Variant in distant_materials:
		if lamp != null:
			distant_materials[lamp].emission_energy_multiplier = 3.0 if night else 0.25
