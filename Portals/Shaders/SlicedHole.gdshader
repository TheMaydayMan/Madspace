shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_front, diffuse_burley, specular_schlick_ggx;

#include "res://Portals/Shaders/Slice.gdshaderinc"

instance uniform vec4 hole_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

SLICE_UNIFORMS

void vertex() {
    SLICE_VERTEX
}

void fragment() {
    SLICE_FRAGMENT
    ALBEDO = hole_color.rgb;
}