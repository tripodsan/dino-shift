shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

// 0 = no effect, 1 = full distortion. Animate this from code.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

// How fast the tracking bands roll. Negative = bands roll upward (rewind feel).
uniform float roll_speed = -1.5;

// Number of "lines" the picture is split into for jitter (like video lines).
uniform float line_count = 220.0;

// Max horizontal shift inside a tracking band, in screen widths.
uniform float max_shift : hint_range(0.0, 0.2) = 0.05;

// Small per-line wobble across the whole screen.
uniform float jitter_amount : hint_range(0.0, 1.0) = 0.25;

// Thickness/frequency of the tracking bands.
uniform float band_frequency = 5.0;

// White static streaks and grain.
uniform float noise_amount : hint_range(0.0, 1.0) = 0.7;

// RGB split, in screen widths.
uniform float chroma_shift : hint_range(0.0, 0.05) = 0.006;

// Dark scanlines.
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.2;

// How washed-out the picture gets at full intensity.
uniform float desaturation : hint_range(0.0, 1.0) = 0.35;

float rand(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(float x) {
  float i = floor(x);
  float f = fract(x);
  f = f * f * (3.0 - 2.0 * f);
  return mix(rand(vec2(i, 0.0)), rand(vec2(i + 1.0, 0.0)), f);
}

void fragment() {
  vec2 uv = SCREEN_UV;
  float t = TIME;

  // Rolling tracking bands: wide horizontal zones that slide vertically.
  float rolled_y = uv.y + t * roll_speed * 0.25;
  float band = smoothstep(0.55, 0.95, value_noise(rolled_y * band_frequency));
  // A second, thinner band rolling faster for a busier fast-forward look.
  float thin = smoothstep(0.8, 1.0, value_noise(rolled_y * band_frequency * 3.0 + 17.0));
  band = max(band, thin * 0.8);

  // Per-line jitter that changes ~30 times per second.
  float line = floor(uv.y * line_count);
  float frame = floor(t * 30.0);
  float jitter = rand(vec2(line, frame)) - 0.5;

  // Horizontal tear: strong inside bands, slight everywhere else.
  float tear_dir = value_noise(rolled_y * 40.0 + t * 20.0) - 0.3;
  float shift = (band * tear_dir * 2.0 + jitter * jitter_amount * 0.2) * max_shift * intensity;
  uv.x += shift;

  // Chromatic aberration, stronger inside the bands.
  float ca = chroma_shift * intensity * (1.0 + band * 2.0);
  vec3 col;
  col.r = texture(screen_texture, uv + vec2(ca, 0.0)).r;
  col.g = texture(screen_texture, uv).g;
  col.b = texture(screen_texture, uv - vec2(ca, 0.0)).b;

  // Fine grain, concentrated in the bands.
  float grain = rand(uv * vec2(512.0, 384.0) + fract(t) * 100.0) - 0.5;
  col += grain * (0.08 + band * 0.5) * noise_amount * intensity;

  // White horizontal noise streaks: short random dashes on random lines.
  float streak_line = floor(uv.y * line_count * 0.5);
  float streak_on = step(0.97 - band * 0.25, rand(vec2(streak_line, frame + 3.0)));
  float dash = step(0.45, rand(vec2(floor(uv.x * 24.0 + rand(vec2(streak_line, frame)) * 24.0), streak_line + frame)));
  float streak = streak_on * dash;
  col = mix(col, vec3(0.95), streak * noise_amount * intensity * 0.85);

  // Brighten / wash out the tracking bands.
  col += band * 0.12 * intensity;

  // Desaturate toward a worn-tape look.
  float luma = dot(col, vec3(0.299, 0.587, 0.114));
  col = mix(col, vec3(luma), desaturation * intensity);

  // Scanlines.
  float scan = 0.5 + 0.5 * sin(SCREEN_UV.y * line_count * TAU);
  col *= 1.0 - scanline_strength * intensity * scan;

  COLOR = vec4(col, 1.0);
}