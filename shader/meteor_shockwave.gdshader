// Flat expanding ring on a PlaneMesh (size 1). Drive `progress` linearly 0 -> 1;
// the radius eases out inside the shader so the ring snaps outward, then slows and fades.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.7, 0.35, 1.0);
uniform float progress = 0.0;
uniform float thickness = 0.14;

void fragment() {
  float d = length(UV - 0.5) * 2.0;
  float k = 1.0 - progress;
  float r = 1.0 - k * k * k;
  float w = max(thickness * (1.0 - 0.6 * progress), 0.01);
  float ring = 1.0 - smoothstep(0.0, w, abs(d - r));
  float fill = (1.0 - smoothstep(0.0, max(r, 0.001), d)) * 0.3 * k;
  ALBEDO = color.rgb;
  ALPHA = clamp((ring + fill) * k, 0.0, 1.0);
}
