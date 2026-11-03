shader_type spatial;
render_mode cull_disabled;

group_uniforms Motion;
uniform float flow_speed = 0.06;        // how fast the blotches churn
uniform float scale = 0.45;             // world units -> noise space; larger = smaller blotches
uniform float shimmer_speed = 1.7;
uniform float shimmer_amount : hint_range(0.0, 0.3) = 0.07;

group_uniforms Shadows;
uniform float shadow_share : hint_range(0.0, 1.0) = 0.5;  // 0 = no shadows, higher = darker shadows

group_uniforms Colors;
uniform vec3 lava_yellow : source_color = vec3(1.0, 0.82, 0.25);
uniform vec3 lava_orange : source_color = vec3(1.0, 0.54, 0.12);
uniform vec3 lava_deep : source_color = vec3(0.88, 0.28, 0.06);
uniform vec3 crust : source_color = vec3(0.62, 0.17, 0.04);
uniform float brightness : hint_range(0.0, 2.0) = 1.0;   // lower it if the board gets washed out
uniform float fleck_amount : hint_range(0.0, 1.0) = 0.55;

group_uniforms Board;
uniform vec3 board_center = vec3(0.0);  // world position of the basin the camera looks at
uniform float cool_radius = 0.0;        // > 0 darkens the lava around the board for readability
uniform float cool_amount : hint_range(0.0, 1.0) = 0.35;

varying vec2 world_xz;

void vertex() {
  world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  for (int i = 0; i < 5; i++) {
    v += a * noise(p);
    p = p * 2.03 + 17.0;
    a *= 0.5;
  }
  return v;
}

void fragment() {
  float t = TIME * flow_speed;
  vec2 p = world_xz * scale;

  // slow domain warp: the surface churns instead of sliding
  vec2 q = vec2(fbm(p + vec2(0.0, t)), fbm(p + vec2(5.2, -t * 0.7)));
  float big = fbm(p * 0.8 + 1.8 * q + vec2(t * 0.4, -t * 0.2));   // large hot and cooler areas
  float fine = fbm(p * 4.0 + q * 2.0 - t * 0.5);                   // small mottling

  // deep orange where it is cooler, yellow where it is hottest
  vec3 col = mix(lava_deep, lava_orange, smoothstep(0.25, 0.55, big));
  col = mix(col, lava_yellow, smoothstep(0.48, 0.78, big + (fine - 0.5) * 0.35));

  // dark crust flecks, mostly in the cooler patches
  float hotness = smoothstep(0.3, 0.75, big);
  float fleck = smoothstep(0.6, 0.68, fbm(p * 6.0 + q * 3.0 + t));
  col = mix(col, crust, fleck * (1.0 - hotness) * fleck_amount);

  // gentle shimmer
  col *= 1.0 - shimmer_amount + shimmer_amount * sin(TIME * shimmer_speed + big * 12.0);

  // optional cooler ring around the board so plates stay readable
  if (cool_radius > 0.0) {
    float d = length(world_xz - board_center.xz);
    col = mix(col, col * vec3(0.55, 0.35, 0.25), cool_amount * smoothstep(cool_radius + 2.0, cool_radius, d));
  }

  col *= brightness;
  // split into lit colour (darkened by shadows) and glow (always on)
  ALBEDO = col * shadow_share;
  EMISSION = col * (1.0 - shadow_share);
  ROUGHNESS = 1.0;
  SPECULAR = 0.0;
}
