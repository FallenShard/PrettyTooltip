"""Measure a bag item's refresh, with its comparisons, in the Lua 5.1 harness.

This measures the addon's Lua against stand-in frames, not the game's engine.
Use /ptip bench and /ptip perf in the client before drawing an in-game conclusion.
"""

import argparse
from pathlib import Path
import statistics
import sys
from time import perf_counter_ns

TESTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TESTS))
import run as test_runner  # noqa: E402


def create(args):
    lua, load, harness = test_runner.new_runtime()
    path = TESTS / "fixtures" / f"{args.fixture}.lua"
    fixture = load(path.read_text(encoding="utf-8"), f"fixtures/{path.name}")
    enums = fixture.enums or test_runner.default_enums(load)
    files = test_runner.addon_files("enUS")
    factory = load(Path(__file__).with_suffix(".lua").read_text(encoding="utf-8"), "benchmarks/refresh.lua")
    options = test_runner.lua_table(lua, {"comparisons": args.comparisons, "framesPerRefresh": args.frames,
                                          "switch": args.switch, "appended": args.appended,
                                          "clock": lambda: perf_counter_ns() / 1e6})
    return factory(harness["wow"], test_runner.sources_table(lua, files),
                   test_runner.lua_table(lua, dict(enumerate(files, 1))), fixture, enums, options)


def measure(worker, args):
    cycles, frames = [], []
    for _ in range(args.repeat):
        started = perf_counter_ns()
        worker.cycle(args.cycles)
        cycles.append((perf_counter_ns() - started) / args.cycles / 1000)
        started = perf_counter_ns()
        worker.frames(args.cycles * args.frames)
        frames.append((perf_counter_ns() - started) / (args.cycles * args.frames) / 1000)
    return (statistics.median(cycles), statistics.median(frames), worker.allocation(worker.cycle, 50),
            worker.allocation(worker.frames, 600))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fixture", default="rage-of-the-storm", help="an item fixture with a comparison")
    parser.add_argument("--comparisons", type=int, choices=(0, 1, 2), default=1)
    parser.add_argument("--frames", type=int, default=12, help="frames per .2 s refresh (12 is 60 fps)")
    parser.add_argument("--cycles", type=int, default=200)
    parser.add_argument("--repeat", type=int, default=5)
    parser.add_argument("--switch", action="store_true", help="another item, never read before, each refresh")
    parser.add_argument("--appended", type=int, default=0, metavar="ROWS",
                        help="rows a later addon's post-call adds to the item, as item counts")
    parser.add_argument("--scopes", action="store_true", help="the addon's probes: time, then KB, per cycle")
    parser.add_argument("--sample", type=int, metavar="PERIOD", help="sample the Lua every PERIOD instructions")
    args = parser.parse_args()

    worker = create(args)
    worker.cycle(20)
    worker.prepare()
    worker.cycle(20)
    if not worker.shown():
        sys.exit("The panels did not show; the replay no longer matches the addon.")
    if args.sample:
        print(worker.sample(args.cycles, args.sample))
        return
    print(f"Lua 5.1 harness; {args.fixture}, {args.comparisons} comparison(s), a refresh every {args.frames} frames"
          f"{', a new item each refresh' if args.switch else ''}"
          f"{f', {args.appended} row(s) added by a later addon' if args.appended else ''}.")
    print("A cycle is one refresh and the frames until the next. Not the game's engine, layout or rendering.")
    worker.suspend(True)
    worker.cycle(20)
    off = measure(worker, args)
    worker.suspend(False)
    worker.cycle(20)
    on = measure(worker, args)
    print(f"{'':16} {'us/cycle':>10} {'us/frame':>10} {'KB/cycle':>10} {'KB/frame':>10}")
    for label, row in (("addon suspended", off), ("addon on", on),
                       ("added", tuple(after - before for after, before in zip(on, off)))):
        print(f"{label:16} {row[0]:10.1f} {row[1]:10.2f} {row[2]:10.2f} {row[3]:10.3f}")
    print("KB is transient Lua allocation with collection paused, not retained memory.")
    if args.scopes:
        print(f"\n{'scope, per cycle':34} {'calls':>7} {'own ms':>10} {'total ms':>10}")
        print(worker.scopes(100))
        print(f"\n{'scope, per cycle':34} {'calls':>7} {'own KB':>10} {'total KB':>10}")
        print(worker.scopes(50, True))


if __name__ == "__main__":
    main()
