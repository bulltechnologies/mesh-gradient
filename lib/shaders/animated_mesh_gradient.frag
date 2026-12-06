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

// Optional wave distortion (MeshGradientDistortion). uWaveStrength 0 is off
// and costs one branch. Lengths are in logical pixels, times in seconds.
uniform float uWaveTime;
uniform float uWaveStrength;
uniform vec2 uWaveOrigin;      // In 0..1 of the size; may lie outside it.
uniform float uWaveAmplitude;  // How far the crest bends the gradient.
uniform float uWaveLensWidth;  // How wide the bent band is.
uniform float uWavePeriod;     // Seconds between waves.
uniform float uWaveTravel;     // Seconds for a wave to cross the area.
uniform float uWaveAberration; // Colour split at the crest.
uniform float uWaveRim;        // Rainbow light on the crest.
uniform float uWaveEdgeGlow;   // Colour left on the edges after a wave.
uniform float uWaveEdgeWidth;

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

// The mesh colour (premultiplied by its own alpha later) at a pixel position.
vec4 meshColor(vec2 fragPx)
{
    vec2 uv = fragPx / uSize;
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
    return vec4(finalComp, finalAlpha);
}

vec3 spectrum(float t)
{
    return 0.5 + 0.5 * cos(6.283185307179586 * (t + vec3(0.0, 0.33, 0.67)));
}

void main()
{
    vec2 fragPx = FlutterFragCoord().xy;
    vec2 uv = fragPx / uSize;

    vec4 mesh;
    vec3 light = vec3(0.0);

    if (uWaveStrength > 0.0) {
        vec2 origin = uWaveOrigin * uSize;
        vec2 toPixel = fragPx - origin;
        float dist = length(toPixel);
        vec2 dir = dist > 0.001 ? toPixel / dist : vec2(0.0, -1.0);

        // The farthest corner from the origin: where a wave ends.
        vec2 far = max(abs(origin), abs(uSize - origin));
        float reach = length(far) + uWaveLensWidth;
        float pace = reach / max(uWaveTravel, 0.05);
        float period = max(uWavePeriod, 0.05);
        float cycle = uWaveTime / period;

        float push = 0.0;
        float crest = 0.0;
        float crestSide = 0.0;
        float edge = 0.0;
        // Up to three waves are in flight at once; older ones are gone.
        for (int k = 0; k < 3; k++) {
            float age = (fract(cycle) + float(k)) * period;
            float radius = age * pace;
            float life = radius / reach;
            // A wave not yet born (before the first period) or already past
            // the far corner contributes nothing.
            float born = step(age, uWaveTime + 0.0001);
            float alive = step(life, 1.0);
            float fade = born * alive * S(0.0, 0.12, life) * (1.0 - S(0.65, 1.0, life));
            float x = (dist - radius) / max(uWaveLensWidth, 1.0);
            float lens = exp(-x * x);
            // Pixels just ahead are pulled back and pixels just behind pushed
            // on, so the crest magnifies like a travelling lens.
            push += -2.0 * x * lens * fade;
            crest += lens * fade;
            crestSide += x * lens * fade;
            // Behind the crest the edges keep the wave's colour a little while.
            // It brightens as the crest passes and then fades, so it never
            // starts with a hard line.
            float behind = radius - dist;
            float lensPx = max(uWaveLensWidth, 1.0);
            float passed = S(-0.5 * lensPx, lensPx, behind);
            edge = max(edge, passed * exp(-max(behind, 0.0) / (lensPx * 3.0)) * fade);
        }

        float strength = uWaveStrength;
        vec2 bent = fragPx - dir * push * uWaveAmplitude * strength;

        if (uWaveAberration > 0.0) {
            vec2 split = dir * uWaveAberration * crest * strength;
            vec4 mid = meshColor(bent);
            float r = meshColor(bent + split).r;
            float b = meshColor(bent - split).b;
            mesh = vec4(r, mid.g, b, mid.a);
        } else {
            mesh = meshColor(bent);
        }

        if (uWaveRim > 0.0) {
            // Hue runs across the crest, so the light is a thin rainbow.
            float across = crest > 0.0001 ? crestSide / crest : 0.0;
            light += spectrum(0.62 + 0.28 * across + uWaveTime * 0.08) * crest * uWaveRim * strength;
        }

        if (uWaveEdgeGlow > 0.0 && uWaveEdgeWidth > 0.0) {
            float toEdge = min(min(fragPx.x, fragPx.y), min(uSize.x - fragPx.x, uSize.y - fragPx.y));
            float band = 1.0 - S(0.0, uWaveEdgeWidth, toEdge);
            band *= band;
            float around = (uv.x + uv.y) * 0.5 + uWaveTime * 0.1;
            light += spectrum(around) * band * edge * uWaveEdgeGlow * strength;
        }
    } else {
        mesh = meshColor(fragPx);
    }

    vec3 finalComp = mesh.rgb;
    float finalAlpha = mesh.a;

    // Conditionally apply grain noise only if grain > 0
    if (uGrain > 0.0) {
        finalComp = finalComp + (finalComp * grainNoise(uv) * uGrain);
    }

    if (uWaveStrength > 0.0) {
        // The wave's light is added on top and also shows where the gradient
        // is see-through.
        float lightAlpha = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
        float outAlpha = clamp(finalAlpha + lightAlpha * (1.0 - finalAlpha), 0.0, 1.0);
        fragColor = vec4(min(finalComp * finalAlpha + light, vec3(outAlpha)), outAlpha);
    } else {
        // Exactly the output from before the distortion existed.
        fragColor = vec4(finalComp * finalAlpha, finalAlpha);
    }
}
