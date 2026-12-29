# Leads from the other forks: the smaller findings

The notes behind [forks.md](forks.md) and [s2arm.md](s2arm.md), saved on 2026-12-29 so the search need not be repeated. These are **leads, not recommendations**: unless a line says otherwise, only the title or description was read, and ours was not checked for the same thing. The commits compared are those named on the two pages.

Contents: [NX18](#nx18), [the Ocarina fork](#kid-with-sword-remake), [MacNativeGames](#macnativegames), [Senooy](#senooy), [S2Arm's forks](#s2arms-forks), [other forks of nxnative](#other-forks-of-nxnative), [players' reports](#most-discussed-reports-upstream), [launcher forks](#launcher-forks), [seen and set aside](#seen-and-set-aside), [never read](#never-read).

On pages of their own: [NX18's documented findings](nx18-findings.md), [every S2Arm change looked at](s2arm-notes.md), and [all 1,363 forks with commits of their own](forks-list.tsv).

## NX18

[NX18](https://github.com/kencalx/NX18), MIT, branch `x3-preview` at `0fb3f29cf`.

| Lead | What is known |
|---|---|
| Heat in steps | Lowers resolution to 85%, then 70%, then 40 fps, then 30 fps, starting at the first heat level iOS reports. Their notes say it has not run on a phone. Ours has one step: 30 fps when iOS reports "serious" |
| Resolution tied to the graphics chip's load | Meant to avoid the drop of the processor to 1.44 GHz. Not confirmed on a phone |
| Frame deadline, per game | Off in the [first version](https://github.com/kencalx/NX18/commit/a699a9648ef2eb4d128219be759178737774c607), then on by default on iOS ([`1247891d4`](https://github.com/kencalx/NX18/commit/1247891d454f4dccdd03b9ecac36b9d6d3e99930)). See [forks.md](forks.md#33-tell-ios-each-frames-deadline) |
| Compiler trained on recorded play | On a Mac in Ocarina of Time: 79.7 to 74.1 million instructions for the frame-preparing thread, 1.5% less processor time for the whole app, 9–19% in synthetic tests |
| Obstacles to newer compiler settings in ours | Whole-program optimization (`-flto`) broke `hle_bigstack.c` once, and a newer chip setting stopped an M1 iPad in the video decoder. So a personal build only |
| Memory fix for texture buffers | [`7ca38627a`](https://github.com/kencalx/NX18/commit/7ca38627a4d5b90ce1a3ec55042556389d87fc26); they report 76,351 frames on an iPhone without a crash |
| Shader code memory not held in place | [`8d1752568`](https://github.com/kencalx/NX18/commit/8d17525682041b95cb1823b927ec98181352b460) |
| Frame generation for original Switch games | [`bed1c611e`](https://github.com/kencalx/NX18/commit/bed1c611eae88563a05266a92e4019e162538bcb); 60 to 120 as well. Ours goes from 30 to 60 |
| Render scale for every game | [`8275a2b43`](https://github.com/kencalx/NX18/commit/8275a2b43a14a624c01a82d3b031546724a79315). Compare [S2Arm's](s2arm.md#313-render-scale-for-every-game) |
| Faster packing | A Rust helper for the slow scans: [`0503697f1`](https://github.com/kencalx/NX18/commit/0503697f169b38ea563a507bd10c79e52379506a) |
| Threads parked by mistake | [`6a94ee505`](https://github.com/kencalx/NX18/commit/6a94ee505a39054e8cae21b02895e2474b50fdac) repairs its own parking code. Ours does not have that code, so there is nothing to fix |
| Tried without gain | A copy routine using the chip's matrix unit. Showing two pictures in flight stayed an experiment. Freeing render targets early with plenty of memory left caused frames of 40–100 ms |

**What it found while tuning**, 144 entries with numbers, is on [its own page](nx18-findings.md).

**Other features, from its release notes:** settings per game tested on the phone; numbers on screen during play; a detector for frozen games; edge smoothing and sharpening filters; HDR computed for games without it; a frame-rate controller that runs on the chip's neural part; one shared app for all games; installs that can be split and resumed; games played from an external disk; an iPhone version of its builder. Version X2.0.3 accepts the Metal compiler of Xcode 27.3 (32023.928). Its shader decoder was checked against NVIDIA's own tool with 666 million words from 28 games.

**Turned off after its own tests:** two ways of reading game memory ahead (`DM_NVN_PREREAD`, `DM_NVN_RES_TRICKLE_MB`).

**Players' reports there** are few. [Kingdom Come on an iPad mini](https://github.com/kencalx/NX18/issues/4) lists four engine faults with fixes. [Yoshi](https://github.com/kencalx/NX18/issues/3) stops at a shader-table mismatch. [One asks](https://github.com/kencalx/NX18/issues/5) for real HDR in Switch 2 games. Another reports black scenes in Splatoon Raiders on an iPad.

## kid-with-sword-remake

[kid-with-sword-remake](https://github.com/cheemu21/kid-with-sword-remake), MIT, branch `L`, Ocarina of Time only, last change 2026-12-01.

| Lead | What is known |
|---|---|
| Saved drawing data (partly open) | In ours any write by the game still discards **all** saved blocks for the next draws (`args_sync_dirty` in [nvn_mtl.m](../../dm/gfx/nvn/nvn_mtl.m)). How often that happens in play is not measured. Their fix took instructions per draw from 41,500–47,000 to 32,000–34,000 on an iPhone 18 Pro |
| Texture lookups checked per memory range | [`8a25e6646`](https://github.com/cheemu21/kid-with-sword-remake/commit/8a25e66469a6a1a4982702db0f9ec75aa0de9865), 124,000 to 36,000 slow lookups per 5 s. Ours already checks per range (read) |
| Texture filtering capped at 4x (`DM_NVN_ANISO_MAX`) | Less graphics work. Ours has no cap; its `DM_NVN_ANISO` setting can only raise the filtering. No measurement found |
| Skipping the sharpest texture level | [`17ede6aef`](https://github.com/cheemu21/kid-with-sword-remake/commit/17ede6aef90a60fbf0930a07babf3cfb7125d725), on by default on iPhones since [`81ef7b88c`](https://github.com/cheemu21/kid-with-sword-remake/commit/81ef7b88cc637a920b76fdd3e7c135e7bbaacfbc). NX18 has the same idea and dropped 0–1 textures in its test |
| Scanning real amiibo figures with the iPhone | [`0bc79aeeb`](https://github.com/cheemu21/kid-with-sword-remake/commit/0bc79aeeb6fbc6bf845e6c5c7275d1cffe6958db). Ours reads amiibo files only (searched, in the engine and the launcher) |
| Shader files read in place | [`f8a97f979`](https://github.com/cheemu21/kid-with-sword-remake/commit/f8a97f9796814b204f642e71b8e8325b9fdaa029): copies made by iOS had taken 3.2 GB, which left 449 MB to the limit. Now read from the files while 8 GB of addresses are free. Ours has a setting for it (`DM_MSL_LIB_COPY`) |
| Too long a list of pipelines to prepare | 65,517 entries held 2.5 GB and caused frames of 0.4–1.2 s; back to 31,846 |
| Saving memory by free room only | A fixed limit started it too early and gave 23.5 fps |
| New targets cleared by their first pass | 1 instead of 11–27 dropped frames in 300; 7.5 to 0.2 ms of processor time. Ours clears them cheaply too ([forks.md](forks.md#5-already-in-ours)) |
| At most 50 ms of pipeline work per frame | Part of the same series. Together about 85% fewer dropped frames than the version before, they say |
| Still open there | iPadOS moves the work to the slow cores although the iPad is cool |
| The larger address area | The run that reached 7.75 GB crashed; the longer run after the change peaked at 7.50 GB, so their test does not prove the cause. NX18 also reports that 8 GB ran out, at the Master Sword's scene |

## MacNativeGames

[MacNativeGames](https://github.com/ly05010419/MacNativeGames), MIT, one engine per game, Mac first. Upstream borrows from it, so check ours first.

| Lead | Change |
|---|---|
| Players' lists of shaders and pipelines, collected and shipped to everyone | [`d12ba74fa`](https://github.com/ly05010419/MacNativeGames/commit/d12ba74fa86178d7680846731262aeb7dcec973c): 518 shader variants and 7,053 pipelines. Ours can upload such lists (`DM_PREWARM_UPLOAD_URL`) |
| Shaders loaded when the game sets them, not in the frame that draws them | [`8fab0f624`](https://github.com/ly05010419/MacNativeGames/commit/8fab0f62410cdb2ead8a4b73fcc7fc259518d99d) |
| Changed shaders compiled before the title screen | [`18749838a`](https://github.com/ly05010419/MacNativeGames/commit/18749838a0008a56a419e9e8def39bdb157b9b8e) |
| No Game Mode in Ocarina of Time on the Mac: it slowed the graphics chip | [`8c525532a`](https://github.com/ly05010419/MacNativeGames/commit/8c525532aaba716cc467386088330f6c183bb93f) |
| Generated frames shown in even pairs, 40+40 on a 120 Hz screen | [`b052f7384`](https://github.com/ly05010419/MacNativeGames/commit/b052f7384d9c5c95da69a6cddbd73f26f4cfcfdc) |
| Compute work ordered by the game's own barriers | [`f191d68a1`](https://github.com/ly05010419/MacNativeGames/commit/f191d68a1dd8ce858515d8f5277b7ca008d76ff5) |
| A buffer larger than its pool is made anyway, as the real driver does | [`c0949dca1`](https://github.com/ly05010419/MacNativeGames/commit/c0949dca161c1f153a597788f32de7f35b4dd7a8) |
| Packed HDR copies in Jamboree | [`b813c8a16`](https://github.com/ly05010419/MacNativeGames/commit/b813c8a16b181e740d353dace0e2f79f854e746e) |
| Faster bookkeeping of flat memory writes | [`946df32cf`](https://github.com/ly05010419/MacNativeGames/commit/946df32cfbddfb22eba5020f254d5bb31431d307) |
| Metal 4 pipeline archive on the Mac | [`7a70254d1`](https://github.com/ly05010419/MacNativeGames/commit/7a70254d12a916def29e0df3977d54097ca1ce59) |

Features named in its readme and releases (1.3.x): clearer messages when a game does not start, updates that replace only code, a phone as controller by scanning a code, controller vibration on a DualSense over Bluetooth.

## Senooy

[Senooy/nxnative](https://github.com/Senooy/nxnative), tested on Macs only. Upstream re-commits what it likes under its own name, so "closed" does not mean rejected.

- **Open, wait for upstream:** 32-bit translator speed ([4333](https://github.com/seedds/nxnative/pull/4333)), OpenGL stores ([4330](https://github.com/seedds/nxnative/pull/4330)), a power display on the Mac ([4399](https://github.com/seedds/nxnative/pull/4399)), screen filters ([4560](https://github.com/seedds/nxnative/pull/4560)), and those listed in [forks.md](forks.md#6-what-not-to-take-or-not-yet).
- **Rejected:** an automatic 40 fps step ([4396](https://github.com/seedds/nxnative/pull/4396)), because only Ocarina of Time supports it and the check gave false alarms; shorter waits on idle queues ([4478](https://github.com/seedds/nxnative/pull/4478), which had cut the gap between frames from 2.07 to 0.98 ms on a Mac).
- **Closed on 2026-12-23, landing not checked:** shader math on packed half-size numbers ([4360](https://github.com/seedds/nxnative/pull/4360)), remembered pool ranges ([4361](https://github.com/seedds/nxnative/pull/4361)), fewer repeated checks ([4362](https://github.com/seedds/nxnative/pull/4362)).
- **Also closed, landing not checked:** one queue when two queues wait for each other ([4477](https://github.com/seedds/nxnative/pull/4477): slowest tenth of frames 16.85 to 14.51 ms on an M4), and more detailed timing logs ([4606](https://github.com/seedds/nxnative/pull/4606)).
- **Memory series, landing unclear:** a limit on loaded shader libraries ([4481](https://github.com/seedds/nxnative/pull/4481), 1,144 to 16 MB on a Mac, they say), freeing the game's copy of uploaded textures ([4482](https://github.com/seedds/nxnative/pull/4482)), and idle memory that iOS may take back ([4483](https://github.com/seedds/nxnative/pull/4483)). The last is not in ours (searched).
- **In ours, at least partly:** sleep and yield waits (Donkey Kong Bananza from 11.6 to 7.1 W on a Mac, they say), argument patching, and the pull requests 4355, 4461 and 4484 (through [`65ef5cb16`](https://github.com/seedds/nxnative/commit/65ef5cb16aa5af62aba037b9ef60fc76c6ad91eb) and [`6ad97d093`](https://github.com/seedds/nxnative/commit/6ad97d0938f939672a0e622255038dd3259d042a)), 4351 ([`7ce52bbc0`](https://github.com/seedds/nxnative/commit/7ce52bbc06623b1aaf75ddadc0a429185b19faf7), [`319ec4bdd`](https://github.com/seedds/nxnative/commit/319ec4bdd085733d8c9f58070cc12d52239b1443)) and 4545 ([`e3e0bac65`](https://github.com/seedds/nxnative/commit/e3e0bac65305869b424360d564511badafc11036)).
- **Never proposed whole:** [`7792ffb8f`](https://github.com/Senooy/nxnative/commit/7792ffb8fca4371c04797eed7bfbdcaeccdc71a0) (frame planning, render targets that need no memory, variable shading rate) and [`5912709fb`](https://github.com/Senooy/nxnative/commit/5912709fb996015d793dddb2741911404cd65904) (shader preparation 7.3 times faster, they say).

## S2Arm's forks

Proposals to [S2Arm](https://github.com/jhaizhou-ops/S2Arm), Apache-2.0, by the forks active on Apple devices:

| Proposal | What it does |
|---|---|
| [3440](https://github.com/jhaizhou-ops/S2Arm/pull/3440) | Hidden pixels skip the shader also when it only marks used textures. Ours has a similar method (`DM_NVN_POOL_MARK_SPLIT`) |
| [3429](https://github.com/jhaizhou-ops/S2Arm/pull/3429) | No full wait for compute work that only reads |
| [3418](https://github.com/jhaizhou-ops/S2Arm/pull/3418) | Wide reads from the texture table in one step |
| [3570](https://github.com/jhaizhou-ops/S2Arm/pull/3570) | Smaller rescans of shader constants. On an iPad mini 10% fewer instructions and 5.5% less processor time per submit, but one scene fell from 45.39 to 40.31 fps |
| [3576](https://github.com/jhaizhou-ops/S2Arm/pull/3576) | Keeps the first write to depth and stencil |
| [3532](https://github.com/jhaizhou-ops/S2Arm/pull/3532), [3546](https://github.com/jhaizhou-ops/S2Arm/pull/3546), [3558](https://github.com/jhaizhou-ops/S2Arm/pull/3558), [3569](https://github.com/jhaizhou-ops/S2Arm/pull/3569), [3526](https://github.com/jhaizhou-ops/S2Arm/pull/3526) | Wide-screen picture alignment, and a full-screen choice per game |
| [3439](https://github.com/jhaizhou-ops/S2Arm/pull/3439), [3451](https://github.com/jhaizhou-ops/S2Arm/pull/3451) | Both [already in ours](forks.md#5-already-in-ours). They say 2.2 ms per frame on an M1 Pro, and about 4 to 0.03 ms for the affected step on an A17 Pro |

Work that exists only in a fork's branch: recognizing more waiting loops ([`f54791209`](https://github.com/marshzero/S2Arm/commit/f54791209493dc0fe245bc3ee1ef3eccc3456dbc)), faster copying of files to the phone ([`59d42d584`](https://github.com/wenshunb/S2Arm/commit/59d42d584f559af3cd1903ca147bbac9b0d22f7d)), buffer-to-texture copies into linear textures ([`1030fbded`](https://github.com/AlfredChen0418/S2Arm/commit/1030fbdedecb7bfd3ec63c3ea527b9dbf1e25bfc)), Joy-Con motion on the Mac ([`7b10b7523`](https://github.com/lucaAce1024/S2Arm/commit/7b10b752310b30a25bdaa89ef6319bb60e65a0ec)).

**Two promising branch names led nowhere.** LLLammm's `fix/ios-guest-memory-pressure` and `perf/oot-submit-mem` end in changes to the build service ([`f59416e22`](https://github.com/LLLammm/S2Arm/commit/f59416e2278392e5a7d12ad604b9c294b9611080), [`91898d9a8`](https://github.com/LLLammm/S2Arm/commit/91898d9a8fcc0d922805b936650903955a5f3bbd)). The one graphics change found only counts why pictures are loaded ([`7bff746cf`](https://github.com/LLLammm/S2Arm/commit/7bff746cfcde202d6a319ce9486f87a7664a80d9)): 102 MB a frame in Ocarina of Time.

## Other forks of nxnative

- **Motion data for generated frames** in games with NVIDIA's upscaler: [PR 4419](https://github.com/seedds/nxnative/pull/4419), [`7321e5130`](https://github.com/seedds/nxnative/commit/7321e5130d4e0c3a1b59f451e4b81f8ca1e8f516). Closed; not in ours. Tested on made-up pictures only.
- **Faster motion filter** for generated frames: [`89b55735f`](https://github.com/widmonstertony/nxnative/commit/89b55735ff4720a13d7ef7c89c106af67397aabd). It also turns frame generation back on once a generated frame costs at most 5 ms.
- **Arranging the touch controls during play:** [`1b5bdf433`](https://github.com/mianmuhammadse/nxnative-nobc/commit/1b5bdf433e48fdddb16243224bd9e40779af9350).
- **widmonstertony, tuned per phone:** Ocarina of Time settings for each model ([`f392d0282`](https://github.com/widmonstertony/nxnative/commit/f392d02824a0ef50f329a5abd68adb403bf04c75)); a picture that fills the screen and a smaller app whose shaders arrive separately ([`d54086e2a`](https://github.com/widmonstertony/nxnative/commit/d54086e2ab1af2e4dc961d7a60f56feaf4eeaceb)); 199 pipelines prepared for Pokkén ([`a01b35040`](https://github.com/widmonstertony/nxnative/commit/a01b35040920e61446e9b219fbcd9dca81fc7618)).
- **[Ocarina of Time Ascension](https://github.com/brelincovers/ocarina-of-time-ascension)** (Mac): smoothing over several frames, HDR, 5.1 sound, iCloud saves. Two memory ideas: reserve room before a large upload ([`0ba453545`](https://github.com/brelincovers/ocarina-of-time-ascension/commit/0ba453545199c2e86b586fcfd9347f2367e10b94)) and take back overwritten targets ([`4f27bae17`](https://github.com/brelincovers/ocarina-of-time-ascension/commit/4f27bae176c32a506192cfe823cff4d4f2db2e9e)).
- **KateWilkins** (Vision Pro): both eyes' pictures in one step ([`5273f18d6`](https://github.com/KateWilkins/nxnative/commit/5273f18d6860f2efd1a22775249d0a0a55793e85)).
- **Open proposals by others:** an aspect-ratio setting ([4488](https://github.com/seedds/nxnative/pull/4488)), exact replays and control by a script ([4551](https://github.com/seedds/nxnative/pull/4551), useful for tests), a buffer that grows before it is full ([4615](https://github.com/seedds/nxnative/pull/4615)), one volume setting for launcher and game ([4524](https://github.com/seedds/nxnative/pull/4524)).
- **Titles only:** alexfan0323-spec (40 fps on 80 Hz, generated to 160), Krethx (40 fps, scene-cut detection for generated frames), theorigden (stronger HDR and 8 GB devices, Ocarina of Time), Cloud-Multiplayer (Apple TV), Manuekle (a phone as controller), willv678/nxremix, eyasbzour/nxnative-online, H3li03 (Metal Gear Solid 4).

## Most discussed reports upstream

Ocarina of Time leads by far: graphics hangs on Macs ([1326](https://github.com/seedds/nxnative/issues/1326) with 130 comments, [2909](https://github.com/seedds/nxnative/issues/2909)), wrong distant trees ([3524](https://github.com/seedds/nxnative/issues/3524)), falling frame rate ([2629](https://github.com/seedds/nxnative/issues/2629)), memory ([3561](https://github.com/seedds/nxnative/issues/3561)), and a stop while preparing pipelines ([2825](https://github.com/seedds/nxnative/issues/2825)). Two are about Mario Kart on phones:

- **Mario Kart 8 Deluxe** falls to 30 fps for stretches on an A18 Pro phone that is cool, with 17–26 ms of graphics work per frame ([3343](https://github.com/seedds/nxnative/issues/3343)).
- **Mario Kart World** was closed by iOS at the 8 GB limit on an iPhone 18 Pro, about 30 s after each start ([1184](https://github.com/seedds/nxnative/issues/1184)).

Whether later upstream changes cured them was not checked.

## Launcher forks

Besides those in [forks.md](forks.md#4-launcher-ideas):

- [Raw reading of the Switch Pro Controller](https://github.com/LNPANDY/NX2Apple/pull/1962) when macOS reports no input, [translated cheat names](https://github.com/LNPANDY/NX2Apple/pull/2013), and [an app that also starts on M1 iPads](https://github.com/LNPANDY/NX2Apple/pull/1848).
- [Asking which copy to keep](https://github.com/ShaneQi/NX2Apple/commit/4cc54db2a59b0cdc253b59005b6c4c23500fe614) when iCloud holds two versions of a save.
- [Building the app on the iPhone itself](https://github.com/CaptainXannath/NX2Apple/commit/840bdb08f5ea53d843bba2875126c9d6b041da70), on iOS 26 or newer.
- **Titles only:** Lumysia (online play rooms), n3crosis (sharing games), hanglife (transfer over the air), DuoModder (Steam controller), odonnellmatt (touch layout), paneiol (mods), Kleindonzz (streaming).

## Seen and set aside

Not for an iPhone 18 Pro or a Mac, or dormant: TVPort (Apple TV, dormant), BananaNative, peanuts-native, nx2android and nx2arm (Android), the Windows and Linux ports, Fasen24-AI, flaviopz and azmasm/nxnative (same as upstream). Front ends not read further, with stars: LumaNX (331), NX Play (289), azmasm/hermit (203), HookLink (175), Cartouche (111), iBuilder (107), rennan101's launcher (102), Xenith (75), nx-pocket.

Stars of the others, for judging them later: peanuts-native 4,386, nx2android 2,497, nx2arm 837, TVPort 615, BananaNative 489 (a copy of it 404). Small ones seen by name: kingbumi31/no-lag-kart, Eriksrevenge1/cartridge, blackfods-alt/pulso, leeashine/ot2-mobile, tuandoan2812/nxnative_custom, chillsam0/NXNative-Windows, Sunshine-Off/NX2Linux; from S2Arm: dyss1992/s2arm, mizukico/s2arm-shell-ci, xyzl1789/S2Arm-iOS16-A16, Lariya-aa/s2arm-cheat-hud, zpp1103/s2arm-ohos-zpp, hulahupjingga/S2ArmDroid, m1omoe (`onphone-host`), wrhsan (controller vibration); from the launcher: GodgamingonYT, LongTran9xx, 91vrvd, KanekiCuba0, nicx519y.

## Never read

- Most of MacNativeGames' long readme, and its code beyond the changes listed.
- The code behind NX18's findings; only its notes.
- Most small forks beyond the names of their branches. [forks-list.tsv](forks-list.tsv) has each one's newest branch and commit to start from. A branch counts there only if its newest commit is not in our copy and in no other fork, so a fork's main work can be missing from its row.
- What S2Arm itself leaves unread is on [its notes page](s2arm-notes.md#coverage-and-what-was-never-read).
