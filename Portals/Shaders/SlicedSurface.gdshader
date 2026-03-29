shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://Portals/Shaders/Slice.gdshaderinc"

instance uniform vec4 albedo_override       : source_color                             = vec4(1.0, 1.0, 1.0, 1.0);
uniform       vec4      albedo              : source_color                             = vec4(1.0, 1.0, 1.0, 1.0);
uniform       sampler2D texture_albedo      : source_color, filter_linear_mipmap, repeat_enable;
uniform       ivec2     albedo_texture_size                                            = ivec2(1, 1);
uniform       float     point_size          : hint_range(0.1, 128.0, 0.1)             = 1.0;
uniform       float     roughness           : hint_range(0.0, 1.0)                    = 1.0;
uniform       sampler2D texture_metallic    : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform       vec4      metallic_texture_channel                                       = vec4(1.0, 0.0, 0.0, 0.0);
uniform       sampler2D texture_roughness   : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform       float     specular            : hint_range(0.0, 1.0, 0.01)              = 0.5;
uniform       float     metallic            : hint_range(0.0, 1.0, 0.01)              = 0.0;
uniform       vec3      uv1_scale                                                      = vec3(1.0, 1.0, 1.0);
uniform       vec3      uv1_offset                                                     = vec3(0.0, 0.0, 0.0);
uniform       vec3      uv2_scale                                                      = vec3(1.0, 1.0, 1.0);
uniform       vec3      uv2_offset                                                     = vec3(0.0, 0.0, 0.0);

SLICE_UNIFORMS

void vertex() {
    UV = UV * uv1_scale.xy + uv1_offset.xy;
    SLICE_VERTEX
}

void fragment() {
    SLICE_FRAGMENT

    vec2  base_uv              = UV;
    vec4  albedo_tex           = texture(texture_albedo, base_uv);
    ALBEDO                     = albedo.rgb * albedo_tex.rgb * albedo_override.rgb;

    float metallic_tex         = dot(texture(texture_metallic, base_uv), metallic_texture_channel);
    METALLIC                   = metallic_tex * metallic;
    SPECULAR                   = specular;

    vec4  roughness_channel    = vec4(1.0, 0.0, 0.0, 0.0);
    float roughness_tex        = dot(texture(texture_roughness, base_uv), roughness_channel);
    ROUGHNESS                  = roughness_tex * roughness;
}