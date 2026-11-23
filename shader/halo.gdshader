shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 color : source_color = vec4(0.6, 0.95, 1.0, 1.0);
uniform float width = 0.03;

void vertex() {
  VERTEX += NORMAL * width;
}

void fragment() {
  ALBEDO = color.rgb * (0.8 + 0.2 * sin(TIME * 4.0));
}