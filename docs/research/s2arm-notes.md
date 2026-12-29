# S2Arm: every change that was looked at

The working notes behind [s2arm.md](s2arm.md), saved on 2026-12-29 so the search need not be repeated. That page ranks what is worth adopting; this one lists the rest: what ours already has, what it lacks, what nobody compared, and the numbers. The commits compared are those named there. Findings about the other forks are in [forks-leads.md](forks-leads.md) and [nx18-findings.md](nx18-findings.md).

Contents: [already in ours](#already-in-ours), [not in ours](#not-in-ours), [not compared](#not-compared-with-ours), [speed](#speed-ideas), [first start](#how-their-first-start-got-there), [features](#features), [numbers](#numbers-behind-the-comparison), [system fixes](#fixes-in-their-system-layer), [release notes](#from-the-release-notes), [lookup names](#names-of-our-settings), [coverage](#coverage-and-what-was-never-read).

How to read it: **checked** means our code was read for the same thing on 2026-12-28. **They say** means it comes from S2Arm's messages and was not measured here. Line numbers in our files are those of [`00a7dfcfb`](https://github.com/h3ckman/nxnative/commit/00a7dfcfbd2ba2c420a1be230b48fec2e99c55cd) and have moved since; search for the quoted name instead.

## Already in ours

Checked. Nothing to do unless a game shows the symptom.

| What it fixes or does | S2Arm's change | In ours |
|---|---|---|
| Blending with invalid numbers (0 × "not a number") spoiled the target | [`20b36450d`](https://github.com/jhaizhou-ops/S2Arm/commit/20b36450db8a6853796bff5143b2f98ef74b93d9) | `DM_NVN_BLEND_ZERO`, `nvn_mtl.m:19488` |
| The shared-exponent color format could not be viewed as whole numbers; one main menu was all red | [`4dabdf2cb`](https://github.com/jhaizhou-ops/S2Arm/commit/4dabdf2cb79a005937e87c526a7847bcfef5d1ca) | `nvn_mtl.m:7624` |
| Reads past the end of a vertex buffer return zero | [`edf9ed810`](https://github.com/jhaizhou-ops/S2Arm/commit/edf9ed810f8d59f9bc6704b7ca8cc8ed72ee9436) | `nvn_mtl.m:17917` |
| Shrinking a one-sample texture into another format; black picture with sound | [`d2e885849`](https://github.com/jhaizhou-ops/S2Arm/commit/d2e88584977a0b1b990b8525c96605afdf98da7f) | `nvn_mtl.m:39233` |
| A new depth texture starts at zero. S2Arm had to narrow its fix twice | [`5c6374f08`](https://github.com/jhaizhou-ops/S2Arm/commit/5c6374f08187dc2d6262b9f50947a76a277e3004), [`0da5afb6c`](https://github.com/jhaizhou-ops/S2Arm/commit/0da5afb6c4b67ebb9ee7f8a0bae8f607db56aab1), [`baa34a81e`](https://github.com/jhaizhou-ops/S2Arm/commit/baa34a81ee89261166b212ec62b3030955f5eac5) | `nvn_mtl.m:9394` |
| The list of written pages grows instead of giving up at 8,192 entries | [`de73a560f`](https://github.com/jhaizhou-ops/S2Arm/commit/de73a560f9d7813c11c53331b135bcad4953fc19) (from nxnative's [`6d5ed7184`](https://github.com/seedds/nxnative/commit/6d5ed718432dc2ea3d1119d465bf4b0b125941a0)), [`f33e533e0`](https://github.com/jhaizhou-ops/S2Arm/commit/f33e533e000c41b599049cd938814a17401240bb) | `nvn_mtl.m:3322` and `3381` |
| Old pipelines are retired before Apple's driver runs out of room | [`3f3923e7b`](https://github.com/jhaizhou-ops/S2Arm/commit/3f3923e7b7855732ad5598e8d3973c47fc4a6ef7), [`888a5632d`](https://github.com/jhaizhou-ops/S2Arm/commit/888a5632d6c3fa219520b31787c37b0bdbe838ed) | `DM_PSO_CACHE_CAP`, `nvn_mtl.m:37089`. They saw memory trouble somewhere above 8,192 pipelines |
| Texture handles that come from anywhere in a shader | [`cceb6e7a0`](https://github.com/jhaizhou-ops/S2Arm/commit/cceb6e7a012dc4e085663ba774177f1a6622b5da), [`d65894456`](https://github.com/jhaizhou-ops/S2Arm/commit/d65894456340702f27e9d58aca8d5a859895d54f) | `BindlessElimination.cs:555` |
| Constants read past a short uniform buffer are zero | [`4edf69c20`](https://github.com/jhaizhou-ops/S2Arm/commit/4edf69c20fc6c47f8ca292f259ece80fc2d76e8d), [`cc6f45010`](https://github.com/jhaizhou-ops/S2Arm/commit/cc6f45010aafca321d8920097b89976db17ea680) | Upstream's [`8101b831a`](https://github.com/seedds/nxnative/commit/8101b831a5112e928569af6d6a2e630344aa11cb) |
| A wait for an event that the processor writes blocked the only Metal queue. Mario Kart World stalled for 1 s again and again on a Mac and stopped at frame 203 on an iPhone | [`46c72fc7e`](https://github.com/jhaizhou-ops/S2Arm/commit/46c72fc7ef0bbd9ee5fe281918307f4fd823e6e4) | Yes: a waiting queue is parked alone (`nvn_queue.inc:8`) |
| Two texture objects over one piece of storage | [`146483320`](https://github.com/jhaizhou-ops/S2Arm/commit/146483320693d0f8a13856d7b0fe00b070965106) | Probably covered, `nvn_mtl.m:25764` |
| Search for a written memory range by index instead of one by one | [`98b0c7335`](https://github.com/jhaizhou-ops/S2Arm/commit/98b0c7335bdae5b24409ed46a3e0a180099af07c) | Yes |
| A 3D texture level uploaded once, not once per changed page | [`54409e379`](https://github.com/jhaizhou-ops/S2Arm/commit/54409e37985659608c27355ab0f18ec12837168e), [`141d0b04b`](https://github.com/jhaizhou-ops/S2Arm/commit/141d0b04baf92a7e99e263410be816895d283466) | Yes, in another form: `pkg_written`, `nvn_mtl.m:8442` |
| Polygons and line loops | In their first public version | Added on our `custom` branch |

**Taken by S2Arm from nxnative**, so ours had them first: clears larger than the pass ([`6c0a113d7`](https://github.com/jhaizhou-ops/S2Arm/commit/6c0a113d7003dc9ff23c9cdca36da35b89f7aa56)), passes opened only as far as the clipping area ([`7952d00e2`](https://github.com/jhaizhou-ops/S2Arm/commit/7952d00e2a7eb09e2ea2df5151120bc3af838d82)), patched argument blocks ([`df7c0fc07`](https://github.com/jhaizhou-ops/S2Arm/commit/df7c0fc0712770064312d78827e9902049486813)), residency changes queued outside the big lock ([`d0be9128d`](https://github.com/jhaizhou-ops/S2Arm/commit/d0be9128d71d6ad3734839172e8b354992e48126), from [`0c078130f`](https://github.com/seedds/nxnative/commit/0c078130f6db7d0d32c1dc28146feaf97713f008)), memory reused when dynamic resolution changes size ([`216c2993c`](https://github.com/jhaizhou-ops/S2Arm/commit/216c2993ce10a3626446068aac4577db0eac06cb)), large pools wrapped in 16 MB parts ([`b049181c6`](https://github.com/jhaizhou-ops/S2Arm/commit/b049181c6d27aab3f80a462badf83fd48628fba4)), compute work ordered by the game's own barriers ([`c3e4aa460`](https://github.com/jhaizhou-ops/S2Arm/commit/c3e4aa460b263eb7cb3c53d7cbc04372fa0d25d6)).

**Shader translator, in ours:**

| Fix | S2Arm's change |
|---|---|
| Multiplying zero by infinity gives zero where the game asks for it | [`49624008d`](https://github.com/jhaizhou-ops/S2Arm/commit/49624008d09030bc2749485e0eab088eea030b07) |
| Very small numbers are set to zero before a comparison | [`b66bcbb5c`](https://github.com/jhaizhou-ops/S2Arm/commit/b66bcbb5cbd66ee265e67f4df3b05689fee20157) |
| A branch is kept when its target joins conflicting values | [`6b3bf95ff`](https://github.com/jhaizhou-ops/S2Arm/commit/6b3bf95ff299eb79d33e8ae3d39861886ee85ee4) |
| The depth output is read from the right register; particles were hidden | [`dfe4c22a0`](https://github.com/jhaizhou-ops/S2Arm/commit/dfe4c22a03c62cbb6feab74740d4959ac5a1c020) |
| Compare-and-swap on older shaders, and negative offsets on 40-bit addresses | [`6737af5d0`](https://github.com/jhaizhou-ops/S2Arm/commit/6737af5d0ce0edb4e45db4270198bc5b5876c2b8) |
| Predicate permutation (PRMT) | [`a957de5ce`](https://github.com/jhaizhou-ops/S2Arm/commit/a957de5cee8318036f4edc45a76110ff5cde0d41) |
| Atomic add on two half-size numbers | [`f357bbbb9`](https://github.com/jhaizhou-ops/S2Arm/commit/f357bbbb9ef655558ed863328fb4d2e78144629b) |
| Minimum and maximum that handle invalid numbers | [`c79dd4913`](https://github.com/jhaizhou-ops/S2Arm/commit/c79dd49135028b4e771a2f3754cd28c28330d7f9); ours in `dmsh_rewrite.py:11` |
| Native adding of decimal numbers in shared memory. They say one pass fell from 3.45 to 2.25 ms | [`88a2461ec`](https://github.com/jhaizhou-ops/S2Arm/commit/88a2461ec6d896aa6860757fe07d4f28337e577c), [`3a82dd8b3`](https://github.com/jhaizhou-ops/S2Arm/commit/3a82dd8b333d017804131e1b0dc78caea5f4407e); ours in `dmsh_rewrite.py:151` |

**Suspected, then ruled out:** group votes moved to the wrong place ([`33c379cf1`](https://github.com/jhaizhou-ops/S2Arm/commit/33c379cf126da5a490d0800de119645a90be1af6)). Our translator moves only approved instructions (`AstOptimizer.cs:49`).

## Not in ours

Checked, and absent. The large ones are ranked in [s2arm.md](s2arm.md#2-what-to-adopt-ranked).

| What | Change | Note |
|---|---|---|
| Chains of equal comparisons become one switch | [`68ca2b459`](https://github.com/jhaizhou-ops/S2Arm/commit/68ca2b45915f82353b66585adce71a163d1859dc) | One shader's compile had been stopped after 600 s |
| Unrolled outer loops rolled up again | [`90de1bbd6`](https://github.com/jhaizhou-ops/S2Arm/commit/90de1bbd69ca0017a13bb28c581e02e0d7281ea4), [`10cfcc0c0`](https://github.com/jhaizhou-ops/S2Arm/commit/10cfcc0c065da56c7902fc4cc06a418677417e68) | Smaller shaders |
| A Switch 2 shading-rate value that reads as 0 | [`5c9ebef25`](https://github.com/jhaizhou-ops/S2Arm/commit/5c9ebef25bdd90b38d837b7b84a6a07120760d8e) | They return `0x00010100`; belongs with the 64-bit shader fix |
| Compare-and-swap on a compute shader's shared memory | – | Our translator only logs it (`AtomsCas` in [InstEmit.cs](../../dm/third_party/ryujinx/src/Ryujinx.Graphics.Shader/Instructions/InstEmit.cs#L9)). No game known to need it |
| Save states | [`4b7ff3b23`](https://github.com/jhaizhou-ops/S2Arm/commit/4b7ff3b232f44d96e86e11d5f29bc4c9928ad678) | First version, off by default there at the time |
| Textures loaded before a scene change | [`46182dfcd`](https://github.com/jhaizhou-ops/S2Arm/commit/46182dfcd30cecdeecb96abd4f487a0f219687eb) | Off with `DM_TEX_PRE=0` there |
| A second queue on the Mac | [`6c5c653f2`](https://github.com/jhaizhou-ops/S2Arm/commit/6c5c653f273ab51e6d8e76f576e2a2f660e85b4d), [`1fd71648a`](https://github.com/jhaizhou-ops/S2Arm/commit/1fd71648a3bbd2b7946e5dd027526792f113d0f1) | |
| An engine compiled from a recorded run | [`8c860bfc7`](https://github.com/jhaizhou-ops/S2Arm/commit/8c860bfc7024f075e05c36df7ea5a06554904aea), [`b710537b2`](https://github.com/jhaizhou-ops/S2Arm/commit/b710537b2ff8c323eee7f25092cc8bc49fb64e77) | |
| Render scale for every game | [`9ba3d89cd`](https://github.com/jhaizhou-ops/S2Arm/commit/9ba3d89cd0dfc9cc2a60ea68515446552eb38981) | |

## Not compared with ours

S2Arm fixed these in code that shares roots with ours, or in the same job done differently. Nobody has checked whether ours has the fault. Start here when a game shows the symptom.

| Symptom | Cause, they say | Change |
|---|---|---|
| Grass vanishes after 09:30 in-game time in Tears of the Kingdom | The graphics chip wrote a texture, but the game's own memory still held the old bytes, and a second description or the processor read those | [`cad845b3b`](https://github.com/jhaizhou-ops/S2Arm/commit/cad845b3ba5ab2a9bc5c4d6f286c474bc04c374f), [`c8e564f8c`](https://github.com/jhaizhou-ops/S2Arm/commit/c8e564f8cd7b4e4427f39516d0e69b696387699d) |
| Slow submits on the iPhone, caused by the fix above | Every such texture was written back. Now only when something reads it: 5.5–10.7 ms became 0.79–1.60 ms with it off | [`0d9bbeaff`](https://github.com/jhaizhou-ops/S2Arm/commit/0d9bbeaff07221c5caac32b3f7d8131c61a438c2) |
| Shared textures turn black after memory is freed | The chip's version was not saved first | [`0af9c33e2`](https://github.com/jhaizhou-ops/S2Arm/commit/0af9c33e2ec8a4ac3e0e9b51653c00b45983b41f) |
| A shared texture is dropped while in use | It was missing from the list of live ones | [`d304d7990`](https://github.com/jhaizhou-ops/S2Arm/commit/d304d79900a109c689db70a12aae1503f584bc1f) |
| A crash when a game takes two pictures in a row | The picture was still on screen; the wait gave up after 33 ms. Now 500 ms, or another free picture | [`c6cbdf2f3`](https://github.com/jhaizhou-ops/S2Arm/commit/c6cbdf2f3f84c801b151d3cd1f1726a344fa66d5), [`d9fe61872`](https://github.com/jhaizhou-ops/S2Arm/commit/d9fe61872c5265dd6e3ba5f147c85fe0ad379533) |
| Garbage vertices or black plants with mesh shaders | Vertex and primitive attributes were read back interleaved, not in two blocks | [`7f15b18cb`](https://github.com/jhaizhou-ops/S2Arm/commit/7f15b18cbed70d160008e8eb37ff95c54f3e8e4e) |
| Isolated dark dots on surfaces | A depth value differs by one step between passes on Apple chips. A nudge of 1 unit, only where the shader compares its own depth | [`f185e3f25`](https://github.com/jhaizhou-ops/S2Arm/commit/f185e3f253b9a2fb04db9769bdbeeef402af6716), narrowed by [`1a7becee8`](https://github.com/jhaizhou-ops/S2Arm/commit/1a7becee8422050262f4dd1d9272471f945d163f) |
| A crash long after a sync object was freed | The host still wrote "done" into memory the game had reused | [`261ad2a96`](https://github.com/jhaizhou-ops/S2Arm/commit/261ad2a96068df2ef22db2c47e337d56ebb2c3c5) |
| A crash on a counter report | The address belongs to no memory pool; the report is now dropped and logged | [`068534f9b`](https://github.com/jhaizhou-ops/S2Arm/commit/068534f9bbfb3e7905427392011cd19008929e38) |
| Wrong values when the processor reads a texture handle | It did not wait for the chip's earlier write | [`2dc955e4e`](https://github.com/jhaizhou-ops/S2Arm/commit/2dc955e4e451a88cbc1d590d76fad25fcb309154) |
| A crash when a window is created | A device pointer was read from memory that was never set | [`8f079c9d3`](https://github.com/jhaizhou-ops/S2Arm/commit/8f079c9d3fc5dd7a8586e339d7cfa8caeefe02b9) |
| Upgrading the same texture over and over | What a texture turned out to need was forgotten when it was remade | [`66eb6fbf7`](https://github.com/jhaizhou-ops/S2Arm/commit/66eb6fbf74d6593b16d50db2679149a817569cfb) |

Not relevant to Apple devices: wide shader groups of 64 ([`1ab29309f`](https://github.com/jhaizhou-ops/S2Arm/commit/1ab29309f2cee20262b02f4bfc827e438ad9b616)) and waiting between queues in the Vulkan replay ([`e65f92558`](https://github.com/jhaizhou-ops/S2Arm/commit/e65f9255877accf47c4a4b3abb92a6f5b38dd982)).

## Speed ideas

Only the ones without a section in [s2arm.md](s2arm.md#3-the-top-15-in-detail). Not compared with ours in detail.

| Idea | Change | What they say |
|---|---|---|
| Find shared textures through an index | [`2ee0918da`](https://github.com/jhaizhou-ops/S2Arm/commit/2ee0918dab60b50ca649b5759ccad481bd4815f8) | A new scene searched whole tables for every texture |
| Faster fingerprints, page comparison and unpacking of textures | [`c367d634b`](https://github.com/jhaizhou-ops/S2Arm/commit/c367d634bc3ee98b177d183c52ad1f23bb57ba9d) | – |
| Protect memory pages ahead of use once a pool has gone quiet | [`37e428c0e`](https://github.com/jhaizhou-ops/S2Arm/commit/37e428c0e6cb33d735fcf5b6c6d1597a5f1b25a9) | – |
| Keep protection on fixed blocks | [`bcc4dc762`](https://github.com/jhaizhou-ops/S2Arm/commit/bcc4dc76296cccd3b2a56ea7ec49e4632eed64e3) | For Linux systems; the Apple path is unchanged |
| Patch only the arguments that moved, reuse unchanged addresses | [`682b5c550`](https://github.com/jhaizhou-ops/S2Arm/commit/682b5c55039c454b3cff906128228fbb804a7b2b) | – |
| No reference counting for things another table already holds | [`beaa459b9`](https://github.com/jhaizhou-ops/S2Arm/commit/beaa459b97c7cb0323f9619321132564682cc9ac), [`7aae568d4`](https://github.com/jhaizhou-ops/S2Arm/commit/7aae568d4f74ecb3703a93522f1889d15d748d7f) | Both follow nxnative |
| A wait before compute work only if it touches the same memory | [`f115f47fc`](https://github.com/jhaizhou-ops/S2Arm/commit/f115f47fc54b892b988a32fbeda4ba86d3ffdac8) | Some games do over a hundred small jobs a frame |
| Keep four copies of the depth and color picture for reuse | [`2c6f42b27`](https://github.com/jhaizhou-ops/S2Arm/commit/2c6f42b27f42a335d3e95968314c8b75240bfe97), [`a6f629e7c`](https://github.com/jhaizhou-ops/S2Arm/commit/a6f629e7c87090fbc18a9a3a927e858ede3ecb0b) | Fewer broken-up passes |
| Prepare textures that were hot last time | [`8dd31c510`](https://github.com/jhaizhou-ops/S2Arm/commit/8dd31c510fa7d2c3c04668a3c8bc8a5ecc2e2b9f) | Removes a black flash in the first frames |
| Free textures by when they were last read | [`ba43eec68`](https://github.com/jhaizhou-ops/S2Arm/commit/ba43eec685e09997eac2200fef55d27115509d8d), [`c67ac64cd`](https://github.com/jhaizhou-ops/S2Arm/commit/c67ac64cd9e33d547f8fb0e489ebafd6053b0383) | iPhone and Mac |
| Give huge sparse textures memory only for the parts used | [`5c783d3c2`](https://github.com/jhaizhou-ops/S2Arm/commit/5c783d3c2b2c577a23292becb238b95ccb955bab) | A Mac fell from 39 to 15.5 GB in one racing game |
| Reuse the best-fitting temporary block, and free idle ones first | [`09edeb5ec`](https://github.com/jhaizhou-ops/S2Arm/commit/09edeb5ec541877523ab900ec12916f5b12804bd) | Before, one iPad grew to 2.6–3.7 GB and stopped |
| Mesh drawing: skip hidden triangles, join runs of draws | [`9ce551ec6`](https://github.com/jhaizhou-ops/S2Arm/commit/9ce551ec6b1e127046be7fc5945b154f4e6e3f71), [`275773709`](https://github.com/jhaizhou-ops/S2Arm/commit/275773709080e21eb00b3de18aa95525f0a6e1ae) | M1 Pro: 32.7 to 31.1 ms; frames over 33 ms 49.6% to 37.3% |
| Mesh shaders run by the host on M1 and M2 | [`ef791fb7a`](https://github.com/jhaizhou-ops/S2Arm/commit/ef791fb7a2da978085c4476831bce25b78f4cb75) | Apple's own emulation hung there in Ocarina of Time |
| Mesh drawing waits only for results it reads | [`c9aea546d`](https://github.com/jhaizhou-ops/S2Arm/commit/c9aea546d5dd41766fbd243148ba20a56f16ff29) | Mac only; ours decides per draw as well |
| Unpack one texture format on the graphics chip | [`2f97c29d2`](https://github.com/jhaizhou-ops/S2Arm/commit/2f97c29d2f02d4505d0404fcd20633b564e6ec98) | For chips older than ours |
| No idle wake-ups of the audio worker every 5 ms | [`b54c89986`](https://github.com/jhaizhou-ops/S2Arm/commit/b54c89986a2a048203f754d88d2ab3f31b9600e1) | Their system layer |
| Game memory in a file only when it exceeds a budget | [`e10adcd52`](https://github.com/jhaizhou-ops/S2Arm/commit/e10adcd52f72f56217e36201a8db659a56b351c5) | An 8 GB phone had been writing 2–3.5 GB to flash every 10 s |

## How their first start got there

The steps behind ["play now"](s2arm.md#32-play-now-wait-only-for-the-opening), with their numbers. They changed course several times, so the order matters.

1. Without any wait the first minutes were bad: a hot phone, and single frames of 26–36 s.
2. A first install waits at most 12 s (`DM_PSO_PREPARE_MAX_MS`, [`5dee83724`](https://github.com/jhaizhou-ops/S2Arm/commit/5dee83724945c2bdfba2366ebe0b8ebddf3373fc)). Before that, a downloaded list of 90,000 entries took 12–13 minutes.
3. Later starts do not wait for the whole list ([`58503d6c9`](https://github.com/jhaizhou-ops/S2Arm/commit/58503d6c96cc39ade83af35a3c6d029ca52415f7)).
4. Each pipeline is marked with the first frame that used it, over the first 1,800 frames. The start waits only for those marked up to frame 300 (`DM_PSO_MARK_FRAMES`): 4.4 s became 52 ms on the second start ([`33a4f5f41`](https://github.com/jhaizhou-ops/S2Arm/commit/33a4f5f4162440ca3f3566a9b3567a75bc05fa09)).
5. A list without marks is not waited for ([`a611e5875`](https://github.com/jhaizhou-ops/S2Arm/commit/a611e5875825262f71180a4cee135266b5fe1ada)).
6. A pipeline met for the first time holds up only its own draw, for 10 s at most ([`e213e8beb`](https://github.com/jhaizhou-ops/S2Arm/commit/e213e8bebf88f6dd50f56dacc6e3cb987de06eb8)). Nothing is skipped any more, so a new area can pause once.
7. The rest runs in the background: the simple versions first, then the exact ones ([`fe0e6f9b0`](https://github.com/jhaizhou-ops/S2Arm/commit/fe0e6f9b0733d4145cc09beac06f95559d32350b)), with one low-priority worker ([`a996eb982`](https://github.com/jhaizhou-ops/S2Arm/commit/a996eb982a60474cdeca8eecfe7f841ea09f25bb)). Low priority alone made it about four times slower at the same power (179.7 against 45.6 s).
8. The archive is not written on macOS 15.0–15.3, where Apple's code crashes ([`890921a96`](https://github.com/jhaizhou-ops/S2Arm/commit/890921a96675ee624971044dda21cb14be6793d8)), and a pipeline whose group is being written is used directly ([`fc110d45b`](https://github.com/jhaizhou-ops/S2Arm/commit/fc110d45bea7b914b3a3b2d4cabbb0e5a7f5b726)).

**Ours:** the wait is in `nvn_mtl.m`, `warm_prepare` (lines 24470–24630). Its settings: `DM_PSO_PREPARE`, `DM_PSO_PREPARE_THREADS`, `DM_PSO_WARM_MAX` ("Startup shader limit" in the launcher), `DM_PSO_PREBUILD`, and `DM_PSO_GPUS` or `--gpu` when packing.

## Features

| Feature | Change | In ours? |
|---|---|---|
| Generated frames, on by default for 30 fps games | [`79683fbef`](https://github.com/jhaizhou-ops/S2Arm/commit/79683fbef8a3ac7c9d4daede4a84b8a8df692996), [`c2d1f005f`](https://github.com/jhaizhou-ops/S2Arm/commit/c2d1f005f4f9fb71a2b23740be2aec099d38d207) | Yes, off by default (`DM_FRAMEGEN`) |
| Sharper upscaling: FSR 1, or Apple's MetalFX | [`7d43df262`](https://github.com/jhaizhou-ops/S2Arm/commit/7d43df26212c838f87a321a6d831d60b5ce4e298), [`d6b15945b`](https://github.com/jhaizhou-ops/S2Arm/commit/d6b15945b4de8e084d6d21a027c58df8bebd4f1a) | MetalFX yes (`DM_UPSCALER`), FSR 1 no (searched) |
| HDR, also computed for games without it | [`8a4b18206`](https://github.com/jhaizhou-ops/S2Arm/commit/8a4b1820694998e4851e6caf5bcab57864a86ef3), [`8c64f15c1`](https://github.com/jhaizhou-ops/S2Arm/commit/8c64f15c1928bfec95312f95a6a5a15ce44e6192), [`ad596835a`](https://github.com/jhaizhou-ops/S2Arm/commit/ad596835acb1220a5e8b706c90389aa7481020e1) | Yes, both (`DM_HDR`) |
| 60 to 30 fps only after 30 s below 55 fps with over 5% slow frames; back after 2 min of a chip under 35% busy, 5 min at the earliest | [`e5b7cff2d`](https://github.com/jhaizhou-ops/S2Arm/commit/e5b7cff2d7c26a6934d5e2e0cd9fcfe4f02e5ca5) | Ours drops after 3 late frames and returns when it fits, plus a heat limit |
| Advanced blending modes | [`2ba8bfda6`](https://github.com/jhaizhou-ops/S2Arm/commit/2ba8bfda6bd16a6e5bf1cc88f53e12777bfc345f) | Partly: the simple ones. The others are logged as `advanced blend mode … has no fixed-function equivalent` and drawn with the normal blending |
| Blending done in the shader, then specialized because it cost power | [`e65d5eed0`](https://github.com/jhaizhou-ops/S2Arm/commit/e65d5eed0dd041676378d98fcc0f7b7d3bcbb933), [`15df7192e`](https://github.com/jhaizhou-ops/S2Arm/commit/15df7192eb26987a047f67834b23f2c42a805361) | Not checked |
| Return to the previous save | [`0d5d4a91d`](https://github.com/jhaizhou-ops/S2Arm/commit/0d5d4a91dbe7683ac898848e37bd47fedf17c8dd) | The launcher keeps 10 backups |
| Web pages that a game carries with it are shown | [`2072ab7aa`](https://github.com/jhaizhou-ops/S2Arm/commit/2072ab7aadf312ac50b87fbe83e93942ce5bc83d) | Yes (`hle_web.c`) |
| Mods that replace game files | [`ad0ded98f`](https://github.com/jhaizhou-ops/S2Arm/commit/ad0ded98f02b371395e653802a74d3e7d439570d), [`50403bfa1`](https://github.com/jhaizhou-ops/S2Arm/commit/50403bfa13f79acccbccb4daf187f7eec4216418) | Yes (`DM_ROMFS_OVERLAY`) |
| A frozen picture turns off a community frame-rate patch and remembers it | [`f18e30c80`](https://github.com/jhaizhou-ops/S2Arm/commit/f18e30c800f2fc708b9bba6ecb9be6dc15b6acee) | Not checked |
| The list of affected shaders, kept per platform | [`f762e6db6`](https://github.com/jhaizhou-ops/S2Arm/commit/f762e6db68930394bce90c3dc57b1d834048efe5) | No, see [3.6](s2arm.md#36-list-which-shaders-a-fix-affects) |
| OpenGL shaders whose outputs are matrices, lists or groups | [`30529ff6c`](https://github.com/jhaizhou-ops/S2Arm/commit/30529ff6c309f4d4968cebee92217e59172af72e) | Not checked |
| Real-time threads (`DM_RT_SUBMIT`): added, removed for heat, added again | [`1900205fd`](https://github.com/jhaizhou-ops/S2Arm/commit/1900205fd3891a4e0f9aeb72ee27548e410968c0), [`2ce6eb809`](https://github.com/jhaizhou-ops/S2Arm/commit/2ce6eb8096db00b902cae4b2af2d2a0817302d89), [`3bacbf201`](https://github.com/jhaizhou-ops/S2Arm/commit/3bacbf20191f5620659f845d547115dcf300cfca), [`a8696f33d`](https://github.com/jhaizhou-ops/S2Arm/commit/a8696f33d290512616575e93776289fb336018bc) | Yes (`DM_RT_FRAME`) |

Already ours as well: ten save backups, iCloud saves, local network play, Switch 2 controllers, cheats, several users, amiibo files.

On the real-time threads: with a hot phone they measured 35–39 and 30–34 fps with them, 42–47 without. The later test that brought them back started from a cold phone.

## Numbers behind the comparison

- **Dropped picture copies:** 94 in player reports from 19 games. 72 reached past the edge, 48 scaled 16-bit depth, 32 went between depth formats, 4 from flat into 3D. One report can count twice.
- **Broken draw sizes:** a Mac froze for 45 s in 9 of 9 runs before the limit, and in none of 2 after.
- **Waiting on a fence that was never set:** 23 crashes on 3 devices in one engine. Ours answers "already done" because another game stops on "failed".
- **64-bit shader math:** 0 of 8,881 shaders changed in the one game they scanned.
- **Their system services** are Ryubing `475615f0` plus 788 patches. Their graphics layer needs about 11 required and 22 optional functions from the layer below. That is what a transplant would have to supply.

How far the smaller graphics files have drifted, in lines. The large ones are [on the main page](s2arm.md#how-far-the-two-have-drifted):

| File | At the start | Ours | S2Arm |
|---|---|---|---|
| `nvn_rec.h` | 304 | 696 | 531 |
| `nvn_obj.h` | 219 | 443 | 500 |
| `nvn_tex.c` | 173 | 305 | 287 |
| `nvn_refl.m` | 160 | 325 | 270 |
| `nvn_fstep.h` | 118 | 442 | 139 |

Of the 8,493 original lines of `nvn_mtl.m`, both sides changed 1,634, only ours 2,976, only S2Arm 757, and 3,126 are untouched. In `hle_nvn.c`, of 93 original functions ours changed 67, theirs 72, and both 57.

## Fixes in their system layer

**Titles only**, picked from about 800. Their layer works differently, so most cannot apply directly, but the faults could exist in ours too.

- **Rewriting the game's code:** data inside code is left alone ([`35f36a6eb`](https://github.com/jhaizhou-ops/S2Arm/commit/35f36a6eb316f8c3b95caeb180f3bba7ebfb1101)); one more way to read the thread register ([`af277b5ba`](https://github.com/jhaizhou-ops/S2Arm/commit/af277b5ba61016f383c93c456f64b65b3e1c4ed4)); jump tables with another instruction in between ([`2c2b9c9bc`](https://github.com/jhaizhou-ops/S2Arm/commit/2c2b9c9bca42a91c87718147bd779cbc9bd6c383)) or a copied base ([`d7adc1f04`](https://github.com/jhaizhou-ops/S2Arm/commit/d7adc1f048905b1eb58a7fe2adc723f2fa30d284)); the area below the stack in small functions is protected ([`b2b0efcb4`](https://github.com/jhaizhou-ops/S2Arm/commit/b2b0efcb4c0b154463e5317d79b9771958b52256)); limits on very large functions ([`e6bd950da`](https://github.com/jhaizhou-ops/S2Arm/commit/e6bd950da0713ea23c3fe600fbedac0f38adfb12)); 4 KB of spare room for frame-rate patches ([`b2a73e0c2`](https://github.com/jhaizhou-ops/S2Arm/commit/b2a73e0c22514ada3e2a7f29d2fe3f0098e5b6a0)).
- **Loading modules:** late links no longer write to a protected area ([`5d4adb9d1`](https://github.com/jhaizhou-ops/S2Arm/commit/5d4adb9d1232d199588939bc5e9018dd2a749092)); weak symbols a module defines later ([`c5e034081`](https://github.com/jhaizhou-ops/S2Arm/commit/c5e034081cd1e5b05a8ec8c841722a60fd155ba0)); Switch 2 module lists, and broken modules skipped ([`f47189a6f`](https://github.com/jhaizhou-ops/S2Arm/commit/f47189a6fd8326c3dc055e54894bf9f7f38af04f)).
- **Kernel answers:** a wait checks its handles only at the start, so closing one still wakes it ([`25b43b125`](https://github.com/jhaizhou-ops/S2Arm/commit/25b43b1253163c01335d7a9447cf3cd5ce339ef3)); a failed heap request returns address 0 ([`da86d202a`](https://github.com/jhaizhou-ops/S2Arm/commit/da86d202a1497c84ce0ed97fffe7898b76f63612)); a fault is retried when another thread has just opened the page ([`1ec4686eb`](https://github.com/jhaizhou-ops/S2Arm/commit/1ec4686ebed53b9774e01fc4fa8531fb1b5e521a)); misaligned stacks are aligned before small functions run ([`fc6917095`](https://github.com/jhaizhou-ops/S2Arm/commit/fc6917095523e293958e9459875a8b9d78200341)); an exclusive write with an empty second register ([`94c1be098`](https://github.com/jhaizhou-ops/S2Arm/commit/94c1be098d7764ed1bbb320f3db5e1f0e577f5b2)); one thread per Switch core at a time ([`bebfd8cb9`](https://github.com/jhaizhou-ops/S2Arm/commit/bebfd8cb91320425a9b1fbdd49cbfee23c8a58dd), [`28e8d34d3`](https://github.com/jhaizhou-ops/S2Arm/commit/28e8d34d3ee4a327740d087a96091005beff4e04)).
- **Memory:** pages given back are cleared when next used, not at once ([`c9e81d3cc`](https://github.com/jhaizhou-ops/S2Arm/commit/c9e81d3cc235ba94c87b5d40c585015a38d06f31), [`3e2272488`](https://github.com/jhaizhou-ops/S2Arm/commit/3e2272488d6cc31e3f37ebea7b808a6b1c9dbccb)); fixed address areas of old games ([`16c89a8db`](https://github.com/jhaizhou-ops/S2Arm/commit/16c89a8db25fdaf55588bc6d8fea3a5ae7c12a06)); an address window sized to the game on iPads with little memory ([`20ac31391`](https://github.com/jhaizhou-ops/S2Arm/commit/20ac3139103523568d2dcb0eb8b8583dd415c20e)).
- **Sound and microphone:** a frozen game no longer blocks Apple's audio thread ([`9fbf4b6f9`](https://github.com/jhaizhou-ops/S2Arm/commit/9fbf4b6f9c219a0d84d4e8ef66149c0d30ed8c1e)); audio priority by power source on the Mac ([`3611da0bb`](https://github.com/jhaizhou-ops/S2Arm/commit/3611da0bb8a135226ba8e5f0901ae5f4ffd11761)); the Switch 2 microphone no longer crashes ([`58501091d`](https://github.com/jhaizhou-ops/S2Arm/commit/58501091d809493a564e563c8d0254509ba0989e)).
- **Controllers:** no jump from 0 to 15% at the edge of the stick's dead zone ([`d08b905f0`](https://github.com/jhaizhou-ops/S2Arm/commit/d08b905f086d9c54ddfff49a59f455288e6918f4)); players keep their place after a disconnect ([`55ff74a85`](https://github.com/jhaizhou-ops/S2Arm/commit/55ff74a85c618245ffd667559431799fb8f0eec8)); Switch 2 controllers reconnect ([`280021cdf`](https://github.com/jhaizhou-ops/S2Arm/commit/280021cdf85124d984ef87e2630eb95143b3bd3c), [`646827c1a`](https://github.com/jhaizhou-ops/S2Arm/commit/646827c1a78e7e9d6e9cfcee738964562b361d84), [`6e9432165`](https://github.com/jhaizhou-ops/S2Arm/commit/6e9432165b8f12d7892b3c434a957d5d42436e79)).
- **Faults in the games themselves** are fixed from a table, one entry per game version ([`11e3c7b42`](https://github.com/jhaizhou-ops/S2Arm/commit/11e3c7b427f2815787bdbed83fa65903fc5a61dd), with [`5c914a5d2`](https://github.com/jhaizhou-ops/S2Arm/commit/5c914a5d217141980a100426b14f65af6b8c121d), [`01e2aabe8`](https://github.com/jhaizhou-ops/S2Arm/commit/01e2aabe81a2caadf2a003d8048b3e3ae25e7ff0) and [`658a66e4e`](https://github.com/jhaizhou-ops/S2Arm/commit/658a66e4ee72a3cdbfd30e0143f7a8406df4a67d)).

## From the release notes

Read: v0.8.6, 0.8.5, 0.8.4, 0.8.3, 0.8.2, 0.8.0 and part of 0.7.3. Apple-related points that are not above:

- Packing on the iPhone itself, which can be left and resumed, with about a third of the earlier peak memory for large games.
- New things on screen are no longer skipped, at the price of a possible pause the first time in a new area.
- Generated frames could stay off for the rest of a session after a pause.
- A Mac crash at the start of games whose mesh pipeline has no pixel shader.
- Black bars and streaks on 16:10 and 4:3 screens.
- Packs lacking the compute pipelines for the phone's iOS version fill them in after the first frame.
- No 24 GB memory stop in the Mac app any more.
- The older iPhone chip A13 was tested and cannot run their direct graphics; A14 is the minimum.
- Several games pushed to the phone at once with one's own signing profile.

## Names of our settings

For finding our counterpart quickly: `DM_ALIAS_SIZE` (address area), `DM_FPS_TARGET=40`, `DM_FRAMEGEN`, `DM_THERMAL_CAP`, `DM_NVN_MEM_PRESSURE`, `DM_PSO_HYBRID` (stand-in pipelines), `DM_RENDER_SCALE`, `DM_RT_FRAME`, `DM_MIC` and `DM_MIC_GAIN`, `DM_AMIIBO`, `DM_ROMFS_OVERLAY`. All are described in [env_switches.tsv](../env_switches.tsv).

**Upstream changes noted as worth having** when the comparison was made: [`8101b831a`](https://github.com/seedds/nxnative/commit/8101b831a5112e928569af6d6a2e630344aa11cb), [`6beedfd91`](https://github.com/seedds/nxnative/commit/6beedfd914d294e935904ff1cf6b96b40ee1c495), [`7a3bbac1b`](https://github.com/seedds/nxnative/commit/7a3bbac1b407fef3fb421cf8d3999d5013982d18), [`d03213d2c`](https://github.com/seedds/nxnative/commit/d03213d2c5c5691a7f2bb4f21aba908f73fdb884), [`3c5ae357b`](https://github.com/seedds/nxnative/commit/3c5ae357b8ec2d1ed822114ba7b1da5556b42479), [`ea18e49cd`](https://github.com/seedds/nxnative/commit/ea18e49cd1d3783d87ef84508808c152b834f52d), [`e3e0bac65`](https://github.com/seedds/nxnative/commit/e3e0bac65305869b424360d564511badafc11036), [`eeb4d2e2d`](https://github.com/seedds/nxnative/commit/eeb4d2e2d5061401ec06951b5b29f3e81cee6ca5), [`c29bd1516`](https://github.com/seedds/nxnative/commit/c29bd1516c9f859f9258a91b7307abc8f0bec0ed), [`6661f7ffc`](https://github.com/seedds/nxnative/commit/6661f7ffccc276671908a5e4e3d7de981f8c2859), [`0348781c1`](https://github.com/seedds/nxnative/commit/0348781c10ee326b6183ba96558eafa1f17a357f), [`6961968f2`](https://github.com/seedds/nxnative/commit/6961968f259c3f6727903520d20716b5b25007a0). All are in our `custom` branch since the update of 2026-12-29.

## Coverage, and what was never read

What was sorted, read by title and read in code is listed in [s2arm.md](s2arm.md#6-coverage). On top of that, this page adds the messages of about 40 more changes.

- **Never read:** release notes 0.6.x, 0.7.0–0.7.2, 0.7.4 and 0.8.1, and most of 0.7.3; the last part of the Ryujinx patch titles; about 2,100 packing and launcher titles; anything only for Android or HarmonyOS.
- **To list one area again:** `git log --no-merges --format='%h %ad %s' --date=short -- graphics/nvn` in a copy of S2Arm.
