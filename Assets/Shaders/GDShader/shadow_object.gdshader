shader_type spatial;

void fragment() {
	if (!IN_SHADOW_PASS) {
		discard;
	}
}
