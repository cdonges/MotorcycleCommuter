shader_type sky;
// Static sky: no TIME or LIGHT0 use, so the radiance map is only baked when the
// time of day changes. The game rotates the sky as the route turns.

uniform float night = 0.0;
uniform vec3 sun_direction = vec3(0.7, 0.5, -0.5);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float cloud_noise(vec2 p) {
	float n = textureLod(noise_tex, p, 0.0).r * 0.6;
	n += textureLod(noise_tex, p * 2.7 + 0.31, 0.0).r * 0.27;
	n += textureLod(noise_tex, p * 7.1 + 0.67, 0.0).r * 0.13;
	return n;
}

void sky() {
	vec3 dir = EYEDIR;
	float up = max(dir.y, 0.0);
	float toward_sun = max(dot(dir, sun_direction), 0.0);

	vec3 day_sky = mix(vec3(0.62, 0.74, 0.86), vec3(0.10, 0.27, 0.62), pow(up, 0.5));
	day_sky += vec3(1.0, 0.72, 0.42) * pow(toward_sun, 6.0) * 0.22 * (1.0 - up);
	day_sky += vec3(1.0, 0.9, 0.7) * pow(toward_sun, 90.0) * 0.5;
	day_sky += vec3(1.0, 0.93, 0.8) * smoothstep(0.9993, 0.9997, toward_sun) * 12.0;

	vec3 night_sky = mix(vec3(0.095, 0.088, 0.100), vec3(0.014, 0.021, 0.052), pow(up, 0.4));
	vec2 star_uv = vec2(atan(dir.x, dir.z) * 90.0, asin(clamp(dir.y, -1.0, 1.0)) * 90.0);
	vec2 star_cell = floor(star_uv);
	float star = step(0.975, hash(star_cell));
	vec2 star_at = vec2(hash(star_cell + 3.7), hash(star_cell + 9.1)) * 0.6 + 0.2;
	star *= smoothstep(0.16, 0.0, length(fract(star_uv) - star_at));
	night_sky += vec3(0.8, 0.87, 1.0) * star * hash(star_cell + 5.3) * smoothstep(0.05, 0.3, up);
	night_sky += vec3(0.95, 0.95, 0.86) * smoothstep(0.9996, 0.99975, toward_sun) * 2.0;
	night_sky += vec3(0.10, 0.12, 0.16) * pow(toward_sun, 60.0) * 0.5;
	vec3 color = mix(day_sky, night_sky, night);

	if (dir.y > 0.0) {
		vec2 plane = dir.xz / (dir.y + 0.12) * 0.11;
		float density = cloud_noise(plane);
		float cover = smoothstep(0.50, 0.68, density) * smoothstep(0.01, 0.16, dir.y);
		// A second sample nearer the sun approximates self-shadowing.
		float shade = clamp((density - cloud_noise(plane + sun_direction.xz * 0.018)) * 5.0 + 0.6, 0.0, 1.0);
		vec3 cloud = mix(vec3(0.60, 0.66, 0.75), vec3(1.05, 1.0, 0.94), shade);
		cloud += vec3(1.0, 0.8, 0.55) * pow(toward_sun, 12.0) * 0.35;
		cloud = mix(cloud, vec3(0.050, 0.050, 0.066) + vec3(0.06) * pow(toward_sun, 10.0), night);
		color = mix(color, cloud, cover * 0.9);
	}

	// Distant ranges, then Brisbane's towers on the eastern (+X) horizon.
	float around = atan(dir.z, dir.x) / TAU;
	float far_ridge = 0.015 + 0.075 * textureLod(noise_tex, vec2(around * 2.0, 0.2), 0.0).r;
	float near_ridge = 0.006 + 0.045 * textureLod(noise_tex, vec2(around * 5.0, 0.7), 0.0).r;
	vec3 haze = mix(vec3(0.60, 0.70, 0.80), vec3(0.055, 0.055, 0.072), night);
	color = mix(color, mix(vec3(0.27, 0.38, 0.50), haze * 0.55, 0.3 + 0.5 * night), smoothstep(0.0015, -0.0015, dir.y - far_ridge));
	color = mix(color, mix(vec3(0.17, 0.26, 0.28), haze * 0.3, 0.15 + 0.7 * night), smoothstep(0.0015, -0.0015, dir.y - near_ridge));
	// Mist at the foot of the ranges meets the fogged ground without a hard edge.
	color = mix(color, haze, 0.75 * smoothstep(0.022, 0.0, dir.y) * step(0.0, dir.y));
	float east = around * TAU;
	if (abs(east) < 0.17) {
		float cell = floor(east * 110.0);
		float tower = (0.03 + 0.075 * hash(vec2(cell, 2.0))) * smoothstep(0.17, 0.03, abs(east));
		if (dir.y < tower && fract(east * 110.0) > 0.12) {
			vec3 facade = mix(vec3(0.36, 0.46, 0.56), vec3(0.42, 0.50, 0.58), hash(vec2(cell, 7.0)));
			vec2 pane = floor(vec2(east * 900.0, dir.y * 700.0));
			vec3 lit = vec3(0.012, 0.013, 0.02) + vec3(0.7, 0.52, 0.28) * step(0.66, hash(pane));
			color = mix(facade, lit, night);
		}
	}
	color = mix(color, mix(haze, mix(vec3(0.16, 0.20, 0.11), vec3(0.010, 0.012, 0.012), night), smoothstep(-0.02, -0.2, dir.y)), step(dir.y, 0.0));
	COLOR = color;
}
