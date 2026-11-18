#version 460 core

// 떠 있는 탭바의 렌즈. 렌즈 아래를 확대하고, 가장자리에서 굴절시키며 색을 갈라지게 한다.
// lib/designsystem/widgets/liquid_lens.dart가 BackdropFilter로 쓴다.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;        // 엔진이 채운다. 받은 텍스처의 크기(물리 픽셀).
uniform vec2 uOrigin;      // 화면에서 렌즈의 왼쪽 위(물리 픽셀).
uniform vec2 uLensSize;    // 렌즈의 크기(물리 픽셀).
uniform float uMagnify;    // 렌즈 아래를 키우는 배율. 1이면 그대로.
uniform float uRefraction; // 가장자리에서 안쪽으로 휘는 정도(물리 픽셀).
uniform float uAberration; // 색이 갈라지는 정도(물리 픽셀).
uniform float uEdge;       // 굴절이 일어나는 가장자리의 폭(물리 픽셀).

uniform sampler2D uTexture;

out vec4 fragColor;

// 둥근 사각형까지의 거리. 안쪽이 음수다.
float roundedBox(vec2 p, vec2 halfSize, float radius) {
  vec2 q = abs(p) - halfSize + radius;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

vec4 sampleAt(vec2 texel) {
  vec2 uv = clamp(texel / uSize, vec2(0.0), vec2(1.0));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uTexture, uv);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;

  // 받은 텍스처가 렌즈 크기면 렌즈 기준 좌표, 화면 전체면 화면 기준 좌표다. 둘 다 받아 준다.
  bool wholeScreen = uSize.x > uLensSize.x + 2.0 || uSize.y > uLensSize.y + 2.0;
  vec2 origin = wholeScreen ? uOrigin : vec2(0.0);

  vec2 halfSize = uLensSize * 0.5;
  vec2 center = origin + halfSize;
  vec2 p = frag - center;
  float radius = min(halfSize.x, halfSize.y);
  float d = roundedBox(p, halfSize, radius);

  if (d > 0.0) {
    fragColor = sampleAt(frag);
    return;
  }

  // 가장자리로 갈수록 1에 가까워진다.
  float rim = clamp(1.0 + d / uEdge, 0.0, 1.0);
  rim = rim * rim;

  vec2 dir = length(p) > 0.001 ? normalize(p) : vec2(0.0);
  vec2 base = center + p / uMagnify - dir * uRefraction * rim;
  // 색은 가장자리에서만 갈라진다. 가운데는 또렷하게 둔다.
  vec2 split = dir * uAberration * rim;

  vec4 green = sampleAt(base);
  float red = sampleAt(base + split).r;
  float blue = sampleAt(base - split).b;

  fragColor = vec4(red, green.g, blue, green.a);
}
