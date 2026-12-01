"""Generate the leading markers for magical effects on items.

marker-sword.tga marks a chance on hit, marker-sparkle.tga an enchant,
marker-gear.tga a use effect, and marker-anvil.tga durability:
32 x 32 white shapes, lit from the top left, which the addon tints. They are
drawn at eight times the size and scaled down, for smooth edges at the
11 px they are shown at.
"""

import math
from argparse import ArgumentParser
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

SIZE = 32
SCALE = 8
CANVAS = SIZE * SCALE


def rotate(points, degrees, center):
    angle = math.radians(degrees)
    cos, sin = math.cos(angle), math.sin(angle)
    cx, cy = center
    return [(cx + x * cos - y * sin, cy + x * sin + y * cos) for x, y in points]


def sword() -> Image.Image:
    """A sword pointing up and to the right: blade, crossguard, grip, pommel."""
    mask = Image.new("L", (CANVAS, CANVAS))
    draw = ImageDraw.Draw(mask)
    center = (CANVAS / 2, CANVAS / 2)
    # Drawn pointing up around the origin, then turned 45 degrees.
    blade = [(0, -150), (19, -112), (19, 36), (-19, 36), (-19, -112)]
    guard = [(-58, 36), (58, 36), (58, 64), (-58, 64)]
    grip = [(-14, 64), (14, 64), (14, 116), (-14, 116)]
    for shape in (blade, guard, grip):
        draw.polygon(rotate(shape, 45, center), fill=255)
    pommel = rotate([(0, 136)], 45, center)[0]
    draw.ellipse((pommel[0] - 22, pommel[1] - 22, pommel[0] + 22, pommel[1] + 22), fill=255)
    return mask


def star(draw, cx, cy, outer, inner):
    """A four-pointed star, its points up, down, left, and right."""
    points = []
    for index in range(8):
        radius = outer if index % 2 == 0 else inner
        angle = math.radians(index * 45 - 90)
        points.append((cx + radius * math.cos(angle), cy + radius * math.sin(angle)))
    draw.polygon(points, fill=255)


def sparkle() -> Image.Image:
    """A large star and a small one."""
    mask = Image.new("L", (CANVAS, CANVAS))
    draw = ImageDraw.Draw(mask)
    star(draw, 108, 144, 108, 32)
    star(draw, 204, 60, 52, 18)
    return mask


def gear() -> Image.Image:
    """A gear with eight tapered teeth; with more, they blur together at 11 px."""
    mask = Image.new("L", (CANVAS, CANVAS))
    draw = ImageDraw.Draw(mask)
    center = CANVAS / 2
    teeth, body, root, tip, hole = 8, 84, 78, 120, 34
    step = 2 * math.pi / teeth
    # Each tooth narrows from its root on the body to its tip.
    root_half, tip_half = body * step * 0.275, body * step * 0.17
    for index in range(teeth):
        angle = index * step - math.pi / 2
        ux, uy = math.cos(angle), math.sin(angle)
        tx, ty = -uy, ux
        points = []
        for radius, half, sides in ((root, root_half, (-1, 1)), (tip, tip_half, (1, -1))):
            for side in sides:
                points.append((center + ux * radius + tx * side * half,
                               center + uy * radius + ty * side * half))
        draw.polygon(points, fill=255)
    draw.ellipse((center - body, center - body, center + body, center + body), fill=255)
    draw.ellipse((center - hole, center - hole, center + hole, center + hole), fill=0)
    return mask


def fit(mask: Image.Image, margin: int) -> Image.Image:
    """The shape centered and scaled to fill the canvas but for the margin."""
    shape = mask.crop(mask.getbbox())
    width, height = shape.size
    scale = (CANVAS - 2 * margin) / max(width, height)
    shape = shape.resize((round(width * scale), round(height * scale)), Image.LANCZOS)
    out = Image.new("L", (CANVAS, CANVAS))
    out.paste(shape, ((CANVAS - shape.size[0]) // 2, (CANVAS - shape.size[1]) // 2))
    return out


def anvil() -> Image.Image:
    """An anvil from the side: horn to the left, flat face, narrow waist, wide foot."""
    mask = Image.new("L", (CANVAS, CANVAS))
    draw = ImageDraw.Draw(mask)
    draw.polygon([(0, 60), (70, 48), (70, 100), (36, 86)], fill=255)
    draw.polygon([(70, 40), (250, 40), (250, 84), (232, 100), (70, 100)], fill=255)
    draw.polygon([(112, 100), (214, 100), (196, 150), (130, 150)], fill=255)
    draw.polygon([(96, 150), (230, 150), (250, 196), (76, 196)], fill=255)
    return fit(mask, 10)


def shade(mask: Image.Image) -> Image.Image:
    """White lit from the top left, down to 70 percent at the bottom right."""
    light = Image.new("L", (CANVAS, CANVAS))
    pixels = light.load()
    for y in range(CANVAS):
        for x in range(CANVAS):
            pixels[x, y] = round(255 * (1.0 - 0.3 * (x + y) / (2 * CANVAS)))
    image = Image.merge("RGBA", (light, light, light, mask))
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def main() -> None:
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", type=Path, default=Path(__file__).resolve().parent)
    args = parser.parse_args()
    markers = (
        ("marker-sword.tga", sword()),
        ("marker-sparkle.tga", sparkle()),
        ("marker-gear.tga", gear()),
        ("marker-anvil.tga", anvil()),
    )
    for name, mask in markers:
        target = args.out_dir / name
        shade(mask).save(target)
        print(f"Wrote {target}")


if __name__ == "__main__":
    main()
