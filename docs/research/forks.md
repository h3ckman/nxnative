# Other forks and relatives: what is worth taking

Checked on 2026-12-29. A look at the most popular and the most recently updated forks of [nxnative](https://github.com/seedds/nxnative), [S2Arm](https://github.com/jhaizhou-ops/S2Arm) and the launcher [NX2Apple](https://github.com/LNPANDY/NX2Apple), for what they have built that this fork lacks. The focus is the iPhone 18 Pro and the Mac. The comparison with S2Arm itself is in [s2arm.md](s2arm.md). The smaller findings and everything read by title only are in [forks-leads.md](forks-leads.md), NX18's documented findings in [nx18-findings.md](nx18-findings.md), and all forks with commits of their own in [forks-list.tsv](forks-list.tsv).

Compared with: this fork's `custom` branch at `2249f874a`, which contains all of upstream up to [`181b8055f`](https://github.com/seedds/nxnative/commit/181b8055f), and the launcher's `custom` branch at [`8db83fda`](https://github.com/h3ckman/NX2Apple/commit/8db83fda230c3dfc8bf2fb96b3c6f3e581f044f6). Everything was only read. Nothing was built, run or measured for this page.

Contents: [the answer](#1-the-answer), [who is active](#2-who-is-popular-and-active), [what to adopt](#3-what-to-adopt-ranked), [the launcher](#4-launcher-ideas), [what is already ours](#5-already-in-ours), [what not to take](#6-what-not-to-take-or-not-yet), [coverage](#7-coverage-and-limits).

How to read the claims: **read** means seen in the code; **they say** means it comes from their notes or messages and was not measured here; **probably** marks a conclusion.

## 1. The answer

1. **No fork is ahead of ours overall.** Most active forks exist to send changes to upstream, which takes the good ones within days. Ours already has those.
2. **The biggest gain is the first start of a game on the iPhone**, as on the [S2Arm page](s2arm.md#31-prepare-the-iphones-graphics-code-on-the-mac-while-packing). New here: a player's report with numbers, and a small launcher change to start from.
3. **The best source of new iPhone ideas is [NX18](https://github.com/kencalx/NX18)**, a separate project built from nxnative. Two of its ideas are worth testing: telling iOS each frame's deadline, and turning off one kind of temporary texture. The second is a switch we already have.
4. **Take single ideas, not whole branches.** NX18's newest work is 267 commits in under four weeks, much of it not yet run on a phone.

## 2. Who is popular and active

GitHub's counts on 2026-12-29:

| Project | Stars | Forks | Forks with a commit of their own |
|---|---|---|---|
| nxnative | 18,294 | 3,386 | 945 of the 3,047 scanned |
| S2Arm | 5,356 | 789 | 300 of the 787 scanned |
| NX2Apple | 11,148 | 1,307 | 118 of the 1,306 scanned |

"A commit of its own" means one that is not in our copy and is in no other fork. Most are small or are proposals to the parent project.

The ones that matter here. "Relative" means GitHub does not list it as a fork, though it shares code or roots.

| Project | Kind | Stars | Last change | What it is | Use to us |
|---|---|---|---|---|---|
| [MacNativeGames](https://github.com/ly05010419/MacNativeGames) | Relative | 8,882 | 2026-12-29 | Its own engine per game, Mac first | Some; upstream already borrows from it |
| [kid-with-sword-remake](https://github.com/cheemu21/kid-with-sword-remake) | Fork | 789 | 2026-12-01 | Ocarina of Time only, tuned on an iPhone 18 Pro | High, but it has stalled and most is now in ours |
| [xbunax/nxnative](https://github.com/xbunax/nxnative), [zenvyzenshiro/nxnative](https://github.com/zenvyzenshiro/nxnative) | Forks | 103 each | Dormant | The second is a Windows effort | None |
| [Senooy/nxnative](https://github.com/Senooy/nxnative) | Fork | 100 | 2026-12-28 | Speed work, sent to upstream | High, through upstream |
| [NX18](https://github.com/kencalx/NX18) | Relative | 82 | 2026-12-29 | nxnative tuned for the iPhone 18 family | **Highest** |
| [mianmuhammadse/nxnative-nobc](https://github.com/mianmuhammadse/nxnative-nobc) | Fork | 32 | Behind upstream by 118 commits | Older iPhones | None for an iPhone 18 Pro |
| [widmonstertony/nxnative](https://github.com/widmonstertony/nxnative) | Fork | 9 | 2026-12-28 | An iPhone and iPad app of its own, 512 commits | Low: mostly for older devices |
| [KateWilkins/nxnative](https://github.com/KateWilkins/nxnative) | Fork | 9 | Behind upstream by 43 commits | Apple Vision Pro | None |
| [ocarina-of-time-ascension](https://github.com/brelincovers/ocarina-of-time-ascension) | Fork | – | 2026-12-28 | A Mac edition of Ocarina of Time with picture extras | Low: 547 commits behind upstream; offered upstream as [PR 4625](https://github.com/seedds/nxnative/pull/4625) |

**S2Arm has no popular fork.** Only 15 have any star, 7 of them with commits of their own, and the most popular looks like an untouched copy. The active ones send changes to S2Arm, or target Android and HarmonyOS.

## 3. What to adopt, ranked

Effort: S is up to a day, M a few days, L more than a week.

| # | What | What a player notices | How sure | Effort | Risk | Where |
|---|---|---|---|---|---|---|
| 1 | [Prepare graphics code for the connected iPhone's chip](#31-prepare-graphics-code-for-the-connected-iphones-chip) | First start in about a minute instead of a long wait | Fairly sure | S–M | Bigger app to build and install; must be rebuilt for a new major iOS version | Launcher |
| 2 | [Turn off texture stand-ins in Ocarina of Time](#32-turn-off-texture-stand-ins) | Fewer and shorter hitches | Unsure; free to test | S, no code | A texture may be dark for one frame | Switch we have |
| 3 | [Tell iOS each frame's deadline](#33-tell-ios-each-frames-deadline) | Full speed for longer on the phone | Unsure: one run each way | S–M | Uses an audio feature for another purpose | Engine |
| 4 | [Free memory when the graphics chip runs out](#34-free-memory-when-the-graphics-chip-runs-out) | Fewer closed games after long play | Fairly sure it helps when it happens; how often is unknown | S | Low | Engine |
| 5 | [Build the engine for speed and for the A20](#35-build-the-engine-for-speed-and-for-the-a20) | Slightly less heat | Unsure on the phone | S to try, M for the full version | The app no longer runs on older devices | Engine build |
| 6 | [Draw the touch controls into the picture](#36-draw-the-touch-controls-into-the-picture) | Touch reacts one screen refresh sooner | Fairly sure of the delay, not of the fix | M | 20–44 MB more memory, they say | Engine |

### 3.1 Prepare graphics code for the connected iPhone's chip

- **Today (read):** without a chip name the engine makes no such archive, and the phone does the work on its first start ([env_switches.tsv:380](../env_switches.tsv#L380)). The launcher passes no chip name.
- **Evidence:** a player's iPad needed 90 minutes for the first start of Ocarina of Time when the prepared archive did not fit the device ([report](https://github.com/seedds/nxnative/issues/3561#issuecomment-8122048802)). With a matching archive and a fix in the engine, which ours has, it took under a minute ([follow-up](https://github.com/seedds/nxnative/issues/3561#issuecomment-8146832394)). An iPhone with the A20 Pro prepared all 66,943 entries in 59.5 s ([game note](../../dm/games/0400486024DEC000/README.md#reported-iphone-duo-a20-pro-applegpu_g19p-with-the-bundled-metal-4-archive)), though that older build still paused for up to 38 s when changing areas. With the older Metal method the same phone ran short of memory after 6,723 entries and 387.7 s.
- **A start exists:** [NX2Apple PR 1412](https://github.com/LNPANDY/NX2Apple/pull/1412) ([`9866c33a0`](https://github.com/STRML/NX2Apple/commit/9866c33a0b929c0c16af5d28150941148bf21d4a)) reads the chip from the connected iPhone's ID and passes it on, in about 15 lines plus tests. It is open. The launcher's owner declined that part because it also builds archives for games that have the archive turned off. The engine has since dropped that per-game option ([game.py:297](../../dm/games/game.py#L297)), so the objection probably no longer applies.
- **Cost on the iPhone: probably little or nothing extra.** The prepared files add 11.24 GiB to the Ocarina of Time app (same game note) and 653 MB to Breath of the Wild. Without them the phone makes its own, mostly on the first start, and keeps them in the app's documents. On the iPad above that came to 19.8 GiB, against 10.7 GiB of prepared files for the same game ([numbers](https://github.com/seedds/nxnative/issues/3561)).
- **Cost on the Mac:** space and time while packing, and a larger file to copy to the phone. For Ocarina of Time that is reason enough to make it a choice per game.
- **The app's size becomes a better estimate of the total.** With the prepared files inside, the size at install already includes most of the graphics code. Without them the app looks smaller and grows by several gigabytes on the first start. Some growth remains (saves, and anything the prepared set missed; not measured), and it holds only while the files match the chip and the major iOS version. Otherwise the phone stores both sets.
- **Stability: probably better, mainly on the first start.** This is a judgment; no side-by-side test was found. On the phone the first start is long, hot work that uses much memory. If iOS closes the app or Apple's compiler crashes partway, some of it is done again; the engine saves its progress and has fixes for such compiler crashes ([one example](../reference/rendering.md)). Afterward no difference is expected.
- **The files must be made for the phone's major iOS version, and the launcher has to say which.** A Mac with the iOS 27 tools makes them for iOS 27. An iPad on iOS 26 then refused all 65 files (10.7 GiB), made 53 of its own (19.8 GiB) in about 90 minutes, and still needed 25 minutes at the second start. With `DM_PSO_IOS_MIN=26.0` ([env_switches.tsv:383](../env_switches.tsv#L383)) it took under a minute (same report). So the launcher should set that from the connected phone's version.
- **The main risk is a mismatch.** The phone then ignores the prepared files and makes its own: a long wait, not a crash. It happened on an iPhone ([game note](../../dm/games/0400486024DEC000/README.md#offline-pipeline-bundle)) and on the iPad above. There the unusable files also kept the phone's own from being used at the next start, which [`783a8ad20`](https://github.com/seedds/nxnative/commit/783a8ad2075aaba0f6e947de609de58d2f62d3bd) fixed; ours has it.
- **So:** prepare on the Mac, keep the phone's own method as the automatic backup, and let the launcher check the chip and the iOS version before packing.
- **Watch out:** the archive must match the phone's major iOS version. After a major update the phone makes its own again, and the old files only take up space until the app is rebuilt.

### 3.2 Turn off texture stand-ins

A *stand-in* is a coarse copy the engine shows for one frame while the real texture is prepared.

- **Ours (read):** on by default; `DM_NVN_POOL_STANDIN=0` turns them off ([env_switches.tsv:248](../env_switches.tsv#L248)).
- **They say:** on the same route, frames over 200 ms fell from 9 to 5, the worst from 529 to 370 ms, and the average rose from 53.4 to 55.9 fps ([NX18 notes](https://github.com/kencalx/NX18/blob/0fb3f29cf984c102781fcec8a96b6bdb7c5d286f/docs/reference/frame-rate.md)). Their tester saw no dark frame. It is now off by default there.
- **Test:** one route in Ocarina of Time, twice each way, comparing long frames and looking for dark textures.

### 3.3 Tell iOS each frame's deadline

- **The problem:** they say iOS drops the fast processor cores from about 4.6 to 1.44 GHz after a minute or so, though it reports the phone as cool. The Ocarina-only fork describes the same.
- **Ours (read):** three threads declare how much time they need per frame ([hle_nvn.c:3594](../../dm/gfx/nvn/hle_nvn.c#L3594)). Nothing tells iOS when each frame starts and must be done.
- **Theirs:** [`a699a9648`](https://github.com/kencalx/NX18/commit/a699a9648ef2eb4d128219be759178737774c607) does that with a system feature made for audio apps.
- **They say:** in their iPhone test of Ocarina of Time the cores kept full speed for 94 s instead of 77 s, and recovered twice after dropping. That is one run each way. In Donkey Kong Bananza it did not keep the graphics chip's speed up.
- **How to adopt:** copy it (MIT license, one small file plus calls) behind a switch, and compare two ten-minute runs each way from a cool phone.

### 3.4 Free memory when the graphics chip runs out

- **Ours (read):** the engine frees memory when iOS warns it, or when it nears its own budget. When the graphics chip itself reports "out of memory", it only logs that, and ends the game after 32 failures in a minute ([nvn_mtl.m:1190](../../dm/gfx/nvn/nvn_mtl.m#L1190)).
- **Theirs:** [`dd434b173`](https://github.com/cheemu21/kid-with-sword-remake/commit/dd434b173942aef863cb7f54346fff28dcf8c0ee) treats each such failure as a critical warning and frees memory at once. It also hands unused memory back to iOS, which ours does not do.
- **How to adopt:** rewrite; ours already has the freeing code, and only the trigger is missing. A test can fake the failure.

### 3.5 Build the engine for speed and for the A20

- **Ours (read):** the iPhone engine is built for small size (`-Os`, [Makefile:15](../../dm/host/Makefile#L15)) and for the oldest supported chip ([project.yml:92](../../dm/ios/project.yml#L92)). The Mac engine is built for speed.
- **Theirs:** NX18 builds for the A20 and feeds the compiler a recording of real play, so it optimizes the busiest code ([their guide](https://github.com/kencalx/NX18/blob/0fb3f29cf984c102781fcec8a96b6bdb7c5d286f/docs/development.md)).
- **They say:** on a Mac, the thread that prepares each frame of Ocarina of Time needed 8.43 instead of 8.95 ms. It is not measured on an iPhone.
- **How to adopt:** try `-O2` and the A20 setting first, in a personal build only. The recording has to be renewed as the code changes, so it comes later, if at all.

### 3.6 Draw the touch controls into the picture

- **Ours (read):** the controls are separate layers over the game ([DmGamepad.m:255](../../dm/ios/Sources/DmGamepad.m#L255)).
- **They say:** with such layers visible, each picture reaches the screen about 33 ms after it is handed over, against about 16 ms with a controller connected. They infer the cause from logs.
- **Theirs:** they draw the controls into the game's own frame. They have not confirmed the gain on a device.
- **Until then:** a controller avoids the delay, if they are right. Our own log shows the same number, so it can be checked first.

## 4. Launcher ideas

All of these are open proposals to NX2Apple. "Not in ours" was checked by searching our launcher.

| What | What it gives | State | Verdict |
|---|---|---|---|
| [Build folder on an external disk](https://github.com/LNPANDY/NX2Apple/pull/1969) | Large temporary files stay off the internal disk | Not in ours. Its author has not built or tested it | Good idea; write our own |
| [Save sync with a real Switch](https://github.com/LNPANDY/NX2Apple/pull/2025) | Continue a console save on the iPhone or Mac, and back | Not in ours. Needs extra software on a modified Switch | Only for people with such a console |
| [Controller pictures that match the connected pad](https://github.com/LNPANDY/NX2Apple/pull/2028), [motion settings per game](https://github.com/LNPANDY/NX2Apple/pull/1995) | Clearer controls | Open, active | Wait for the launcher's upstream |
| [Fast-refresh repair](https://github.com/LNPANDY/NX2Apple/pull/1936), [engine choice repair](https://github.com/LNPANDY/NX2Apple/pull/1907) | Two fixes | Open; not checked whether ours is affected | Wait |
| [Leave unused languages out of the app](https://github.com/kencalx/NX18/commit/97b43b46875a742ae36f97052838471e5df14392) (from NX18) | Smaller installs | Not in ours. Touches the packing scripts and the launcher | M; useful if phone storage is tight |

## 5. Already in ours

Checked in our code, so these are not gaps:

- **Larger address area for Ocarina of Time.** The Ocarina fork fixed a crash after 4–5 minutes by going from 8 to 12 GB ([`0361cb17a`](https://github.com/cheemu21/kid-with-sword-remake/commit/0361cb17a3f4e793613f798ba7ef4c265d7b10d7)). Ours goes to 16 GB when the phone has room ([hle_svc.c:509](../../dm/host/hle_svc.c#L509)). It needs the Increased Memory Limit permission.
- **Reusing prepared drawing data.** That fork cut processor work per draw by about a quarter, by no longer discarding saved results at every look ([`fb40045cc`](https://github.com/cheemu21/kid-with-sword-remake/commit/fb40045cc51d24c9cbd063d5f4e2e560bbd53b99)). In ours the counter moves only on real changes ([nvn_dirty.c:1160](../../dm/gfx/nvn/nvn_dirty.c#L1160)), so the fault probably never applied.
- **Cheap clearing of new screen buffers**, in ours since [`f0324fca6`](https://github.com/seedds/nxnative/commit/f0324fca6).
- **Mesh drawing that waits only when it must** ([S2Arm PR 3439](https://github.com/jhaizhou-ops/S2Arm/pull/3439)): ours makes the same decision per draw ([nvn_mtl.m:37561](../../dm/gfx/nvn/nvn_mtl.m#L37561)).
- **Fast number adding on the graphics chip** ([S2Arm PR 3451](https://github.com/jhaizhou-ops/S2Arm/pull/3451)): ours does it on both the Mac and the iPhone ([dmsh_rewrite.py:152](../../dm/gfx/tools/dmsh_rewrite.py#L152)).
- **40 fps for Ocarina of Time, frame generation from 30 to 60, microphone, amiibo files and mods.**

## 6. What not to take, or not yet

- **NX18's newest branch as a whole.** Several parts are marked as not yet run on a phone, including the step-by-step heat control and the resolution control tied to the graphics chip's load. Both are worth another look once measured.
- **Ideas NX18 withdrew after testing:** reading game memory ahead of use (worst frame 937 instead of 529 ms) and mapping whole game files, which used up the address space ([`34f690095`](https://github.com/kencalx/NX18/commit/34f69009504268da4cd85b08802cc7fac30abeb0)).
- **Skipping objects until their graphics code is ready** ([PR 4358](https://github.com/seedds/nxnative/pull/4358)). The worst first-time frame fell from 10.35 to 0.78 s, they say, but objects are missing meanwhile. Ours draws them with a slower substitute instead.
- **Senooy's other open proposals** ([4475](https://github.com/seedds/nxnative/pull/4475), [4476](https://github.com/seedds/nxnative/pull/4476), [4479](https://github.com/seedds/nxnative/pull/4479), [4480](https://github.com/seedds/nxnative/pull/4480)). Let upstream review them; they arrive with the next update if accepted.
- **Faster table lookups on the Mac** ([S2Arm PR 3449](https://github.com/jhaizhou-ops/S2Arm/pull/3449)). About 1 ms less graphics time per frame on an M1 Pro, they say, for 5–6 times longer preparation. No gain on the newer iPhone they tried.
- **Lower texture detail to save memory.** Made for phones with less memory than an iPhone 18 Pro.

## 7. Coverage and limits

- **Listing:** all forks GitHub returned were ranked by stars and last change: 3,093 of nxnative's 3,386, and nearly all of the other two. The newest commits of each were compared with our copy. Forks nobody can see are missing.
- **Code read:** the changes linked in sections 3 and 5. For the many smaller forks, only titles and descriptions were read; what looked useful there is in [forks-leads.md](forks-leads.md). Every fork with commits of its own is in [forks-list.tsv](forks-list.tsv).
- **Relatives** outside GitHub's fork list were found by name and by links. There may be more.
- **Performance numbers are the authors' own**, often from a single run, on other devices and older versions than ours.
- **Licenses:** NX18, kid-with-sword-remake, MacNativeGames and nxnative are MIT; S2Arm is Apache-2.0. Keep the author's notice when copying code.
- **Line numbers** in links to our files are those of `2249f874a` and will drift.
