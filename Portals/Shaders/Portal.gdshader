shader_type spatial;
render_mode unshaded;

uniform sampler2D albedo_texture : source_color, filter_nearest;

void fragment() {
	ALBEDO = texture(albedo_texture, SCREEN_UV).rgb;
}