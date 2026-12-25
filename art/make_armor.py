"""Generate the armor materials drawn on item panels over the DialogueUI paper.

armor-cloth.png, armor-leather.png, armor-mail.png, and armor-plate.png are
tileable textures baked from CC0 PBR materials by ambientCG (ambientcg.com):
Fabric062, Leather034C, Chainmail004, and MetalPlates004. Each material's
color, normal, roughness, metalness, and ambient occlusion maps are lit from the
top left and darkened to a fixed brightness, so text stays legible over them.
Chainmail's opacity becomes the alpha, so the paper shows between the rings.

Soft noise patches, which keep the material from reading as an even fill,
are baked into each material's alpha. A material smaller than NOISE_SIZE is
repeated up to it first, so the patches keep one size on every material. As
a tiled mask texture, the client drew the noise with hard straight steps.
Mail is also dimmed unevenly, its glints most, so its rings don't all shine alike.
armor-jewelry.png, for necks, rings, and trinkets, is crushed velvet
(Carpet016, recolored midnight blue) with sweeping arcs of gold thread, colored
from Metal042A, each casting a thin shadow down and left.

armor-edge.tga is a soft rectangle the addon 9-slices over the panel, so the
material fades out over the same width at every edge, whatever the panel's
size.

Download each material's 1K-JPG zip from ambientCG and extract each into a
folder named after it, then:
python make_armor.py path/to/materials
--only jewelry (or any names) bakes just those; --format tga or blp writes
that instead of PNG (see blp.py). The edge is always TGA, so its path needs no
extension; it is 16 KB.
"""

from argparse import ArgumentParser
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

from blp import FORMATS, save

# Asset, tile size (sets the detail scale, as the addon draws a texel per
# unit), mean brightness after baking, recolor (None keeps the asset's own),
# highlight strength, and pane size for polished plates (0 for none).
MATERIALS = {
    "cloth": ("Fabric062", 512, .14, (.36, .27, .33), .6, 0),
    "leather": ("Leather034C", 256, .14, None, .5, 0),
    "mail": ("Chainmail004", 256, .15, None, 1.0, 0),
    "plate": ("MetalPlates004", 512, .15, None, 1.0, 64),
}
MIDNIGHT = (.20, .24, .55)
# The texels the noise repeats over, a unit each in the addon (MATERIAL_TILE
# in Panel/Layout.lua must match).
NOISE_SIZE = 512
# Mail brighter than this counts as a glint, which uneven_light dims on its own.
GLINT_LEVEL = .25
# The edge mask's size, and the texels it fades over; the addon's slice margins must match.
EDGE_SIZE, EDGE_MARGIN = 64, 24


def perlin(size, period, seed, octaves=4, persistence=.5):
    """Tileable fractal Perlin noise, roughly in [-1, 1]."""
    gen = np.random.default_rng(seed)
    total = np.zeros((size, size))
    amplitude, norm = 1.0, 0.0
    for _ in range(octaves):
        angles = gen.uniform(0, 2 * np.pi, (period, period))
        gx, gy = np.cos(angles), np.sin(angles)
        coords = np.arange(size) * period / size
        x, y = np.meshgrid(coords, coords)
        x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
        fx, fy = x - x0, y - y0
        x1, y1 = (x0 + 1) % period, (y0 + 1) % period
        x0, y0 = x0 % period, y0 % period

        def dot(ix, iy, dx, dy):
            return gx[iy, ix] * dx + gy[iy, ix] * dy

        u = fx * fx * fx * (fx * (fx * 6 - 15) + 10)
        v = fy * fy * fy * (fy * (fy * 6 - 15) + 10)
        top = dot(x0, y0, fx, fy) * (1 - u) + dot(x1, y0, fx - 1, fy) * u
        bottom = dot(x0, y1, fx, fy - 1) * (1 - u) + dot(x1, y1, fx - 1, fy - 1) * u
        total += amplitude * (top * (1 - v) + bottom * v)
        norm += amplitude
        amplitude *= persistence
        period *= 2
    return total / norm * 1.6


def smoothstep(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def load(folder, asset, kind, size, mode="RGB"):
    path = folder / asset / f"{asset}_1K-JPG_{kind}.jpg"
    if not path.exists():
        return None
    image = Image.open(path).convert(mode).resize((size, size), Image.LANCZOS)
    return np.asarray(image, float) / 255


def bake(folder, asset, size, target, hue, gloss, panes):
    color = load(folder, asset, "Color", size)
    if hue is not None:
        shade = (color * [.299, .587, .114]).sum(axis=2, keepdims=True)
        color = np.clip(shade / max(shade.mean(), 1e-6) * np.array(hue) * .9 + color * .1, 0, 1)
    normal = load(folder, asset, "NormalGL", size) * 2 - 1
    rough = load(folder, asset, "Roughness", size, "L")
    metal = load(folder, asset, "Metalness", size, "L")
    ao = load(folder, asset, "AmbientOcclusion", size, "L")
    opacity = load(folder, asset, "Opacity", size, "L")
    metal = np.zeros((size, size)) if metal is None else metal
    ao = np.ones((size, size)) if ao is None else ao
    # GL normals point y up; the image's y runs down.
    n = np.dstack([normal[..., 0], -normal[..., 1], normal[..., 2]])
    if panes:
        # Flat polished panes reflect one even gray: each is tilted a little
        # and gently bowed, so each catches the light differently.
        gen = np.random.default_rng(7)
        cells = size // panes
        tilt = gen.normal(0, .07, (cells, cells, 2))
        y, x = np.mgrid[0:size, 0:size]
        cy, cx = (y // panes) % cells, (x // panes) % cells
        bow = perlin(size, 4, 8, octaves=2) * .12
        n[..., 0] += tilt[cy, cx, 0] + bow
        n[..., 1] += tilt[cy, cx, 1] + np.roll(bow, size // 3, 0)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    light = np.array([-.55, -.6, .58])
    light /= np.linalg.norm(light)
    half = light + [0, 0, 1]
    half /= np.linalg.norm(half)
    nl = np.clip(n @ light, 0, 1)
    nh = np.clip(n @ half, 0, 1)
    shininess = np.clip(2 / np.maximum(rough, .05) ** 4 - 2, 2, 400)
    f0 = .04 * (1 - metal[..., None]) + color * metal[..., None]
    spec = gloss * f0 * np.minimum((shininess + 8) / 8 * nh ** shininess * nl, 6)[..., None]
    diffuse = color * (1 - metal[..., None]) * (.3 + .7 * nl[..., None])
    # Metals have no diffuse: a sky, brighter above, with a broad window up and
    # to the left, stands in for what they reflect.
    sky = .25 + .35 * np.clip(-n[..., 1] * .8 + .4, 0, 1)
    sky = sky + .4 * np.exp(-(((n[..., 0] + .2) / .22) ** 2 + ((n[..., 1] + .22) / .26) ** 2))
    reflect = color * metal[..., None] * (sky * (1 - .6 * rough))[..., None]
    lit = (diffuse + spec + reflect) * ao[..., None]
    luminance = (lit * [.299, .587, .114]).sum(axis=2)
    weight = opacity if opacity is not None else np.ones_like(luminance)
    mean = (luminance * weight).sum() / max(weight.sum(), 1)
    lit = np.clip(lit * (target / max(mean, 1e-6)), 0, 1)
    alpha = opacity if opacity is not None else np.ones((size, size))
    return Image.fromarray((np.dstack([lit, alpha]) * 255 + .5).astype(np.uint8), "RGBA")


def gray(amount):
    # Gray in every channel, so the mask reads the same whichever one the client samples.
    value = (np.clip(amount, 0, 1) * 255 + .5).astype(np.uint8)
    return Image.fromarray(np.dstack([value, value, value, value]), "RGBA")


def noise():
    patches = perlin(NOISE_SIZE, 3, 99, octaves=4)
    vary = np.roll(perlin(NOISE_SIZE, 3, 99, octaves=4), (182, 74), (0, 1))
    return (.35 + .65 * smoothstep((patches + .55) / .9)) * np.clip(.85 + .2 * vary, 0, 1)


def with_noise(image, patches):
    pixels = np.asarray(image, float) / 255
    repeat = NOISE_SIZE // pixels.shape[0]
    pixels = np.tile(pixels, (repeat, repeat, 1))
    pixels[..., 3] *= patches
    return Image.fromarray((pixels * 255 + .5).astype(np.uint8), "RGBA")


def uneven_light(image):
    """Dim the mail in broad patches, its glints most, so the rings don't all shine alike."""
    pixels = np.asarray(image, float) / 255
    base = smoothstep((perlin(NOISE_SIZE, 3, 41, octaves=3) + .5) / 1.0)[..., None]
    shine = smoothstep((perlin(NOISE_SIZE, 4, 57, octaves=3) + .3) / .9)[..., None]
    color = pixels[..., :3]
    glint = np.maximum(color - GLINT_LEVEL, 0)
    pixels[..., :3] = (color - glint) * (.7 + .35 * base) + glint * (.15 + .85 * shine)
    return Image.fromarray((pixels * 255 + .5).astype(np.uint8), "RGBA")


def wrapped_blur(values, radius):
    """A Gaussian blur that wraps around the edges, so a tile stays a tile."""
    size = values.shape[0]
    padded = Image.fromarray((np.tile(np.clip(values, 0, 1), (3, 3)) * 255).astype(np.uint8))
    blurred = np.asarray(padded.filter(ImageFilter.GaussianBlur(radius)), float) / 255
    return blurred[size:2 * size, size:2 * size]


def jewelry(folder, patches):
    shade = (patches - patches.min()) / (patches.max() - patches.min())
    velvet = np.asarray(bake(folder, "Carpet016", NOISE_SIZE, .15, MIDNIGHT, .35, 0), float)[..., :3] / 255
    # Crushed: the pile catches the light in broad patches of its own, from
    # the noise shifted, so they do not line up with the alpha's.
    crush = np.roll(shade, (200, 310), (0, 1))
    velvet = np.clip(velvet * (.65 + .7 * smoothstep((crush - .25) / .6))[..., None], 0, 1)
    metal = np.asarray(bake(folder, "Metal042A", NOISE_SIZE, .26, None, 1.0, 0), float)[..., :3] / 255
    gold = np.clip(metal / max(metal.mean(), 1e-6) * [.75, .55, .22] * 1.1, 0, 1)
    # Paired threads along contours of one smooth octave, which bend rarely
    # and wide; worn thinner in places.
    broad = perlin(NOISE_SIZE, 2, 23, octaves=1)
    gx = (np.roll(broad, -1, 1) - np.roll(broad, 1, 1)) / 2
    gy = (np.roll(broad, -1, 0) - np.roll(broad, 1, 0)) / 2
    slope = np.maximum(np.hypot(gx, gy), 1e-4)
    thread = np.zeros_like(broad)
    for level in (-.35, .05, .45):
        for offset in (0, .028):
            thread = np.maximum(thread, smoothstep((.9 - np.abs(broad - level - offset) / slope) / .8))
    thread *= .45 + .55 * smoothstep((np.roll(shade, (90, 260), (0, 1)) - .3) / .4)
    # A thin shadow beside each thread, cast down and left, so it lies in the pile.
    cast = np.clip(np.roll(wrapped_blur(thread, 1.1), (2, -2), (0, 1)) * 1.6 - thread, 0, 1)
    velvet = velvet * (1 - .7 * cast[..., None])
    amount = thread * .7
    color = velvet * (1 - amount[..., None]) + gold * amount[..., None]
    alpha = np.maximum(patches, amount)
    return Image.fromarray((np.dstack([color, alpha]) * 255 + .5).astype(np.uint8), "RGBA")


def edge():
    # Distance from the inner rectangle, so the corners fade round.
    centers = np.arange(EDGE_SIZE) + .5
    outside = np.maximum(np.maximum(EDGE_MARGIN - centers, centers - (EDGE_SIZE - EDGE_MARGIN)), 0)
    distance = np.hypot(outside[:, None], outside[None, :])
    return gray(1 - smoothstep(distance / EDGE_MARGIN))


def main() -> None:
    parser = ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("materials", type=Path, help="folder with each ambientCG material extracted by name")
    parser.add_argument("--out", type=Path, default=Path(__file__).parent)
    parser.add_argument("--only", nargs="+", help="bake only these (cloth, leather, mail, plate, jewelry, edge)")
    parser.add_argument("--format", choices=FORMATS, default="png")
    args = parser.parse_args()
    wanted = set(args.only or [*MATERIALS, "jewelry", "edge"])
    patches = noise()
    for name, settings in MATERIALS.items():
        if name in wanted:
            image = with_noise(bake(args.materials, *settings), patches)
            if name == "mail":
                image = uneven_light(image)
            save(image, args.out / f"armor-{name}", args.format)
    if "jewelry" in wanted:
        save(jewelry(args.materials, patches), args.out / "armor-jewelry", args.format)
    if "edge" in wanted:
        save(edge(), args.out / "armor-edge", "tga")


if __name__ == "__main__":
    main()
