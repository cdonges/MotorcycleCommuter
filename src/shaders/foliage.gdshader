shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Bark and leaf cards share one surface. UV2.x is 1 for leaves, UV2.y is wind sway.

uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;

varying vec3 crown_normal;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = TIME * 1.6 + VERTEX.x * 0.7 + VERTEX.z * 0.9 + float(INSTANCE_ID) * 1.7;
	VERTEX.xz += vec2(sin(phase), cos(phase * 0.83)) * 0.05 * UV2.y;
	crown_normal = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 color = COLOR.rgb;
	float alpha = 1.0;
	if (UV2.x > 0.5) {
		vec4 leaf = texture(leaf_tex, UV);
		color *= 0.55 + 1.35 * leaf.r;
		// Keep coverage when smaller mip levels average the alpha away.
		float lod = log2(max(length(dFdx(UV)), length(dFdy(UV))) * 256.0);
		alpha = leaf.a * (1.0 + max(0.0, lod) * 0.35);
		BACKLIGHT = color * 0.55;
	} else {
		color *= 0.55 + 0.8 * texture(grain_tex, UV * vec2(1.0, 0.3)).r;
	}
	NORMAL = crown_normal;
	ALBEDO = color;
	ROUGHNESS = 0.9;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
