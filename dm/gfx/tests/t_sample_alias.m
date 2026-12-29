// 0 and 1 samples both mean single-sampled (nvn_tex.h), so two NVN textures over the same storage that differ only in that share one Metal texture: TextureBuilderSetDefaults leaves 0,
// and a game may call TextureBuilderSetSamples(1) for one object and nothing for the other. What one writes (as a render target, through an image) the other reads (sampled, through an
// image, as a render target that keeps what a masked clear leaves), whichever of the two writes and whichever is resolved first. A shorter mip chain, the sRGB twin and a packaged
// texture are found across the difference too. Textures that do differ stay apart: another format, 4 samples over the single-sample storage, 2 samples against 4. The getters return
// the count the game set, and the layout is the same for both. The objects are made through the NVN entry points.
#define nvn_game_fps nvn_game_fps_mtl_default
#include "../nvn/nvn_mtl.m"
#undef nvn_game_fps
#define g_ft g_ft_hle
#include "../nvn/hle_nvn.c"
#undef g_ft
uint64_t g_t0_ns;
void *front_metal_layer(void) { return NULL; }
module_t *module_of(const void *p) { (void)p; return NULL; }
module_t *g_mod; int g_nmod;
void svc_thread_dump(void) {}
uint64_t now_ns(void) { return bp_now(); }
static int checks, failed;
#define CHECK(c, ...) do { checks++; if (!(c)) { failed++; fprintf(stderr, "FAIL (line %d): ", __LINE__); fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } } while (0)

enum { W = 16, SLOT = 0x10000, SLOTS = 64, NOT_SET = -1 };
static pool_t g_pool;
static int g_slot;
static const NVNformat RGBA8 = NVN_FORMAT_RGBA8;
static const int TARGET_FLAGS = NVN_TEXTURE_FLAGS_IMAGE | NVN_TEXTURE_FLAGS_COMPRESSIBLE;
typedef struct { NVNformat format; int samples, width, levels, flags; NVNtextureTarget target; } shape;   // samples NOT_SET: TextureBuilderSetSamples is not called

static NVNtexture make(int slot, shape s) {
    NVNtextureBuilder b; NVNtexture t = {0};
    h_nvnTextureBuilderSetDefaults(&b);
    h_nvnTextureBuilderSetTarget(&b, s.target); h_nvnTextureBuilderSetFormat(&b, s.format); h_nvnTextureBuilderSetFlags(&b, s.flags); h_nvnTextureBuilderSetLevels(&b, s.levels);
    h_nvnTextureBuilderSetWidth(&b, s.width); h_nvnTextureBuilderSetHeight(&b, s.width); h_nvnTextureBuilderSetDepth(&b, 1);
    if (s.samples != NOT_SET) h_nvnTextureBuilderSetSamples(&b, s.samples);
    h_nvnTextureBuilderSetStorage(&b, (NVNmemoryPool *)&g_pool, (ptrdiff_t)slot * SLOT);
    CHECK(h_nvnTextureBuilderGetStorageSize(&b) <= SLOT, "the texture fits its slot of the pool");
    CHECK(h_nvnTextureInitialize(&t, &b), "the texture initializes");
    return t;
}
static shape single(int samples) { return (shape){RGBA8, samples, W, 1, TARGET_FLAGS, NVN_TEXTURE_TARGET_2D}; }
static const tex_t *T(const NVNtexture *t) { return (const tex_t *)t; }
static id<MTLTexture> root_of(id<MTLTexture> t) { while (t.parentTexture) t = t.parentTexture; return t; }
static void finish(void) { mtl_sub_commit(); mtl_drain(); CHECK(!mtl_last_commit_error(), "the submission has no GPU error"); }

// ---------- The uses ----------
static id<MTLComputePipelineState> g_store, g_load, g_fetch;
static id<MTLComputePipelineState> kernel_of(id<MTLLibrary> lib, NSString *name) {
    NSError *e = nil; id<MTLFunction> f = [lib newFunctionWithName:name];
    id<MTLComputePipelineState> p = f ? [g_dev newComputePipelineStateWithFunction:f error:&e] : nil;
    CHECK(p != nil, "the test's kernel %s builds", name.UTF8String); return p;
}
static void kernels(void) {
    NSError *e = nil;
    id<MTLLibrary> lib = [g_dev newLibraryWithSource:@"#include <metal_stdlib>\nusing namespace metal;\n"
        "kernel void store(texture2d<float, access::write> t [[texture(0)]], uint2 p [[thread_position_in_grid]]) { t.write(float4(p.x, p.y, 128, 255) / 255, p); }\n"
        "kernel void load(texture2d<float, access::read> t [[texture(0)]], device uint *o [[buffer(0)]], uint2 p [[thread_position_in_grid]]) { o[p.y * 16 + p.x] = pack_float_to_unorm4x8(t.read(p)); }\n"
        "kernel void fetch(texture2d<float> t [[texture(0)]], device uint *o [[buffer(0)]], uint2 p [[thread_position_in_grid]]) {\n"
        "  constexpr sampler s(coord::pixel, filter::nearest); o[p.y * 16 + p.x] = pack_float_to_unorm4x8(t.sample(s, float2(p) + 0.5)); }\n" options:nil error:&e];
    CHECK(lib != nil, "the test's kernels compile: %s", e.localizedDescription.UTF8String ?: "");
    g_store = kernel_of(lib, @"store"); g_load = kernel_of(lib, @"load"); g_fetch = kernel_of(lib, @"fetch");
}
static void run_kernel(id<MTLComputePipelineState> p, id<MTLTexture> t, id<MTLBuffer> out) {   // on the classic queue, once the replay's submissions are done
    if (!p || !t) return;
    id<MTLCommandBuffer> cb = q_cb(); id<MTLComputeCommandEncoder> c = [cb computeCommandEncoder];
    [c setComputePipelineState:p]; [c setTexture:t atIndex:0]; if (out) [c setBuffer:out offset:0 atIndex:0];
    [c dispatchThreads:MTLSizeMake(W, W, 1) threadsPerThreadgroup:MTLSizeMake(8, 8, 1)]; [c endEncoding]; [cb commit]; [cb waitUntilCompleted];
    CHECK(cb.status == MTLCommandBufferStatusCompleted, "the test's kernel completes");
}
static void clear_target(const NVNtexture *t, uint8_t mask, float r, float g, float b, float a) {   // SetRenderTargets and ClearColor, replayed
    struct { op_hdr head; p_clear_color c; op_hdr end; } ops = {0};
    ops.head = (op_hdr){OP_CLEAR_COLOR, sizeof(op_hdr) + sizeof(p_clear_color)}; ops.c = (p_clear_color){.index = 0, .mask = mask, .rgba = {r, g, b, a}};
    op_hdr *end = (op_hdr *)((uint8_t *)&ops + ops.head.size); end->op = OP_END; end->size = sizeof(op_hdr);
    state_reset(); memset(&R, 0, sizeof R); mtl_sub_begin();
    R.has_rt = 1; R.rt.n = 1; R.rt.color[0] = T(t);
    mtl_exec((const uint8_t *)&ops); finish();
}
static id<MTLTexture> image_of(const NVNtexture *t, int id_) {   // what an image slot of a compute shader that reads and writes it gets
    mtl_reg_image(id_, T(t), NULL);
    NvShader *shader = [NvShader new]; shader->rf.nb = 1; shader->rf.b[0] = (nvn_rbind){.kind = NVN_RB_IMG, .dtt = MTLTextureType2D, .dpf = NVN_DPF_FLOAT, .rw = 1};
    NvProg *program = [NvProg new]; program->sh[5] = shader;
    mtl_sub_begin(); memset(&R, 0, sizeof R); S.img[5][0] = (uint32_t)id_; image_prepare(program, 1u << 5);
    uint64_t rid = 0; int real = 0;
    os_unfair_lock_lock(&g_rmu); id<MTLTexture> image = img_binding(id_, &shader->rf.b[0], &rid, &real); os_unfair_lock_unlock(&g_rmu);
    finish(); CHECK(real, "the image slot gets the texture"); return real ? image : nil;
}
static id<MTLTexture> sampled_of(const NVNtexture *t, int id_) {   // what a sampled texture ID gets
    mtl_reg_tex(id_, T(t), NULL); mtl_sub_begin();
    os_unfair_lock_lock(&g_rmu); id<MTLTexture> s = tex_by_id(id_); os_unfair_lock_unlock(&g_rmu);
    finish(); CHECK(s != nil, "the sampled ID gets a texture"); return s;
}
typedef enum { WRITE_TARGET, WRITE_IMAGE } write_use;
typedef enum { READ_SAMPLED, READ_IMAGE, READ_TARGET } read_use;
static const char *const WRITE_NAME[] = {"render target", "image store"}, *const READ_NAME[] = {"sampled", "image load", "render target load"};
static uint32_t written_texel(write_use w, uint32_t x, uint32_t y) { return w == WRITE_TARGET ? 0xff804020u : 0xff800000u | y << 8 | x; }
static void write_through(const NVNtexture *t, write_use w) {
    if (w == WRITE_TARGET) clear_target(t, 0xf, 0x20 / 255.f, 0x40 / 255.f, 0x80 / 255.f, 1); else run_kernel(g_store, image_of(t, 901), nil);
}
static id<MTLBuffer> read_through(const NVNtexture *t, read_use r) {
    id<MTLBuffer> out = [g_dev newBufferWithLength:W * W * 4 options:MTLResourceStorageModeShared];
    if (r == READ_SAMPLED) run_kernel(g_fetch, sampled_of(t, 902), out);
    else if (r == READ_IMAGE) run_kernel(g_load, image_of(t, 903), out);
    else { clear_target(t, 0x1, 1, 0, 0, 0); mtl_sub_begin(); id<MTLTexture> m = tex_mtl(T(t)); finish(); run_kernel(g_load, m, out); }   // the red channel alone is cleared: the others are what was loaded
    return out;
}
static void written_one_read_other(write_use w, read_use r, int writer_samples, int reader_samples, int reader_first) { @autoreleasepool {
    int slot = g_slot++; CHECK(slot < SLOTS, "a slot of the pool is left");
    NVNtexture a = make(slot, single(writer_samples)), b = make(slot, single(reader_samples));
    if (reader_first) { mtl_sub_begin(); CHECK(tex_mtl(T(&b)) != nil, "the reader's texture is made"); finish(); }
    write_through(&a, w);
    id<MTLBuffer> got = read_through(&b, r); const uint32_t *px = got.contents; unsigned bad = 0; uint32_t first_got = 0, first_want = 0;
    for (uint32_t y = 0; y < W; y++) for (uint32_t x = 0; x < W; x++) {
        uint32_t want = written_texel(w, x, y), have = px[y * W + x]; if (r == READ_TARGET) want |= 0xff;
        if (have != want && !bad++) { first_got = have; first_want = want; }
    }
    CHECK(!bad, "%s through %d samples%s, %s through %d%s: %u of %d texels differ (the first is %#010x, want %#010x)", WRITE_NAME[w], T(&a)->d.samples, writer_samples == NOT_SET ? " (not set)" : "",
          READ_NAME[r], T(&b)->d.samples, reader_first ? ", the reader made first" : "", bad, W * W, first_got, first_want);
    mtl_sub_begin(); id<MTLTexture> ma = root_of(tex_mtl(T(&a))), mb = root_of(tex_mtl(T(&b))); finish();
    CHECK(ma && ma == mb, "%s / %s, %d and %d samples%s: one Metal texture", WRITE_NAME[w], READ_NAME[r], T(&a)->d.samples, T(&b)->d.samples, reader_first ? ", the reader made first" : "");
    for (int i = 901; i <= 903; i++) mtl_reg_tex(i, NULL, NULL);
    h_nvnTextureFinalize(&a); h_nvnTextureFinalize(&b);
} }

// ---------- The other lookups by description ----------
static void related_descriptions(void) { @autoreleasepool {
    for (int parent_samples = 0; parent_samples < 2; parent_samples++) {
        int child_samples = !parent_samples; shape p = single(parent_samples), c = single(child_samples);
        p.flags = c.flags = 0; p.levels = 2;   // (a compressible mip chain is padded differently)
        int slot = g_slot++; NVNtexture chain = make(slot, p), top = make(slot, c);
        mtl_sub_begin(); id<MTLTexture> m = tex_mtl(T(&chain)), v = tex_mtl(T(&top)); finish();
        CHECK(m && v && v.parentTexture == m, "the first level of a mip chain (%d samples) is found by a one-level texture (%d samples)", parent_samples, child_samples);
        h_nvnTextureFinalize(&chain); h_nvnTextureFinalize(&top);

        p = single(parent_samples); c = single(child_samples); c.format = NVN_FORMAT_RGBA8_SRGB; p.flags = c.flags = NVN_TEXTURE_FLAGS_COMPRESSIBLE;
        slot = g_slot++; NVNtexture lin = make(slot, p), srgb = make(slot, c);
        mtl_sub_begin(); m = tex_mtl(T(&lin)); v = tex_mtl(T(&srgb)); finish();
        CHECK(m && v && v.parentTexture == m, "the sRGB twin (%d samples) is a view of the linear texture (%d samples)", child_samples, parent_samples);
        h_nvnTextureFinalize(&lin); h_nvnTextureFinalize(&srgb);

        slot = g_slot++; NVNtexture one = make(slot, single(parent_samples)), other = make(slot, single(child_samples)); NvPkg *pkg = [NvPkg new];
        pkg_share_put(T(&one), pkg);
        CHECK(pkg_shared(T(&other)) == pkg, "a packaged texture (%d samples) is shared with the other description (%d samples)", parent_samples, child_samples);
        h_nvnTextureFinalize(&one); h_nvnTextureFinalize(&other);
    }
} }
static void different_textures(void) { @autoreleasepool {
    for (int samples = 0; samples < 2; samples++) {
        int slot = g_slot++; shape f = single(!samples); f.format = NVN_FORMAT_R32F;
        NVNtexture a = make(slot, single(samples)), b = make(slot, f);
        mtl_sub_begin(); id<MTLTexture> ma = tex_mtl(T(&a)), mb = tex_mtl(T(&b)); finish();
        CHECK(ma && mb && root_of(ma) != root_of(mb) && mb.pixelFormat == MTLPixelFormatR32Float, "another format keeps a texture of its own (%d samples)", samples);
        h_nvnTextureFinalize(&a); h_nvnTextureFinalize(&b);

        slot = g_slot++; shape s4 = {RGBA8, 4, W / 2, 1, NVN_TEXTURE_FLAGS_COMPRESSIBLE, NVN_TEXTURE_TARGET_2D_MULTISAMPLE}, s1 = single(samples), s2 = s4, s4b = s4; s1.flags = s4.flags; s2.samples = 2;
        NVNtexture one = make(slot, s1), four = make(slot, s4), again = make(slot, s4b), two = make(slot, s2);
        mtl_sub_begin(); id<MTLTexture> m1 = tex_mtl(T(&one)), m4 = tex_mtl(T(&four)), m4b = tex_mtl(T(&again)), m2 = tex_mtl(T(&two)); finish();
        CHECK(m1 && m4 && m1 != m4 && m1.sampleCount == 1 && m4.sampleCount == 4, "4 samples and single-sampled (%d) stay two textures", samples);
        CHECK(m4b == m4, "two 4-sample textures of one description share theirs");
        CHECK(m2 && m2 != m4 && m2 != m1 && m2.sampleCount == 2, "2 samples stay apart from 4");
        h_nvnTextureFinalize(&one); h_nvnTextureFinalize(&four); h_nvnTextureFinalize(&again); h_nvnTextureFinalize(&two);

        // The sample count alone, with the rest of the description equal: the key decides
        slot = g_slot++; tex_t k1 = *T(&one), k2 = k1, k4 = k1, k8 = k1; k2.d.samples = 2; k4.d.samples = 4; k8.d.samples = 8;
        alias_key a1 = tex_alias_key(&k1), a2 = tex_alias_key(&k2), a4 = tex_alias_key(&k4), a8 = tex_alias_key(&k8);
        CHECK(memcmp(&a1, &a2, sizeof a1) && memcmp(&a1, &a4, sizeof a1) && memcmp(&a1, &a8, sizeof a1) && memcmp(&a2, &a4, sizeof a1) && memcmp(&a4, &a8, sizeof a1),
              "2, 4 and 8 samples keep keys of their own beside %d", samples);
    }
} }
static void what_the_game_reads(void) {   // the counts as set, and one layout
    NVNtexture unset = make(0, single(NOT_SET)), zero = make(0, single(0)), one = make(0, single(1));
    CHECK(h_nvnTextureGetSamples(&unset) == 0 && h_nvnTextureGetSamples(&zero) == 0 && h_nvnTextureGetSamples(&one) == 1, "TextureGetSamples returns the count the game set");
    CHECK(!memcmp(&T(&zero)->L, &T(&one)->L, sizeof(nvn_texlayout)) && h_nvnTextureGetStorageSize(&zero) == h_nvnTextureGetStorageSize(&one), "0 and 1 samples have one storage layout");
    h_nvnTextureFinalize(&unset); h_nvnTextureFinalize(&zero); h_nvnTextureFinalize(&one);
}
int main(void) { @autoreleasepool {
    mtl_init(); kernels();
    uint8_t *mem; if (posix_memalign((void **)&mem, SLOT, SLOT * SLOTS)) abort();
    memset(mem, 0, SLOT * SLOTS);
    pool_builder_t pb = {.mem = mem, .size = SLOT * SLOTS, .flags = NVN_MEMORY_POOL_FLAGS_CPU_NO_ACCESS | NVN_MEMORY_POOL_FLAGS_GPU_CACHED | NVN_MEMORY_POOL_FLAGS_COMPRESSIBLE};
    CHECK(h_nvnMemoryPoolInitialize((NVNmemoryPool *)&g_pool, (const NVNmemoryPoolBuilder *)&pb), "the GPU-only pool initializes");
    what_the_game_reads();
    for (int reader_first = 0; reader_first < 2; reader_first++) for (write_use w = WRITE_TARGET; w <= WRITE_IMAGE; w++) for (read_use r = READ_SAMPLED; r <= READ_TARGET; r++) {
        written_one_read_other(w, r, NOT_SET, 1, reader_first);
        written_one_read_other(w, r, 1, NOT_SET, reader_first);
    }
    related_descriptions(); different_textures();
    h_nvnMemoryPoolFinalize((NVNmemoryPool *)&g_pool); free(mem);
    printf("0 and 1 samples over one storage: %d checks, %d failed\n", checks, failed);
    return failed != 0;
} }
