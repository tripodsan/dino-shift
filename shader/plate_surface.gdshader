shader_type spatial;

// set per material (MeshLibrary pieces)
uniform int mask = 0;                     // E=1, S=2, W=4, N=8
uniform float stone = 0.0;                // 0 = grass plate, 1 = bedrock

// runtime plates may override
//instance uniform int inst_mask = -1;
//instance uniform float inst_stone = -1.0;


uniform vec3 grass : source_color = vec3(0.48, 0.64, 0.26);
uniform vec3 rock  : source_color = vec3(0.55, 0.53, 0.48);
uniform vec3 sand  : source_color = vec3(0.89, 0.79, 0.56);
uniform vec3 gravel: source_color = vec3(0.76, 0.73, 0.66);
uniform vec3 soil  : source_color = vec3(0.42, 0.27, 0.15);
uniform vec3 stone_side : source_color = vec3(0.37, 0.35, 0.31);
uniform vec3 lava_glow  : source_color = vec3(0.66, 0.22, 0.05);
uniform float tile_size = 1.0;           // mesh footprint, so the trail lands at the edges
uniform float half_width = 0.14;
uniform float plate_height = 0.34;       // for the warm glow toward the bottom of the sides

varying vec3 obj_pos;
varying vec3 obj_nrm;

void vertex() {
  obj_pos = VERTEX;                   // model space, before any node transform
  obj_nrm = NORMAL;
}

float arm(vec2 p, vec2 dir) {
  float along = dot(p, dir);
  float across = abs(dot(p, vec2(-dir.y, dir.x)));
  return step(0.0, along) * step(across, half_width);
}

void fragment() {
  int msk = mask;
  float st = stone;
  //int msk = inst_mask >= 0 ? inst_mask : mask;
  //float st = inst_stone >= 0.0 ? inst_stone : stone;

  // how much this pixel faces up in the plate's own space: 1 on top, blends across the bevel
  float up = smoothstep(0.6, 0.95, normalize(obj_nrm).y);

  // trail, drawn from the object-space x/z position (no UVs needed)
  vec2 p = obj_pos.xz / tile_size;    // -0.5..0.5 if the mesh is centred
  float t = 0.0;
  if (msk != 0) t = step(max(abs(p.x), abs(p.y)), half_width);
  if ((msk & 1) != 0) t = max(t, arm(p, vec2(1.0, 0.0)));
  if ((msk & 2) != 0) t = max(t, arm(p, vec2(0.0, 1.0)));
  if ((msk & 4) != 0) t = max(t, arm(p, vec2(-1.0, 0.0)));
  if ((msk & 8) != 0) t = max(t, arm(p, vec2(0.0, -1.0)));

  vec3 top_col = mix(mix(grass, rock, st), mix(sand, gravel, st), t);

  // sides: soil or stone, warming toward the lava at the bottom
  float depth = clamp(-obj_pos.y / plate_height, 0.0, 1.0);   // 0 at the top edge, 1 at the bottom
  vec3 side_col = mix(mix(soil, stone_side, st), lava_glow, depth * depth * 0.8);

  ALBEDO = mix(side_col, top_col, up);
  ROUGHNESS = 0.9;
}