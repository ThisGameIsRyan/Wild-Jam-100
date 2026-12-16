shader_type spatial;

uniform sampler2D Depth : hint_depth_texture;
uniform sampler2D color_ramp : source_color, filter_nearest;
uniform sampler2D noise1 : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise2 : source_color, filter_linear_mipmap, repeat_enable;

uniform float tile_size = 300.0;

global uniform float wind_speed;
global uniform float wind_offset;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	
	VERTEX.y += min(wind_speed / 5.0, 1.0) * sin(TIME) * 0.5;
}

void fragment() {
	float depth = texture(Depth, SCREEN_UV).x;
	
	vec2 scroll = vec2(0.0, -wind_offset / tile_size * 50.0);
	vec2 base_uv = world_pos.xz / tile_size * 50.0;
	
	vec4 noise_tex1 = texture(noise1, base_uv + vec2(sin(PI / 6.0), cos(PI / 6.0)) * TIME * 0.00793 + scroll);
	vec4 noise_tex2 = texture(noise2, base_uv + vec2(sin(PI / 16.0), cos(PI / 16.0)) * TIME * 0.00845 + scroll);
	vec4 full_noise = noise_tex1 * noise_tex2;
	
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view.xyz /= view.w;
	float linear_depth = -view.z;
	
	float object_depth = FRAGCOORD.z;
	vec3 object_ndc = vec3(SCREEN_UV, object_depth) * 2.0 - 1.0;
	vec4 object_view = INV_PROJECTION_MATRIX * vec4(object_ndc, 1.0);
	object_view.xyz /= object_view.w;
	float linear_object_depth = -object_view.z;
	
	float depth_difference = linear_depth - linear_object_depth;
	float ramp_position = max(1.0 - smoothstep(0.0, 1.0, depth_difference), full_noise.r);
	
	vec4 ramp_color = texture(color_ramp, vec2(ramp_position, 0.5));
	
	ALBEDO = ramp_color.rgb;
	ALPHA = 0.4 + smoothstep(0.0, 0.5, depth_difference);
}
