#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
// uVars = (uBlend, uNoiseIntensity, uNumPoints) -> iOS buffer constants limitation workaround
uniform vec3 uVars;

uniform vec2 uPoint1;
uniform vec2 uPoint2;
uniform vec2 uPoint3;
uniform vec2 uPoint4;
uniform vec2 uPoint5;
uniform vec2 uPoint6;

uniform vec3 uColor1;
uniform vec3 uColor2;
uniform vec3 uColor3;
uniform vec3 uColor4;
uniform vec3 uColor5;
uniform vec3 uColor6;

out vec4 fragColor;

float noise(vec2 st) {
    return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

float complexNoise(vec2 st) {
    float n1 = noise(st * 1.6);
    float n2 = noise(st * 3.2);
    float n3 = noise(st * 6.4);
    float n4 = noise(st * 12.8);
    // (0.5 + 0.25 + 0.125 + 0.0625) = 0.9375 -> 1.0 / 0.9375 = 1.06666667
    return (n1 * 0.5 + n2 * 0.25 + n3 * 0.125 + n4 * 0.0625) * 1.06666667;
}

void processPoint(vec2 point, vec3 color, vec2 uv, float blend, inout vec3 sum, inout float valence) {
    float distance = length(uv - point);
    if (distance <= 0.0001) { distance = 0.0001; }
    float w = 1.0 / pow(distance, blend);
    sum += w * color;
    valence += w;
}

void main(void) {
    vec2 uv = FlutterFragCoord().xy / uSize;
    float blend = uVars.x;
    float noiseIntensity = uVars.y;
    float numPoints = uVars.z;

    vec3 sum = vec3(0.0);
    float valence = 0.0;

    if (numPoints > 0.0) { processPoint(uPoint1, uColor1, uv, blend, sum, valence); }
    if (numPoints > 1.0) { processPoint(uPoint2, uColor2, uv, blend, sum, valence); }
    if (numPoints > 2.0) { processPoint(uPoint3, uColor3, uv, blend, sum, valence); }
    if (numPoints > 3.0) { processPoint(uPoint4, uColor4, uv, blend, sum, valence); }
    if (numPoints > 4.0) { processPoint(uPoint5, uColor5, uv, blend, sum, valence); }
    if (numPoints > 5.0) { processPoint(uPoint6, uColor6, uv, blend, sum, valence); }

    if (valence > 0.0) {
        sum /= valence;
    }

    if (noiseIntensity > 0.0) {
        float n = complexNoise(uv * uSize * 0.1);
        sum = mix(sum, sum * n, -noiseIntensity);
    }

    sum = pow(sum, vec3(1.0 / 2.2));

    fragColor = vec4(sum, 1.0);
}
