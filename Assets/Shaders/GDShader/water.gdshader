shader_type spatial;

uniform sampler2D Depth : hint_depth_texture;
uniform sampler2D color_ramp : source_color, filter_nearest, repeat_disable;
uniform sampler2D noise1 : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise2 : source_color, filter_linear_mipmap, repeat_enable;

uniform float tile_size = 300.0;

global uniform float wind_speed;
global uniform float wind_offset;

varying vec4 noise_uvs;

// (sin, cos) of PI/6 and PI/16
const vec2 DIR1 = vec2(0.5, 0.8660254);
const vec2 DIR2 = vec2(0.1950903, 0.9807853);

void vertex() {
	float uv_scale = 50.0 / tile_size;
	vec2 base_uv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * uv_scale;
	vec2 scroll = vec2(0.0, -wind_offset * uv_scale);

	noise_uvs = vec4(
		base_uv + fract(DIR1 * (TIME * 0.00793) + scroll),
		base_uv + fract(DIR2 * (TIME * 0.00845) + scroll)
	);
	noise_uvs.xy = base_uv + fract(DIR1 * (TIME * 0.00793) + scroll);
	noise_uvs.zw = base_uv + fract(DIR2 * (TIME * 0.00845) + scroll);

	VERTEX.y += min(wind_speed * 0.2, 1.0) * sin(TIME) * 0.5;
}

void fragment() {
	float noise = texture(noise1, noise_uvs.xy).r * texture(noise2, noise_uvs.zw).r;

	float ndc_z = texture(Depth, SCREEN_UV).x * 2.0 - 1.0;
	float scene_depth = -(INV_PROJECTION_MATRIX[2].z * ndc_z + INV_PROJECTION_MATRIX[3].z)
		/ (INV_PROJECTION_MATRIX[2].w * ndc_z + INV_PROJECTION_MATRIX[3].w);

	float depth_difference = scene_depth + VERTEX.z;

	float ramp_position = max(1.0 - smoothstep(0.0, 1.0, depth_difference), noise);

	ALBEDO = texture(color_ramp, vec2(ramp_position, 0.5)).rgb;
	ALPHA = min(0.4 + smoothstep(0.0, 0.5, depth_difference), 1.0);
}
