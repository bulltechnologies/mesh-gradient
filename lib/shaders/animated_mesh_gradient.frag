#include <flutter/runtime_effect.glsl>

#define S(a,b,t) smoothstep(a,b,t)

uniform vec2 uSize;
uniform float uTime;

uniform float uFrequency;
uniform float uAmplitude;
uniform float uSpeed;
uniform float uGrain;

uniform vec3 uColor1;
uniform vec3 uColor2;
uniform vec3 uColor3;
uniform vec3 uColor4;

uniform float uColor1Alpha;
uniform float uColor2Alpha;
uniform float uColor3Alpha;
uniform float uColor4Alpha;

out vec4 fragColor;

// Precomputed rotation matrix for -5.0 degrees
const mat2 kRotMinus5 = mat2(0.996194698, -0.0871557427, 0.0871557427, 0.996194698);

mat2 Rot(float a)
{
    float s = sin(a);
    float c = cos(a);
    return mat2(c, -s, s, c);
}

// Fast hash
vec2 hash(vec2 p)
{
    p = vec2(dot(p, vec2(2127.1, 81.17)), dot(p, vec2(1269.5, 283.37)));
    return fract(sin(p) * 43758.5453);
}

float noise(in vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);

    float n = mix(
        mix(dot(-1.0 + 2.0 * hash(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0)),
            dot(-1.0 + 2.0 * hash(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
        mix(dot(-1.0 + 2.0 * hash(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)),
            dot(-1.0 + 2.0 * hash(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x),
        u.y
    );
    return 0.5 + 0.5 * n;
}

float grainNoise(vec2 p)
{
    return fract(sin(dot(p * -1.0, vec2(12.9898, 78.233))) * 43758.5453);
}

void main()
{
    vec2 uv = FlutterFragCoord().xy / uSize;
    float ratio = uSize.x / uSize.y;

    vec2 tuv = uv - 0.5;

    // Rotate with noise
    float degree = noise(vec2(uTime * 0.1, tuv.x * tuv.y));

    // Convert (degree - 0.5) * 720 deg + 180 deg to radians directly:
    // 720 deg in rad = 4*PI = 12.566370614359172
    // 180 deg in rad = PI = 3.141592653589793
    float angle = (degree - 0.5) * 12.566370614359172 + 3.141592653589793;

    tuv.y *= 1.0 / ratio;
    tuv *= Rot(angle);
    tuv.y *= ratio;

    // Wave warp with sin
    float frequency = uFrequency;
    float amplitude = uAmplitude;
    float speed = uTime * uSpeed;

    tuv.x += sin(tuv.y * frequency + speed) / amplitude;
    tuv.y += sin(tuv.x * frequency * 1.5 + speed) / (amplitude * 0.5);

    // Compute layer factor once using precalculated matrix and single smoothstep
    float layerFactor = S(-0.3, 0.2, (tuv * kRotMinus5).x);

    vec3 layer1 = mix(uColor1, uColor2, layerFactor);
    float layer1Alpha = mix(uColor1Alpha, uColor2Alpha, layerFactor);

    vec3 layer2 = mix(uColor3, uColor4, layerFactor);
    float layer2Alpha = mix(uColor3Alpha, uColor4Alpha, layerFactor);

    float blendFactor = S(0.5, -0.3, tuv.y);
    vec3 finalComp = mix(layer1, layer2, blendFactor);
    float finalAlpha = mix(layer1Alpha, layer2Alpha, blendFactor);

    // Conditionally apply grain noise only if grain > 0
    if (uGrain > 0.0) {
        vec3 grainedRgb = finalComp + (finalComp * grainNoise(uv) * uGrain);
        fragColor = vec4(grainedRgb * finalAlpha, finalAlpha);
    } else {
        fragColor = vec4(finalComp * finalAlpha, finalAlpha);
    }
}
