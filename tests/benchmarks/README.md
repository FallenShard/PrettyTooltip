Run `python tests/benchmarks/placement.py` from the repository root. It measures
Pretty placement in isolated Lua 5.1 runtimes, with profiling disabled. Runs
warm up first and report the median of repeated elapsed-time samples. Use
`--json PATH` to save samples and operation counts. The legacy positioning
backend and its A/B toggle have been removed; Blizzard layout remains a
separate presentation option.

Pretty now uses relative frame anchors: comparisons attach vertically to the
main panel and horizontally to their neighbour. The main panel reserves their
horizontal space; columns clamp vertically on their own, including the equipped
labels above them. Taller comparisons do not hold the main above the bottom edge.
There is no stationary placement OnUpdate. The existing cursor tracker carries
cursor movement; a sticky drag enables input-area synchronization only while
dragging and reconsiders the side when crossing its available-space boundary.
Reports identify this implementation as `placement strategy: frame anchors`.

Workloads simulate 60 frames per second: one tooltip, two comparisons refreshed
every 12 frames, moving comparisons, stationary and dragged sticky comparisons,
a different item every frame, and all tooltips closed. The dragging workload
moves the native frame before calling the drag-only input synchronization;
movement stays within one comparison side. Native padding resets on Show are simulated.
Sticky workloads include both native and Pretty close buttons. Close-button
setup runs at placement completion; drag frames only synchronize the mouse area
and check comparison space. Insets reuse their stored values between updates.
Transient allocation is measured separately with garbage collection paused;
timed samples use normal garbage collection. Allocation is not retained memory.

These are harness timings. Frame geometry and clamp rectangles are implemented in Lua, and native
layout, rendering, GPU work and other addons are absent. Ratios cannot establish
in-game parity. Use historical checkouts when comparing implementations; this runner measures
the current Pretty backend. Blizzard layout renders different content and is
not an equivalent placement benchmark.

`python tests/benchmarks/refresh.py` replays a bag item's .2 s refresh with
every addon file loaded, in the client's order: the comparison fill inside
`SetBagItem`, the main post-calls and `Show`, then the button's second
comparison fill, and the frames until the next refresh. It reports the Lua time
and allocation the addon adds per refresh and per frame. `--switch` makes each
refresh another item never read before, as a sweep across bags does;
`--appended N` adds N rows from a later addon's post-call, as item counts are; `--scopes`
adds the profiler's scopes in time and KB; `--sample N` shows the hottest Lua
functions. `--comparisons 0|1|2` and `--fixture` pick the content. The harness's
frames are Lua, so frame calls cost far more here than in the game; compare
the same workload before and after a change.

For in-game captures, use `/ptip perf 10` and repeat the same workload, items,
location, addons and frame-rate limit. Compare against captures from the
baseline build. Do not run `/ptip trace` during performance captures. For the
cost of one refresh, timed by the game with PrettyTooltip off and on, use
`/ptip bench`; for its effect on frame times, without probes, `/ptip perf ab`.

Capture each workload separately: all tooltips closed; one stationary tooltip;
stationary comparisons; moving between the same items; dragging the same sticky
tooltip with comparisons. Include opening links outside hover and returning
from the native-tooltip modifier when checking correctness.

Compare PrettyTooltip's work per update, the frame times of frames with tooltip
data, and the per-update calls of each scope, such as `read item`, `render item`
and `placement plan`. Own times add up; totals include nested scopes and overlap.
Probes add overhead, so compare frame times with `/ptip perf ab`, which runs
none. Memory deltas in-game include collection and are not allocation rates;
`/ptip bench` reports the bytes each refresh allocates.

Measure AH price hovering separately from dragging. Compare item reads/renders
per `auction content ready` call: a normal refill with two comparisons should
need three completed item renders. `partial render deferred` counts the main
item pass avoided while waiting for the auction completion callback.

Require unchanged content and visibility when comparing captures. Treat a
repeatable slowdown as a regression. A faster refill path does not compensate
for a slowdown while holding a stationary tooltip.
