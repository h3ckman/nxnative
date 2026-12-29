// Texture-to-texture copies that Metal's blit cannot do and the host draws (copy_t2t_draw): a destination region past the level's edge, integer formats, multisample
// sources, and planes of 3D textures. Every case fills the destination with a known value first and compares the whole level after, so a pixel outside the region that
// changed fails it too. The expected values are written out by hand.
// t_copy_draw N runs case N, t_copy_draw count prints how many there are.
#include "../nvn/nvn_mtl.m"
void *front_metal_layer(void) { return NULL; }
module_t *module_of(const void *p) { (void)p; return NULL; }
module_t *g_mod; int g_nmod;
void svc_thread_dump(void) {}
uint64_t now_ns(void) { return bp_now(); }
static int checks, failed;
#define CHECK(c, label) do { checks++; if (!(c)) { failed++; fprintf(stderr, "FAIL: %s\n", label); } } while (0)

enum { T2D = NVN_TEXTURE_TARGET_2D, T3D = NVN_TEXTURE_TARGET_3D, TARR = NVN_TEXTURE_TARGET_2D_ARRAY, TMS = NVN_TEXTURE_TARGET_2D_MULTISAMPLE, TMSA = NVN_TEXTURE_TARGET_2D_MULTISAMPLE_ARRAY,
       LINEAR = NVN_COPY_FLAGS_LINEAR_FILTER_BIT, MX = NVN_COPY_FLAGS_MIRROR_X_BIT, MY = NVN_COPY_FLAGS_MIRROR_Y_BIT, RED_COPY = 33 /* "copy case not implemented" */ };
static id<MTLCommandQueue> queue;
static id<MTLLibrary> lib;

static void completed(id<MTLCommandBuffer> cb) { [cb commit]; [cb waitUntilCompleted]; CHECK(cb.status == MTLCommandBufferStatusCompleted, "fixture GPU work completes"); }
// packaged: made without render-target use, as a texture uploaded from the game's storage is
static tex_t *make_as(int packaged, int target, int format, int w, int h, int depth, int levels, int samples) {
    tex_t *t = calloc(1, sizeof *t); static uint64_t serial = 988800;
    t->magic = MAGIC('T','E','X',0); t->serial = ++serial;
    t->d = (nvn_texdesc){.target = target, .format = format, .width = (uint32_t)w, .height = (uint32_t)h, .depth = (uint32_t)depth, .levels = (uint32_t)levels, .samples = samples};
    id<MTLTexture> mt = [g_dev newTextureWithDescriptor:tex_desc(t, packaged)];
    if (!mt) { fprintf(stderr, "FAIL: a test texture allocates\n"); exit(2); }
    res_add(mt); mtl_tex_init(t); serial_put(t->serial, mt);
    return t;
}
static tex_t *make(int target, int format, int w, int h, int depth, int levels, int samples) { return make_as(0, target, format, w, h, depth, levels, samples); }
// One image (a layer or a 3D plane) of a level to or from tightly packed texels of `bytes` each
static void transfer(tex_t *t, int level, int z, void *px, size_t bytes, int upload, MTLBlitOption aspect) {
    id<MTLTexture> mt = serial_get(t->serial); int vol = t->d.target == T3D;
    NSUInteger w = MAX(mt.width >> level, 1ul), h = MAX(mt.height >> level, 1ul), row = w * bytes, n = row * h;
    id<MTLBuffer> buf = [g_dev newBufferWithLength:n options:MTLResourceStorageModeShared];
    if (upload) memcpy(buf.contents, px, n);
    id<MTLCommandBuffer> cb = [queue commandBuffer]; id<MTLBlitCommandEncoder> b = [cb blitCommandEncoder];
    MTLOrigin o = MTLOriginMake(0, 0, vol ? z : 0); MTLSize size = MTLSizeMake(w, h, 1); NSUInteger slice = vol ? 0 : z;
    if (upload) [b copyFromBuffer:buf sourceOffset:0 sourceBytesPerRow:row sourceBytesPerImage:n sourceSize:size toTexture:mt destinationSlice:slice destinationLevel:level destinationOrigin:o options:aspect];
    else [b copyFromTexture:mt sourceSlice:slice sourceLevel:level sourceOrigin:o sourceSize:size toBuffer:buf destinationOffset:0 destinationBytesPerRow:row destinationBytesPerImage:n options:aspect];
    [b endEncoding]; completed(cb);
    if (!upload) memcpy(px, buf.contents, n);
}
static void put(tex_t *t, int level, int z, const void *px, size_t bytes) { transfer(t, level, z, (void *)px, bytes, 1, MTLBlitOptionNone); }
static void fill(tex_t *t, int level, int z, int byte, size_t bytes) { uint8_t px[4096]; memset(px, byte, sizeof px); put(t, level, z, px, bytes); }
static void same_aspect(tex_t *t, int level, int z, const void *want, size_t bytes, MTLBlitOption aspect, const char *label) {
    id<MTLTexture> mt = serial_get(t->serial); uint8_t got[4096]; const uint8_t *w8 = want;
    size_t w = MAX(mt.width >> level, 1ul), h = MAX(mt.height >> level, 1ul);
    transfer(t, level, z, got, bytes, 0, aspect);
    int bad = memcmp(got, want, w * h * bytes) != 0; CHECK(!bad, label);
    if (bad) for (size_t y = 0; y < h; y++) {
        fprintf(stderr, "  row %zu got", y); for (size_t i = 0; i < w * bytes; i++) fprintf(stderr, "%s%02x", i % bytes ? "" : " ", got[(y * w) * bytes + i]);
        fprintf(stderr, "   want"); for (size_t i = 0; i < w * bytes; i++) fprintf(stderr, "%s%02x", i % bytes ? "" : " ", w8[(y * w) * bytes + i]);
        fprintf(stderr, "\n");
    }
}
static void same(tex_t *t, int level, int z, const void *want, size_t bytes, const char *label) { same_aspect(t, level, z, want, bytes, MTLBlitOptionNone, label); }
static void unchanged(tex_t *t, int level, int z, int byte, size_t bytes, const char *label) { uint8_t px[4096]; memset(px, byte, sizeof px); same(t, level, z, px, bytes, label); }

typedef struct { int x, y, z, w, h, d; } box;
static NVNcopyRegion region(box b) { return (NVNcopyRegion){b.x, b.y, b.z, b.w, b.h, b.d}; }
// red: the copy is one the host refuses, with its red line
static void copy_levels(tex_t *s, int sl, box sr, tex_t *d, int dl, box dr, int flags, int red) {
    p_copy_t2t c = {.src = s, .dst = d, .sr = region(sr), .dr = region(dr), .flags = flags};
    if (sl) { c.has_sv = 1; c.sv.set_levels = 1; c.sv.base_level = sl; c.sv.nlevels = 1; }
    if (dl) { c.has_dv = 1; c.dv.set_levels = 1; c.dv.base_level = dl; c.dv.nlevels = 1; }
    int before = atomic_load(&g_red_once[RED_COPY]);
    mtl_sub_begin(); copy_t2t(&c);
    CHECK(mtl_wait(mtl_sub_commit(), 5000000000ull), "submission completes"); CHECK(!mtl_last_commit_error(), "GPU has no error");
    CHECK(atomic_load(&g_red_once[RED_COPY]) - before == red, red ? "the copy is refused with its red line" : "the copy is not refused");
}
static void copy(tex_t *s, box sr, tex_t *d, box dr, int flags) { copy_levels(s, 0, sr, d, 0, dr, flags, 0); }

// Multisample fixtures: every pixel's samples differ, and differ from its neighbours'.
// ms_unorm: sample k of pixel (x, y) is (40 k + 4 x + 16 y) / 255, so four samples average to 60 + 4 x + 16 y. ms_uint: 7 + x + 4 y in sample 0, 200 in the others.
// ms_depth: depth x / 8 + y / 64 and stencil 1 + x + 4 y in sample 0; 0.9 and 200 in the others. `layer` adds 1 / 255 to the colour
static NSString *const ms_source = @"#include <metal_stdlib>\nusing namespace metal;\n"
    "vertex float4 v(uint i [[vertex_id]]) { return float4(float2((i << 1) & 2, i & 2) * 2 - 1, 0, 1); }\n"
    "fragment float4 ms_unorm(float4 p [[position]], uint k [[sample_id]], constant uint &layer [[buffer(0)]]) { uint2 c = uint2(p.xy); return float4((40 * k + 4 * c.x + 16 * c.y + layer) / 255.0); }\n"
    "fragment uint4 ms_uint(float4 p [[position]], uint k [[sample_id]]) { uint2 c = uint2(p.xy); return uint4(k ? 200 : 7 + c.x + 4 * c.y); }\n"
    "struct D { float d [[depth(any)]]; }; struct DS { float d [[depth(any)]]; uint s [[stencil]]; };\n"
    "fragment D ms_depth(float4 p [[position]], uint k [[sample_id]]) { uint2 c = uint2(p.xy); return {k ? 0.9 : c.x / 8.0 + c.y / 64.0}; }\n"
    "fragment DS ms_depth_stencil(float4 p [[position]], uint k [[sample_id]]) { uint2 c = uint2(p.xy); return {k ? 0.9 : c.x / 8.0 + c.y / 64.0, k ? 200 : 1 + c.x + 4 * c.y}; }\n";
static void ms_fill(tex_t *t, NSString *fn) {
    id<MTLTexture> mt = serial_get(t->serial); MTLPixelFormat pf = mt.pixelFormat; NSError *e = nil;
    int depth = [fn hasPrefix:@"ms_depth"], stencil = [fn isEqualToString:@"ms_depth_stencil"];
    MTLRenderPipelineDescriptor *pd = [MTLRenderPipelineDescriptor new];
    pd.vertexFunction = [lib newFunctionWithName:@"v"]; pd.fragmentFunction = [lib newFunctionWithName:fn]; pd.rasterSampleCount = mt.sampleCount;
    if (depth) pd.depthAttachmentPixelFormat = pf; else pd.colorAttachments[0].pixelFormat = pf;
    if (stencil) pd.stencilAttachmentPixelFormat = pf;
    id<MTLRenderPipelineState> ps = [g_dev newRenderPipelineStateWithDescriptor:pd error:&e];
    if (!ps) { fprintf(stderr, "FAIL: multisample fixture: %s\n", e.localizedDescription.UTF8String); exit(2); }
    MTLDepthStencilDescriptor *dd = [MTLDepthStencilDescriptor new]; dd.depthCompareFunction = MTLCompareFunctionAlways; dd.depthWriteEnabled = YES;
    if (stencil) { MTLStencilDescriptor *sd = [MTLStencilDescriptor new]; sd.depthStencilPassOperation = MTLStencilOperationReplace; dd.frontFaceStencil = dd.backFaceStencil = sd; }
    id<MTLCommandBuffer> cb = [queue commandBuffer];
    for (uint32_t layer = 0; layer < mt.arrayLength; layer++) {
        MTLRenderPassDescriptor *rp = [MTLRenderPassDescriptor renderPassDescriptor];
        MTLRenderPassAttachmentDescriptor *a = depth ? (MTLRenderPassAttachmentDescriptor *)rp.depthAttachment : (MTLRenderPassAttachmentDescriptor *)rp.colorAttachments[0];
        a.texture = mt; a.slice = layer; a.loadAction = MTLLoadActionClear; a.storeAction = MTLStoreActionStore;
        if (stencil) { rp.stencilAttachment.texture = mt; rp.stencilAttachment.loadAction = MTLLoadActionClear; rp.stencilAttachment.storeAction = MTLStoreActionStore; }
        id<MTLRenderCommandEncoder> en = [cb renderCommandEncoderWithDescriptor:rp];
        [en setRenderPipelineState:ps]; if (depth) [en setDepthStencilState:[g_dev newDepthStencilStateWithDescriptor:dd]];
        [en setFragmentBytes:&layer length:4 atIndex:0]; [en drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3]; [en endEncoding];
    }
    completed(cb);
}

// ---- The destination region reaches past the level's edge ----
static const uint8_t src4[16] = {0x01,0x02,0x03,0x04, 0x11,0x12,0x13,0x14, 0x21,0x22,0x23,0x24, 0x31,0x32,0x33,0x34};   // row y, column x: 0xYX + 1
static tex_t *r8_src(void) { tex_t *s = make(T2D, NVN_FORMAT_R8, 4, 4, 1, 1, 1); put(s, 0, 0, src4, 1); return s; }
static tex_t *r8_dst(void) { tex_t *d = make(T2D, NVN_FORMAT_R8, 4, 4, 1, 1, 1); fill(d, 0, 0, 0xee, 1); return d; }
static void edge_right_bottom(void) {   // twice the size at (1, 2): only 3x2 pixels are inside, and they show the source's first texels
    tex_t *d = r8_dst(); copy(r8_src(), (box){0,0,0,4,4,1}, d, (box){1,2,0,8,8,1}, 0);
    same(d, 0, 0, (uint8_t[]){0xee,0xee,0xee,0xee, 0xee,0xee,0xee,0xee, 0xee,0x01,0x01,0x02, 0xee,0x01,0x01,0x02}, 1, "scaled past the right and bottom edges");
}
static void edge_mirror(void) {   // mirrored in X at (2, 1): the first visible column is the source's last
    tex_t *d = r8_dst(); copy(r8_src(), (box){0,0,0,4,4,1}, d, (box){2,1,0,4,4,1}, MX);
    same(d, 0, 0, (uint8_t[]){0xee,0xee,0xee,0xee, 0xee,0xee,0x04,0x03, 0xee,0xee,0x14,0x13, 0xee,0xee,0x24,0x23}, 1, "mirrored in X past the right and bottom edges");
}
static void edge_mirror_y(void) {   // mirrored in Y and doubled at (0, 2): the first visible rows are the source's last
    tex_t *d = r8_dst(); copy(r8_src(), (box){0,0,0,4,4,1}, d, (box){0,2,0,4,8,1}, MY);
    same(d, 0, 0, (uint8_t[]){0xee,0xee,0xee,0xee, 0xee,0xee,0xee,0xee, 0x31,0x32,0x33,0x34, 0x31,0x32,0x33,0x34}, 1, "mirrored in Y past the bottom edge");
}
static void edge_negative(void) {   // twice the size from (-2, -2): the middle of the source fills the level
    tex_t *d = r8_dst(); copy(r8_src(), (box){0,0,0,4,4,1}, d, (box){-2,-2,0,8,8,1}, 0);
    same(d, 0, 0, (uint8_t[]){0x12,0x12,0x13,0x13, 0x12,0x12,0x13,0x13, 0x22,0x22,0x23,0x23, 0x22,0x22,0x23,0x23}, 1, "scaled from a negative offset");
}
static void edge_negative_part(void) {   // twice the size of the top-left 2x2 from (-1, -1): the last column and row stay
    tex_t *d = r8_dst(); copy(r8_src(), (box){0,0,0,2,2,1}, d, (box){-1,-1,0,4,4,1}, 0);
    same(d, 0, 0, (uint8_t[]){0x01,0x02,0x02,0xee, 0x11,0x12,0x12,0xee, 0x11,0x12,0x12,0xee, 0xee,0xee,0xee,0xee}, 1, "scaled from a negative offset, covering part of the level");
}
static void edge_outside(void) {
    tex_t *d = r8_dst(), *s = r8_src();
    copy(s, (box){0,0,0,4,4,1}, d, (box){4,0,0,8,8,1}, 0); copy(s, (box){0,0,0,4,4,1}, d, (box){0,-8,0,8,8,1}, 0); copy(s, (box){0,0,0,4,4,1}, d, (box){100,100,0,8,8,1}, MX);
    unchanged(d, 0, 0, 0xee, 1, "a region outside the level draws nothing");
}
static void edge_layers(void) {   // two layers of an array, level 1 (4x4) of an 8x8 texture
    tex_t *s = make(TARR, NVN_FORMAT_R8, 4, 4, 2, 1, 1), *d = make(TARR, NVN_FORMAT_R8, 8, 8, 3, 2, 1);
    uint8_t second[16]; for (int i = 0; i < 16; i++) second[i] = src4[i] + 0x40;
    put(s, 0, 0, src4, 1); put(s, 0, 1, second, 1); for (int z = 0; z < 3; z++) { fill(d, 0, z, 0xdd, 1); fill(d, 1, z, 0xee, 1); }
    copy_levels(s, 0, (box){0,0,0,4,4,2}, d, 1, (box){2,2,1,8,8,2}, 0, 0);
    unchanged(d, 1, 0, 0xee, 1, "the layer before the region stays");
    same(d, 1, 1, (uint8_t[]){0xee,0xee,0xee,0xee, 0xee,0xee,0xee,0xee, 0xee,0xee,0x01,0x01, 0xee,0xee,0x01,0x01}, 1, "first layer, scaled past the edges of level 1");
    same(d, 1, 2, (uint8_t[]){0xee,0xee,0xee,0xee, 0xee,0xee,0xee,0xee, 0xee,0xee,0x41,0x41, 0xee,0xee,0x41,0x41}, 1, "second layer, scaled past the edges of level 1");
    for (int z = 0; z < 3; z++) unchanged(d, 0, z, 0xdd, 1, "level 0 stays");
}
static void edge_depth(void) {   // a depth buffer twice the size at (2, 2)
    tex_t *s = make(T2D, NVN_FORMAT_DEPTH32F, 2, 2, 1, 1, 1), *d = make(T2D, NVN_FORMAT_DEPTH32F, 4, 4, 1, 1, 1);
    float old[16]; for (int i = 0; i < 16; i++) old[i] = 1;
    put(s, 0, 0, (float[]){.125f,.25f, .5f,.75f}, 4); put(d, 0, 0, old, 4);
    copy(s, (box){0,0,0,2,2,1}, d, (box){1,1,0,4,4,1}, 0);
    same(d, 0, 0, (float[]){1,1,1,1, 1,.125f,.125f,.25f, 1,.125f,.125f,.25f, 1,.5f,.5f,.75f}, 4, "depth scaled past the edges");
}
static void edge_depth_stencil(void) {
    tex_t *s = make(T2D, NVN_FORMAT_DEPTH32F_STENCIL8, 2, 2, 1, 1, 1), *d = make(T2D, NVN_FORMAT_DEPTH32F_STENCIL8, 4, 4, 1, 1, 1);
    float old[16]; uint8_t olds[16]; for (int i = 0; i < 16; i++) { old[i] = 1; olds[i] = 0xee; }
    transfer(s, 0, 0, (float[]){.125f,.25f, .5f,.75f}, 4, 1, MTLBlitOptionDepthFromDepthStencil); transfer(s, 0, 0, (uint8_t[]){1,2, 3,4}, 1, 1, MTLBlitOptionStencilFromDepthStencil);
    transfer(d, 0, 0, old, 4, 1, MTLBlitOptionDepthFromDepthStencil); transfer(d, 0, 0, olds, 1, 1, MTLBlitOptionStencilFromDepthStencil);
    copy(s, (box){0,0,0,2,2,1}, d, (box){1,1,0,4,4,1}, 0);
    same_aspect(d, 0, 0, (float[]){1,1,1,1, 1,.125f,.125f,.25f, 1,.125f,.125f,.25f, 1,.5f,.5f,.75f}, 4, MTLBlitOptionDepthFromDepthStencil, "depth of a depth-stencil texture scaled past the edges");
    same_aspect(d, 0, 0, (uint8_t[]){0xee,0xee,0xee,0xee, 0xee,1,1,2, 0xee,1,1,2, 0xee,3,3,4}, 1, MTLBlitOptionStencilFromDepthStencil, "stencil scaled past the edges");
}
// ---- Integer formats ----
static void int_scaled(void) {   // a linear filter flag does not blend integers
    tex_t *s = make(T2D, NVN_FORMAT_R8UI, 2, 2, 1, 1, 1), *d = make(T2D, NVN_FORMAT_R8UI, 6, 5, 1, 1, 1);
    put(s, 0, 0, (uint8_t[]){1,200, 7,90}, 1); fill(d, 0, 0, 0xee, 1);
    copy(s, (box){0,0,0,2,2,1}, d, (box){1,1,0,4,4,1}, LINEAR);
    same(d, 0, 0, (uint8_t[]){0xee,0xee,0xee,0xee,0xee,0xee, 0xee,1,1,200,200,0xee, 0xee,1,1,200,200,0xee, 0xee,7,7,90,90,0xee, 0xee,7,7,90,90,0xee}, 1, "R8UI scaled without filtering");
}
static void int_mirror(void) {
    tex_t *s = make(T2D, NVN_FORMAT_RG32UI, 2, 1, 1, 1, 1), *d = make(T2D, NVN_FORMAT_RG32UI, 2, 1, 1, 1, 1);
    put(s, 0, 0, (uint32_t[]){0xffffffffu,1, 0x80000001u,0x01000001u}, 8); fill(d, 0, 0, 0xee, 8);
    copy(s, (box){0,0,0,2,1,1}, d, (box){0,0,0,2,1,1}, MX);
    same(d, 0, 0, (uint32_t[]){0x80000001u,0x01000001u, 0xffffffffu,1}, 8, "RG32UI mirrored, every bit kept");
}
static void int_narrow_unsigned(void) {   // past the narrower format's range: its largest value
    tex_t *s = make(T2D, NVN_FORMAT_R16UI, 4, 1, 1, 1, 1), *d = make(T2D, NVN_FORMAT_R8UI, 4, 1, 1, 1, 1);
    put(s, 0, 0, (uint16_t[]){1,255,256,65535}, 2); fill(d, 0, 0, 0xee, 1);
    copy(s, (box){0,0,0,4,1,1}, d, (box){0,0,0,4,1,1}, 0);
    same(d, 0, 0, (uint8_t[]){1,255,255,255}, 1, "R16UI to R8UI");
}
static void int_narrow_signed(void) {
    tex_t *s = make(T2D, NVN_FORMAT_R16I, 6, 1, 1, 1, 1), *d = make(T2D, NVN_FORMAT_R8I, 6, 1, 1, 1, 1);
    put(s, 0, 0, (int16_t[]){-1,-128,-129,127,300,-32768}, 2); fill(d, 0, 0, 0x55, 1);
    copy(s, (box){0,0,0,6,1,1}, d, (box){0,0,0,6,1,1}, 0);
    same(d, 0, 0, (int8_t[]){-1,-128,-128,127,127,-128}, 1, "R16I to R8I");
}
static void int_narrow_32(void) {
    tex_t *s = make(T2D, NVN_FORMAT_R32I, 4, 1, 1, 1, 1), *d = make(T2D, NVN_FORMAT_R16I, 4, 1, 1, 1, 1);
    put(s, 0, 0, (int32_t[]){-5,INT32_MIN,INT32_MAX,40000}, 4); fill(d, 0, 0, 0x55, 2);
    copy(s, (box){0,0,0,4,1,1}, d, (box){0,0,0,4,1,1}, 0);
    same(d, 0, 0, (int16_t[]){-5,-32768,32767,32767}, 2, "R32I to R16I");
}
static void int_packed(void) {   // ten bits a colour channel, two of alpha: red in the lowest bits
    tex_t *s = make(T2D, NVN_FORMAT_RGBA16UI, 2, 1, 1, 1, 1), *d = make(T2D, NVN_FORMAT_RGB10A2UI, 2, 1, 1, 1, 1);
    put(s, 0, 0, (uint16_t[]){1,2,1023,3, 1024,65535,5,4}, 8); fill(d, 0, 0, 0xee, 4);
    copy(s, (box){0,0,0,2,1,1}, d, (box){0,0,0,2,1,1}, 0);
    same(d, 0, 0, (uint32_t[]){1u | 2u << 10 | 1023u << 20 | 3u << 30, 1023u | 1023u << 10 | 5u << 20 | 3u << 30}, 4, "RGBA16UI to RGB10A2UI");
}
static void int_widen(void) {
    tex_t *s = make(T2D, NVN_FORMAT_R8I, 2, 1, 1, 1, 1), *d = make(T2D, NVN_FORMAT_R32I, 2, 1, 1, 1, 1);
    put(s, 0, 0, (int8_t[]){-128,100}, 1); fill(d, 0, 0, 0x55, 4);
    copy(s, (box){0,0,0,2,1,1}, d, (box){0,0,0,2,1,1}, 0);
    same(d, 0, 0, (int32_t[]){-128,100}, 4, "R8I to R32I");
}
static void int_same_size_bits(void) {   // two integer formats of the same texel size, copied 1:1, keep their bits: the blit through a view, as before
    tex_t *s = make(T2D, NVN_FORMAT_RG16UI, 2, 1, 1, 1, 1), *d = make(T2D, NVN_FORMAT_R32UI, 2, 1, 1, 1, 1);
    put(s, 0, 0, (uint16_t[]){0x1234,0x5678, 0xffff,0x0001}, 4); fill(d, 0, 0, 0xee, 4);
    copy(s, (box){0,0,0,2,1,1}, d, (box){0,0,0,2,1,1}, 0);
    same(d, 0, 0, (uint32_t[]){0x56781234u,0x0001ffffu}, 4, "RG16UI to R32UI keeps the bits");
}
static void int_packaged(void) {   // the destination gets render-target use, and keeps what is outside the region
    tex_t *s = make(T2D, NVN_FORMAT_R8UI, 2, 1, 1, 1, 1), *d = make_as(1, T2D, NVN_FORMAT_R8UI, 6, 2, 1, 1, 1);
    CHECK(!(((id<MTLTexture>)serial_get(d->serial)).usage & MTLTextureUsageRenderTarget), "the destination starts without render-target use");
    put(s, 0, 0, (uint8_t[]){7,200}, 1); fill(d, 0, 0, 0xee, 1);
    copy(s, (box){0,0,0,2,1,1}, d, (box){1,0,0,4,1,1}, 0);
    same(d, 0, 0, (uint8_t[]){0xee,7,7,200,200,0xee, 0xee,0xee,0xee,0xee,0xee,0xee}, 1, "R8UI scaled into a packaged texture");
}
static void int_float_refused(void) {
    int pairs[][2] = {{NVN_FORMAT_R8UI, NVN_FORMAT_R8}, {NVN_FORMAT_R8, NVN_FORMAT_R8UI}, {NVN_FORMAT_R8UI, NVN_FORMAT_R8I}, {NVN_FORMAT_R8I, NVN_FORMAT_R8UI}};
    for (int i = 0; i < 4; i++) {
        tex_t *s = make(T2D, pairs[i][0], 2, 2, 1, 1, 1), *d = make(T2D, pairs[i][1], 4, 4, 1, 1, 1); fill(s, 0, 0, 0x11, 1); fill(d, 0, 0, 0xee, 1);
        copy_levels(s, 0, (box){0,0,0,2,2,1}, d, 0, (box){0,0,0,4,4,1}, 0, 1);
        unchanged(d, 0, 0, 0xee, 1, "a scaled copy between integer and float, or signed and unsigned, leaves the destination");
    }
}
// ---- Multisample sources ----
static void ms_same_size(void) {
    tex_t *s = make(TMS, NVN_FORMAT_R8, 4, 2, 1, 1, 4), *d = make(T2D, NVN_FORMAT_R8, 4, 2, 1, 1, 1); ms_fill(s, @"ms_unorm"); fill(d, 0, 0, 0xee, 1);
    copy(s, (box){0,0,0,4,2,1}, d, (box){0,0,0,4,2,1}, 0);
    same(d, 0, 0, (uint8_t[]){60,64,68,72, 76,80,84,88}, 1, "four samples averaged, same size and format");
}
static void ms_two_samples(void) {   // samples 0 and 40: 20
    tex_t *s = make(TMS, NVN_FORMAT_R8, 2, 2, 1, 1, 2), *d = make(T2D, NVN_FORMAT_R8, 2, 2, 1, 1, 1); ms_fill(s, @"ms_unorm"); fill(d, 0, 0, 0xee, 1);
    copy(s, (box){0,0,0,2,2,1}, d, (box){0,0,0,2,2,1}, LINEAR);
    same(d, 0, 0, (uint8_t[]){20,24, 36,40}, 1, "two samples averaged");
}
static void ms_corner_format(void) {   // the top-left 2x2 of the source, into (1, 1) of a 16-bit target: n / 255 is 257 n there
    tex_t *s = make(TMS, NVN_FORMAT_R8, 4, 4, 1, 1, 4), *d = make(T2D, NVN_FORMAT_R16, 4, 4, 1, 1, 1); ms_fill(s, @"ms_unorm"); fill(d, 0, 0, 0xee, 2);
    copy(s, (box){0,0,0,2,2,1}, d, (box){1,1,0,2,2,1}, 0);
    same(d, 0, 0, (uint16_t[]){0xeeee,0xeeee,0xeeee,0xeeee, 0xeeee,60*257,64*257,0xeeee, 0xeeee,76*257,80*257,0xeeee, 0xeeee,0xeeee,0xeeee,0xeeee}, 2, "a corner averaged into another format");
}
static void ms_scaled_clip(void) {   // twice the size, mirrored in Y, past the right edge
    tex_t *s = make(TMS, NVN_FORMAT_R8, 2, 2, 1, 1, 4), *d = make(T2D, NVN_FORMAT_R8, 4, 4, 1, 1, 1); ms_fill(s, @"ms_unorm"); fill(d, 0, 0, 0xee, 1);
    copy(s, (box){0,0,0,2,2,1}, d, (box){1,0,0,4,4,1}, MY);
    same(d, 0, 0, (uint8_t[]){0xee,76,76,80, 0xee,76,76,80, 0xee,60,60,64, 0xee,60,60,64}, 1, "averaged, scaled and mirrored past the edge");
}
static void ms_layer(void) {   // the second layer of a multisample array
    tex_t *s = make(TMSA, NVN_FORMAT_R8, 2, 2, 3, 1, 4), *d = make(T2D, NVN_FORMAT_R8, 2, 2, 1, 1, 1); ms_fill(s, @"ms_unorm"); fill(d, 0, 0, 0xee, 1);
    copy(s, (box){0,0,1,2,2,1}, d, (box){0,0,0,2,2,1}, 0);
    same(d, 0, 0, (uint8_t[]){61,65, 77,81}, 1, "one layer of a multisample array averaged");
}
static void ms_uint(void) {
    tex_t *s = make(TMS, NVN_FORMAT_R8UI, 4, 2, 1, 1, 4), *d = make(T2D, NVN_FORMAT_R8UI, 4, 2, 1, 1, 1); ms_fill(s, @"ms_uint"); fill(d, 0, 0, 0xee, 1);
    copy(s, (box){0,0,0,4,2,1}, d, (box){0,0,0,4,2,1}, 0);
    same(d, 0, 0, (uint8_t[]){7,8,9,10, 11,12,13,14}, 1, "integers take sample 0");
}
static void ms_depth(void) {
    tex_t *s = make(TMS, NVN_FORMAT_DEPTH32F, 2, 2, 1, 1, 4), *d = make(T2D, NVN_FORMAT_DEPTH32F, 2, 2, 1, 1, 1); ms_fill(s, @"ms_depth"); fill(d, 0, 0, 0, 4);
    copy(s, (box){0,0,0,2,2,1}, d, (box){0,0,0,2,2,1}, 0);
    same(d, 0, 0, (float[]){0,.125f, 1/64.f,.125f + 1/64.f}, 4, "depth takes sample 0");
}
static void ms_depth_stencil(void) {
    tex_t *s = make(TMS, NVN_FORMAT_DEPTH32F_STENCIL8, 2, 2, 1, 1, 4), *d = make(T2D, NVN_FORMAT_DEPTH32F_STENCIL8, 2, 2, 1, 1, 1); ms_fill(s, @"ms_depth_stencil");
    copy(s, (box){0,0,0,2,2,1}, d, (box){0,0,0,2,2,1}, 0);
    same_aspect(d, 0, 0, (float[]){0,.125f, 1/64.f,.125f + 1/64.f}, 4, MTLBlitOptionDepthFromDepthStencil, "depth of a depth-stencil texture takes sample 0");
    same_aspect(d, 0, 0, (uint8_t[]){1,2, 5,6}, 1, MTLBlitOptionStencilFromDepthStencil, "stencil takes sample 0");
}
static void ms_destination_refused(void) {
    tex_t *s = make(T2D, NVN_FORMAT_R8, 4, 4, 1, 1, 1), *d = make(TMS, NVN_FORMAT_R8, 4, 4, 1, 1, 4); put(s, 0, 0, src4, 1); ms_fill(d, @"ms_unorm");
    copy_levels(s, 0, (box){0,0,0,4,4,1}, d, 0, (box){0,0,0,4,4,1}, 0, 1);
}
// ---- 3D textures ----
static void volume_dst(void) {   // twice the size and another format, into (1, 0) of plane 2 of 4
    tex_t *s = make(T2D, NVN_FORMAT_R8, 2, 2, 1, 1, 1), *d = make(T3D, NVN_FORMAT_R16, 6, 4, 4, 1, 1); put(s, 0, 0, (uint8_t[]){1,2, 3,4}, 1);
    for (int z = 0; z < 4; z++) fill(d, 0, z, 0xee, 2);
    copy(s, (box){0,0,0,2,2,1}, d, (box){1,0,2,4,4,1}, 0);
    enum { a = 257, b = 2*257, c = 3*257, e = 4*257, o = 0xeeee };
    same(d, 0, 2, (uint16_t[]){o,a,a,b,b,o, o,a,a,b,b,o, o,c,c,e,e,o, o,c,c,e,e,o}, 2, "a 2D texture scaled into plane 2");
    unchanged(d, 0, 0, 0xee, 2, "plane 0 stays"); unchanged(d, 0, 1, 0xee, 2, "plane 1 stays"); unchanged(d, 0, 3, 0xee, 2, "plane 3 stays");
}
static void volume_dst_whole_level(void) {   // plane 1 of level 1 (4x4x2): the whole plane, so its old content is not loaded, and the other plane's must stay
    tex_t *s = make(T2D, NVN_FORMAT_R8, 2, 2, 1, 1, 1), *d = make(T3D, NVN_FORMAT_R8, 8, 8, 4, 2, 1); put(s, 0, 0, (uint8_t[]){1,2, 3,4}, 1);
    for (int z = 0; z < 2; z++) fill(d, 1, z, 0xee, 1);
    for (int z = 0; z < 4; z++) fill(d, 0, z, 0xdd, 1);
    copy_levels(s, 0, (box){0,0,0,2,2,1}, d, 1, (box){0,0,1,4,4,1}, 0, 0);
    same(d, 1, 1, (uint8_t[]){1,1,2,2, 1,1,2,2, 3,3,4,4, 3,3,4,4}, 1, "a 2D texture scaled into a plane of level 1");
    unchanged(d, 1, 0, 0xee, 1, "level 1's other plane stays"); for (int z = 0; z < 4; z++) unchanged(d, 0, z, 0xdd, 1, "level 0 stays");
}
static tex_t *volume3(int format) {   // 2x2x3: 10 z + (1, 2 / 3, 4)
    tex_t *s = make(T3D, format, 2, 2, 3, 1, 1); for (uint8_t z = 0; z < 3; z++) put(s, 0, z, (uint8_t[]){10*z+1,10*z+2, 10*z+3,10*z+4}, 1);
    return s;
}
static void volume_src(void) {
    tex_t *d = r8_dst(); copy(volume3(NVN_FORMAT_R8), (box){0,0,1,2,2,1}, d, (box){0,0,0,4,4,1}, 0);
    same(d, 0, 0, (uint8_t[]){11,11,12,12, 11,11,12,12, 13,13,14,14, 13,13,14,14}, 1, "plane 1 scaled into a 2D texture");
}
static void volume_src_linear(void) {   // mirrored in X with a linear filter at the same size: each pixel lies on a texel's centre in x, y and z, so no plane bleeds into another
    tex_t *d = make(TARR, NVN_FORMAT_R8, 2, 2, 2, 1, 1); fill(d, 0, 0, 0xee, 1); fill(d, 0, 1, 0xee, 1);
    copy(volume3(NVN_FORMAT_R8), (box){0,0,1,2,2,2}, d, (box){0,0,0,2,2,2}, MX | LINEAR);
    same(d, 0, 0, (uint8_t[]){12,11, 14,13}, 1, "plane 1 filtered alone"); same(d, 0, 1, (uint8_t[]){22,21, 24,23}, 1, "plane 2 filtered alone");
}
static void volume_to_volume(void) {   // planes 1 and 2 into planes 2 and 3, to 16 bits
    tex_t *d = make(T3D, NVN_FORMAT_R16, 2, 2, 5, 1, 1); for (int z = 0; z < 5; z++) fill(d, 0, z, 0xee, 2);
    copy(volume3(NVN_FORMAT_R8), (box){0,0,1,2,2,2}, d, (box){0,0,2,2,2,2}, 0);
    same(d, 0, 2, (uint16_t[]){11*257,12*257, 13*257,14*257}, 2, "plane 1 into plane 2"); same(d, 0, 3, (uint16_t[]){21*257,22*257, 23*257,24*257}, 2, "plane 2 into plane 3");
    unchanged(d, 0, 0, 0xee, 2, "plane 0 stays"); unchanged(d, 0, 1, 0xee, 2, "plane 1 stays"); unchanged(d, 0, 4, 0xee, 2, "plane 4 stays");
}
static void volume_uint(void) {
    tex_t *d = make(T3D, NVN_FORMAT_R16UI, 4, 4, 2, 1, 1); fill(d, 0, 0, 0xee, 2); fill(d, 0, 1, 0xee, 2);
    copy(volume3(NVN_FORMAT_R8UI), (box){0,0,2,2,2,1}, d, (box){0,0,1,4,4,1}, 0);
    same(d, 0, 1, (uint16_t[]){21,21,22,22, 21,21,22,22, 23,23,24,24, 23,23,24,24}, 2, "an integer plane scaled into another format"); unchanged(d, 0, 0, 0xee, 2, "plane 0 stays");
}
static void volume_past_last_plane(void) {   // three planes from plane 1 of 2: one is inside
    tex_t *s = volume3(NVN_FORMAT_R8), *d = make(T3D, NVN_FORMAT_R16, 2, 2, 2, 1, 1); fill(d, 0, 0, 0xee, 2); fill(d, 0, 1, 0xee, 2);
    copy(s, (box){0,0,0,2,2,3}, d, (box){0,0,1,2,2,3}, 0);
    same(d, 0, 1, (uint16_t[]){257,2*257, 3*257,4*257}, 2, "the plane inside is drawn"); unchanged(d, 0, 0, 0xee, 2, "plane 0 stays");
}

static void volume_packaged(void) {
    tex_t *d = make_as(1, T3D, NVN_FORMAT_R16, 2, 2, 2, 1, 1); fill(d, 0, 0, 0xee, 2); fill(d, 0, 1, 0xee, 2);
    CHECK(!(((id<MTLTexture>)serial_get(d->serial)).usage & MTLTextureUsageRenderTarget), "the destination starts without render-target use");
    copy(volume3(NVN_FORMAT_R8), (box){0,0,2,2,2,1}, d, (box){0,0,1,2,2,1}, 0);
    same(d, 0, 1, (uint16_t[]){21*257,22*257, 23*257,24*257}, 2, "a plane into a packaged 3D texture"); unchanged(d, 0, 0, 0xee, 2, "plane 0 stays");
}
static void volume_same_size_bits(void) {   // two formats of one texel size, copied 1:1 with a 3D texture, keep their bits: the blit through a view, as before
    tex_t *s = make(T2D, NVN_FORMAT_RGBA8, 1, 1, 1, 1, 1), *d = make(T3D, NVN_FORMAT_RGBA8_SRGB, 1, 1, 2, 1, 1); put(s, 0, 0, (uint8_t[]){10,20,30,40}, 4); fill(d, 0, 0, 0xee, 4); fill(d, 0, 1, 0xee, 4);
    copy(s, (box){0,0,0,1,1,1}, d, (box){0,0,1,1,1,1}, 0);
    same(d, 0, 1, (uint8_t[]){10,20,30,40}, 4, "RGBA8 into an RGBA8_SRGB plane keeps the bits"); unchanged(d, 0, 0, 0xee, 4, "plane 0 stays");
}
// The host's own draws (the upscalers) give no part of a region that does not fit: they fall back on the refusal
static void host_edge_refused(void) {
    tex_t *s = r8_src(), *d = r8_dst(); NVNcopyRegion sr = {0,0,0,4,4,1}, dr = {2,0,0,4,4,1};
    mtl_sub_begin(); CHECK(!copy_t2t_draw(serial_get(s->serial), serial_get(d->serial), 0, 0, 0, 0, &sr, &dr, 0, 0), "a host draw past the edge is refused");
    CHECK(mtl_wait(mtl_sub_commit(), 5000000000ull), "submission completes"); unchanged(d, 0, 0, 0xee, 1, "and draws nothing");
}

static const struct { const char *name; void (*run)(void); } cases[] = {
#define CASE(f) {#f, f}
    CASE(edge_right_bottom), CASE(edge_mirror), CASE(edge_mirror_y), CASE(edge_negative), CASE(edge_negative_part), CASE(edge_outside), CASE(edge_layers), CASE(edge_depth), CASE(edge_depth_stencil),
    CASE(int_scaled), CASE(int_mirror), CASE(int_narrow_unsigned), CASE(int_narrow_signed), CASE(int_narrow_32), CASE(int_packed), CASE(int_widen), CASE(int_same_size_bits), CASE(int_packaged), CASE(int_float_refused),
    CASE(ms_same_size), CASE(ms_two_samples), CASE(ms_corner_format), CASE(ms_scaled_clip), CASE(ms_layer), CASE(ms_uint), CASE(ms_depth), CASE(ms_depth_stencil), CASE(ms_destination_refused),
    CASE(volume_dst), CASE(volume_dst_whole_level), CASE(volume_src), CASE(volume_src_linear), CASE(volume_to_volume), CASE(volume_uint), CASE(volume_past_last_plane), CASE(volume_packaged),
    CASE(volume_same_size_bits), CASE(host_edge_refused),
};
int main(int argc, char **argv) { @autoreleasepool {
    int n = sizeof cases / sizeof *cases, i = argc > 1 ? atoi(argv[1]) : -1;
    if (argc > 1 && !strcmp(argv[1], "count")) { printf("%d\n", n); return 0; }
    if (i < 0 || i >= n) { fprintf(stderr, "usage: t_copy_draw count | 0..%d\n", n - 1); return 2; }
    mtl_init(); queue = [g_dev newCommandQueue];
    NSError *e = nil; lib = [g_dev newLibraryWithSource:ms_source options:nil error:&e];
    if (!lib) { fprintf(stderr, "FAIL: fixture shaders: %s\n", e.localizedDescription.UTF8String); return 2; }
    cases[i].run(); mtl_drain();
    printf("t_copy_draw %s: %d checks, %d failed: %s\n", cases[i].name, checks, failed, failed ? "FAIL" : "PASS");
    return failed != 0;
} }
