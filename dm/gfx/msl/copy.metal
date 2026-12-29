// Texture copies drawn as a render pass: colour, depth and stencil (nvn_mtl.m copy_t2t_draw)
#include <metal_stdlib>
using namespace metal;
struct V { float4 p [[position]]; };
vertex V vs(uint id [[vertex_id]]) { float2 uv = float2((id << 1) & 2, id & 2); V o; o.p = float4(uv * float2(2, -2) + float2(-1, 1), 0, 1); return o; }
// p[0] = source origin (texels) + source texels per destination texel, p[1] = destination origin + source level size, p[2] = the lowest and highest source coordinates
// sampled (COPY_T2T_EDGE: the source region's first and last texel centres, so a band of the destination past the region repeats its last column and row; else unbounded)
fragment float4 fs(V in [[stage_in]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]], constant float4 *p [[buffer(0)]]) {
  float2 st = clamp(p[0].xy + (in.p.xy - p[1].xy) * p[0].zw, p[2].xy, p[2].zw); return t.sample(s, st / p[1].zw, level(0)); }
// DLSS's alpha-only pass: p[2] bounds the input content's texel centers. Clamp before sampling so padding around a dynamic or offset input never contributes alpha.
fragment float4 fsa(V in [[stage_in]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]], constant float4 *p [[buffer(0)]]) {
  float2 st = p[0].xy + (in.p.xy - p[1].xy) * p[0].zw; st = clamp(st, p[2].xy, p[2].zw); return float4(0, 0, 0, t.sample(s, st / p[1].zw, level(0)).a); }
// fs with each colour channel squared, keeping its sign: c * |c| (COPY_T2T_SQUARE: an upscaler's square-rooted input into linear colour, up_mfx_encode)
fragment float4 fsq(V in [[stage_in]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]], constant float4 *p [[buffer(0)]]) {
  float2 st = clamp(p[0].xy + (in.p.xy - p[1].xy) * p[0].zw, p[2].xy, p[2].zw); float4 c = t.sample(s, st / p[1].zw, level(0)); return float4(c.rgb * abs(c.rgb), c.a); }
struct D { float d [[depth(any)]]; };
fragment D fsd(V in [[stage_in]], depth2d<float> t [[texture(0)]], sampler s [[sampler(0)]], constant float4 *p [[buffer(0)]]) {
  float2 st = p[0].xy + (in.p.xy - p[1].xy) * p[0].zw; D o; o.d = t.read(uint2(st)); return o; }
struct DS { float d [[depth(any)]]; uint s [[stencil]]; };
fragment DS fsds(V in [[stage_in]], depth2d<float> t [[texture(0)]], texture2d<uint> ts [[texture(1)]], constant float4 *p [[buffer(0)]]) {
  float2 st = p[0].xy + (in.p.xy - p[1].xy) * p[0].zw; DS o; o.d = t.read(uint2(st)); o.s = ts.read(uint2(st)).r; return o; }
// The sources a sampler cannot read as fs does. C: the same arguments, then the values an integer destination's channels hold at most (a signed one's least is -top - 1)
// and the plane of a 3D source (one it has: copy_t2t_draw clamps it). Texels outside the source level repeat its edge, as the sampler's clamp does
struct C { float2 from, step, to, size, lo, hi; uint4 top; uint plane; };
static uint2 texel(float4 p, constant C &c) { return uint2(clamp(c.from + (p.xy - c.to) * c.step, float2(0), c.size - 1)); }
// Integers are read exactly and clamped to the destination's range (what Vulkan's vkCmdBlitImage defines for a narrower format)
static uint4 fit(uint4 v, constant C &c) { return min(v, c.top); }
static int4 fit(int4 v, constant C &c) { int4 top = int4(c.top); return clamp(v, -top - 1, top); }
fragment float4 fs3(V in [[stage_in]], texture3d<float> t [[texture(0)]], sampler s [[sampler(0)]], constant C &c [[buffer(0)]]) {
  return t.sample(s, float3((c.from + (in.p.xy - c.to) * c.step) / c.size, (c.plane + 0.5) / t.get_depth()), level(0)); }
// A multisample colour source: the average of the nearest texel's samples
fragment float4 fsm(V in [[stage_in]], texture2d_ms<float> t [[texture(0)]], constant C &c [[buffer(0)]]) {
  uint2 st = texel(in.p, c); float4 sum = 0; for (uint k = 0; k < t.get_num_samples(); k++) sum += t.read(st, k); return sum / t.get_num_samples(); }
fragment uint4 fu(V in [[stage_in]], texture2d<uint> t [[texture(0)]], constant C &c [[buffer(0)]]) { return fit(t.read(texel(in.p, c)), c); }
fragment uint4 fu3(V in [[stage_in]], texture3d<uint> t [[texture(0)]], constant C &c [[buffer(0)]]) { return fit(t.read(uint3(texel(in.p, c), c.plane)), c); }
fragment uint4 fum(V in [[stage_in]], texture2d_ms<uint> t [[texture(0)]], constant C &c [[buffer(0)]]) { return fit(t.read(texel(in.p, c), 0), c); }
fragment int4 fi(V in [[stage_in]], texture2d<int> t [[texture(0)]], constant C &c [[buffer(0)]]) { return fit(t.read(texel(in.p, c)), c); }
fragment int4 fi3(V in [[stage_in]], texture3d<int> t [[texture(0)]], constant C &c [[buffer(0)]]) { return fit(t.read(uint3(texel(in.p, c), c.plane)), c); }
fragment int4 fim(V in [[stage_in]], texture2d_ms<int> t [[texture(0)]], constant C &c [[buffer(0)]]) { return fit(t.read(texel(in.p, c), 0), c); }
// Multisample depth and stencil: sample 0, as the Metal resolve of a whole depth texture takes (copy_t2t_enc)
fragment D fsdm(V in [[stage_in]], depth2d_ms<float> t [[texture(0)]], constant C &c [[buffer(0)]]) { D o; o.d = t.read(texel(in.p, c), 0); return o; }
fragment DS fsdsm(V in [[stage_in]], depth2d_ms<float> t [[texture(0)]], texture2d_ms<uint> ts [[texture(1)]], constant C &c [[buffer(0)]]) {
  uint2 st = texel(in.p, c); DS o; o.d = t.read(st, 0); o.s = ts.read(st, 0).r; return o; }
