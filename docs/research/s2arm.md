# S2Arm compared with this fork

A study of what [S2Arm](https://github.com/jhaizhou-ops/S2Arm), another engine that started from nxnative's graphics code, has built since, and what this fork could adopt. Every change that was looked at is listed in [s2arm-notes.md](s2arm-notes.md). The other forks are in [forks.md](forks.md).

**Compared on 2026-12-28.** Everything below describes these commits, not later ones:

| Repository | Branch | Commit |
|---|---|---|
| This fork | `custom` | [`00a7dfcfb`](https://github.com/h3ckman/nxnative/commit/00a7dfcfbd2ba2c420a1be230b48fec2e99c55cd) |
| nxnative (upstream) | `main` | [`34d4e7c65`](https://github.com/seedds/nxnative/commit/34d4e7c65c869a200269e273bcca50af6dc508ab) |
| S2Arm | `main` | [`1c286faac`](https://github.com/jhaizhou-ops/S2Arm/commit/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9) |
| NX2Apple (the launcher, our fork) | `custom` | [`8db83fda`](https://github.com/h3ckman/NX2Apple/commit/8db83fda230c3dfc8bf2fb96b3c6f3e581f044f6) |

The code was only read. Nothing was built, run or measured for this page.

**Since then:** the four bugs are fixed on `custom`: [picture copies](../reference/rendering.md#copies-a-blit-cannot-do-drawn), [the depth-settings cache](../reference/rendering.md#depth-stencil-states-keyed-by-what-metal-gets), [one-sample textures](../reference/rendering.md#textures-of-0-and-1-samples-over-the-same-storage) and [64-bit shader math](../reference/shaders.md#64-bit-integer-atomics-in-storage-and-shared-memory). Sections 1 to 3 describe the code before those fixes. Still open: the shading-rate value in [3.7](#37-bug-in-ours-shader-math-that-is-thrown-away).

Contents: [the answer](#1-the-answer), [what to adopt](#2-what-to-adopt-ranked), [the top 15](#3-the-top-15-in-detail), [the hybrid question](#4-should-the-fork-become-a-hybrid), [what not to take](#5-what-not-to-take-and-what-ours-does-better), [coverage](#6-coverage).

How to read the claims:

- **Read** means seen in the code.
- **S2Arm says** means it comes from their commit messages. It has not been measured here.
- **Probably** and **likely** mark conclusions drawn from the two.
- Line numbers in links to our own files are those of the commit above and will drift. Paths starting with `frontend` are in NX2Apple.

## 1. The answer

1. **Do not merge the two engines.** Stay on nxnative and bring over chosen pieces, one at a time.
2. A real merge is not practical: a trial merge of the main graphics file left 86% of its lines inside conflicts.
3. The biggest gain is the **first start of a game**. Our engine can already prepare most of that work on the Mac, but the launcher never asks it to. S2Arm does this as part of packing.
4. Second is S2Arm's **"play now"**: wait only for what the opening needs and finish the rest during play.
5. **Four bugs in our engine** are confirmed in the code, and S2Arm has fixed them: dropped picture copies, an ever-growing cache, 64-bit shader math that is thrown away, and one-sample textures kept as two copies. All four are also in the newest upstream.
6. The best new idea for smoothness is **loading textures before a scene change** instead of during it.
7. **Save states** are the feature we lack most visibly, but S2Arm's version rests on its own system layer. We would have to write our own, over weeks.
8. Several of S2Arm's fixes are already in ours, sometimes in a better form. Section 5 lists them.
9. S2Arm's speed numbers come from its own devices and games. Playing the same three games in both on one iPhone would tell more than any further reading.

## 2. What to adopt, ranked

Effort: **S** = under a day of agent work, **M** = days, **L** = weeks. "Sure" is how sure it is that a player would notice the gain.

| # | What | What a player would notice | Size, and how sure | Effort | Risk | Where | Copy or rewrite | Depends on |
|---|---|---|---|---|---|---|---|---|
| 1 | Prepare the iPhone's graphics code on the Mac while packing | Much shorter first start | Large; sure for Zelda: Breath of the Wild (measured), likely elsewhere | S–M | Low: falls back to today's behavior. Bigger app | Launcher | Neither: our engine has it | The phone's chip name and iOS version |
| 2 | "Play now": wait only for the opening | First start in seconds, not minutes | Large; fairly sure about the wait, unsure about heat | M | Medium: stutter and heat while the rest is prepared | Engine + launcher | Rewrite | Best after 1 |
| 3 | **Bug:** picture copies that are dropped | Black or stale parts of the picture in some games | Large where it happens; sure of the bug, not of which games | S–M | Low | Engine | Rewrite | – |
| 4 | **Bug:** depth-settings cache that keeps growing | Less memory use and fewer small hitches in long sessions | Small to medium; sure of the bug | S | Low | Engine | Rewrite (about 15 lines) | – |
| 5 | Load textures before a scene change | Shorter freezes on entering menus and areas | Medium to large; moderately sure | M | Medium: memory on the phone | Engine | Copy or rewrite | – |
| 6 | List which shaders a fix affects | A shader fix no longer means rebuilding every game | Large for us, invisible in play; sure | M | Medium: a wrong list hides a needed rebuild | Engine + launcher | Rewrite | – |
| 7 | **Bug:** 64-bit shader math thrown away, plus one Switch 2 value | Fixes a black screen or washed-out scene in a few games | Large but rare; sure of the bug | S to write, then every game's shaders rebuild | Low | Engine | Rewrite | Best after 6 |
| 8 | **Bug:** one-sample textures kept as two copies | Fixes a black 3D scene in at least one game | Rare; sure of the code, not of how many games | S | Low | Engine | Rewrite (one line) | – |
| 9 | Limit broken draw requests on the graphics chip | A freeze of 45 s or an app kill becomes a small glitch | Rare; moderately sure | M | Low to medium | Engine | Rewrite | – |
| 10 | Pause generated frames when the chip is full | Frame generation no longer slows the game down | Medium for heavy 30 fps games; fairly sure | S | Low | Engine | Copy or rewrite | – |
| 11 | Second graphics queue on the Mac | Higher frame rate on the Mac in some big games | Up to 30% less graphics time, S2Arm says; unsure | M–L | Medium to high: ordering bugs | Engine | Rewrite | – |
| 12 | Safer saving of prepared graphics code | Avoids a possible crash | Unproven in ours | S | Low | Engine | Rewrite | – |
| 13 | Render scale for every game | Sharper picture on the Mac, or less heat on the phone | Medium; unsure | L | High: touches every copy, clear and read-back | Engine + launcher | Copy or rewrite | 3 |
| 14 | Compile the engine using a recorded run | A little less processor time | Small; unsure, no number published | S–M | Low | Engine | Rewrite, record our own run | – |
| 15 | Save states | Save and return at any point | Large as a feature; sure it is wanted, unsure it can be made reliable | L | High | Engine + launcher | Rewrite | – |

**Before any of these:** take the newer upstream first. `main` is 101 commits ahead of the point our fork starts from, and much of it is in the same graphics file.

## 3. The top 15 in detail

### 3.1 Prepare the iPhone's graphics code on the Mac while packing

A *pipeline* is a small program Apple's compiler makes for each combination of shader and settings. A big game needs thousands, and today the iPhone makes them all on the first start.

- **Ours (read):** the engine can make them on the Mac with `--gpu` ([build_ipa_from_nsp.py:4705](../../scripts/build_ipa_from_nsp.py#L4705), described in [development.md: The pipeline archive made offline](../development.md#the-pipeline-archive-made-offline)). The launcher never passes that option: there is no `--gpu` or `DM_PSO_GPUS` setting anywhere in `frontend/Sources`, and its arguments for one app per game are in `frontend/Sources/NXCore/OneGameIPA.swift:35`.
- **Measured by nxnative:** Breath of the Wild on another iPhone took 0.53 s instead of 7–8 minutes for this step. It cost 653 MB (219 MB zipped) and 252 s of work on a Mac ([Breath of the Wild note: Pipelines on a cold start](../../dm/games/01007EF00011E000/README.md#pipelines-on-a-cold-start)).
- **S2Arm:** packing has a stage for it, [stage_direct_cpso.sh:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/pack/stage_direct_cpso.sh#L1), started in [`e653f53ad`](https://github.com/jhaizhou-ops/S2Arm/commit/e653f53ad2cd078f4d7047f062478823a0760521). It works out the phone's chip from its model, with a table in [gpu_models.tsv:113](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/pack/gpu_models.tsv#L113).
- **A result that points the other way:** when S2Arm packed on the phone itself, adding part of this work gained nothing in four runs and cost 409 s, because its recorded list already covered the opening ([`f8ebd7d8d`](https://github.com/jhaizhou-ops/S2Arm/commit/f8ebd7d8d7cad9b81b1069b38e1ba1858bd0b0f2)). The gain is real only for work that would otherwise be waited for. Ours waits for all of it.
- **How to adopt:** the launcher reads the connected iPhone's model and iOS version and passes the matching chip name. nxnative lists the A20 Pro as `g19p`. The iPhone 18 Pro is probably the same chip; the engine's log on the phone names it. The archive must match the phone's major iOS version ([development.md: The pipeline archive made offline](../development.md#the-pipeline-archive-made-offline)).
- **Watch out:** on an iPhone 18 Pro, Mario Kart 8 spent 151 s on its recorded list before this step even began. That list is prepared on the Mac only if a Mac version of the engine for that game exists at packing time ([development.md: The pipeline archive made offline](../development.md#the-pipeline-archive-made-offline)). The launcher has to arrange both parts.
- **More evidence, storage and stability:** [forks.md, section 3.1](forks.md#31-prepare-graphics-code-for-the-connected-iphones-chip), with a small launcher change to start from.
- **Test:** delete the app, install, and time the first start of Mario Kart 8 and Breath of the Wild with and without it. The log prints both waits.

### 3.2 "Play now": wait only for the opening

- **Ours (read):** we wait for the whole list ([nvn_mtl.m:24566](../../dm/gfx/nvn/nvn_mtl.m#L24566)) and then for every known shader pair ([nvn_mtl.m:24730](../../dm/gfx/nvn/nvn_mtl.m#L24730)) before the first picture. The same is true upstream ([nvn_mtl.m:25203](https://github.com/seedds/nxnative/blob/34d4e7c65c869a200269e273bcca50af6dc508ab/dm/gfx/nvn/nvn_mtl.m#L25203)). This is deliberate: preparing during play raised one iPhone from about 13 to 15–18 ms of graphics time per frame ([development.md: Hybrid pipelines](../development.md#hybrid-pipelines)).
- **S2Arm (read):** the wait ends when the player taps "play now" ([nvn_mtl.m:16687](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/gfx/nvn/nvn_mtl.m#L16687)) or after 12 seconds ([loadprog.c:29](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/runtime/src/loadprog.c#L29), [`5dee83724`](https://github.com/jhaizhou-ops/S2Arm/commit/5dee83724945c2bdfba2366ebe0b8ebddf3373fc)). On later starts it waits only for what the first 300 frames used last time ([`33a4f5f41`](https://github.com/jhaizhou-ops/S2Arm/commit/33a4f5f4162440ca3f3566a9b3567a75bc05fa09)). S2Arm says that took one phone from 4.4 s to 52 ms.
- **They went back and forth.** Later commits limit the background work to one low-priority worker ([`a996eb982`](https://github.com/jhaizhou-ops/S2Arm/commit/a996eb982a60474cdeca8eecfe7f841ea09f25bb)) and make a new effect wait only for its own pipeline ([`e213e8beb`](https://github.com/jhaizhou-ops/S2Arm/commit/e213e8bebf88f6dd50f56dacc6e3cb987de06eb8)). That suggests the heat and stutter problem is real for them too.
- **How to adopt:** keep our full wait as the default. Record which pipelines the first 300 frames use and prepare those first. Then offer a "Play now" button on the progress screen. The player chooses, so there is no hidden switch.
- **Test:** on an iPhone, start the same game cold both ways. Compare the wait, frames over 50 ms in the first five minutes, and the frame rate after ten minutes, when the phone is warm.

### 3.3 Bug in ours: picture copies that are dropped

Games copy one image into another all the time, often changing size or format.

- **Ours (read):** the drawing path refuses several kinds of copy, and then the target keeps its old content. It refuses copies that reach past the target's edge, whole-number formats and multisample sources ([nvn_mtl.m:38029](../../dm/gfx/nvn/nvn_mtl.m#L38029); upstream [nvn_mtl.m:39323](https://github.com/seedds/nxnative/blob/34d4e7c65c869a200269e273bcca50af6dc508ab/dm/gfx/nvn/nvn_mtl.m#L39323)). Copies into a 3D texture that change size or format are not drawn either. The log says `copy case not implemented` ([nvn_mtl.m:39336](../../dm/gfx/nvn/nvn_mtl.m#L39336); upstream [nvn_mtl.m:40631](https://github.com/seedds/nxnative/blob/34d4e7c65c869a200269e273bcca50af6dc508ab/dm/gfx/nvn/nvn_mtl.m#L40631)).
- **S2Arm says** 94 such copies appeared in player reports from 19 games, 72 of them past the edge ([`3f2e122b0`](https://github.com/jhaizhou-ops/S2Arm/commit/3f2e122b0cd5df96c6782f65432f7bd891712da6)). A later fix covers multisample sources, where one game was fully black with sound ([`6348ce427`](https://github.com/jhaizhou-ops/S2Arm/commit/6348ce427b9131876b5a090a7b6452c638c4f1da)).
- **Already fine in ours:** scaling between equal depth formats, and equal-size copies between the two 32-bit depth formats. So we need only part of their fix.
- **How to adopt:** cut the drawn area to the target and keep the source position unchanged; read whole numbers without smoothing; average multisample sources; draw into the chosen slice of a 3D texture.
- **Test:** first a failing unit test for each case that reads back the pixels. Then search saved game logs for `copy case not implemented`: any hit is a game this fixes.

### 3.4 Bug in ours: a cache that keeps growing

- **Ours (read):** the cache of depth settings is looked up by every stored bit, including settings that are switched off ([nvn_mtl.m:25530](../../dm/gfx/nvn/nvn_mtl.m#L25530); upstream [nvn_mtl.m:26168](https://github.com/seedds/nxnative/blob/34d4e7c65c869a200269e273bcca50af6dc508ab/dm/gfx/nvn/nvn_mtl.m#L26168)). Settings that behave the same therefore get separate entries, and nothing removes them.
- **S2Arm says** one player's device went from 128 to 151,430 entries in 96 minutes of Breath of the Wild. After the fix, a 400-second Mac run of another game dropped from 25,710 to 9 ([`898fcbf95`](https://github.com/jhaizhou-ops/S2Arm/commit/898fcbf95a1f5f5f8a97b65dd80e296438f4c4b6), [nvn_obj.h:331](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/gfx/nvn/nvn_obj.h#L331)). Their code came from ours, so ours probably grows too, but nobody has counted it.
- **How to adopt:** keep only the settings that are on, clear the rest, and build the entry from that cleaned key.
- **Test:** a unit test where two settings differ only in a switched-off part must return the same object. Then print the entry count in a long session.

### 3.5 Load textures before a scene change

- **S2Arm (read):** it remembers which textures a scene change needed last time. On the next run it loads them during quiet frames, at most 3 ms and 32 MB per frame ([nvn_mtl.m:5893](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/gfx/nvn/nvn_mtl.m#L5893), [`46182dfcd`](https://github.com/jhaizhou-ops/S2Arm/commit/46182dfcd30cecdeecb96abd4f487a0f219687eb)).
- **S2Arm says** the longest frame on a Mac fell from 630 ms to 251–272 ms, and time in frames over 50 ms fell by more than half. The game was a sports title that loads about 900 MB on opening a menu.
- **Ours (read):** nothing like it on either branch.
- **In the way:** memory on the phone, and our texture sharing has moved far from theirs. The idea carries over more easily than the code.
- **Test:** same save and same route, twice. The first run records. Compare the longest frame and peak memory on the second.

### 3.6 List which shaders a fix affects

- **Ours (read):** all shader tools share one version number, and the engine loads only libraries of that version (project rules in [AGENTS.md](../../AGENTS.md)). Any change means a rebuild for every game. Unchanged Metal code is reused from a cache ([development.md: Build by hand (Mac)](../development.md#build-by-hand-mac)), but each game must still be processed, packed and sent to the phone again.
- **S2Arm (read):** a fix to the translator does not change the library version. A list names the shaders whose result changed ([xlate_affected.tsv:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/translator/xlate_affected.tsv#L1)), and the launcher suggests an update only for games that contain one ([`3a1d85c3a`](https://github.com/jhaizhou-ops/S2Arm/commit/3a1d85c3a0acc880ae70f0ad728b9df426a6016d)). In its first use, 70 of 101,449 shaders across 7 games had changed.
- **How to adopt:** separate "the engine can no longer read this library" from "some shaders got better". Only the first should force a rebuild.
- **In the way:** upstream changes this version often, so our own split must survive every update. It would be best proposed upstream.
- **Test:** make a translator change that affects one known shader, and check that only games containing it are flagged.

### 3.7 Bug in ours: shader math that is thrown away

- **Ours (read):** for 64-bit "add to shared memory" operations, the translator logs `Invalid reduction type` and returns zero (`EmitAtomicOp` in [InstEmitMemory.cs](../../dm/third_party/ryujinx/src/Ryujinx.Graphics.Shader/Instructions/InstEmitMemory.cs); upstream is the same).
- **S2Arm** splits them into two 32-bit steps ([`eeb1e83b7`](https://github.com/jhaizhou-ops/S2Arm/commit/eeb1e83b7cd03763df9750b71d9b55273aed09dd)). It saw this as a black screen after a cutscene in one player's report, but did not reproduce it. The minimum, maximum and exchange forms stay unsupported.
- **Second fix for the same rebuild:** a Switch 2 value for the shading rate reads as 0 in ours, because unknown values fall through to zero ([InstEmitMove.cs:209](../../dm/third_party/ryujinx/src/Ryujinx.Graphics.Shader/Instructions/InstEmitMove.cs#L209)). S2Arm returns "full rate", which fixed a washed-out menu in one game ([`5c9ebef25`](https://github.com/jhaizhou-ops/S2Arm/commit/5c9ebef25bdd90b38d837b7b84a6a07120760d8e)).
- **Rare:** in the one game S2Arm checked, 0 of 8,881 shaders changed. This is a correctness fix, not a speed gain.
- **Test:** unit tests with worked examples, then search the games' shader logs for `Invalid reduction type` before deciding to rebuild.

### 3.8 Bug in ours: one-sample textures kept as two copies

- **Ours (read):** two descriptions of the same memory share one texture only if their sample counts are identical. "0 samples" and "1 sample" mean the same, but count as different ([nvn_mtl.m:7248](../../dm/gfx/nvn/nvn_mtl.m#L7248); upstream [nvn_mtl.m:7413](https://github.com/seedds/nxnative/blob/34d4e7c65c869a200269e273bcca50af6dc508ab/dm/gfx/nvn/nvn_mtl.m#L7413)). One copy can then be written while the other, never written, is read.
- **S2Arm** treats 0 as 1 ([`3ac93743c`](https://github.com/jhaizhou-ops/S2Arm/commit/3ac93743c49983277187e1cc56a01fa80ae42a06)). An outside contributor traced one game's black 3D scene to this. S2Arm had no copy of the game to confirm it.
- **Not checked:** whether another part of our engine rescues this case.
- **Test:** a unit test with both descriptions over one piece of memory must give one texture.

### 3.9 Limit broken draw requests on the graphics chip

- **S2Arm (read):** some games let the graphics chip write its own draw sizes. If those numbers are garbage, the chip never finishes. S2Arm copies them first and caps them ([nvn_mtl.m:22961](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/gfx/nvn/nvn_mtl.m#L22961)). It says one game froze in 9 of 9 runs before and 0 of 2 after ([`d80626823`](https://github.com/jhaizhou-ops/S2Arm/commit/d806268230a4da5d50fb2480c722b922443b07e6)).
- **Ours (read):** we have a similar copying step for one kind of draw ([nvn_mtl.m:34783](../../dm/gfx/nvn/nvn_mtl.m#L34783)), but no cap was found.
- **It hides a symptom:** S2Arm says so itself. By our rules it must log loudly, and the cause must still be found.
- **Test:** a unit test that feeds bad numbers and checks they are capped, plus a timing check that normal games lose nothing.

### 3.10 Pause generated frames when the chip is full

- **Ours (read):** frame generation pauses once frames arrive late ([nvn_mtl.m:43317](../../dm/gfx/nvn/nvn_mtl.m#L43317)). It does not look at how busy the chip is.
- **S2Arm (read):** it stops when the game plus the generated frame need more than 95% of the time available, and resumes below 85% ([nvn_fi_rule.h:18](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/gfx/nvn/nvn_fi_rule.h#L18), [`7bccdbbbe`](https://github.com/jhaizhou-ops/S2Arm/commit/7bccdbbbebe0db3cf66b886f7f398248bdcd5515)). The case was a tablet running at 25–28 fps in slow motion because the generated frames used up the spare time. The fix was not tested on that device.
- **Test:** a heavy 30 fps game with generation on. The real frame rate must stay at 30.

### 3.11 A second graphics queue on the Mac

- **Ours (read):** all of a game's queues run in order on one Metal queue ([hle_nvn.c:5793](../../dm/gfx/nvn/hle_nvn.c#L5793)).
- **S2Arm (read):** on the Mac, queues that only compute go to a second one, so the work can overlap ([nvn_mtl.m:159](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/gfx/nvn/nvn_mtl.m#L159), [`6c5c653f2`](https://github.com/jhaizhou-ops/S2Arm/commit/6c5c653f273ab51e6d8e76f576e2a2f660e85b4d)).
- **S2Arm says** graphics time on a Mac fell from 13.20 to 9.23 ms, better in 10 of 10 switches within one session ([`1fd71648a`](https://github.com/jhaizhou-ops/S2Arm/commit/1fd71648a3bbd2b7946e5dd027526792f113d0f1)). It is off on iPhones.
- **In the way:** the order between queues must be exactly right, and our ordering code differs from theirs. It helps only games that use a separate compute queue.
- **Test:** count first which games have such a queue. Without one, skip it.

### 3.12 Safer saving of prepared graphics code

- **S2Arm** proved that with Apple's older archive interface, a failed save can hand back a broken error object, and reading it crashes the app ([`7b5478369`](https://github.com/jhaizhou-ops/S2Arm/commit/7b5478369a8a313cc154af8ba81888f9344256b7), [`c1616bde4`](https://github.com/jhaizhou-ops/S2Arm/commit/c1616bde40c792005e6c8b04bf9cea889f76cb5c)).
- **Ours (read):** we read that error object too, with the newer interface ([nvn_mtl.m:21966](../../dm/gfx/nvn/nvn_mtl.m#L21966); upstream [nvn_mtl.m:22599](https://github.com/seedds/nxnative/blob/34d4e7c65c869a200269e273bcca50af6dc508ab/dm/gfx/nvn/nvn_mtl.m#L22599)). Whether the newer interface has the same fault is unknown.
- **Test:** make a save fail on purpose on the Mac. If nothing crashes, drop this item.

### 3.13 Render scale for every game

- **Ours (read):** the setting works only in games with a prepared hook ([loader.c:721](../../dm/host/loader.c#L721)).
- **S2Arm (read):** a general layer changes the size of render targets behind the game's back, up to 4× ([nvn_rscale.inc:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/gfx/nvn/nvn_rscale.inc#L1), [`9ba3d89cd`](https://github.com/jhaizhou-ops/S2Arm/commit/9ba3d89cd0dfc9cc2a60ea68515446552eb38981)). At that commit it was untested on the iPhone and had no memory limit at 2×.
- **Why it is low:** every copy, clear and read-back must know about the scale. The gain on the phone is unclear too.
- **Test:** before building it, use the existing setting in a supported game on an iPhone to see whether lower resolution cools the phone at all.

### 3.14 Compile the engine using a recorded run

- **S2Arm (read):** it records which engine code runs most and lets the compiler arrange the program around that ([`8c860bfc7`](https://github.com/jhaizhou-ops/S2Arm/commit/8c860bfc7024f075e05c36df7ea5a06554904aea), [`b710537b2`](https://github.com/jhaizhou-ops/S2Arm/commit/b710537b2ff8c323eee7f25092cc8bc49fb64e77)). The idea came from another MIT project, no-lag-kart. No measured gain is stated.
- **Ours (read):** we do not do this. The only related compiler setting measures test coverage.
- **Test:** processor time per frame on the same replay, with and without. Under 3% is not worth the upkeep.

### 3.15 Save states

- **S2Arm (read):** it freezes the game and stores its memory, threads, system services, sound and graphics, then restores them in a fresh start of the app ([snapshot.c:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/runtime/src/snapshot.c#L1) and [nvn_snap.inc:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/gfx/nvn/nvn_snap.inc#L1), about 2,100 lines; 77 commits touched the first file).
- **Why we cannot copy it:** it depends on where their engine places game memory and threads, and on replaying a log of calls to their system services. Ours answers those calls in a different way.
- **Why it is still listed:** it is the clearest feature we lack, but it is fragile work. S2Arm was still repairing save states in its v0.8.0 release notes and in commits from 2026-12-15.
- **What exists today:** the launcher's iPhone app can already restore an earlier backup of a normal save (`frontend-ios/Sources/ShellUI/GameDetailView.swift:75`). S2Arm has the same kind of step back ([`4e734bab7`](https://github.com/jhaizhou-ops/S2Arm/commit/4e734bab7278d8827e394dfc3bdf09ef5621c2c4)). That covers the safety part, not the "save anywhere" part.
- **Test:** save and restore 20 times in three games, including after an app update.

### Just below the line

- **Fill the iPhone's wide screen.** S2Arm adapts community widescreen patches to the exact screen shape ([`d8c52c5d0`](https://github.com/jhaizhou-ops/S2Arm/commit/d8c52c5d07e159ee45d22c4c50180b23bc1d5394)). It withdrew its own general method as a default ([`d05d45fb4`](https://github.com/jhaizhou-ops/S2Arm/commit/d05d45fb4f36ca23da5e37ba98b9502dc90e6452)). Our engine already accepts such patch files as mods ([exefs_patch.py:1](../../dm/tools/exefs_patch.py#L1)), so a curated list in the launcher could come first. The license of each patch would need checking.
- **Waiting on a fence that was never set.** Ours says "already done", S2Arm says "failed", as the real driver does, to fix a crash in one engine ([`48541f8bb`](https://github.com/jhaizhou-ops/S2Arm/commit/48541f8bbea62c063f2884e0161f84f9aabbf484)). Ours was chosen because another game stops on "failed". This needs a check, not a copy.
- **Late writes after a game frees its memory** ([`261ad2a96`](https://github.com/jhaizhou-ops/S2Arm/commit/261ad2a96068df2ef22db2c47e337d56ebb2c3c5), [`068534f9b`](https://github.com/jhaizhou-ops/S2Arm/commit/068534f9bbfb3e7905427392011cd19008929e38)). Whether ours is exposed is not settled.
- **iPhones on iOS 26.** S2Arm avoids Apple's newer graphics interface (Metal 4) there, after one player's whole screen system crashed three times ([`aa782a482`](https://github.com/jhaizhou-ops/S2Arm/commit/aa782a482d803c994955c8fc7c3cc044331e4cbd)). On iOS 27 it uses Metal 4, as ours does. This matters only for phones still on iOS 26.

## 4. Should the fork become a hybrid?

**Recommendation: no. Stay on nxnative and port chosen pieces (option A).**

### How far the two have drifted

S2Arm's graphics layer started as a copy of nxnative from 2026-10-23 ([`86d9ba123`](https://github.com/seedds/nxnative/commit/86d9ba123967cfe520e556e882dcd4e0ef7ba272)). Our `custom` branch is 4,205 commits past that point. S2Arm has 9,476 non-merge commits since then, over all of its parts.

| File | Lines at the start | Ours now | S2Arm now | Conflicts in a trial merge | Share of the result inside conflicts |
|---|---|---|---|---|---|
| Main graphics file (`nvn_mtl.m`) | 8,493 | 44,808 | 28,837 | 216 | 86% |
| Game-facing graphics calls (`hle_nvn.c`) | 2,324 | 6,830 | 7,571 | 122 | 71% |
| Vulkan (`hle_vk.m`) | 1,553 | 5,002 | 2,722 | 80 | 70% |
| Geometry (`nvn_geometry.inc`) | 159 | 1,788 | 2,171 | 8 | 98% |
| Memory tracking (`nvn_dirty.c`) | 208 | 1,295 | 2,050 | 18 | 77% |

In the main file, both sides rewrote 315 of the 552 original functions. We added 1,999 new ones and S2Arm added 1,239, and only 69 of those share a name. They are two different programs with a common ancestor.

### The options

| | A. Stay, port pieces | B. Move to S2Arm, port our strengths | C. Merge the graphics layers |
|---|---|---|---|
| First useful result | Days | Probably months | Probably months |
| Following nxnative | As now, plus a few patches of ours | Lost: every upstream fix becomes a manual port | Every update conflicts with the merged file |
| Following S2Arm | Read its changes now and then, pick ideas | As now | Every update conflicts as well |
| NX2Apple's 39 patches | Keep working | Need a new launcher link, or a move to S2Arm's launcher | Most need rework |
| What we lose | Save states, for now | See section 5 | Stability, for a long time |
| Main risk | We miss something good | We trade known behavior for unmeasured claims | It never becomes finished |

### Pieces that cannot be mixed

nxnative replaces the console's system libraries with its own answers. S2Arm runs the game's own libraries unchanged and answers one level lower, with system services taken from Ryujinx. These S2Arm parts rest on that lower level and cannot be moved over:

- save states
- the thread scheduler that runs one game thread per console core ([`78b30bff7`](https://github.com/jhaizhou-ops/S2Arm/commit/78b30bff719ee22a0469592c36b9d05fae4b248d))
- its memory layout, including spilling game memory into a file ([`e10adcd52`](https://github.com/jhaizhou-ops/S2Arm/commit/e10adcd52f72f56217e36201a8db659a56b351c5))
- its system services
- its fallback mode for games the fast graphics path cannot draw

What does move: ideas and small rules in the graphics layer, translator fixes, packing steps and launcher features.

### What would change this recommendation

- The same games run clearly faster or cooler on the same iPhone in S2Arm.
- nxnative stops, or changes its license.
- Save states become a must-have.
- NX2Apple's patches can no longer be carried across nxnative updates.

## 5. What not to take, and what ours does better

### Not worth taking

| S2Arm feature | Why not |
|---|---|
| Thread scheduler | S2Arm's own test shows 1.4% more processor time and claims no frame-rate gain ([`78b30bff7`](https://github.com/jhaizhou-ops/S2Arm/commit/78b30bff719ee22a0469592c36b9d05fae4b248d)). Tied to its system layer. |
| Dropping to 30 fps on missed frames, ignoring heat | Ours already holds frames when they are late, and separately limits a hot phone ([hle_nvn.c:3734](../../dm/gfx/nvn/hle_nvn.c#L3734)). Theirs measures 30 seconds at a time ([qladder.c:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/runtime/src/qladder.c#L1)). |
| Turning off real-time threads on the phone | S2Arm removed them ([`2ce6eb809`](https://github.com/jhaizhou-ops/S2Arm/commit/2ce6eb8096db00b902cae4b2af2d2a0817302d89)), then turned them back on ([`a8696f33d`](https://github.com/jhaizhou-ops/S2Arm/commit/a8696f33d290512616575e93776289fb336018bc)). Same as ours now. |
| Writing prepared graphics code while compiling | Works with Apple's older archive format ([`0922f350d`](https://github.com/jhaizhou-ops/S2Arm/commit/0922f350d12398d4a6d1c5e81ec9eee1dd68169c)). Ours uses the newer one, where doing both at once crashed. |
| iOS 18 and A14 support | This engine needs iOS 26 and newer chips by design. It would mean an older graphics path to maintain beside ours. |
| Packing on the iPhone ([`18b8931a6`](https://github.com/jhaizhou-ops/S2Arm/commit/18b8931a693848c3cb21ed52b27562239284387b)) | Large, and the launcher already packs on a Mac. |
| Android, Windows and Linux work | Not for Apple devices. |
| Tiny depth offset for one kind of draw ([`1a7becee8`](https://github.com/jhaizhou-ops/S2Arm/commit/1a7becee8422050262f4dd1d9272471f945d163f)) | Hides rounding differences in a few scenes. Look again if dotted holes appear. |

### Bugs S2Arm fixed that ours does not have

- **3D textures loaded again and again** ([`54409e379`](https://github.com/jhaizhou-ops/S2Arm/commit/54409e37985659608c27355ab0f18ec12837168e)): ours reads each level once ([nvn_mtl.m:8442](../../dm/gfx/nvn/nvn_mtl.m#L8442)).
- **Votes between shader threads moved to the wrong place** ([`33c379cf1`](https://github.com/jhaizhou-ops/S2Arm/commit/33c379cf126da5a490d0800de119645a90be1af6)): our translator only moves operations on an approved list, and these are not on it ([AstOptimizer.cs:49](../../dm/third_party/ryujinx/src/Ryujinx.Graphics.Shader/StructuredIr/AstOptimizer.cs#L49)).
- **Slow search through memory ranges** ([`98b0c7335`](https://github.com/jhaizhou-ops/S2Arm/commit/98b0c7335bdae5b24409ed46a3e0a180099af07c)): ours already has an index and a small cache ([nvn_dirty.c:228](../../dm/gfx/nvn/nvn_dirty.c#L228)).
- **Prepared pipelines that are never released** ([`3f3923e7b`](https://github.com/jhaizhou-ops/S2Arm/commit/3f3923e7b7855732ad5598e8d3973c47fc4a6ef7)): ours already retires them ([nvn_mtl.m:37087](../../dm/gfx/nvn/nvn_mtl.m#L37087)).
- **Slow float adds in shaders** ([`88a2461ec`](https://github.com/jhaizhou-ops/S2Arm/commit/88a2461ec6d896aa6860757fe07d4f28337e577c)): ours already uses the fast form where the result is not read.
- Most of the smaller translator fixes checked are in ours too.

### Where ours is ahead

- **Speed of upstream:** 1,519 commits on `main` since 2026-12-01, many of them for new games.
- **32-bit games, ray tracing, and Switch 2's upscaler run as written.** This comes from an earlier, quicker comparison and was not checked again.
- S2Arm still copies fixes from nxnative and credits them in its [NOTICE:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/NOTICE#L1).

### License

- S2Arm's own code is Apache-2.0. The parts it took from nxnative stay MIT ([NOTICE:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/NOTICE#L1), [LICENSE:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/graphics/nvn/LICENSE#L1)). nxnative is MIT ([LICENSE:1](../../LICENSE#L1)).
- **To copy S2Arm code**, section 4 of its license ([LICENSE:1](https://github.com/jhaizhou-ops/S2Arm/blob/1c286faaccfd04fdc3ffbd6ff4da8a5cc63a6fc9/LICENSE#L1)) asks us to include the Apache license text, keep its copyright notices, carry over the relevant part of `NOTICE`, and mark the files we changed. nxnative is unlikely to want Apache code in an MIT project, so a copied piece would probably stay ours to maintain.
- **To rewrite from the idea** avoids that. It is recommended for items 2, 3, 4, 6, 7, 8, 9, 11, 12, 14 and 15. Items 5, 10 and 13 are where copying could save time.
- The files worth copying from carry no license header of their own, so the rules above apply to them. This is a reading of the license, not legal advice.

## 6. Coverage

| | What | How much |
|---|---|---|
| Triaged | S2Arm non-merge commits since 2026-10-23, sorted by the folders they touch | All 9,476 |
| Subjects read | Metal graphics layer without Android | All 999 |
| | System layer (`runtime`) without Android | About 812 |
| | Translator and Ryujinx-derived code | About 430; the end of the second list was cut off |
| | iOS app, services, Mac app | Almost all of 1,106 |
| | Packing and launchers | About 400 of the larger ones, out of 2,542, up to 2026-12-18 |
| Code read on both sides | Every item in section 2, and the bugs in section 5 | On `custom`, and on `main` for each bug |
| Release notes | v0.8.0, 0.8.2, 0.8.3, 0.8.4, 0.8.5, 0.8.6 and part of 0.7.3 | Beginnings only; older ones not read |
| Skimmed | Architecture notes, audio, controllers, cloud saves, mods, multiplayer | Subjects only |
| Not looked at | Android and Vulkan replay (beyond subjects), Windows and Linux launchers, tests, the Ryujinx patches one by one | – |

How the commits spread over S2Arm's parts (one commit can count in several):

| Part | Commits | Part | Commits |
|---|---|---|---|
| Tests | 6,376 | Documentation | 1,649 |
| Packing | 1,749 | Launchers | 1,348 |
| Android | 1,726 | Metal graphics layer | 1,115 |
| System layer (`runtime`) | 982 | Vulkan replay | 655 |
| Tools | 649 | iOS app | 570 |
| Other graphics | 510 | System services | 415 |
| Ryujinx-derived code (`compat`) | 313 | Shader translator | 211 |

Limits:

- S2Arm's public history starts on 2026-11-08 with one large snapshot ([`3925321b2`](https://github.com/jhaizhou-ops/S2Arm/commit/3925321b27e5ccce4328afd8317b4bc3a8d8ef16)). Changes from its first two weeks cannot be separated.
- Drift was measured on scratch copies with `git merge-file`.
- "Not in ours" means the code was searched by name and by behavior. A differently named version could have been missed.
- Nothing was built, run or timed.
