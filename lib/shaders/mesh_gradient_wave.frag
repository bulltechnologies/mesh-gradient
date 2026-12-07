#include <flutter/runtime_effect.glsl>

// AnimatedMeshGradient bending a picture of the content behind it
// (MeshGradientDistortion): the gradient is drawn as it is without a
// distortion, and the content beneath is pushed along the slopes of a calm,
// broad copy of the gradient's own field.
//
// The five-sample colour split is from Libraries.dev distortion-waves,
// ios/DistortionWaveShaders.metal (MIT, © 2026 Jakub Antalik; see
// third_party/distortion_waves/LICENSE).

#define S(a,b,t) smoothstep(a,b,t)

// Impeller on Metal binds every uniform to its own buffer slot, and Metal has
// 31 of them (0-30), so related values share a vec4.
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
uniform vec4 uAlphas; // colour 1..4 alpha

uniform float uStrength;
uniform vec4 uFlow;   // amount (px), breadth (share of the short side), pace, aberration
uniform vec4 uMix;    // opacity, picture on (0/1), most split (px), twist
uniform vec4 uRegion; // the picture's rect in the gradient: left, top, width, height
uniform vec4 uFill;   // premultiplied colour under the picture

uniform sampler2D uSharp;

out vec4 fragColor;

// ─── Mesh gradient (as animated_mesh_gradient.frag) ─────────────────────────

const mat2 kRotMinus5 = mat2(0.996194698, -0.0871557427, 0.0871557427, 0.996194698);

mat2 Rot(float a)
{
    float s = sin(a);
    float c = cos(a);
    return mat2(c, -s, s, c);
}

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

// The gradient's coordinates at fragPx and time t, turned by its noise (twist
// of its full turn); with ripple > 0, waved by its sines as well.
vec2 meshCoords(vec2 fragPx, float t, float twist, float ripple)
{
    vec2 uv = fragPx / uSize;
    float ratio = uSize.x / uSize.y;
    vec2 tuv = uv - 0.5;
    float degree = noise(vec2(t * 0.1, tuv.x * tuv.y));
    float angle = (degree - 0.5) * 12.566370614359172 * twist + 3.141592653589793;
    tuv.y *= 1.0 / ratio;
    tuv *= Rot(angle);
    tuv.y *= ratio;
    if (ripple > 0.0) {
        float speed = t * uSpeed;
        tuv.x += sin(tuv.y * uFrequency + speed) / uAmplitude;
        tuv.y += sin(tuv.x * uFrequency * 1.5 + speed) / (uAmplitude * 0.5);
    }
    return tuv;
}

// The two blends that make the gradient's colour: across its layers (x) and
// from one layer to the other (y), each 0-1.
vec2 meshBands(vec2 fragPx)
{
    vec2 tuv = meshCoords(fragPx, uTime, 1.0, 1.0);
    return vec2(S(-0.3, 0.2, (tuv * kRotMinus5).x), S(0.5, -0.3, tuv.y));
}

vec4 meshColorOf(vec2 bands)
{
    vec3 layer1 = mix(uColor1, uColor2, bands.x);
    float layer1Alpha = mix(uAlphas.x, uAlphas.y, bands.x);
    vec3 layer2 = mix(uColor3, uColor4, bands.x);
    float layer2Alpha = mix(uAlphas.z, uAlphas.w, bands.x);
    return vec4(mix(layer1, layer2, bands.y), mix(layer1Alpha, layer2Alpha, bands.y));
}

// ─── The bend ────────────────────────────────────────────────────────────────

// How fast the sheet turns and circles, per unit of its clock: steady, so the
// bend never settles. The mesh's noise alone turns it at a wandering rate
// that can all but stop, and did (7 December 2026).
const float kSpin = 0.3;
const vec2 kCircle = vec2(0.37, 0.26);
const float kCircleSize = 0.22;

// The calm copy of the gradient the content lies under, read as the thickness
// of a sheet of glass: the gradient's own turning blends, on a slower clock
// (uFlow.z of the gradient's pace), turning less (uMix.w of its twist, so
// they fold into fewer bands) and without its quick sine ripples, with wider,
// softer bands. On top, the sheet turns and circles steadily, so its few,
// broad swells keep travelling across the content.
float sheetAt(vec2 p)
{
    float t = uTime * uFlow.z;
    vec2 tuv = meshCoords(p, t, uMix.w, 0.0);
    tuv = tuv * Rot(t * kSpin) + kCircleSize * vec2(sin(t * kCircle.x), cos(t * kCircle.y));
    return S(-0.55, 0.45, (tuv * kRotMinus5).x) + S(0.7, -0.55, tuv.y);
}

// How far the content at p is pushed: along the sheet's slope, read across
// uFlow.y of the short side so only broad swells count; uFlow.x pixels where
// the sheet is steepest.
vec2 bendAt(vec2 p)
{
    float span = max(uFlow.y * min(uSize.x, uSize.y), 1.0);
    vec2 dx = vec2(span, 0.0);
    vec2 dy = vec2(0.0, span);
    vec2 slope = vec2(sheetAt(p + dx) - sheetAt(p - dx), sheetAt(p + dy) - sheetAt(p - dy)) / (2.0 * span);
    // A blend's steepest slope is 1.5 per 0.95 of the area (smoothstep over
    // 0.95), so this is about uFlow.x pixels at a single band's steepest.
    vec2 push = slope * min(uSize.x, uSize.y) * (0.95 / 1.5) * uFlow.x;
    float l = length(push);
    float most = uFlow.x * 1.5;
    return l > most ? push * (most / l) : push;
}

// ─── The picture ─────────────────────────────────────────────────────────────

// The picture at q (gradient pixels), over the fill. With a fill, outside the
// picture is the fill; without one, the picture's edge pixels are held.
vec4 pictureAt(vec2 q)
{
    vec2 raw = (q - uRegion.xy) / uRegion.zw;
    vec2 uv = clamp(raw, vec2(0.0), vec2(1.0));
    if (uFill.a > 0.0 && (raw.x != uv.x || raw.y != uv.y)) {
        return uFill;
    }
    vec4 c = texture(uSharp, uv);
    return c + uFill * (1.0 - c.a);
}

// How much each of five samples, red end to blue end, gives to each channel.
vec3 spectrumWeight(int i)
{
    if (i == 0) return vec3(0.571, 0.0, 0.0);
    if (i == 1) return vec3(0.343, 0.206, 0.0);
    if (i == 2) return vec3(0.086, 0.588, 0.086);
    if (i == 3) return vec3(0.0, 0.206, 0.343);
    return vec3(0.0, 0.0, 0.571);
}

float dither(vec2 p)
{
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))) - 0.5;
}

void main()
{
    vec2 p = FlutterFragCoord().xy;
    float strength = uStrength;

    // ── The content, bent, with its colours parted where it moved.
    vec4 content = vec4(0.0);
    bool inside = uMix.y > 0.5 && (uFill.a > 0.0 || (p.x >= uRegion.x && p.y >= uRegion.y
        && p.x <= uRegion.x + uRegion.z && p.y <= uRegion.y + uRegion.w));
    if (inside) {
        vec2 bend = uFlow.x > 0.0 ? bendAt(p) * strength : vec2(0.0);
        vec2 s = p - bend;
        vec2 split = bend * uFlow.w;
        float sl = length(split);
        if (sl > uMix.z) split *= uMix.z / sl;
        if (dot(split, split) < 0.0625) {
            content = pictureAt(s);
        } else {
            for (int i = 0; i < 5; i++) {
                float along = float(i) / 4.0 * 2.0 - 1.0;
                vec4 c = pictureAt(s + split * along);
                content += vec4(c.rgb * spectrumWeight(i), c.a / 5.0);
            }
        }
        content *= strength;
    }

    // ── The gradient's colour, unbent, as without a distortion.
    vec4 mesh = meshColorOf(meshBands(p));
    vec3 rgb = mesh.rgb;
    if (uGrain > 0.0) {
        rgb = rgb + (rgb * grainNoise(p / uSize) * uGrain);
    }
    float a = clamp(mesh.a * uMix.x, 0.0, 1.0) * strength;
    float noiseValue = dither(p) * 2.0 / 255.0;
    vec4 colour = vec4(clamp(rgb * a + noiseValue * a, 0.0, 1.0), clamp(a, 0.0, 1.0));

    // The colour over the picture; both premultiplied.
    fragColor = colour + content * (1.0 - colour.a);
}
