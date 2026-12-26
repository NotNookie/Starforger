shader_type canvas_item;
render_mode unshaded;
// Fog over a picture. It is cleared near finished lines and, for a moment, near the mouse.
// Distances are in pixels.

const int MAX_LINES = 48;
const int MAX_TRAIL = 24;

uniform vec4 fog_color : source_color = vec4(0.12, 0.07, 0.24, 1.0);
uniform vec4 fog_light_color : source_color = vec4(0.23, 0.15, 0.42, 1.0);
uniform vec4 edge_color : source_color = vec4(0.86, 0.35, 1.0, 1.0);
uniform float edge_width : hint_range(1.0, 80.0) = 12.0;
uniform float raggedness : hint_range(0.0, 120.0) = 16.0;

// Set by fog_puzzle.gd.
uniform vec2 board_size = vec2(1.0, 1.0);
uniform int line_count = 0;
uniform vec4 line_ends[MAX_LINES]; // Start x, start y, end x, end y.
uniform float line_radii[MAX_LINES];
uniform int trail_count = 0;
uniform vec3 trail[MAX_TRAIL]; // x, y, radius.
uniform float extra_clearing = 0.0; // Grows until everything is clear.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float clouds(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.1 + 7.3) * 0.28 + noise(p * 4.3 + 1.9) * 0.12;
}

// How far p is outside a line whose thickness goes from radius_a to radius_b.
float outside_line(vec2 p, vec2 a, vec2 b, float radius_a, float radius_b) {
	vec2 along = b - a;
	float t = clamp(dot(p - a, along) / max(dot(along, along), 0.001), 0.0, 1.0);
	return distance(p, a + along * t) - mix(radius_a, radius_b, t);
}

void fragment() {
	vec2 p = UV * board_size;
	// How far this pixel is outside the cleared area. Below zero means cleared.
	float outside = 100000.0;
	for (int i = 0; i < line_count; i++) {
		vec4 ends = line_ends[i];
		outside = min(outside, outside_line(p, ends.xy, ends.zw, line_radii[i], line_radii[i]));
	}
	for (int i = 0; i < trail_count; i++) {
		// Joined to the point before it, so a fast mouse leaves a trail and not bubbles.
		vec3 previous = trail[max(i - 1, 0)];
		outside = min(outside, outside_line(p, previous.xy, trail[i].xy, previous.z, trail[i].z));
	}
	outside += (clouds(p / 60.0) - 0.5) * raggedness - extra_clearing;

	vec2 drift = vec2(TIME * 0.03, TIME * 0.015);
	float puff = clouds(p / 110.0 + drift);
	vec3 color = mix(fog_color.rgb, fog_light_color.rgb, smoothstep(0.25, 0.8, puff));
	float edge = 1.0 - smoothstep(0.0, edge_width, outside);
	color = mix(color, edge_color.rgb, edge * 0.85);
	COLOR = vec4(color, smoothstep(0.0, 8.0, outside));
}
