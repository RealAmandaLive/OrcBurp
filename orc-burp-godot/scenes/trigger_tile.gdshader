shader_type canvas_item;

uniform float outline_width_min = 8.0;
uniform float outline_width_max = 12.0;
uniform vec4 outline_color = vec4(1.0);

const float DIAGONAL = 0.66;

float find_alpha_at_offset(sampler2D tex, vec2 uv, vec2 outline_width) {
	vec4 u = texture(tex, uv + vec2(0.0, -outline_width.y));
	vec4 ul = texture(tex, uv + vec2(-outline_width.x, -outline_width.y) * DIAGONAL);
	vec4 ur = texture(tex, uv + vec2(outline_width.x, -outline_width.y) * DIAGONAL);
	vec4 d = texture(tex, uv + vec2(0.0, outline_width.y));
	vec4 dl = texture(tex, uv + vec2(-outline_width.x, outline_width.y) * DIAGONAL);
	vec4 dr = texture(tex, uv + vec2(outline_width.x, outline_width.y) * DIAGONAL);
	vec4 l = texture(tex, uv + vec2(-outline_width.x, 0.0));
	vec4 r = texture(tex, uv + vec2(outline_width.x, 0.0));
	return clamp(u.a + ul.a + ur.a + d.a + dl.a + dr.a + l.a + r.a, 0.0, 1.0);
}

void fragment() {
	float my_width = mix(outline_width_min, outline_width_max, sin(TIME) * 0.5 + 0.5);
	vec2 outline_width = TEXTURE_PIXEL_SIZE * my_width;
	float offset_a1 = find_alpha_at_offset(TEXTURE, UV, outline_width * 0.25);
	float offset_a2 = find_alpha_at_offset(TEXTURE, UV, outline_width * 0.5);
	float offset_a3 = find_alpha_at_offset(TEXTURE, UV, outline_width * 0.75);
	float offset_a4 = find_alpha_at_offset(TEXTURE, UV, outline_width);
	float offset_a = (offset_a1 + offset_a2 + offset_a3 + offset_a4) / 4.0;
	vec4 my_color = texture(TEXTURE, UV);

	COLOR = mix(
		mix(
			my_color,
			outline_color,
			// if the current pixel is transparent, but a nearby pixel is not,
			// show the outline color
			vec4(offset_a)
		),
		my_color,
		// if the current pixel is not transparent, don't mess with it
		vec4(my_color.a) 
	);
}
