"""Generate the spell school backgrounds drawn on spell panels.

school-fire.png, school-frost.png, school-nature.png, school-shadow.png,
school-arcane.png, and school-holy.png are procedural, seamless 512 x 512
tiles, each its school's element, after shadow's coiling smoke and holy's
shafts of light with motes: glowing smoke with sparks, glacier ice with cold
light through it, sunlight dappled through a canopy with pollen, and a
starfield with a sigil. They are white, for the addon to tint by the school's
color, which the style editor can change. Like the armor materials, they are
darkened so text stays legible, carry the same noise patches in their alpha,
and fade out under armor-edge.tga.

python make_schools.py
--only fire frost (or any names) bakes just those; --format tga or blp writes
that instead of PNG (see blp.py).
"""

from argparse import ArgumentParser
from pathlib import Path

import numpy as np
from PIL import Image

from blp import FORMATS, save
from make_armor import NOISE_SIZE, noise, smoothstep, wrapped_blur

SIZE = NOISE_SIZE
_coords = (np.arange(SIZE) + .5) / SIZE
U, V = np.meshgrid(_coords, _coords)


def gradients(periods, seed):
    gen = np.random.default_rng(seed)
    angles = gen.uniform(0, 2 * np.pi, (periods[1], periods[0]))
    return np.cos(angles), np.sin(angles)


def pnoise(u, v, px, py, seed):
    """Perlin noise with px x py cells over the unit tile, so it repeats every 1 in u and v."""
    gx, gy = gradients((px, py), seed)
    x, y = u * px, v * py
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    x1, y1 = (x0 + 1) % px, (y0 + 1) % py
    x0, y0 = x0 % px, y0 % py

    def dot(ix, iy, dx, dy):
        return gx[iy, ix] * dx + gy[iy, ix] * dy

    s = fx * fx * fx * (fx * (fx * 6 - 15) + 10)
    t = fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    top = dot(x0, y0, fx, fy) * (1 - s) + dot(x1, y0, fx - 1, fy) * s
    bottom = dot(x0, y1, fx, fy - 1) * (1 - s) + dot(x1, y1, fx - 1, fy - 1) * s
    return (top * (1 - t) + bottom * t) * 1.4


def fbm(u, v, px, py, seed, octaves=4, persistence=.5):
    total, amplitude, norm = 0, 1.0, 0.0
    for octave in range(octaves):
        total = total + amplitude * pnoise(u, v, px << octave, py << octave, seed + octave * 101)
        norm += amplitude
        amplitude *= persistence
    return total / norm


def scatter(count, seed):
    return np.random.default_rng(seed).uniform(0, 1, (count, 2))


def wrap(d):
    """The shortest signed offset on the unit torus."""
    return (d + .5) % 1 - .5


def dot_field(points, radii, stretch=1.0):
    """The brightest of soft round dots, radius in texels, at points on the tile."""
    field = np.zeros_like(U)
    for (x, y), radius in zip(points, radii):
        dx, dy = wrap(U - x) * SIZE, wrap(V - y) * SIZE / stretch
        field = np.maximum(field, np.exp(-(dx * dx + dy * dy) / (2 * radius * radius)))
    return field


def ramp(t, stops):
    """Colors from (position, (r, g, b)) stops."""
    t = np.clip(t, 0, 1)
    positions = [p for p, _ in stops]
    return np.dstack([np.interp(t, positions, [c[i] for _, c in stops]) for i in range(3)])


def lum(color):
    return (color * [.299, .587, .114]).sum(axis=2)


# Highlights above this are softened, so no element stands out of the panel
# more than shadow's wisps.
KNEE, ABOVE = .16, .35


def soften(color):
    return np.where(color > KNEE, KNEE + (color - KNEE) * ABOVE, color)


def finish(color, target, patches, alpha=None):
    """Scales to a mean brightness and softens the highlights, then takes the
    noise patches into the alpha."""
    color = np.clip(soften(color * (target / max(lum(color).mean(), 1e-6))), 0, 1)
    alpha = patches if alpha is None else alpha * patches
    return Image.fromarray((np.dstack([color, alpha]) * 255 + .5).astype(np.uint8), "RGBA")


def smoke(seed, px=3, py=3):
    """Shadow's smoke, warped through itself so it coils: its density, and the thin
    bright wisps along its folds. Fewer cells up than across stretch it upward."""
    qx, qy = fbm(U, V, 2, 2, seed, 4), fbm(U, V, 2, 2, seed + 1, 4)
    rx = fbm(U + .25 * qx, V + .25 * qy, px, py, seed + 2, 4)
    ry = fbm(U + .25 * qx, V + .25 * qy, px, py, seed + 3, 4)
    density = smoothstep((fbm(U + .3 * rx, V + .3 * ry, px, py, seed + 4, 5) + .35) / .9)
    wisps = (1 - np.abs(fbm(U + .3 * rx, V + .3 * ry, px + 1, py + 1, seed + 5, 4))) ** 10
    return density, wisps


def shafts(seed, slant):
    """Holy's slanting shafts of light, faded in patches. A slant of a half (either
    way) repeats every half tile across, so it still meets itself a tile down."""
    along = U - slant * V
    beams = smoothstep((pnoise(along * 2 % 1, .5 + 0 * V, 3, 1, seed) * .9
                        + pnoise(along * 2 % 1, 0 * V, 7, 1, seed + 1) * .3 + .25) / 1.1)
    fade = smoothstep((fbm(U, V, 2, 3, seed + 2, 3) + .35) / .8)
    return wrapped_blur(beams, 4) * (.15 + .85 * fade)


def motes(seed, count, halo, core, stretch=1.0):
    """Holy's motes: a soft halo round each, and a small bright core."""
    gen = np.random.default_rng(seed)
    points = scatter(count, seed + 1)
    return (dot_field(points, gen.uniform(*halo, count), stretch),
            dot_field(points, gen.uniform(*core, count), stretch))


def fire(patches):
    # Smoke from a fire, stretched as it rises, glowing ember red, with sparks.
    density, wisps = smoke(71, 3, 2)
    color = ramp(density, [(0, (.01, .0, .0)), (.55, (.2, .04, .01)), (1, (.55, .17, .03))])
    color = color + (wisps * density)[..., None] * np.array([.8, .4, .1])
    halo, core = motes(74, 45, (2, 4.5), (.5, 1), stretch=2.2)
    color = color + halo[..., None] * np.array([.5, .2, .04]) * .6 + core[..., None] * np.array([1, .7, .3])
    return finish(color, .1, patches)


def star_glints(count, seed, reach=6):
    """Glints with four rays, as light catches ice."""
    gen = np.random.default_rng(seed)
    field = np.zeros_like(U)
    for x, y in scatter(count, seed + 1):
        dx, dy = np.abs(wrap(U - x) * SIZE), np.abs(wrap(V - y) * SIZE)
        rays = gen.uniform(.6, 1) * reach
        field = np.maximum(field, np.exp(-dx / rays - dy * dy / .4) + np.exp(-dy / rays - dx * dx / .4)
                           + np.exp(-(dx * dx + dy * dy) / 2) * 1.5)
    return np.clip(field, 0, 1)


def frost(patches):
    # Glacier ice: broad slanting strata in deepening blues, warped as the ice
    # flowed, with faint thin layers in places and a cold haze; holy's shafts of
    # light slant through it in icy blue, and glints catch. Whole cycles of the
    # slant across and down keep it a tile.
    flow = 2 * V + U + .35 * fbm(U, V, 2, 2, 86, 3)
    strata = .5 + .5 * np.cos(2 * np.pi * flow)
    layers = (.5 + .5 * np.cos(2 * np.pi * flow * 6)) ** 14 * smoothstep((fbm(U, V, 3, 3, 87, 3) + .2) / .6)
    haze = smoothstep((fbm(U, V, 2, 2, 85, 3) + .3) / .8)
    ice = strata * .55 + haze * .45
    # Set directly rather than by finish(): its softening would grey the blue.
    color = ramp(ice, [(0, (.02, .05, .16)), (.5, (.05, .14, .34)), (1, (.12, .28, .55))])
    color = color + layers[..., None] * np.array([.12, .22, .34])
    light = shafts(101, .5)
    color = color + light[..., None] * np.array([.14, .34, .56]) * 1.7
    glints = star_glints(16, 104)
    color = color + glints[..., None] * np.array([.55, .7, .85])
    alpha = np.clip((.3 + .5 * ice) * patches + light * .55 + glints * .6, 0, 1)
    return Image.fromarray((np.dstack([np.clip(color, 0, 1), alpha]) * 255 + .5).astype(np.uint8), "RGBA")


def nature(patches):
    # Sunlight through a canopy, the other way from holy's, dappled by the leaves
    # overhead, with pollen drifting in it.
    light = shafts(91, -.5)
    dapple = .45 + .55 * smoothstep((fbm(U, V, 8, 8, 94, 3) + .15) / .5)
    color = ramp(light * dapple, [(0, (.02, .04, .01)), (.5, (.13, .22, .05)), (1, (.5, .64, .24))])
    halo, core = motes(95, 50, (2.5, 5.5), (.6, 1.1))
    color = color + halo[..., None] * np.array([.3, .4, .1]) * .6 + core[..., None] * np.array([.85, 1, .55])
    return finish(color, .1, patches)


def shadow(patches):
    # Smoke warped through itself, so it coils.
    qx, qy = fbm(U, V, 2, 2, 41, 4), fbm(U, V, 2, 2, 42, 4)
    rx = fbm(U + .25 * qx, V + .25 * qy, 3, 3, 43, 4)
    ry = fbm(U + .25 * qx, V + .25 * qy, 3, 3, 44, 4)
    smoke = fbm(U + .3 * rx, V + .3 * ry, 3, 3, 45, 5)
    density = smoothstep((smoke + .35) / .9)
    wisps = (1 - np.abs(fbm(U + .3 * rx, V + .3 * ry, 4, 4, 46, 4))) ** 10
    color = ramp(density, [(0, (.0, .0, .01)), (.55, (.1, .03, .18)), (1, (.32, .14, .5))])
    color = color + wisps[..., None] * density[..., None] * np.array([.5, .32, .8])
    return finish(color, .12, patches)


def ring(cx, cy, radius, width):
    d = np.hypot(wrap(U - cx), wrap(V - cy)) * SIZE
    return smoothstep(1 - np.abs(d - radius) / width), d, np.arctan2(wrap(V - cy), wrap(U - cx))


def segment_field(cx, cy, points, width):
    """Lines between points given in texels from a center."""
    px, py = wrap(U - cx) * SIZE, wrap(V - cy) * SIZE
    field = np.zeros_like(U)
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        ex, ey = bx - ax, by - ay
        h = np.clip(((px - ax) * ex + (py - ay) * ey) / (ex * ex + ey * ey), 0, 1)
        d = np.hypot(px - ax - h * ex, py - ay - h * ey)
        field = np.maximum(field, smoothstep(1 - d / width))
    return field


def sigil(cx, cy, radius, seed):
    gen = np.random.default_rng(seed)
    outer, distance, angle = ring(cx, cy, radius, 1.1)
    inner, _, _ = ring(cx, cy, radius - 9, .9)
    core, _, _ = ring(cx, cy, radius * .45, .9)
    # Runes: marks of varied length round the band between the rings.
    marks = 48
    slot = (angle / (2 * np.pi) * marks) % 1
    heights = gen.uniform(.3, 1, marks)
    index = ((angle / (2 * np.pi) * marks) % marks).astype(int)
    band = (distance > radius - 8) & (distance < radius - 8 + 7 * heights[index])
    runes = band * smoothstep(1 - np.abs(slot - .5) * 2 / .25)
    turn = gen.uniform(0, 2 * np.pi)
    squares = [segment_field(cx, cy, [((radius - 10) * np.cos(turn + offset + k * np.pi / 2),
                                       (radius - 10) * np.sin(turn + offset + k * np.pi / 2)) for k in range(4)], .8)
               for offset in (0, np.pi / 4)]
    return np.maximum.reduce([outer, inner, core * .8, runes * .9, squares[0] * .6, squares[1] * .6])


def arcane(patches):
    cloud = smoothstep((fbm(U, V, 3, 3, 51, 5) + .3) / .9)
    hue = smoothstep((fbm(U, V, 2, 2, 52, 3) + .4) / .8)
    deep = np.array([.05, .02, .12])
    color = deep * (1 - cloud[..., None]) + (
        np.array([.32, .08, .34]) * (1 - hue[..., None]) + np.array([.14, .1, .4]) * hue[..., None]) * cloud[..., None]
    gen = np.random.default_rng(53)
    stars = scatter(260, 54)
    sizes = .35 + gen.pareto(3, 260) * .5
    sparkle = dot_field(stars, np.minimum(sizes, 1.8))
    bright = stars[sizes > 1.0]
    glints = np.zeros_like(U)
    for x, y in bright:
        dx, dy = np.abs(wrap(U - x) * SIZE), np.abs(wrap(V - y) * SIZE)
        glints = np.maximum(glints, np.exp(-dx / 5 - dy * dy / .5) + np.exp(-dy / 5 - dx * dx / .5))
    lines = np.maximum(sigil(.3, .32, 112, 55), sigil(.78, .8, 78, 56) * .8)
    color = color + np.array([1, .85, 1]) * (sparkle * .9 + glints * .5)[..., None]
    color = color * (1 - lines[..., None] * .5) + np.array([.95, .5, .92]) * lines[..., None] * .7
    return finish(color, .1, patches)


def holy(patches):
    # Shafts slanting down to the right, as from a window above: their run repeats
    # every half tile across, so the slant still meets itself a tile down.
    along = U - .5 * V
    shafts = smoothstep((pnoise(along * 2 % 1, .5 + 0 * V, 3, 1, 61) * .9 + pnoise(along * 2 % 1, 0 * V, 7, 1, 62) * .3
                         + .25) / 1.1)
    shafts = wrapped_blur(shafts, 4)
    fade = smoothstep((fbm(U, V, 2, 3, 63, 3) + .35) / .8)
    light = shafts * (.15 + .85 * fade)
    color = ramp(light, [(0, (.06, .04, .01)), (.5, (.3, .2, .06)), (1, (.85, .68, .32))])
    gen = np.random.default_rng(64)
    motes = scatter(55, 65)
    halo = dot_field(motes, gen.uniform(2.5, 6, 55))
    core = dot_field(motes, gen.uniform(.6, 1.2, 55))
    color = color + halo[..., None] * np.array([.5, .38, .14]) * .6 + core[..., None] * np.array([1, .92, .7])
    return finish(color, .1, patches)


SCHOOLS = {"fire": fire, "frost": frost, "nature": nature, "shadow": shadow, "arcane": arcane, "holy": holy}
# Each school's default color. Must match palette.SCHOOLS in Core/Palette.lua.
COLORS = {"fire": (1, .43, .11), "frost": (.30, .78, .97), "nature": (.50, .80, .28), "shadow": (.76, .45, 1),
          "arcane": (.92, .38, .84), "holy": (.98, .73, .22)}


def white(image, name):
    """Grays an element, for the addon to tint by the school's color: its light
    over the default color's, so the default tint gives back its brightness."""
    pixels = np.asarray(image, float) / 255
    shade = np.clip(lum(pixels[..., :3]) / lum(np.array([[COLORS[name]]]))[0, 0], 0, 1)
    return Image.fromarray((np.dstack([shade, shade, shade, pixels[..., 3]]) * 255 + .5).astype(np.uint8), "RGBA")


def main() -> None:
    parser = ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=Path(__file__).parent)
    parser.add_argument("--only", nargs="+", choices=list(SCHOOLS), help="bake only these")
    parser.add_argument("--format", choices=FORMATS, default="png")
    args = parser.parse_args()
    patches = noise()
    for name in args.only or SCHOOLS:
        save(white(SCHOOLS[name](patches), name), args.out / f"school-{name}", args.format)


if __name__ == "__main__":
    main()
