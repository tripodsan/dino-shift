shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 color : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float thickness = 0.06;   // in UV units
uniform float radius = 0.12;      // corner rounding
uniform float pulse_speed = 4.0;

float rounded_box(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
  vec2 p = UV - 0.5;
  float d = abs(rounded_box(p, vec2(0.5 - thickness), radius));
  float line = 1.0 - smoothstep(thickness * 0.5, thickness * 0.5 + fwidth(d) * 1.5, d);
  float glow = exp(-d * 30.0) * 0.35;                       // soft halo around the line
  float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed);
  ALBEDO = color.rgb * (line + glow) * pulse;
  ALPHA = clamp(line + glow, 0.0, 1.0);
}