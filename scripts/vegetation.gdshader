shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Vegetação espalhada por MultiMesh: tufos, flores e seixos.
// A neblina e as clareiras são lidas no vértice; o que não foi explorado some sem custo de CPU.
uniform sampler2D fog_map : filter_linear, repeat_disable;
uniform sampler2D clearing_map : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(1.0);
uniform vec3 stem_color : source_color = vec3(.33,.48,.24);
varying float fog;
varying vec3 tint;
varying float head;
varying float grad;
varying float bright;

void vertex() {
 vec3 origin = MODEL_MATRIX[3].xyz;
 vec2 uv = origin.xz / map_size;
 fog = textureLod(fog_map, uv, 0.0).r;
 float worn = textureLod(clearing_map, uv, 0.0).r;
 tint = INSTANCE_CUSTOM.rgb;
 head = COLOR.g;
 grad = COLOR.r;
 bright = INSTANCE_CUSTOM.a;
 VERTEX.x += sin(TIME * 1.6 + origin.x * .7 + origin.z * .45) * .045 * grad * (1.0 - head);
 if (fog < .2 || worn > .32) { VERTEX = vec3(0.0); }
}

void fragment() {
 vec3 stem = stem_color * bright * mix(.55, 1.0, grad);
 vec3 c = mix(stem, tint, head);
 float lit = smoothstep(.46, .92, fog);
 float luma = dot(c, vec3(.3, .59, .11));
 ALBEDO = mix(mix(vec3(luma), c, .4) * vec3(.60, .64, .72), c, lit);
 ROUGHNESS = 1.0;
 SPECULAR = .2;
}
