#define SLICE_UNIFORMS \
instance uniform bool slice_active = false;\
instance uniform vec3 slice_point = vec3(0, 0, 0);\
instance uniform vec3 slice_normal = vec3(0, 1, 0);\
varying vec3 slice_vertex_position;\

#define SLICE_VERTEX \
slice_vertex_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\

#define SLICE_FRAGMENT \
if (slice_active && dot(slice_vertex_position - slice_point, slice_normal) < 0.0) discard;