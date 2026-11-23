shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add;

uniform vec4 color : source_color = vec4(0.6, 0.95, 1.0, 1.0);

uniform bool on;

void fragment() {
  if (!on) {
    discard;
  }
  ALPHA = color.a;
  ALBEDO = color.rgb;
}
