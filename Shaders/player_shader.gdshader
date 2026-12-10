shader_type canvas_item;

uniform float max_x = 1000000.0;
uniform float min_x = -1000000.0;
uniform float mirror_left = 0.0;          
uniform float mirror_right = 0.0;
uniform float mirror_bottom = 1000000.0;   
varying vec2 world_xy;

void vertex() {
	world_xy = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (world_xy.x < min_x || world_xy.x > max_x) {
		discard;
	}
	bool in_glass = world_xy.x >= mirror_left && world_xy.x <= mirror_right;
	if (in_glass && world_xy.y > mirror_bottom) {
		discard;
	}
}
