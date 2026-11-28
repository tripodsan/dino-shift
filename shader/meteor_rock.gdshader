// Low-poly meteor rock: dark basalt, flat facets, hot rim, glowing leading face and magma veins.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 rock_color : source_color = vec4(0.17, 0.12, 0.11, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform float heat = 1.0;
uniform float rim_power = 2.0;
uniform float vein_scale = 9.0;
uniform vec3 lead_dir = vec3(0.0, -1.0, 0.0); // world-space direction of travel

varying vec3 obj_pos;
varying vec3 world_normal;

float hash(vec3 q) {
  q = fract(q * 0.3183099 + 0.1);
  q *= 17.0;
  return fract(q.x * q.y * q.z * (q.x + q.y + q.z));
}

float vnoise(vec3 x) {
  vec3 i = floor(x);
  vec3 f = fract(x);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(mix(hash(i + vec3(0.0, 0.0, 0.0)), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
      mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
    mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
      mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
    f.z);
}

void vertex() {
  obj_pos = VERTEX;
  world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
  float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
  float lead = clamp(dot(world_normal, normalize(lead_dir)), 0.0, 1.0);
  float n = vnoise(obj_pos * vein_scale);
  float veins = 1.0 - smoothstep(0.02, 0.07, abs(n - 0.5));
  float glow = clamp(rim * 1.3 + lead * lead * 1.1 + veins * 0.9, 0.0, 1.6) * heat;

  ALBEDO = rock_color.rgb * (1.0 - 0.5 * clamp(glow, 0.0, 1.0));
  ROUGHNESS = 0.9;
  EMISSION = hot_color.rgb * glow * 2.2;
}
