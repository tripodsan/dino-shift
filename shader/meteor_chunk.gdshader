// Shared by every meteor CPUParticles3D (trail puffs, debris, dust, lava blobs).
// The particle colour is the albedo; its ALPHA is used as "heat" (emission), not transparency,
// so colour ramps can fade a chunk from glowing to cooled while it stays opaque and chunky.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 hot_color : source_color = vec4(1.0, 0.5, 0.12, 1.0);
uniform float energy = 2.5;

void fragment() {
  ALBEDO = COLOR.rgb;
  ROUGHNESS = 0.9;
  EMISSION = hot_color.rgb * COLOR.a * energy;
}
