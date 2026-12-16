shader_type particles;

uniform float spawn_radius = 150.0;
uniform float density = 0.3;

uniform sampler2D noise_texture : filter_linear;
uniform vec2 noise_scale  = vec2(1.0);

global uniform float wind_speed;
global uniform float wind_offset; 

float hash( uint x ) {
	x += ( x << 10u );
	x ^= ( x >>  6u );
	x += ( x <<  3u );
	x ^= ( x >> 11u );
	x += ( x << 15u );
	return (float(x) / 4294967295.0) * 2.0 - 1.0;
}

float random(inout uint random_index, uint seed, uint index, uint amount){
	random_index += 1u;
	return hash(seed + index + amount * random_index);
}

vec2 pick_spawn(uint seed, uint index, uint amount, float time) {
	uint random_index = -1u;
	vec2 scroll = vec2(0.0, -wind_offset / (2.0 * spawn_radius));

	float dist = sqrt(abs(random(random_index, seed, index, amount)));
	float angle = random(random_index, seed, index, amount) * TAU;
	vec2 start_point = vec2(sin(angle), cos(angle)) * dist;

	vec2 end_point = start_point;
	float max_noise = 0.0;
	for (int i = 0; i < 4; i++) {
		float sample_distance = sqrt(abs(random(random_index, seed, index, amount)));
		float sample_angle = random(random_index, seed, index, amount) * TAU;
		vec2 point = start_point + vec2(sin(sample_angle), cos(sample_angle)) * sample_distance * 0.1;

		float noise = texture(noise_texture, ((point + 1.0) / 2.0 + scroll) * noise_scale).r;
		if (noise > max_noise) {
			max_noise = noise;
			end_point = point;
		}
	}
	// keep it inside the circle so it doesn't instantly respawn again
	return end_point / max(1.0, length(end_point) / 0.99);
}

void start() {
	CUSTOM = vec4(0.0, 0.0, 1.0, 0.0);

	vec2 p = pick_spawn(RANDOM_SEED, INDEX, NUMBER, TIME);
	TRANSFORM[3].xz = p * spawn_radius + EMISSION_TRANSFORM[3].xz;
	TRANSFORM[3].y = EMISSION_TRANSFORM[3].y;
}

void process(){
	uint random_index = -1u;
	
	CUSTOM.x = min(1.0, CUSTOM.x + DELTA / LIFETIME);
	
	float age = CUSTOM.x * LIFETIME;
	float life_fade = smoothstep(0.0, 1.0, min(age, LIFETIME - age));
	
	float random_scale = mix(4.0, 8.0, random(random_index, RANDOM_SEED, INDEX, NUMBER));
	TRANSFORM[3].z -= wind_speed * -DELTA;
	
	TRANSFORM[3].y = EMISSION_TRANSFORM[3].y + min(wind_speed / 5.0, 1.0) * sin(TIME) * 0.5;
	
	vec2 local_pos = (TRANSFORM[3].xz - EMISSION_TRANSFORM[3].xz) / spawn_radius;
	float dist = length(local_pos); 

	if (dist > 1.0) {
		CUSTOM.y += 1.0;
		CUSTOM.z = 0.0;
		local_pos = pick_spawn(RANDOM_SEED + uint(CUSTOM.y) * 7919u, INDEX, NUMBER, TIME);
		TRANSFORM[3].xz = local_pos * spawn_radius + EMISSION_TRANSFORM[3].xz;
		dist = length(local_pos);
	}

	CUSTOM.z = min(1.0, CUSTOM.z + DELTA);
	life_fade *= smoothstep(0.0, 1.0, CUSTOM.z) * (1.0 - smoothstep(0.85, 1.0, dist));
	
	vec2 scroll = vec2(0.0, -wind_offset / (2.0 * spawn_radius));
	float noise = texture(noise_texture, ((local_pos + 1.0) / 2.0 + scroll) * noise_scale).r;
	
	TRANSFORM[0].xyz = vec3(random_scale, 0.0, 0.0) * life_fade * noise;
	TRANSFORM[1].xyz = vec3(0.0, random_scale, 0.0) * life_fade * noise;
	TRANSFORM[2].xyz = vec3(0.0, 0.0, random_scale) * life_fade * noise;
	
}
