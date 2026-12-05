shader_type canvas_item;

uniform sampler2D tex : source_color, repeat_enable;
uniform float tile_scale = 256.0;
uniform vec4 tint : source_color = vec4(1.0);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(tex, world_pos / tile_scale);
	COLOR = vec4(c.rgb * tint.rgb, c.a * tint.a);
}
