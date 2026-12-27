// Line loops and polygons, which Metal does not have, through the game's own calls: each is recorded, replayed and drawn on the GPU, and its picture must equal the one of the
// same shape recorded as a line list or a triangle list, which Metal draws as they are. The colour is the flat (first) vertex's ID, so the order of the vertices counts too.
#define nvn_game_fps nvn_game_fps_mtl_default
#include "../nvn/nvn_mtl.m"
#undef nvn_game_fps
#define g_ft g_ft_hle
#include "../nvn/hle_nvn.c"
#undef g_ft
void *front_metal_layer(void) { return NULL; }
module_t *module_of(const void *p) { (void)p; return NULL; }
module_t *g_mod; int g_nmod;
void svc_thread_dump(void) {}
uint64_t now_ns(void) { return bp_now(); }
static int checks, failed;
#define CHECK(c, ...) do { checks++; if (!(c)) { failed++; fprintf(stderr, "FAIL: " __VA_ARGS__); fputc('\n', stderr); } } while (0)

enum { W = 64, H = 32, MEM = 64 << 10, ARGS = 12 << 10, GPU = 32 << 10, MAX_IDS = 700 };   // ARGS: past the longest list, 698 triangles of 4-byte indices; GPU: where the GPU's own copy of the indices and arguments goes
typedef uint32_t picture[H][W];
typedef enum { ARRAYS, ELEMENTS } source;
typedef enum { DIRECT, INDIRECT, MULTI, MULTI_RANGE, FEEDBACK } call;   // MULTI_RANGE: a maximum above MDI_INLINE, recorded as one range; FEEDBACK: arrays only, the arguments in a transform feedback's control record
typedef struct {
    const char *name;
    NVNdrawPrimitive prim; source from; call how;
    int index_bytes, gpu_written, restart;   // gpu_written: the indices reach their buffer by a copy of the same submission
    uint32_t marker; int first, base_instance, instances;   // first: an arrays draw's first vertex, an indexed draw's base vertex
    const uint32_t *ids; int count;   // ids NULL: 0, 1, 2 ...
} shape;
static NVNcommandBuffer g_cmd; static uint8_t *g_mem; static prog_t g_prog; static uint64_t g_next_target = 99700;

static void record_shape(const shape *s) {
    uint64_t at = (uint64_t)(uintptr_t)g_mem + (s->gpu_written ? GPU : 0), args = at + ARGS, live = args + 40;
    NVNindexType it = s->index_bytes == 1 ? 0 : s->index_bytes == 2 ? 1 : 2;
    h_nvnCommandBufferSetPrimitiveRestart(&g_cmd, (uint32_t)s->restart, (int)s->marker);
    int max = s->how == MULTI_RANGE ? MDI_INLINE + 1 : 2;
    if (s->from == ARRAYS) switch (s->how) {
        case DIRECT: h_nvnCommandBufferDrawArraysInstanced(&g_cmd, s->prim, s->first, s->count, s->base_instance, s->instances); break;
        case INDIRECT: h_nvnCommandBufferDrawArraysIndirect(&g_cmd, s->prim, args); break;
        case FEEDBACK: h_nvnCommandBufferDrawTransformFeedback(&g_cmd, s->prim, args - 16); break;
        default: h_nvnCommandBufferMultiDrawArraysIndirectCount(&g_cmd, s->prim, args, live, max, 20); break;
    } else switch (s->how) {
        case DIRECT: h_nvnCommandBufferDrawElementsInstanced(&g_cmd, s->prim, it, s->count, at, s->first, s->base_instance, s->instances); break;
        case INDIRECT: h_nvnCommandBufferDrawElementsIndirect(&g_cmd, s->prim, it, at, args); break;
        default: h_nvnCommandBufferMultiDrawElementsIndirectCount(&g_cmd, s->prim, it, at, args, live, max, 20); break;
    }
}
static void draw_shape(const shape *s, picture out) {
    nvn_dirty_open(g_mem, MEM); memset(g_mem, 0, MEM);
    for (int i = 0; s->ids && i < s->count; i++) memcpy(g_mem + i * s->index_bytes, &s->ids[i], (size_t)s->index_bytes);
    uint32_t arrays[] = {(uint32_t)s->count, (uint32_t)s->instances, (uint32_t)s->first, (uint32_t)s->base_instance};
    uint32_t elements[] = {(uint32_t)s->count, (uint32_t)s->instances, 0, (uint32_t)s->first, (uint32_t)s->base_instance};
    uint32_t past[] = {4, 1, 0, 0, 0}, live = 1;   // a second record, past the live count: never drawn
    memcpy(g_mem + ARGS, s->from == ARRAYS ? arrays : elements, s->from == ARRAYS ? sizeof arrays : sizeof elements);
    memcpy(g_mem + ARGS + 20, past, sizeof past); memcpy(g_mem + ARGS + 40, &live, sizeof live);
    nvn_dirty_close();
    tex_t t = {.magic = MAGIC('T', 'E', 'X', 0), .serial = g_next_target++};
    t.d = (nvn_texdesc){.target = NVN_TEXTURE_TARGET_2D, .format = NVN_FORMAT_RGBA8, .width = W, .height = H, .depth = 1, .levels = 1, .samples = 1};
    MTLTextureDescriptor *td = tex_desc(&t, 0); td.storageMode = MTLStorageModeShared;
    id<MTLTexture> target = [g_dev newTextureWithDescriptor:td]; res_add(target); mtl_tex_init(&t); serial_put(t.serial, target);
    h_nvnCommandBufferBeginRecording(&g_cmd); record_shape(s);
    size_t n; uint8_t *records = nvn_rec_linear(h_nvnCommandBufferEndRecording(&g_cmd), &n);
    state_reset(); memset(&R, 0, sizeof R); mtl_sub_begin();
    if (s->gpu_written) mtl_sub_copy((uint64_t)(uintptr_t)g_mem, (uint64_t)(uintptr_t)g_mem + GPU, ARGS + 44);
    R.has_rt = 1; R.rt.n = 1; R.rt.color[0] = &t; R.clear_c[0] = 1; R.cc[0] = MTLClearColorMake(0, 0, 0, 0);
    S.prog = &g_prog; S.ds.dt = S.ds.dw = S.ds.st = 0; S.poly.cull = 0; S.color.blend_en = 0; S.chmask.mask = 0xffff;
    mtl_exec(records);
    CHECK(mtl_wait(mtl_sub_commit(), 5000000000ull) && !mtl_last_commit_error(), "%s: the GPU finishes without an error", s->name);
    [target getBytes:out bytesPerRow:W * 4 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
    mtl_tex_release(&t); free(records);
}
// The shape as a list, assembled here on its own from the definition: a restart marker ends a shape, a loop joins each vertex to the next and the last to the first,
// a polygon's triangles all start at its first vertex
static int as_list(const shape *s, uint32_t *list) {
    int n = 0;
    for (int i = 0; i < s->count;) {
        int begin = i;
        while (i < s->count && !(s->ids && s->restart && s->ids[i] == s->marker)) i++;
        int len = i - begin; i++;
        #define ID(k) (s->ids ? s->ids[begin + (k)] : (uint32_t)(begin + (k)))
        if (s->prim == NVN_DRAW_PRIMITIVE_LINE_LOOP) for (int k = 0; len > 1 && k < len; k++) { list[n++] = ID(k); list[n++] = ID((k + 1) % len); }
        else for (int k = 1; k + 1 < len; k++) { list[n++] = ID(0); list[n++] = ID(k); list[n++] = ID(k + 1); }
        #undef ID
    }
    return n;
}
static void check(shape s) {
    if (!s.instances) s.instances = 1;
    static uint32_t list[MAX_IDS * 3]; static picture want, got;
    int n = as_list(&s, list), lit = 0;
    CHECK(n * 4 <= ARGS, "%s: the list ends before the arguments", s.name);
    shape ref = {.name = s.name, .prim = s.prim == NVN_DRAW_PRIMITIVE_LINE_LOOP ? NVN_DRAW_PRIMITIVE_LINES : NVN_DRAW_PRIMITIVE_TRIANGLES, .from = ELEMENTS, .index_bytes = 4,
                 .first = s.first, .base_instance = s.base_instance, .instances = s.instances, .ids = list, .count = n};
    draw_shape(&ref, want); draw_shape(&s, got);
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) lit += want[y][x] != 0;
    CHECK(!lit == !n, "%s: the list it is compared with is drawn", s.name);
    CHECK(!memcmp(want, got, sizeof want), "%s: the same picture as its list", s.name);
}

// The list the GPU assembles, index by index: in a picture of many overlapping segments a wrong or missing one can hide
static void check_indices(NVNdrawPrimitive prim, int index_bytes, int restart, int count, const uint32_t *ids, const char *what) {
    static uint32_t want[MAX_IDS * 3]; const uint32_t marker = 99;
    shape s = {.prim = prim, .restart = restart, .marker = marker, .ids = ids, .count = count};
    int n = as_list(&s, want);
    nvn_dirty_open(g_mem, MEM);
    for (int i = 0; i < count; i++) memcpy(g_mem + i * index_bytes, &ids[i], (size_t)index_bytes);
    nvn_dirty_close();
    state_reset(); memset(&R, 0, sizeof R); mtl_sub_begin(); S.restart = (p_prim_restart){restart, marker};
    p_draw_idx di = {.prim = prim, .itype = index_bytes / 2, .count = count, .instances = 1, .ibuf = (uint64_t)(uintptr_t)g_mem};
    const trst_ent *e = trst_run(&di); const uint32_t *got = NULL, *args = NULL; id<MTLBuffer> keep = nil;
    if (e) for (NvArena *a in g_sub_arenas) if (e->gpu >= a->gpu && e->args + 20 <= a->gpu + a->buf.length) {
        keep = a->buf; got = (const uint32_t *)((uint8_t *)keep.contents + (e->gpu - a->gpu)); args = (const uint32_t *)((uint8_t *)keep.contents + (e->args - a->gpu)); }
    CHECK(mtl_wait(mtl_sub_commit(), 5000000000ull) && !mtl_last_commit_error(), "%s: the GPU assembles it without an error", what);
    CHECK(args && args[0] == (uint32_t)n && !memcmp(got, want, (size_t)n * 4), "%s: the GPU's list is the same, index by index", what);
}

int main(void) { @autoreleasepool {
    mtl_init(); NSError *error = nil;
    id<MTLLibrary> lib = [g_dev newLibraryWithSource:@"#include <metal_stdlib>\nusing namespace metal;\nstruct V { float4 at [[position]]; uint id [[flat]]; };\n"
        "vertex V v(uint i [[vertex_id]], uint inst [[instance_id]]) {\n"
        "  const float2 p[8] = {{-.9, -.8}, {-.3, -.7}, {-.35, .8}, {-.85, .6}, {.2, -.8}, {.8, -.75}, {.75, .7}, {.25, .8}};\n"
        "  return {float4(p[i % 8] + float2(.03, .06) * inst, .5, 1), i + 1000 * inst}; }\n"
        "fragment float4 f(V in [[stage_in]]) { return float4(in.id & 255, in.id >> 8, 0, 255) / 255; }\n" options:nil error:&error];
    if (!lib) { fprintf(stderr, "%s\n", error.localizedDescription.UTF8String); return 1; }
    NvProg *pr = [NvProg new]; pr->sh[0] = [NvShader new]; pr->sh[1] = [NvShader new]; pr->sh[1]->stage = 1;
    pr->sh[0]->fn = [lib newFunctionWithName:@"v"]; pr->sh[1]->fn = [lib newFunctionWithName:@"f"]; pr->sh[1]->rf.color_known = pr->sh[1]->rf.color_mask = 1;
    g_prog = (prog_t){.magic = MAGIC('P', 'R', 'O', 'G'), .serial = 99699}; serial_put(g_prog.serial, pr);
    if (posix_memalign((void **)&g_mem, (size_t)getpagesize(), MEM)) return 2;
    mtl_pool_add(g_mem, MEM); nvn_dirty_add_range(g_mem, MEM);
    CHECK(h_nvnCommandBufferInitialize(&g_cmd, NULL), "the command buffer initializes");

    static const uint32_t two[] = {99, 0, 1, 2, 3, 99, 99, 4, 5, 6, 7, 99};   // two shapes between restart markers
    static const uint32_t stubs[] = {0, 99, 1, 2, 99, 3};                      // a loop of two vertices is two segments; one vertex is nothing, two are no polygon
    // Long enough for the GPU's assembly to work in several blocks of 256, with shapes and markers across their edges. A period of 7: vertices 256 apart differ
    static uint32_t many[MAX_IDS]; for (int i = 0; i < MAX_IDS; i++) many[i] = i == 100 || i == 256 || i == 511 || i == 513 ? 99 : (uint32_t)(i * 3 % 7);
    static uint32_t one[MAX_IDS]; for (int i = 0; i < MAX_IDS; i++) one[i] = (uint32_t)(i * 3 % 7);
    static const struct { NVNdrawPrimitive prim; const char *name; } kinds[] = {{NVN_DRAW_PRIMITIVE_LINE_LOOP, "line loop"}, {NVN_DRAW_PRIMITIVE_POLYGON, "polygon"}};
    static const char *const calls[] = {"direct", "indirect", "multi-draw", "large multi-draw"};
    char name[128];
    for (int compact = 0; compact < 2; compact++) for (int k = 0; k < 2; k++) {
        g_rec_compact = compact; NVNdrawPrimitive prim = kinds[k].prim;
        for (int how = DIRECT; how <= MULTI_RANGE; how++) for (int gpu = 0; gpu < 2; gpu++) {
            snprintf(name, sizeof name, "%s, %s arrays, GPU-written %d, compact %d", kinds[k].name, calls[how], gpu, compact);
            check((shape){.name = name, .prim = prim, .how = (call)how, .gpu_written = gpu, .first = 4, .base_instance = 1, .instances = 2, .count = 4});
            for (int bytes = 1; bytes <= 4; bytes *= 2) {
                snprintf(name, sizeof name, "%s, %s %d-byte indices, GPU-written %d, compact %d", kinds[k].name, calls[how], bytes, gpu, compact);
                check((shape){.name = name, .prim = prim, .from = ELEMENTS, .how = (call)how, .index_bytes = bytes, .gpu_written = gpu, .first = 8, .base_instance = 1, .instances = 2, .ids = two + 1, .count = 4});
            }
        }
        snprintf(name, sizeof name, "%s, transform feedback, compact %d", kinds[k].name, compact);
        check((shape){.name = name, .prim = prim, .how = FEEDBACK, .count = 4});
    }
    for (int k = 0; k < 2; k++) for (int how = DIRECT; how <= MULTI_RANGE; how++) for (int gpu = 0; gpu < 2; gpu++) {
        NVNdrawPrimitive prim = kinds[k].prim;
        #define INDEXED(what, list) do { snprintf(name, sizeof name, "%s, %s, %s, GPU-written %d", kinds[k].name, calls[how], what, gpu); \
            check((shape){.name = name, .prim = prim, .from = ELEMENTS, .how = (call)how, .index_bytes = 2, .gpu_written = gpu, .restart = 1, .marker = 99, .ids = list, .count = (int)(sizeof list / sizeof *list)}); } while (0)
        INDEXED("two shapes between restart markers", two);
        INDEXED("shapes too short to draw", stubs);
        INDEXED("restart markers across blocks", many);
        INDEXED("one shape across blocks", one);
        #undef INDEXED
    }
    static const int counts[] = {4, 255, 256, 257, 511, 512, 513, MAX_IDS};   // around the edges of the blocks
    static uint32_t rising[MAX_IDS]; for (int i = 0; i < MAX_IDS; i++) rising[i] = 100 + (uint32_t)i;
    for (int k = 0; k < 2; k++) for (int bytes = 1; bytes <= 4; bytes *= 2) for (int restart = 0; restart < 2; restart++) for (size_t c = 0; c < sizeof counts / sizeof *counts; c++) {
        snprintf(name, sizeof name, "%s of %d %d-byte indices, restart %d", kinds[k].name, counts[c], bytes, restart);
        check_indices(kinds[k].prim, bytes, restart, counts[c], many, name);
        if (bytes > 1) check_indices(kinds[k].prim, bytes, restart, counts[c], rising, name);
    }
    for (int count = 0; count <= 3; count++) for (int k = 0; k < 2; k++) {
        snprintf(name, sizeof name, "%s of %d vertices", kinds[k].name, count);
        check((shape){.name = name, .prim = kinds[k].prim, .count = count});
    }
    h_nvnCommandBufferFinalize(&g_cmd); nvn_dirty_remove_range(g_mem); mtl_pool_del(g_mem); mtl_drain(); free(g_mem);
    printf("t_draw_topology: %d checks, %d failed\n", checks, failed);
    return failed != 0;
} }
