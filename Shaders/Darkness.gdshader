shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture;
global uniform float fade_to_darkness;
global uniform vec2 spiral_center;
global uniform bool is_spiral_clockwise_darkness;

void fragment() {
	// Called for every pixel the material is visible on.
	vec2 p = SCREEN_UV - spiral_center;
	//vec2 p = SCREEN_UV - vec2(0.5);
    float a = atan(p.x, -p.y);
    float t = fract(a / TAU + 0.5);
	if (is_spiral_clockwise_darkness) t = 1.0 - t;
	float s = 0.0001;
	float edge = fade_to_darkness * (1.0 + s);
	float m = 1.0 - smoothstep(edge - s, edge, 1.0-t);
	vec4 screen_color = texture(screen_tex, SCREEN_UV);
	float dist = length(p);
	float alpha = mix(0.2, 1, smoothstep(0.2, 0.55, dist));
	//float reveal = smoothstep(1.0 - spiral_progress - 0.01, 1.0 - spiral_progress + 0.01, SCREEN_UV.x);
	COLOR = vec4(0.0, 0.0, 0.0, alpha * m);
}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
