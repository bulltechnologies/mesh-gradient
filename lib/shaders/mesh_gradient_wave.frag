#include <flutter/runtime_effect.glsl>

// AnimatedMeshGradient bending a picture of the content behind it
// (MeshGradientDistortion): always by the flow of its own colour bands, and
// once by the wave.
//
// The wave field, lens, progressive blur mask and edge colour are ported from
// Libraries.dev distortion-waves, ios/DistortionWaveShaders.metal (MIT,
// © 2026 Jakub Antalik; see third_party/distortion_waves/LICENSE). Changes:
// both sides of the library's transition are the same picture, so there is no
// cover zone; the palette is replaced by the mesh gradient's colour, drawn
// unbent; the blur's two copies are pre-blurred pictures. The flow is not
// from the library.
//
// Everything is read from one signed distance to the front:
//   d > 0  the wave has not got here yet
//   d = 0  the front
//   d < 0  the wave has passed

#define S(a,b,t) smoothstep(a,b,t)
#define PI 3.141592653589793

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

// Impeller on Metal binds every uniform to its own buffer slot, and Metal has
// 31 of them (0-30). Thirty-five separate uniforms failed to build on iPhone,
// so related values are packed into vec4 and mat4. The float order is
// unchanged (a mat4 takes 16 floats, column by column, and column i is
// m[i]), so the painter's setFloat indices still line up. The #defines keep
// the old names for the body below.
uniform vec4 uAlphas; // colour 1..4 alpha
#define uColor1Alpha uAlphas.x
#define uColor2Alpha uAlphas.y
#define uColor3Alpha uAlphas.z
#define uColor4Alpha uAlphas.w

uniform float uStrength;
// The wave's field (MeshGradientWaveFront.packed).
uniform mat4 uFA;    // columns uF0..uF3
#define uF0 uFA[0]   // originX, originY, spine, radius
#define uF1 uFA[1]   // squash, time, energy, swell
#define uF2 uFA[2]   // width, height, gravity, glow
#define uF3 uFA[3]   // clearRadius, rim, tilt, ring
uniform vec4 uF4;    // hold, launched, hairClearRadius, -
uniform vec4 uLens;  // amplitude, lensWidth, aberration, flow
uniform vec4 uBlur;  // blur, blurAhead, blurBehind, nearBlur
uniform vec4 uBand;  // lead, tail, bandStrength, cornerRadius
uniform vec4 uRim;   // rimWidth, rimSoftness, rimUnevenness, rimPulse
uniform vec4 uHair;  // hairlineWidth, hairlineOpacity, hairlineWhite, flowAberration
uniform vec4 uMix;   // opacity, tint, picture on (0/1), -
uniform vec4 uRegion; // the picture's rect in the gradient: left, top, width, height
uniform vec4 uFill;  // premultiplied colour under the picture
uniform mat4 uLA;    // edge lumps uL0..uL3: centre, length, depth, -
#define uL0 uLA[0]
#define uL1 uLA[1]
#define uL2 uLA[2]
#define uL3 uLA[3]
uniform vec4 uL4;
uniform vec4 uL5;
uniform vec4 uL6;

uniform sampler2D uSharp;
uniform sampler2D uNear;
uniform sampler2D uFar;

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

// The two blends that make the gradient's colour at fragPx: across its layers
// (x) and from one layer to the other (y), each 0-1.
vec2 meshBands(vec2 fragPx)
{
    vec2 uv = fragPx / uSize;
    float ratio = uSize.x / uSize.y;
    vec2 tuv = uv - 0.5;
    float degree = noise(vec2(uTime * 0.1, tuv.x * tuv.y));
    float angle = (degree - 0.5) * 12.566370614359172 + 3.141592653589793;
    tuv.y *= 1.0 / ratio;
    tuv *= Rot(angle);
    tuv.y *= ratio;
    float speed = uTime * uSpeed;
    tuv.x += sin(tuv.y * uFrequency + speed) / uAmplitude;
    tuv.y += sin(tuv.x * uFrequency * 1.5 + speed) / (uAmplitude * 0.5);
    return vec2(S(-0.3, 0.2, (tuv * kRotMinus5).x), S(0.5, -0.3, tuv.y));
}

vec4 meshColorOf(vec2 bands)
{
    vec3 layer1 = mix(uColor1, uColor2, bands.x);
    float layer1Alpha = mix(uColor1Alpha, uColor2Alpha, bands.x);
    vec3 layer2 = mix(uColor3, uColor4, bands.x);
    float layer2Alpha = mix(uColor3Alpha, uColor4Alpha, bands.x);
    return vec4(mix(layer1, layer2, bands.y), mix(layer1Alpha, layer2Alpha, bands.y));
}

// The flow: the gradient read as a sheet of glass whose thickness is its two
// blends, so the content behind is pushed along their slopes. It is the same
// field, at the same moment, as the colour drawn over it, so the bend sits
// where the colours change and moves with them. Steepest where a band is
// sharpest; about uLens.w pixels there.
vec2 flowAt(vec2 p, vec2 bands)
{
    const float e = 1.5;
    float h = bands.x + bands.y;
    vec2 bx = meshBands(p + vec2(e, 0.0));
    vec2 by = meshBands(p + vec2(0.0, e));
    vec2 slope = vec2(bx.x + bx.y - h, by.x + by.y - h) / e;
    // A blend's steepest slope is 3 per half the area (smoothstep over 0.5).
    vec2 push = slope * min(uSize.x, uSize.y) / 3.0 * uLens.w;
    float l = length(push);
    float most = uLens.w * 1.5;
    return l > most ? push * (most / l) : push;
}

// ─── The field ───────────────────────────────────────────────────────────────

float sq(float x) { return x * x; }

// How much of the wave acts here: 0 on a held source (a ring's), 1 clear of it.
float heldAt(vec2 p)
{
    float hold = uF4.x;
    if (hold <= 0.0) return 1.0;
    return S(hold * 0.9, hold * 1.8, length(p - uF0.xy));
}

// Signed distance to the front (returned), with the direction away from the
// source on screen (n), the position in the wave's frame (q), relative to the
// origin on screen (raw) and the field's gradient length (g).
float fieldAt(vec2 p, out vec2 n, out vec2 q, out vec2 raw, out float g)
{
    raw = p - uF0.xy;
    float cs = cos(uF3.z);
    float sn = sin(uF3.z);
    q = vec2(cs * raw.x + sn * raw.y, -sn * raw.x + cs * raw.y);
    float spine = uF0.z;
    float radius = uF0.w;
    float squash = uF1.x;
    float time = uF1.y;
    float swell = uF1.w;

    float mx = q.x * squash;
    vec2 v = vec2(max(abs(mx) - spine, 0.0), q.y);
    float l = max(length(v), 1e-3);
    float sx = q.x < 0.0 ? -1.0 : 1.0;
    vec2 grad = vec2(v.x * sx * squash, v.y) / l;
    g = max(length(grad), 1e-3);

    float bend;
    if (uF3.w > 0.5) {
        float a = atan(q.y, q.x);
        bend = 0.62 * sin(2.0 * a + time * 1.1) + 0.38 * sin(3.0 * a - time * 1.5 + 1.7);
    } else {
        float s = mx * 0.0058;
        bend = 0.62 * sin(s + time * 1.1) + 0.38 * sin(s * 2.1 - time * 1.5 + 1.7);
    }

    vec2 nn = grad / g;
    n = vec2(cs * nn.x - sn * nn.y, sn * nn.x + cs * nn.y);
    return (l - radius) / g + swell * bend;
}

float distanceAt(vec2 p)
{
    vec2 n; vec2 q; vec2 raw; float g;
    return fieldAt(p, n, q, raw, g);
}

// ─── The picture, with its progressive blur ─────────────────────────────────

// The coverage of a blurred copy whose radius runs from `from` to `to`.
float copyCoverage(float radius, float from, float to)
{
    float t = clamp((radius - from) / max(to - from, 1e-3), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

// The picture at q (gradient pixels), blurred by `radius`, over the fill.
// With a fill, the picture lies on it, and outside the picture is the fill;
// without one, the picture's edge pixels are held.
vec4 pictureAt(vec2 q, float radius)
{
    vec2 raw = (q - uRegion.xy) / uRegion.zw;
    vec2 uv = clamp(raw, vec2(0.0), vec2(1.0));
    if (uFill.a > 0.0 && (raw.x != uv.x || raw.y != uv.y)) {
        // Off the picture the blurred copies have faded to the fill already.
        return uFill;
    }
    vec4 c = texture(uSharp, uv);
    float nearBlur = uBlur.w;
    if (radius > 0.01) {
        c = mix(c, texture(uNear, uv), copyCoverage(radius, 0.0, nearBlur));
        c = mix(c, texture(uFar, uv), copyCoverage(radius, nearBlur, uBlur.x));
    }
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

// ─── The edges ───────────────────────────────────────────────────────────────

// Signed distance to a rect with continuous corners.
float continuousRectSDF(vec2 p, vec2 halfSize, float radius)
{
    float a = min(radius * 1.528665, min(halfSize.x, halfSize.y));
    vec2 q = abs(p) - (halfSize - a);
    if (q.x <= 0.0 || q.y <= 0.0) {
        return max(abs(p.x) - halfSize.x, abs(p.y) - halfSize.y);
    }
    float n = 3.26;
    vec2 u = q / a;
    float norm = pow(pow(u.x, n) + pow(u.y, n), 1.0 / n);
    vec2 gr = pow(u / max(norm, 1e-4), vec2(n - 1.0));
    return (norm - 1.0) * a / max(length(gr), 1e-3);
}

float signOf(float x) { return x < 0.0 ? -1.0 : 1.0; }

// Where a point is along the rounded-rect edge, clockwise from the top centre
// (x), and the whole perimeter (y).
vec2 perimeterAt(vec2 p, vec2 halfSize, float r)
{
    float ex = max(halfSize.x - r, 0.0);
    float ey = max(halfSize.y - r, 0.0);
    float arc = 0.5 * PI * r;
    float P = 4.0 * (ex + ey + arc);
    float ax = abs(p.x);
    float ay = abs(p.y);
    if (ax > ex && ay > ey) {
        vec2 v = p - vec2(signOf(p.x) * ex, signOf(p.y) * ey);
        float a;
        float base;
        if (p.x >= 0.0 && p.y < 0.0) { a = atan(v.x, -v.y); base = ex; }
        else if (p.x >= 0.0) { a = atan(v.y, v.x); base = ex + arc + 2.0 * ey; }
        else if (p.y >= 0.0) { a = atan(-v.x, v.y); base = 3.0 * ex + 2.0 * arc + 2.0 * ey; }
        else { a = atan(-v.y, -v.x); base = 3.0 * ex + 3.0 * arc + 4.0 * ey; }
        return vec2(base + r * clamp(a, 0.0, 0.5 * PI), P);
    }
    bool side = ax > ex ? true : (ay > ey ? false : (halfSize.x - ax) < (halfSize.y - ay));
    if (side) {
        return vec2(p.x >= 0.0 ? ex + arc + (p.y + ey) : 3.0 * ex + 3.0 * arc + 2.0 * ey + (ey - p.y), P);
    }
    return vec2(p.y < 0.0 ? (p.x >= 0.0 ? p.x : P + p.x) : ex + 2.0 * arc + 2.0 * ey + (ex - p.x), P);
}

float lump(vec4 L, float s, float P)
{
    float ds = s - L.x;
    ds -= P * floor(ds / P + 0.5);
    return L.z * exp(-sq(ds / max(L.y, 1e-3)));
}

// The edge colour's thickness at s, as a share of the rim width (about 1).
float rimThickness(float s, float P)
{
    float t = 0.08 + lump(uL0, s, P) + lump(uL1, s, P) + lump(uL2, s, P) + lump(uL3, s, P)
        + lump(uL4, s, P) + lump(uL5, s, P) + lump(uL6, s, P);
    return t / 1.0498;
}

float dither(vec2 p)
{
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))) - 0.5;
}

vec3 saturate3(vec3 c, float amount)
{
    float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
    return clamp(mix(vec3(luma), c, amount), 0.0, 1.0);
}

void main()
{
    vec2 p = FlutterFragCoord().xy;
    vec2 n; vec2 q; vec2 raw; float g;
    float d = fieldAt(p, n, q, raw, g);
    float energy = uF1.z;
    float gravity = uF2.z;
    float held = heldAt(p);
    float strength = uStrength;

    // ── Lens: the content rises once as the swell passes; gravity pulls it
    // toward the source before the launch.
    float u = d / (uLens.y * (d > 0.0 ? 0.85 : 1.5));
    float lift = exp(-u * u);
    float r = max(length(raw), 1.0);
    vec2 swollen = n * energy * uLens.x * lift * held * strength;
    vec2 inward = raw / r;
    float pulled = gravity * held * strength;
    vec2 s = p - swollen + inward * pulled * exp(-r / 900.0);
    vec2 split = (swollen - inward * pulled * exp(-r / 240.0)) * uLens.z;

    // ── The flow: the gradient's own bands bend the content, always.
    vec2 bands = meshBands(p);
    if (uLens.w > 0.0 && uMix.z > 0.5) {
        vec2 flow = flowAt(p, bands) * strength;
        s -= flow;
        split += flow * uHair.w;
    }

    // ── The picture, sampled where the lens moved it, blurred around the
    // front: over the whole area when it has a fill to lie on, otherwise
    // only where it was taken.
    vec4 content = vec4(0.0);
    bool inside = uMix.z > 0.5 && (uFill.a > 0.0 || (p.x >= uRegion.x && p.y >= uRegion.y
        && p.x <= uRegion.x + uRegion.z && p.y <= uRegion.y + uRegion.w));
    if (inside) {
        float bd = distanceAt(s);
        float bu = bd / (bd > 0.0 ? uBlur.y : uBlur.z);
        float blurRadius = energy * uBlur.x * exp(-bu * bu) * heldAt(s) * strength;
        if (dot(split, split) < 0.0625) {
            content = pictureAt(s, blurRadius);
        } else {
            for (int i = 0; i < 5; i++) {
                float along = float(i) / 4.0 * 2.0 - 1.0;
                vec4 c = pictureAt(s + split * along, blurRadius);
                content += vec4(c.rgb * spectrumWeight(i), c.a / 5.0);
            }
        }
        content *= strength;
    }

    // ── The gradient's colour, unbent, as without a distortion; the wave
    // adds the band riding its front.
    vec4 mesh = meshColorOf(bands);
    vec3 meshRgb = mesh.rgb;
    if (uGrain > 0.0) {
        meshRgb = meshRgb + (meshRgb * grainNoise(p / uSize) * uGrain);
    }
    float glow = uF2.w;
    float rim = uF3.y;
    float lead = uBand.x;
    float tail = uBand.y;
    float time = uF1.y;
    vec2 size = uF2.xy;
    vec2 c = p - size * 0.5;
    float cornerRadius = uBand.w;
    float inset = max(-continuousRectSDF(c, size * 0.5, cornerRadius), 0.0);

    bool ring = uF3.w > 0.5;
    float turn = atan(q.y, q.x);
    float along = q.x * 0.0068;
    float lobes = ring
        ? 0.5 + 0.5 * sin(2.0 * turn + time * 1.4) * cos(turn - time * 0.7 + 1.2)
        : 0.5 + 0.5 * sin(along * 1.3 + time * 1.4) * cos(along * 0.6 - time * 0.7 + 1.2);
    float bandA = 0.0;
    if (glow > 0.0 && d < lead) {
        if (d >= 0.0) {
            float k = 1.0 - d / lead;
            bandA = k * k * k * (k * (k * 6.0 - 15.0) + 10.0);
        } else {
            bandA = pow(1.0 - clamp(-d / (tail * mix(0.6, 1.3, lobes)), 0.0, 1.0), 2.3);
        }
        bandA *= glow * uBand.z * mix(0.6, 1.0, exp(-inset / 140.0)) * held;
    }

    float rimWidth = uRim.x;
    float rimSoftness = uRim.y;
    float unevenness = uRim.z;
    float pulse = uRim.w;
    float hairWidth = uHair.x;
    float rimA = 0.0;
    float hairA = 0.0;
    float shimmer = 0.5;
    bool nearEdge = rim > 0.0 && inset < max(rimWidth * 2.2 * (1.0 + 1.9 * unevenness), hairWidth * 0.5 + 0.75);
    if (nearEdge) {
        vec2 edge = perimeterAt(c, size * 0.5, cornerRadius);
        float thickness = 1.0;
        if (unevenness > 0.0) {
            thickness = max(1.0 + (rimThickness(edge.x, edge.y) - 1.0) * unevenness, 0.04);
        }
        float hug = exp(-sq(inset / (rimWidth * thickness)));
        float reached = 1.0 - S(-lead * 0.7, lead * 0.5, d);
        float kept = S(-rimSoftness, rimSoftness, d + (uF0.w - uF3.x) / g);
        shimmer = 0.5 + 0.5 * sin(time * 3.4 - edge.x / edge.y * 4.0 * PI);
        rimA = hug * reached * kept * rim * mix(1.0, 0.7 + 0.3 * shimmer, pulse);
        if (hairWidth > 0.0) {
            float line = 1.0 - S(hairWidth * 0.5, hairWidth * 0.5 + 0.75, inset);
            float hairKept = S(-rimSoftness, rimSoftness, d + (uF0.w - uF4.z) / g);
            hairA = line * reached * hairKept * rim * uHair.y
                * mix(0.5, 1.0, S(0.1, 1.5, thickness))
                * mix(1.0, 0.55 + 0.45 * shimmer, pulse);
        }
    }

    // The tint where the wave is not, rising to the full opacity on the band.
    float opacity = uMix.x;
    float tint = uMix.y;
    float colourA = clamp(mesh.a * opacity * (tint + (1.0 - tint) * bandA), 0.0, 1.0);
    rimA *= mesh.a;
    hairA *= mesh.a;

    // On the band the colour is richer, whitening just behind the front.
    vec3 bandRgb = saturate3(meshRgb, 1.0 + 0.22 * bandA);
    bandRgb = mix(bandRgb, vec3(1.0), 0.7 * exp(-sq((d + 8.0) / 26.0)) * bandA);
    vec3 rimRgb = saturate3(meshRgb, 1.1);
    vec3 rgb = mix(bandRgb, rimRgb, rimA / (rimA + colourA + 1e-4));

    float a = 1.0 - (1.0 - colourA) * (1.0 - rimA);
    float total = 1.0 - (1.0 - a) * (1.0 - hairA);
    if (hairA > 0.0) {
        vec3 hair = mix(rimRgb, vec3(1.0), uHair.z * (0.5 + 0.5 * shimmer));
        rgb = (rgb * a * (1.0 - hairA) + hair * hairA) / max(total, 1e-4);
    }
    total *= strength;

    float noiseValue = dither(p) * 2.0 / 255.0;
    vec4 colour = vec4(clamp(rgb * total + noiseValue * total, 0.0, 1.0), clamp(total, 0.0, 1.0));

    // The colour over the picture; both premultiplied.
    fragColor = colour + content * (1.0 - colour.a);
}
