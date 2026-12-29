// The depth-stencil state cache (dss_get): settings that reach Metal as the same descriptor use one object and one entry, any other setting gets its own, and what is drawn follows the
// NVN state. The last part draws random states and compares every plane with a model of the depth and stencil test written from the NVN state, not from the cache's key.
#include "../nvn/nvn_mtl.m"
void *front_metal_layer(void) { return NULL; }
module_t *module_of(const void *p) { (void)p; return NULL; }
module_t *g_mod; int g_nmod;
void svc_thread_dump(void) {}
uint64_t now_ns(void) { return bp_now(); }
static int checks, failed;
#define CHECK(c, ...) do { checks++; if (!(c)) { failed++; fprintf(stderr, "FAIL: "); fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } } while (0)
enum { FRONT, BACK, FACES };

static uint32_t rnd(void) { static uint32_t x = 0x1234567; x ^= x << 13; x ^= x >> 17; x ^= x << 5; return x; }
static uint64_t bits_of(ds_st ds) { uint64_t b; memcpy(&b, &ds, 8); return b; }
static ds_st ds_of(uint64_t b) { ds_st ds; memcpy(&ds, &b, 8); return ds; }
static uint64_t unused_bits(void) {
    return ~bits_of((ds_st){.dt = 1, .dw = 1, .df = 15, .st = 1, .sf_f = 15, .sf_b = 15, .fail_f = 15, .zfail_f = 15, .zpass_f = 15, .fail_b = 15, .zfail_b = 15, .zpass_b = 15});
}

// ---- The key ----
// Both tests on; every field differs from its neighbours, so a field read in another's place is seen
static void base_state(void) {
    S.ds = (ds_st){.dt = 1, .dw = 1, .df = NVN_DEPTH_FUNC_LEQUAL, .st = 1, .sf_f = NVN_STENCIL_FUNC_EQUAL, .sf_b = NVN_STENCIL_FUNC_NOTEQUAL,
        .fail_f = NVN_STENCIL_OP_ZERO, .zfail_f = NVN_STENCIL_OP_REPLACE, .zpass_f = NVN_STENCIL_OP_INCR,
        .fail_b = NVN_STENCIL_OP_DECR, .zfail_b = NVN_STENCIL_OP_INVERT, .zpass_b = NVN_STENCIL_OP_INCR_WRAP};
    S.st_vmask[FRONT] = 0x0f; S.st_vmask[BACK] = 0x3c; S.st_wmask[FRONT] = 0xf0; S.st_wmask[BACK] = 0x5a;
}
static void random_depth(void) { S.ds.df = 1 + rnd() % 8; S.ds.dw = rnd(); }
static void random_stencil(void) {
    S.ds.sf_f = 1 + rnd() % 8; S.ds.fail_f = 1 + rnd() % 8; S.ds.zfail_f = 1 + rnd() % 8; S.ds.zpass_f = 1 + rnd() % 8;
    S.ds.sf_b = 1 + rnd() % 8; S.ds.fail_b = 1 + rnd() % 8; S.ds.zfail_b = 1 + rnd() % 8; S.ds.zpass_b = 1 + rnd() % 8;
    for (int f = 0; f < FACES; f++) { S.st_vmask[f] = rnd(); S.st_wmask[f] = rnd(); }
}
enum { VARIANTS = 64 };
// Every variant of the base state gives the base's object, and the cache holds one entry for them all
static void one_object(const char *label, int has_depth, int has_stencil, void (^set)(int variant)) {
    base_state(); set(0);
    id<MTLDepthStencilState> first = dss_get(has_depth, has_stencil); uint32_t entries = g_dss.n; int other = 0;
    CHECK(first != nil, "%s: a state is made", label);
    for (int i = 1; i < VARIANTS; i++) { base_state(); set(i); other += dss_get(has_depth, has_stencil) != first; }
    CHECK(!other, "%s: one object (%d of %d variants got another)", label, other, VARIANTS - 1);
    CHECK(g_dss.n == entries, "%s: one entry (%d variants added %u)", label, VARIANTS - 1, g_dss.n - entries);   // counted too: Metal may hand out one object for two equal descriptors
}
static void same_states(void) {
    const uint64_t unused = unused_bits();
    CHECK(__builtin_popcountll(unused) == 25, "ds_st leaves 25 bits unused");
    one_object("unused bits", 1, 1, ^(int i) { uint64_t r = (uint64_t)rnd() << 32 | rnd(); S.ds = ds_of(bits_of(S.ds) | (i ? r & unused : 0)); });
    one_object("depth test off", 1, 1, ^(int i) { (void)i; random_depth(); S.ds.dt = 0; });
    one_object("stencil test off", 1, 1, ^(int i) { (void)i; random_stencil(); S.ds.st = 0; });
    one_object("both tests off", 1, 1, ^(int i) { (void)i; random_depth(); random_stencil(); S.ds.dt = S.ds.st = 0; });
    one_object("no depth attachment", 0, 1, ^(int i) { random_depth(); S.ds.dt = i & 1; });
    one_object("no stencil attachment", 1, 0, ^(int i) { random_stencil(); S.ds.st = i & 1; });
    one_object("no attachment", 0, 0, ^(int i) { random_depth(); random_stencil(); S.ds.dt = i & 1; S.ds.st = i >> 1 & 1; });
    one_object("mask bits a stencil plane does not have", 1, 1, ^(int i) {
        if (i) for (int f = 0; f < FACES; f++) { S.st_vmask[f] |= rnd() << 8; S.st_wmask[f] |= rnd() << 8; } });
    // Two ways to say one thing, with the entries the second way adds
    #define SAME(label, has_depth, has_stencil, ...) do { id<MTLDepthStencilState> one = dss_get(1, 1); uint32_t entries = g_dss.n; __VA_ARGS__; \
        CHECK(dss_get(has_depth, has_stencil) == one && g_dss.n == entries, "%s are one object and one entry", label); } while (0)
    base_state(); S.ds.dt = 0; SAME("depth test off and no depth attachment", 0, 1, S.ds.dt = 1);
    base_state(); S.ds.st = 0; SAME("stencil test off and no stencil attachment", 1, 0, S.ds.st = 1);
    // Metal has no switch for the depth test: off is ALWAYS without writes, its descriptor's defaults
    base_state(); S.ds.dt = 0; SAME("depth test off and depth ALWAYS without writes", 1, 1, S.ds.dt = 1; S.ds.df = NVN_DEPTH_FUNC_ALWAYS; S.ds.dw = 0);
    #undef SAME
}
static void set_field(int field, unsigned v) {
    switch (field) {
        case 0: S.ds.df = v; break;
        case 1: S.ds.sf_f = v; break;    case 2: S.ds.sf_b = v; break;
        case 3: S.ds.fail_f = v; break;  case 4: S.ds.zfail_f = v; break;  case 5: S.ds.zpass_f = v; break;
        case 6: S.ds.fail_b = v; break;  case 7: S.ds.zfail_b = v; break;  case 8: S.ds.zpass_b = v; break;
    }
}
// Every single real difference from the base state, each compare function, operation and mask bit of each face: all of them are different objects
static void different_states(void) {
    static const char *names[] = {"depth compare", "front compare", "back compare", "front stencil fail", "front depth fail", "front pass", "back stencil fail", "back depth fail", "back pass"};
    NSMutableSet *seen = [NSMutableSet set]; NSUInteger made = 1;
    base_state(); [seen addObject:dss_get(1, 1)];
    #define ANOTHER(...) do { [seen addObject:dss_get(1, 1)]; made++; CHECK(seen.count == made, __VA_ARGS__); made = seen.count; } while (0)
    for (int field = 0; field < 9; field++) for (unsigned v = 1; v <= 8; v++) {
        base_state(); uint64_t before = bits_of(S.ds); set_field(field, v); if (bits_of(S.ds) == before) continue;
        ANOTHER("%s %u is another object", names[field], v);
    }
    base_state(); S.ds.dw = 0; ANOTHER("no depth write is another object");
    base_state(); S.ds.dt = 0; ANOTHER("no depth test is another object");
    base_state(); S.ds.st = 0; ANOTHER("no stencil test is another object");
    for (int f = 0; f < FACES; f++) for (int bit = 0; bit < 8; bit++) {
        base_state(); S.st_vmask[f] ^= 1u << bit; ANOTHER("face %d read mask bit %d is another object", f, bit);
        base_state(); S.st_wmask[f] ^= 1u << bit; ANOTHER("face %d write mask bit %d is another object", f, bit);
    }
    #undef ANOTHER
    CHECK(made == 1 + 9 * 7 + 3 + 32, "every single difference was tried (%lu states)", (unsigned long)made);
}
// The DM_NVN_DEPTHOVR draw sets the compare function around the call
static void override_around_the_call(void) {
    base_state(); id<MTLDepthStencilState> plain = dss_get(1, 1);
    S.ds.df = NVN_DEPTH_FUNC_ALWAYS; id<MTLDepthStencilState> always = dss_get(1, 1); S.ds.df = NVN_DEPTH_FUNC_LEQUAL;
    CHECK(always != plain, "a compare function set around the call is used");
    CHECK(dss_get(1, 1) == plain, "and the state's own is back after it");
}

// ---- The picture ----
enum { W = 8, H = 8, NZ = 3, NCOL = 3 };
static const float zs[NZ] = {0.25f, 0.5f, 0.75f};
typedef struct { uint8_t p[16384]; size_t n; } chain;
static void emit(chain *c, unsigned op, const void *a, size_t n) {
    size_t size = (8 + n + 7) & ~7ull; if (c->n + size > sizeof c->p) abort();
    op_hdr h = {op, (uint32_t)size}; memcpy(c->p + c->n, &h, 8); if (n) memcpy(c->p + c->n + 8, a, n); c->n += size;
}
static prog_t s_pg[NZ][NCOL];
static void programs(void) {
    NSError *error = nil;
    id<MTLLibrary> lib = [g_dev newLibraryWithSource:@"#include <metal_stdlib>\nusing namespace metal;\n"
        "static float2 tri(uint i) { float2 p[3]={float2(-1,-1),float2(3,-1),float2(-1,3)}; return p[i]; }\n"
        "vertex float4 v0(uint i [[vertex_id]]) { return float4(tri(i), 0.25, 1); }\n"
        "vertex float4 v1(uint i [[vertex_id]]) { return float4(tri(i), 0.5, 1); }\n"
        "vertex float4 v2(uint i [[vertex_id]]) { return float4(tri(i), 0.75, 1); }\n"
        "fragment float4 f0() { return float4(1, 0, 0, 1); }\n"
        "fragment float4 f1() { return float4(0, 1, 0, 1); }\n"
        "fragment float4 f2() { return float4(0, 0, 1, 1); }\n" options:nil error:&error];
    if (!lib) { fprintf(stderr, "%s\n", error.localizedDescription.UTF8String); exit(1); }
    NvShader *sh[2][3];
    for (int st = 0; st < 2; st++) for (int i = 0; i < 3; i++) {
        NvShader *s = sh[st][i] = [NvShader new]; NSString *name = [NSString stringWithFormat:@"%c%d", st ? 'f' : 'v', i];
        s->stage = st; s->fn = fn4_note([lib newFunctionWithName:name], lib, name, nil); snprintf(s->key, sizeof s->key, "dssk-%s", name.UTF8String);
        if (st) { s->rf.color_known = 1; s->rf.color_mask = 1; }
    }
    for (int z = 0; z < NZ; z++) for (int c = 0; c < NCOL; c++) {
        NvProg *p = [NvProg new]; p->sh[0] = sh[0][z]; p->sh[1] = sh[1][c];
        s_pg[z][c] = (prog_t){.serial = 893000u + (unsigned)(z * NCOL + c)}; serial_put(s_pg[z][c].serial, p);
    }
}
static tex_t make_tex(int fmt) {
    static uint64_t serial = 893100; serial++;
    tex_t t = {.magic = MAGIC('T', 'E', 'X', 0), .serial = serial, .off = (int64_t)serial << 20};
    t.d = (nvn_texdesc){.target = NVN_TEXTURE_TARGET_2D, .format = fmt, .width = W, .height = H, .depth = 1, .levels = 1, .samples = 1};
    nvn_tex_layout(&t.d, &t.L);
    return t;
}
typedef struct { uint64_t ds; uint32_t read[FACES], write[FACES], ref[FACES]; } draw_state;
static void set_state(chain *c, const draw_state *s) {
    p_bind_state bind = {.kind = 5}; memcpy(bind.bytes, &s->ds, 8); emit(c, OP_BIND_STATE, &bind, sizeof bind);
    for (int f = 0; f < FACES; f++) for (int which = 0; which < 3; which++) {
        p_stencil st = {.face = f == FRONT ? NVN_FACE_FRONT : NVN_FACE_BACK, .which = which, .value_mask = (int32_t)s->read[f], .mask = (int32_t)s->write[f], .ref = (int32_t)s->ref[f]};
        emit(c, OP_STENCIL, &st, sizeof st);
    }
}
// One triangle over the whole target, cut in two: the left half as the winding makes it a front face, the right half as a back face
static void draw_halves(chain *c, int z, int col) {
    p_bind_program pg = {.prog = &s_pg[z][col], .stages = 3}; emit(c, OP_BIND_PROGRAM, &pg, sizeof pg);
    for (int f = 0; f < FACES; f++) {
        poly_st poly = {.cull = NVN_FACE_NONE, .front = f == FRONT ? NVN_FRONT_FACE_CCW : NVN_FRONT_FACE_CW, .mode = NVN_POLYGON_MODE_FILL};
        p_bind_state bind = {.kind = 4}; memcpy(bind.bytes, &poly, sizeof poly); emit(c, OP_BIND_STATE, &bind, sizeof bind);
        p_scissor sc = {.x = f == FRONT ? 0 : W / 2, .y = 0, .w = W / 2, .h = H}; emit(c, OP_SCISSOR, &sc, sizeof sc);
        p_draw d = {.prim = NVN_DRAW_PRIMITIVE_TRIANGLES, .count = 3, .instances = 1}; emit(c, OP_DRAW, &d, sizeof d);
    }
}
static void begin(chain *c, const tex_t *color, const tex_t *ds, float depth, int stencil) {
    c->n = 0;
    p_set_rt rt = {.n = 1, .depth = ds}; rt.color[0] = color; emit(c, OP_SET_RT, &rt, sizeof rt);
    p_scissor all = {.w = W, .h = H}; emit(c, OP_SCISSOR, &all, sizeof all);
    p_clear_color black = {.mask = 15, .rgba = {0, 0, 0, 1}}; emit(c, OP_CLEAR_COLOR, &black, sizeof black);
    if (ds) { p_clear_ds cd = {.depth = depth, .depth_mask = 1, .stencil = stencil, .stencil_mask = 255}; emit(c, OP_CLEAR_DS, &cd, sizeof cd); }
}
static void run(chain *c) {
    emit(c, OP_END, NULL, 0); state_reset(); memset(&R, 0, sizeof R);
    mtl_sub_begin(); mtl_exec(c->p); mtl_sub_commit(); mtl_drain();
    CHECK(!mtl_last_commit_error(), "submission has no GPU error");
}
// The plane's value in each half; 0 when a half is not one value
static int read_halves(const tex_t *t, unsigned bpp, MTLBlitOption option, uint32_t out[FACES]) {
    id<MTLTexture> mt = tex_mtl(t); id<MTLBuffer> b = [g_dev newBufferWithLength:256 * H options:MTLResourceStorageModeShared]; if (!mt || !b) return 0;
    id<MTLCommandBuffer> cb = [g_q commandBuffer]; id<MTLBlitCommandEncoder> e = [cb blitCommandEncoder];
    [e copyFromTexture:mt sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0) sourceSize:MTLSizeMake(W, H, 1) toBuffer:b destinationOffset:0
        destinationBytesPerRow:256 destinationBytesPerImage:256 * H options:option];
    [e endEncoding]; [cb commit]; [cb waitUntilCompleted]; if (cb.status != MTLCommandBufferStatusCompleted) return 0;
    const uint8_t *px = b.contents;
    for (int f = 0; f < FACES; f++) { out[f] = 0; memcpy(&out[f], px + (size_t)(f * W / 2) * bpp, bpp); }
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (memcmp(px + y * 256 + (size_t)x * bpp, &out[x >= W / 2], bpp)) return 0;
    return 1;
}
typedef struct { uint32_t color; float depth; uint8_t stencil; } pixel;
static int passes(unsigned func, float a, float b) {   // NVN's compare functions: a is the incoming value
    switch (func) { case 1: return 0; case 2: return a < b; case 3: return a == b; case 4: return a <= b; case 5: return a > b; case 6: return a != b; case 7: return a >= b; default: return 1; }
}
static uint8_t stencil_op(unsigned op, uint8_t v, uint8_t ref) {
    switch (op) { case 2: return 0; case 3: return ref; case 4: return v == 255 ? 255 : v + 1; case 5: return v ? v - 1 : 0; case 6: return (uint8_t)~v; case 7: return (uint8_t)(v + 1); case 8: return (uint8_t)(v - 1); default: return v; }
}
static void model(pixel *p, const draw_state *s, int face, int has_depth, int has_stencil, float z, uint32_t color) {
    ds_st d = ds_of(s->ds); int st = has_stencil && d.st, dt = has_depth && d.dt;
    // Metal clamps a reference to the stencil plane's 255, so no mask bit above the eighth has anything to select
    uint8_t ref = (uint8_t)(s->ref[face] > 255 ? 255 : s->ref[face]), rm = (uint8_t)s->read[face], wm = (uint8_t)s->write[face];
    int spass = !st || passes(face == FRONT ? d.sf_f : d.sf_b, ref & rm, p->stencil & rm), zpass = !dt || passes(d.df, z, p->depth);
    if (st) {
        unsigned op = !spass ? (face == FRONT ? d.fail_f : d.fail_b) : !zpass ? (face == FRONT ? d.zfail_f : d.zfail_b) : (face == FRONT ? d.zpass_f : d.zpass_b);
        p->stencil = (uint8_t)((p->stencil & ~wm) | (stencil_op(op, p->stencil, ref) & wm));
    }
    if (!spass || !zpass) return;
    p->color = color; if (dt && d.dw) p->depth = z;
}
static draw_state random_state(void) {   // garbage in the unused bits and the high mask and reference bits, as games leave them
    base_state(); random_depth(); random_stencil(); S.ds.dt = rnd() % 4 != 0; S.ds.st = rnd() % 4 != 0;
    draw_state s = {.ds = bits_of(S.ds) | (((uint64_t)rnd() << 32 | rnd()) & unused_bits())};
    for (int f = 0; f < FACES; f++) {
        s.read[f] = rnd() % 3 ? 0xffu : S.st_vmask[f]; s.write[f] = rnd() % 3 ? 0xffu : S.st_wmask[f];
        if (rnd() & 1) { s.read[f] |= 0xffffff00u; s.write[f] |= 0xffffff00u; }
        s.ref[f] = rnd() % 3 + (rnd() & 1 ? 0x100u * (rnd() & 0xfff) : 0);
    }
    return s;
}
static const uint32_t colors[NCOL] = {0xff0000ffu, 0xff00ff00u, 0xffff0000u};
static void pictures(int fmt, const char *name, int has_depth, int has_stencil, int cases) {
    enum { DRAWS = 5 };
    int wrong = 0;
    for (int i = 0; i < cases; i++) @autoreleasepool {
        tex_t color = make_tex(NVN_FORMAT_RGBA8), ds = make_tex(fmt ? fmt : NVN_FORMAT_DEPTH32F); static chain c;
        pixel want[FACES]; int clear = (int)(rnd() % 4); for (int f = 0; f < FACES; f++) want[f] = (pixel){0xff000000u, 0.5f, (uint8_t)clear};
        begin(&c, &color, fmt ? &ds : NULL, 0.5f, clear);
        for (int n = 0; n < DRAWS; n++) {
            draw_state s = random_state(); int z = (int)(rnd() % NZ), col = (int)(rnd() % NCOL);
            set_state(&c, &s); draw_halves(&c, z, col);
            for (int f = 0; f < FACES; f++) model(&want[f], &s, f, has_depth, has_stencil, zs[z], colors[col]);
        }
        run(&c);
        uint32_t v[FACES]; int ok = read_halves(&color, 4, MTLBlitOptionNone, v) && v[FRONT] == want[FRONT].color && v[BACK] == want[BACK].color;
        if (has_depth) { ok = read_halves(&ds, 4, has_stencil ? MTLBlitOptionDepthFromDepthStencil : MTLBlitOptionNone, v) && ok; for (int f = 0; f < FACES; f++) ok = ok && !memcmp(&v[f], &want[f].depth, 4); }
        if (has_stencil) { ok = read_halves(&ds, 1, has_depth ? MTLBlitOptionStencilFromDepthStencil : MTLBlitOptionNone, v) && ok; for (int f = 0; f < FACES; f++) ok = ok && v[f] == want[f].stencil; }
        wrong += !ok;
        mtl_tex_release(&color); if (fmt) mtl_tex_release(&ds);
    }
    CHECK(!wrong, "%s: color, depth and stencil are what the NVN states say (%d of %d pictures wrong)", name, wrong, cases);
}
// A long session: draws with one setting, whose switched-off and unused parts the game leaves different each time
static void long_session(void) {
    tex_t color = make_tex(NVN_FORMAT_RGBA8), ds = make_tex(NVN_FORMAT_DEPTH32F_STENCIL8); static chain c;
    uint32_t entries = g_dss.n; int draws = 0;
    for (int i = 0; i < 32; i++) {
        begin(&c, &color, &ds, 1, 0);
        for (int n = 0; n < 8; n++, draws++) {
            draw_state s = random_state(); ds_st d = ds_of(s.ds); d.dt = d.dw = 1; d.df = NVN_DEPTH_FUNC_GEQUAL; d.st = 0; s.ds = bits_of(d);
            set_state(&c, &s); draw_halves(&c, 0, 0);
        }
        run(&c);
    }
    printf("  %d draws with one effective state added %u cache entries\n", draws, g_dss.n - entries);
    CHECK(g_dss.n - entries <= 1, "%d draws with one effective state add at most one entry (%u added)", draws, g_dss.n - entries);
    mtl_tex_release(&color); mtl_tex_release(&ds);
}

int main(void) { @autoreleasepool {
    alarm(120); setvbuf(stdout, NULL, _IONBF, 0);
    mtl_init(); if (!g_dev) return 1;
    programs(); state_reset();
    same_states(); different_states(); override_around_the_call();
    long_session();
    pictures(NVN_FORMAT_DEPTH32F_STENCIL8, "depth 32F + stencil 8", 1, 1, 150);
    pictures(NVN_FORMAT_DEPTH24_STENCIL8, "depth 24 + stencil 8", 1, 1, 50);
    pictures(NVN_FORMAT_DEPTH32F, "depth 32F", 1, 0, 30);
    pictures(NVN_FORMAT_STENCIL8, "stencil 8", 0, 1, 30);
    pictures(0, "no depth-stencil target", 0, 0, 20);
    printf("depth-stencil states: %d checks, %d failed (%u entries)\n", checks, failed, g_dss.n);
    return failed != 0;
} }
