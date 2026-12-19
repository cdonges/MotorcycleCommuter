extends RefCounted
## Shared procedural textures and shader materials.

enum Finish { RENDER, WEATHERBOARD, BRICK, CORRUGATED, TILE, GLASS, METAL, RUBBER, LAMP, TIMBER }
enum Ground { ASPHALT, MARKING, CONCRETE, GRASS, WATER }

const SKY_SHADER = preload("res://src/shaders/sky.gdshader")
const GROUND_SHADER = preload("res://src/shaders/ground.gdshader")
const BUILDING_SHADER = preload("res://src/shaders/building.gdshader")
const FOLIAGE_SHADER = preload("res://src/shaders/foliage.gdshader")

static var textures: Dictionary = {}
static var ground_materials: Dictionary = {}
static var building: ShaderMaterial
static var foliage: ShaderMaterial
static var sky: ShaderMaterial
static var pool: StandardMaterial3D


static func noise_texture() -> Texture2D:
	return _noise("noise", 0.012, 5, 7)


static func grain_texture() -> Texture2D:
	return _noise("grain", 0.11, 3, 23)


static func _noise(key: String, frequency: float, octaves: int, noise_seed: int) -> Texture2D:
	if not textures.has(key):
		var noise := FastNoiseLite.new()
		noise.seed = noise_seed
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = frequency
		noise.fractal_octaves = octaves
		var image := noise.get_seamless_image(512, 512)
		image.generate_mipmaps()
		textures[key] = ImageTexture.create_from_image(image)
	return textures[key]


## A spray of narrow, drooping eucalyptus leaves: brightness in RGB, shape in alpha.
static func leaf_texture() -> Texture2D:
	if not textures.has("leaf"):
		const SIZE := 256
		var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.5, 0.5, 0.5, 0.0))
		var random := RandomNumberGenerator.new()
		random.seed = 91
		for i in 150:
			var radius := sqrt(random.randf()) * 92.0
			var around := random.randf() * TAU
			var center := Vector2(SIZE, SIZE) / 2.0 + Vector2.from_angle(around) * radius
			var along := Vector2.from_angle(PI / 2.0 + random.randf_range(-1.0, 1.0))
			var length := random.randf_range(15.0, 27.0)
			var width := random.randf_range(3.0, 5.0)
			var brightness := random.randf_range(0.3, 0.9)
			for y in range(maxi(0, int(center.y - length)), mini(SIZE, int(center.y + length) + 1)):
				for x in range(maxi(0, int(center.x - length)), mini(SIZE, int(center.x + length) + 1)):
					var offset := Vector2(x, y) - center
					var t := offset.dot(along) / length
					var side := offset.dot(along.orthogonal())
					if absf(t) < 1.0 and absf(side) < width * (1.0 - t * t):
						var shade := brightness * (0.8 if side < 0.0 else 1.0)
						image.set_pixel(x, y, Color(shade, shade, shade, 1.0))
		image.generate_mipmaps()
		textures["leaf"] = ImageTexture.create_from_image(image)
	return textures["leaf"]


static func ground_material(surface: Ground, lane_phase: float = 0.0, wheel_wear: float = 1.0) -> ShaderMaterial:
	var key := [surface, lane_phase, wheel_wear]
	if not ground_materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = GROUND_SHADER
		material.set_shader_parameter("surface", surface)
		material.set_shader_parameter("lane_phase", lane_phase)
		material.set_shader_parameter("wheel_wear", wheel_wear)
		material.set_shader_parameter("noise_tex", noise_texture())
		material.set_shader_parameter("grain_tex", grain_texture())
		ground_materials[key] = material
	return ground_materials[key]


## Keeps ground textures fixed to the route as the world moves past the bike.
static func set_route_transform(world_to_route: Transform3D) -> void:
	for material: ShaderMaterial in ground_materials.values():
		material.set_shader_parameter("world_to_route", world_to_route)


static func building_material() -> ShaderMaterial:
	if building == null:
		building = ShaderMaterial.new()
		building.shader = BUILDING_SHADER
		building.set_shader_parameter("noise_tex", noise_texture())
		building.set_shader_parameter("grain_tex", grain_texture())
	return building


static func foliage_material() -> ShaderMaterial:
	if foliage == null:
		foliage = ShaderMaterial.new()
		foliage.shader = FOLIAGE_SHADER
		foliage.set_shader_parameter("leaf_tex", leaf_texture())
		foliage.set_shader_parameter("grain_tex", grain_texture())
	return foliage


static func sky_material() -> ShaderMaterial:
	if sky == null:
		sky = ShaderMaterial.new()
		sky.shader = SKY_SHADER
		sky.set_shader_parameter("noise_tex", noise_texture())
	return sky


## Additive glow used for light falling on the road. Much cheaper than real
## lights, which the Compatibility renderer limits per object.
static func light_pool_material() -> StandardMaterial3D:
	if pool == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		gradient.colors = PackedColorArray([Color(0.30, 0.245, 0.165), Color(0.14, 0.112, 0.07), Color.BLACK])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		pool = StandardMaterial3D.new()
		pool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pool.disable_fog = true
		pool.albedo_texture = texture
	return pool
