// Additive glow used for the rock halo, the impact flash (shape 0: camera-facing disc on a
// QuadMesh) and the fall streak (shape 1: a tapered CylinderMesh of height 1, bright at the
// bottom end, fading towards the top). Ignores depth so it reads like bloom (works without glow).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.55, 0.15, 1.0);
uniform float intensity = 1.0;
uniform float falloff = 2.0;
uniform int shape = 0;

varying float along;

void vertex() {
  along = VERTEX.y + 0.5;
  if (shape == 0) {
    mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
    m = m * mat4(
      vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
      vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
      vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
      vec4(0.0, 0.0, 0.0, 1.0));
    MODELVIEW_MATRIX = VIEW_MATRIX * m;
  }
}

void fragment() {
  float a;
  if (shape == 0) {
    float d = length(UV - 0.5) * 2.0;
    a = pow(clamp(1.0 - d, 0.0, 1.0), falloff);
  } else {
    float edge = abs(dot(NORMAL, VIEW));
    a = pow(clamp(1.0 - along, 0.0, 1.0), falloff) * edge * edge;
  }
  ALBEDO = color.rgb * intensity;
  ALPHA = clamp(a, 0.0, 1.0);
}
