"""Generate the armor materials drawn on item panels over the DialogueUI paper.

armor-cloth.tga, armor-leather.tga, armor-mail.tga, and armor-plate.tga are
tileable textures baked from CC0 PBR materials by ambientCG (ambientcg.com):
Fabric062, Leather034C, Chainmail004, and MetalPlates004. Each material's
color, normal, roughness, metalness, and ambient occlusion maps are lit from the
top left and darkened to a fixed brightness, so text stays legible over them.
Chainmail's opacity becomes the alpha, so the paper shows between the rings.

armor-noise.tga is a tileable mask of soft noise patches, which keep the
material from reading as an even fill; the addon tiles it over the panel at
an offset the player sets. armor-edge.tga is a soft rectangle the addon
9-slices over the panel, so the material fades out over the same width at
every edge, whatever the panel's size.

Download each material's 1K-JPG zip from ambientCG and extract each into a
folder named after it, then:
python make_armor.py path/to/materials
"""

from argparse import ArgumentParser
from pathlib import Path

import numpy as np
from PIL import Image

# Asset, tile size (sets the detail scale, as the addon draws a texel per
# unit), mean brightness after baking, recolor (None keeps the asset's own),
# highlight strength, and pane size for polished plates (0 for none).
MATERIALS = {
    "cloth": ("Fabric062", 512, .14, (.36, .27, .33), .6, 0),
    "leather": ("Leather034C", 256, .14, None, .5, 0),
    "mail": ("Chainmail004", 256, .15, None, 1.0, 0),
    "plate": ("MetalPlates004", 512, .15, None, 1.0, 64),
}
MASK_SIZE = 256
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
    patches = perlin(MASK_SIZE, 3, 99, octaves=4)
    vary = np.roll(perlin(MASK_SIZE, 3, 99, octaves=4), (91, 37), (0, 1))
    return gray((.35 + .65 * smoothstep((patches + .55) / .9)) * np.clip(.85 + .2 * vary, 0, 1))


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
    args = parser.parse_args()
    for name, settings in MATERIALS.items():
        bake(args.materials, *settings).save(args.out / f"armor-{name}.tga")
    noise().save(args.out / "armor-noise.tga")
    edge().save(args.out / "armor-edge.tga")


if __name__ == "__main__":
    main()
