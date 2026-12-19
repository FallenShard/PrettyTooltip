"""Write the art scripts' images as PNG, TGA, or BLP, the client's own format.

PNG is lossless and the smallest installed for smooth images; the addon must
name its extension. A BLP here is DXT5 with a full mip chain, encoded by quicktex
(pip install quicktex) at its best quality: about a third of a TGA's size on
disk and in video memory, and half of it zipped. DXT5 loses a little; for the
panel textures, drawn at half opacity, it does not show.
"""

import struct
from pathlib import Path

from PIL import Image

FORMATS = ("png", "tga", "blp")

# BLP2 header: magic, type 1 (direct), encoding 2 (DXT), 8-bit alpha, alpha
# type 7 (DXT5), mips, size, 16 mip offsets and sizes, an unused palette.
HEADER_SIZE = 4 + 4 + 4 + 8 + 16 * 4 * 2 + 256 * 4


def _dxt5(image: Image.Image) -> bytes:
    import quicktex
    from quicktex.s3tc.bc3 import BC3Encoder

    raw = quicktex.RawTexture.frombytes(image.tobytes(), image.width, image.height)
    return BC3Encoder(18).encode(raw).tobytes()


def to_blp(image: Image.Image) -> bytes:
    image = image.convert("RGBA")
    width, height = image.size
    if width & (width - 1) or height & (height - 1) or min(width, height) < 4:
        raise ValueError(f"BLP needs power-of-two sides of at least 4, not {width} x {height}")
    levels = [_dxt5(image)]
    while min(image.size) > 4:
        image = image.resize((image.width // 2, image.height // 2), Image.LANCZOS)
        levels.append(_dxt5(image))
    offsets, sizes, position = [], [], HEADER_SIZE
    for level in levels:
        offsets.append(position)
        sizes.append(len(level))
        position += len(level)
    padding = [0] * (16 - len(levels))
    header = b"BLP2" + struct.pack("<I4B2I", 1, 2, 8, 7, 1, width, height)
    header += struct.pack("<16I", *offsets, *padding) + struct.pack("<16I", *sizes, *padding) + bytes(1024)
    return header + b"".join(levels)


def save(image: Image.Image, path: Path, file_format: str = "tga") -> Path:
    """Saves to path with the format's extension, and returns where."""
    path = Path(path).with_suffix("." + file_format)
    if file_format == "blp":
        path.write_bytes(to_blp(image))
    elif file_format == "png":
        image.save(path, optimize=True)
    else:
        image.save(path)
    return path
