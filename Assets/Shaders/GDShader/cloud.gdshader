shader_type particles;

uniform float spawn_radius = 150.0;
uniform float density = 0.3;

uniform sampler2D noise_texture : filter_linear;
uniform vec2 noise_scale  = vec2(1.0);

global uniform float wind_speed;
global uniform float wind_offset;

float hash(uint x) {
	x += (x << 10u);
	x ^= (x >>  6u);
	x += (x <<  3u);
	x ^= (x >> 11u);
	x += (x << 15u);
	return float(x) * (2.0 / 4294967295.0) - 1.0;
}

float random(inout uint random_index, uint base, uint amount) {
	random_index += 1u;
	return hash(base + amount * random_index);
}

vec2 random_disk(inout uint random_index, uint base, uint amount) {
	float dist = sqrt(abs(random(random_index, base, amount)));
	float angle = random(random_index, base, amount) * TAU;
	return vec2(sin(angle), cos(angle)) * dist;
}

float sample_noise(vec2 p) {
	vec2 offset = vec2(0.5, 0.5 - wind_offset / (2.0 * spawn_radius));
	return textureLod(noise_texture, (p * 0.5 + offset) * noise_scale, 0.0).r;
}

vec2 pick_spawn(uint base, uint amount) {
	uint random_index = 4294967295u;
	vec2 start_point = random_disk(random_index, base, amount);

	vec2 end_point = start_point;
	float max_noise = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 point = start_point + random_disk(random_index, base, amount) * 0.1;
		float noise = sample_noise(point);
		if (noise > max_noise) {
			max_noise = noise;
			end_point = point;
		}
	}
	// keep it inside the circle so it doesn't instantly respawn again
	return end_point / max(1.0, length(end_point) * (1.0 / 0.99));
}

void start() {
	uint base = RANDOM_SEED + INDEX;
	// Size is constant per particle, so compute it once. Salted so it isn't
	// correlated with the spawn position.
	float random_scale = mix(4.0, 8.0, hash((base + NUMBER * 31u) ^ 0x9e3779b9u));
	CUSTOM = vec4(0.0, 0.0, 1.0, random_scale);

	vec2 p = pick_spawn(base, NUMBER);
	TRANSFORM[3].xz = p * spawn_radius + EMISSION_TRANSFORM[3].xz;
	TRANSFORM[3].y = EMISSION_TRANSFORM[3].y;
}

void process() {
	CUSTOM.x = min(1.0, CUSTOM.x + DELTA / LIFETIME);

	TRANSFORM[3].z += wind_speed * DELTA;
	TRANSFORM[3].y = EMISSION_TRANSFORM[3].y + min(wind_speed * 0.2, 1.0) * sin(TIME) * 0.5;

	float inv_radius = 1.0 / spawn_radius;
	vec2 local_pos = (TRANSFORM[3].xz - EMISSION_TRANSFORM[3].xz) * inv_radius;
	float dist_sq = dot(local_pos, local_pos);

	if (dist_sq > 1.0) {
		CUSTOM.y += 1.0;
		CUSTOM.z = 0.0;
		local_pos = pick_spawn(RANDOM_SEED + uint(CUSTOM.y) * 7919u + INDEX, NUMBER);
		TRANSFORM[3].xz = local_pos * spawn_radius + EMISSION_TRANSFORM[3].xz;
		dist_sq = dot(local_pos, local_pos);
	}

	CUSTOM.z = min(1.0, CUSTOM.z + DELTA);

	float age = CUSTOM.x * LIFETIME;
	float fade = smoothstep(0.0, 1.0, min(age, LIFETIME - age))
		* smoothstep(0.0, 1.0, CUSTOM.z)
		* (1.0 - smoothstep(0.85, 1.0, sqrt(dist_sq)));

	float s = 0.0;
	if (fade > 0.0) {
		s = CUSTOM.w * fade * sample_noise(local_pos);
	}

	TRANSFORM[0].xyz = vec3(s, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, s, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, s);
}
