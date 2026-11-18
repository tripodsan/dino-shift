shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;

uniform vec4 fill : source_color = vec4(0.09, 0.07, 0.06, 0.9);
uniform vec4 border : source_color = vec4(1.0, 0.54, 0.24, 1.0);
uniform float border_width = 0.14;

void vertex() {
  // billboard that keeps the node's scale
  float s = length(MODEL_MATRIX[0].xyz);
  MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
  float d = length(UV - 0.5) * 2.0;
  float aa = fwidth(d) * 1.5;
  float disc = 1.0 - smoothstep(1.0 - aa, 1.0, d);
  float ring = smoothstep(1.0 - border_width - aa, 1.0 - border_width, d);
  vec4 c = mix(fill, border, ring);
  ALBEDO = c.rgb;
  ALPHA = c.a * disc;
}