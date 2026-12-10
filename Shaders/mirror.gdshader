shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;

//uniform float angle = -0.95;
//uniform float thickness = 0.165;
//uniform float thickness_2 = 0.09;
//uniform vec4 sheen_color : source_color = vec4(0.24, 1.0, 1.0, 1.0);
//uniform float parallax_strength = 4.5;
//uniform float sheen_shift = 0.9;
//uniform float sheen_shift_2 = 0.53;
//uniform float sheen_smoothness = 0.12;
uniform float blur_amount : hint_range(0.0, 5.0) = 0.327;

uniform float zoom = 1.0;
uniform vec2 zoom_uv = vec2(0.5,0.5);
//uniform float sheen_progress : hint_range(0.0, 1.0, 0.1) = 0.0;

uniform vec2 source_uv = vec2(0.5, 0.745); 

void fragment() {
	vec4 behind = texture(screen_tex, SCREEN_UV);
	
	//vec2 uv = 2.0 * UV - 1.0;
	//float progress = parallax_strength * sheen_progress;
	//float shift = SCREEN_UV.x * progress;
	//float slope = tan(angle);
	//float line = uv.y - slope * uv.x - shift + sheen_shift;
	//float line_2 = uv.y - slope * uv.x - shift + sheen_shift_2;
	//float distance_to_line = abs(line) / sqrt(1.0 + slope * slope);
	//float distance_to_line_2 = abs(line_2) / sqrt(1.0 + slope * slope);
	//float shine_mask = smoothstep(distance_to_line, distance_to_line + sheen_smoothness, thickness);
	//float shine_mask_2 = smoothstep(distance_to_line_2, distance_to_line_2 + sheen_smoothness, thickness_2);
	//float sheen = clamp(shine_mask_2 + shine_mask, 0.0, 1.0);
	
	vec2 px_per_uv = 1.0 / max(fwidth(UV), vec2(0.00001));
	vec2 local_px = (UV - 0.5) * px_per_uv;
	local_px.x = -local_px.x;
	vec2 sample_uv = source_uv + local_px * SCREEN_PIXEL_SIZE / zoom;

	vec4 reflection = textureLod(screen_tex, sample_uv, blur_amount);
	vec2 in_range = step(vec2(0.0), sample_uv) * step(sample_uv, vec2(1.0));
	reflection = mix(behind, reflection, in_range.x * in_range.y); 

	vec4 base_mirror = mix(behind, reflection, 0.6);
	COLOR = base_mirror;
}
