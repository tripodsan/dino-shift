// glowing geyser cracks, drawn as a NEXT PASS on the plates' own materials.
// The crack faces are modelled in Blender and tagged in UV2 ("CrackMask"):
//   UV2 = (-1, -1)  not a crack
//   UV2.x = 0 on the strip outline, 1 on its centre line
//   UV2.y = 0 at the vent ... 1 at the crack tips
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform float crack_glow : hint_range(0.0, 1.0) = 1.0;

uniform vec3 rim_color : source_color = vec3(0.9, 0.25, 0.03);
uniform vec3 hot_color : source_color = vec3(1.0, 0.95, 0.75);
uniform float emission_boost = 2.5;
uniform float pulse_speed = 6.0;
uniform float pulse_amount = 0.25;

void fragment() {
  float g = crack_glow;
  vec2 m = UV2;
  if (g <= 0.001 || m.x < -0.5) {
    discard;
  }

  // Hot centre line, orange outline; hotter overall as g rises
  float core = smoothstep(0.2, 1.0, m.x);
  float pulse = 1.0 + sin(TIME * pulse_speed - m.y * 4.0) * pulse_amount * g;
  vec3 hot = mix(rim_color, hot_color, g * g) * mix(1.2, emission_boost, g);
  vec3 col = mix(rim_color * 1.2, hot, core) * pulse;

  ALBEDO = col;
}
