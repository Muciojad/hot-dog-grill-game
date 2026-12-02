#version 460 core

#include <flutter/runtime_effect.glsl>

precision highp float;

// Layout mirrors CoalBedUniforms (lib/game/coal_bed_uniforms.dart).
uniform vec2 uSize;
// flicker phase (noise lattice units, wraps at FLICKER_PERIOD),
// opening u-min, opening u-max, flare zone half width (x units)
uniform vec4 uFrame;
uniform vec4 uCells0;
uniform vec4 uCells1;
uniform vec4 uCells2;
uniform vec4 uCells3;
// zone center (x), telegraph level, active level
uniform vec3 uFlare;
// flicker depth, yellow threshold, cold brightness, flare boost
uniform vec4 uTuning;
// glow strength, glow radius (fraction of the width)
uniform vec2 uGlow;
uniform sampler2D uCoals;

out vec4 fragColor;

const float CELLS = 16.0;
const float FLICKER_PERIOD = 16.0;
// Smoothing kernel radius in cells; > 1 so cell edges never show as bands.
const float KERNEL = 1.6;
const vec3 GLOW_COLOR = vec3(1.0, 0.32, 0.06);
const vec3 WARN_COLOR = vec3(0.25, 0.08, 0.0);

float hash(vec2 p) {
  p = mod(p, FLICKER_PERIOD);
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  float a = hash(i);
  float b = hash(i + vec2(1.0, 0.0));
  float c = hash(i + vec2(0.0, 1.0));
  float d = hash(i + vec2(1.0, 1.0));
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

vec4 kernel(vec4 centers, float cellPos) {
  vec4 d = (centers - cellPos) / KERNEL;
  vec4 w = max(vec4(0.0), 1.0 - d * d);
  return w * w;
}

// Heat intensity at cell-space position, smoothly blended across cells.
float intensityAt(float cellPos) {
  vec4 w0 = kernel(vec4(0.0, 1.0, 2.0, 3.0), cellPos);
  vec4 w1 = kernel(vec4(4.0, 5.0, 6.0, 7.0), cellPos);
  vec4 w2 = kernel(vec4(8.0, 9.0, 10.0, 11.0), cellPos);
  vec4 w3 = kernel(vec4(12.0, 13.0, 14.0, 15.0), cellPos);
  float sum = dot(w0, uCells0) + dot(w1, uCells1) + dot(w2, uCells2) +
      dot(w3, uCells3);
  float total = dot(w0 + w1 + w2 + w3, vec4(1.0));
  return sum / max(total, 1e-4);
}

float hotMask(vec3 c) {
  return smoothstep(0.2, 0.6, c.r - c.b);
}

float hotAt(vec2 uv) {
  return hotMask(texture(uCoals, uv).rgb);
}

// Share of hot pixels around uv: two rings of six taps.
float haloAt(vec2 uv) {
  vec2 r = vec2(uGlow.y, uGlow.y * uSize.x / uSize.y);
  float sum = 0.0;
  sum += hotAt(uv + r * vec2(1.0, 0.0));
  sum += hotAt(uv + r * vec2(0.5, 0.866));
  sum += hotAt(uv + r * vec2(-0.5, 0.866));
  sum += hotAt(uv + r * vec2(-1.0, 0.0));
  sum += hotAt(uv + r * vec2(-0.5, -0.866));
  sum += hotAt(uv + r * vec2(0.5, -0.866));
  vec2 r2 = r * 2.0;
  sum += hotAt(uv + r2 * vec2(0.866, 0.5));
  sum += hotAt(uv + r2 * vec2(0.0, 1.0));
  sum += hotAt(uv + r2 * vec2(-0.866, 0.5));
  sum += hotAt(uv + r2 * vec2(-0.866, -0.5));
  sum += hotAt(uv + r2 * vec2(0.0, -1.0));
  sum += hotAt(uv + r2 * vec2(0.866, -0.5));
  return sum / 12.0;
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec3 c = texture(uCoals, uv).rgb;

  float x = (uv.x - uFrame.y) / (uFrame.z - uFrame.y) * 2.0 - 1.0;
  float cellPos = clamp((x + 1.0) * 0.5 * CELLS - 0.5, 0.0, CELLS - 1.0);
  float level = intensityAt(cellPos);

  // Two noise fields drifting in different directions read as breathing
  // embers rather than a scrolling pattern.
  float phase = uFrame.x;
  vec2 p = uv * vec2(5.0, 9.0);
  float n = 0.5 * valueNoise(p + vec2(phase, 0.0)) +
      0.5 * valueNoise(p * 1.9 + vec2(0.0, phase));
  float breath = 1.0 + uTuning.x * (2.0 * n - 1.0);
  // Multiplicative, so cold coals stay fully dark.
  level *= breath;

  float zoneDist = abs(x - uFlare.x) / max(uFrame.w, 1e-4);
  float zone = 1.0 - smoothstep(0.0, 1.0, zoneDist);
  // Telegraph heats the zone up to just below the flame threshold.
  float warnLevel = max(level, uTuning.y - 0.05);
  level = mix(level, warnLevel, zone * uFlare.y);
  level = max(level, zone * uFlare.z);

  float hot = hotMask(c);
  float yellow = smoothstep(0.2, 0.5, c.g - c.b);

  float luma = dot(c, vec3(0.299, 0.587, 0.114));
  vec3 cold = vec3(luma * uTuning.z * (1.0 - hot));

  // Brightest red cracks ignite first; yellow flames need high heat.
  float redStart = mix(0.3, 0.02, hot);
  float redReveal = smoothstep(redStart, redStart + 0.2, level);
  float yellowReveal =
      smoothstep(uTuning.y, uTuning.y + 0.2, level) * yellow;

  float glowLevel = min(level, 1.2);
  vec3 ember = c * vec3(1.0, 0.3, 0.2);
  vec3 lit = mix(ember, c, yellowReveal) * mix(0.45, 1.05, glowLevel);
  // Hotter cracks drift from red towards orange.
  lit += vec3(0.0, 0.3, 0.06) * hot * c.r * smoothstep(0.35, 1.0, level);
  lit *= breath;

  vec3 color = mix(cold, lit, redReveal * hot);
  // Glow spills from the cracks onto the stones around them.
  color += GLOW_COLOR * haloAt(uv) * glowLevel * breath * uGlow.x;
  color += c * hot * zone * uFlare.z * uTuning.w;
  color += WARN_COLOR * hot * zone * uFlare.y;

  fragColor = vec4(color, 1.0);
}
