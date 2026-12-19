shader_type spatial;
// Roads, road markings, concrete, grass and water. Textures are mapped in route space,
// so they run continuously across sections while the world moves past the bike.

const int ASPHALT = 0;
const int MARKING = 1;
const int CONCRETE = 2;
const int GRASS = 3;
const int WATER = 4;

uniform int surface = 0;
uniform float lane_phase = 0.0;
uniform float wheel_wear = 1.0;
uniform mat4 world_to_route = mat4(1.0);
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;

varying highp vec2 route_position;
varying float across;

void vertex() {
	route_position = (world_to_route * MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	across = VERTEX.x;
}

void fragment() {
	highp vec2 p = route_position;
	float broad = texture(noise_tex, p / 61.0).r;
	float patches = texture(noise_tex, p / 11.0).r;
	float grain = texture(grain_tex, p / 1.7).r;
	float coarse = texture(grain_tex, p / 7.3).r;
	vec3 color;
	float rough = 0.9;
	if (surface == ASPHALT) {
		color = vec3(0.084, 0.083, 0.083) * (0.72 + 0.56 * broad);
		color *= 0.45 + 0.65 * smoothstep(0.25, 0.75, grain) + 0.45 * smoothstep(0.25, 0.75, coarse);
		SPECULAR = 0.22;
		color += vec3(0.05) * smoothstep(0.66, 0.85, grain);
		// Tyres polish two tracks in each lane; oil darkens the middle.
		float lane = abs(fract((across - lane_phase) / 3.6 + 0.5) - 0.5) * 3.6;
		float tracks = smoothstep(0.42, 0.0, abs(lane - 0.82)) * wheel_wear;
		float oil = smoothstep(0.4, 0.0, lane) * wheel_wear;
		color *= 1.0 + 0.16 * tracks - 0.25 * oil * patches;
		rough = 0.92 - 0.08 * tracks;
		// Sealed cracks and repair patches.
		float crack = abs(texture(noise_tex, p / 23.0 + 0.37).r - 0.5);
		color *= mix(0.5, 1.0, smoothstep(0.0, 0.006, crack + 0.02 * step(broad, 0.5)));
		color *= mix(0.8, 1.0, smoothstep(0.35, 0.36, texture(noise_tex, p / 37.0 + 0.11).r));
	} else if (surface == MARKING) {
		color = vec3(0.62, 0.62, 0.58) * (0.8 + 0.3 * patches);
		color = mix(color, vec3(0.10), smoothstep(0.60, 0.74, grain * 0.6 + patches * 0.5) * 0.4);
		rough = 0.6;
	} else if (surface == CONCRETE) {
		color = vec3(0.34, 0.33, 0.30) * (0.7 + 0.35 * patches + 0.3 * grain);
		color *= mix(0.75, 1.0, smoothstep(0.25, 0.5, broad));
	} else if (surface == WATER) {
		// The Brisbane River is a silty brown-green.
		color = vec3(0.060, 0.062, 0.040) * (0.8 + 0.4 * broad);
		vec2 ripple = vec2(patches, texture(noise_tex, p.yx / 9.0 + 0.5).r) - 0.5;
		NORMAL = normalize(NORMAL + vec3(ripple.x, 0.0, ripple.y) * 0.12);
		rough = 0.12;
		SPECULAR = 0.6;
	} else {
		vec3 lush = vec3(0.075, 0.125, 0.028);
		vec3 dry = vec3(0.21, 0.185, 0.075);
		color = mix(lush, dry, smoothstep(0.38, 0.72, broad * 0.6 + patches * 0.45));
		color *= 0.45 + 0.65 * grain + 0.45 * coarse;
		color = mix(color, vec3(0.17, 0.115, 0.065), smoothstep(0.68, 0.82, patches * 0.7 + coarse * 0.35) * 0.6);
		rough = 1.0;
		SPECULAR = 0.1;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
}
