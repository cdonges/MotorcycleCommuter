shader_type spatial;
// One material for every generated building, pole, fence and truck. COLOR is the
// sRGB paint colour, UV is in metres, UV2.x selects the finish (see Surfaces.Finish)
// and UV2.y is a per-window random value.

uniform float night = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	int finish = int(UV2.x + 0.5);
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	// Sun-faded paint is less saturated than the source palette.
	color = mix(color, vec3(dot(color, vec3(0.3, 0.59, 0.11))), 0.35);
	float dirt = texture(noise_tex, UV * 0.13 + COLOR.rg).r;
	float grain = texture(grain_tex, UV * 0.9).r;
	vec2 width = fwidth(UV);
	float rough = 0.85;
	float metal = 0.0;
	float slope = 0.0; // Height gradient along UV.y or UV.x for the bump below.
	bool horizontal = true;
	vec3 glow = vec3(0.0);
	color *= 0.82 + 0.28 * dirt;
	if (finish == 1) { // Weatherboard
		float board = fract(UV.y / 0.17);
		float fade = 1.0 - smoothstep(0.03, 0.12, width.y);
		color *= mix(0.94, mix(0.35, 1.0, smoothstep(0.0, 0.14, board)), fade);
		slope = -0.30 * fade;
		rough = 0.65;
	} else if (finish == 2) { // Brick
		vec2 brick = UV / vec2(0.24, 0.086);
		brick.x += 0.5 * mod(floor(brick.y), 2.0);
		vec2 edge = min(fract(brick), 1.0 - fract(brick)) * vec2(0.24, 0.086);
		float fade = 1.0 - smoothstep(0.02, 0.07, max(width.x, width.y));
		float mortar = 1.0 - smoothstep(0.004, 0.010, min(edge.x, edge.y));
		vec3 clay = color * (0.72 + 0.5 * hash(floor(brick)));
		color = mix(color * 0.97, mix(clay, vec3(0.42, 0.40, 0.36), mortar), fade);
		color *= 0.8 + 0.35 * grain;
	} else if (finish == 3) { // Corrugated steel
		float phase = UV.x / 0.12 * TAU;
		float fade = 1.0 - smoothstep(0.02, 0.06, width.x);
		slope = cos(phase) * 0.55 * fade;
		horizontal = false;
		color *= 1.0 - 0.22 * fade * (0.5 - 0.5 * sin(phase));
		color = mix(color, vec3(0.16, 0.075, 0.035), smoothstep(0.62, 0.85, dirt) * 0.35);
		rough = 0.42;
		metal = 0.35;
	} else if (finish == 4) { // Roof tiles
		vec2 tile = UV / vec2(0.30, 0.34);
		float fade = 1.0 - smoothstep(0.04, 0.14, max(width.x, width.y));
		color *= 0.8 + 0.4 * hash(floor(tile)) * fade;
		color *= mix(0.85, mix(0.4, 1.0, smoothstep(0.0, 0.18, fract(tile.y))), fade);
		slope = cos(tile.x * TAU) * 0.35 * fade;
		horizontal = false;
	} else if (finish == 5) { // Window glass
		color = vec3(0.018, 0.024, 0.028) + vec3(0.10, 0.095, 0.085) * step(0.5, fract(UV2.y * 7.0)) * smoothstep(0.2, 0.25, fract(UV.x * 1.1));
		rough = 0.06;
		SPECULAR = 0.9;
		if (night > 0.5 && UV2.y > 0.5) {
			glow = mix(vec3(1.0, 0.60, 0.26), vec3(0.85, 0.86, 0.80), step(0.85, UV2.y)) * (0.55 + 0.5 * dirt) * 1.1;
		}
	} else if (finish == 6) { // Painted metal
		rough = 0.35;
		metal = 0.25;
	} else if (finish == 7) { // Rubber
		color *= 0.5;
		rough = 0.95;
	} else if (finish == 8) { // Lamp
		color = pow(COLOR.rgb, vec3(2.2));
		rough = 0.2;
		glow = color * (0.05 + 4.0 * night);
	} else if (finish == 9) { // Timber
		color *= 0.55 + 0.6 * texture(grain_tex, UV * vec2(2.0, 0.12)).r;
		color *= mix(1.0, 0.4, (1.0 - smoothstep(0.0, 0.1, fract(UV.x / 0.12))) * (1.0 - smoothstep(0.03, 0.09, width.x)));
	} else { // Render and concrete
		color *= 0.88 + 0.22 * grain;
	}
	if (finish < 5) {
		// Splash-back staining and contact shade near the ground.
		color *= mix(0.58, 1.0, smoothstep(0.0, 0.9, local_position.y + 0.25 * dirt));
	}
	if (slope != 0.0) {
		// Build the UV axis in view space from screen derivatives.
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec2 uv_dx = dFdx(UV);
		vec2 uv_dy = dFdy(UV);
		float det = uv_dx.x * uv_dy.y - uv_dy.x * uv_dx.y;
		vec3 axis = horizontal ? (dy * uv_dx.x - dx * uv_dy.x) : (dx * uv_dy.y - dy * uv_dx.y);
		axis *= sign(det);
		if (dot(axis, axis) > 1e-14) {
			NORMAL = normalize(NORMAL - normalize(axis) * slope);
		}
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = glow;
}
