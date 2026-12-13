shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo : source_color;
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 base_uv = UV;

	vec4 albedo_tex = texture(texture_albedo, base_uv);
	vec4 noise_tex = texture(noise, base_uv);
	ALBEDO = albedo.rgb * albedo_tex.rgb * noise_tex.rgb;
}
