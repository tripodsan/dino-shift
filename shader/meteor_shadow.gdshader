shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float radius = 0.25;
uniform float darkness = 0.4;
uniform float softness = 0.35;
uniform float urgency = 0.0;        // 0..1, pulsing on the last turn
uniform float mark_strength = 0.6;  // corner brackets + edge ring
uniform vec4 shadow_color : source_color = vec4(0.06, 0.02, 0.03, 1.0);
uniform vec4 mark_color : source_color = vec4(1.0, 0.32, 0.1, 1.0);
uniform float plate_half = 0.4;    // half size of the flat top of a plate (inside the bevel)

void fragment() {
  vec2 p = UV - vec2(0.5);
  float d = length(p);
  float pulse = 0.5 + 0.5 * sin(TIME * 9.0);
  float r = max(radius * (1.0 + 0.05 * urgency * pulse), 0.001);

  float disc = 1.0 - smoothstep(r * (1.0 - softness), r, d);
  float core = 1.0 - smoothstep(0.0, r, d);
  float shade = disc * darkness * mix(0.7, 1.0, core);

  // Corner brackets on the cell: says "this square", not "this plate".
  vec2 q = abs(p);
  //float on_edge = 1.0 - smoothstep(0.012, 0.024, abs(max(q.x, q.y) - 0.4));
  float bracket = 0.0;//on_edge * step(0.27, min(q.x, q.y));
  // Thin ring on the shadow edge.
  float ring = 1.0 - smoothstep(0.0, 0.025, abs(d - r));

  float beat = 0.45 + 0.55 * urgency * pulse;
  float mark = max(bracket * beat, ring * 0.6 * beat) * mark_strength;

  float total = shade + mark;
  ALBEDO = mix(shadow_color.rgb, mark_color.rgb, clamp(mark / max(total, 0.001), 0.0, 1.0));
  ALPHA = clamp(total, 0.0, 1.0);
}
