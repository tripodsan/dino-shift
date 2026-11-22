shader_type spatial;

uniform float plate_top_y = 0.3;
uniform float plate_half = 0.7;
uniform float glow_depth = 0.12;
uniform float glow_start = 0.3;

uniform vec3 wall_color : source_color = vec3(0.10, 0.06, 0.05);
uniform vec3 warm_color : source_color = vec3(1.0, 0.35, 0.05);
uniform vec3 hot_color : source_color = vec3(1.0, 0.9, 0.7);
uniform float emission_strength = 3.0;
uniform float pulse_speed = 6.0;
uniform float pulse_amount = 0.25;
uniform float pulse_spread = 4.0;

varying vec3 model_pos;

void vertex() {
  model_pos = VERTEX;  // model space, before the instance/world transform
}

void fragment() {
  float depth_top = plate_top_y - model_pos.y;
  float depth_side = plate_half - max(abs(model_pos.x), abs(model_pos.z));
  float depth = max(min(depth_top, depth_side), 0.0);
  float heat = smoothstep(glow_start, 1.0, depth / glow_depth);

  // Pulse travels outward from the plate centre along the cracks
  float r = length(model_pos.xz);
  float pulse = 1.0 + sin(TIME * pulse_speed - r * pulse_spread) * pulse_amount;

  ALBEDO = wall_color;
  ROUGHNESS = 1.0;
  EMISSION = mix(warm_color, hot_color, heat * heat) * heat * emission_strength * pulse;
}
