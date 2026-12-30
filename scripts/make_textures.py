#!/usr/bin/env python3
"""Generate MatteUI's rounded textures: white TGA files that the addon tints."""

import struct
from pathlib import Path

OUTPUT = Path(__file__).resolve().parent.parent / "MatteUI" / "Media" / "Textures"
SAMPLES = 4

# name suffix: (rounded corners, edges that carry a border line)
SHAPES = {
    "": ({"tl", "tr", "bl", "br"}, {"top", "bottom", "left", "right"}),
    "-top": ({"tl", "tr"}, {"top", "left", "right"}),
    "-bottom": ({"bl", "br"}, {"bottom", "left", "right"}),
    "-middle": (set(), {"top", "left", "right"}),
}


def inside(x, y, box, radius, corners):
    left, top, right, bottom = box
    if not (left <= x <= right and top <= y <= bottom):
        return False
    for name, cx, cy in (("tl", left + radius, top + radius), ("tr", right - radius, top + radius),
                         ("bl", left + radius, bottom - radius), ("br", right - radius, bottom - radius)):
        beyond_x = x < cx if name[1] == "l" else x > cx
        beyond_y = y < cy if name[0] == "t" else y > cy
        if name in corners and beyond_x and beyond_y:
            return (x - cx) ** 2 + (y - cy) ** 2 <= radius ** 2
    return True


def write(name, size, radius, corners, edges=None):
    """Write a filled shape, or only its one-pixel outline when edges are given."""
    outer = (0, 0, size, size)
    if edges is not None:
        inner = (int("left" in edges), int("top" in edges),
                 size - int("right" in edges), size - int("bottom" in edges))
    pixels = bytearray()
    for row in range(size):
        for column in range(size):
            hits = 0
            for sy in range(SAMPLES):
                for sx in range(SAMPLES):
                    x, y = column + (sx + 0.5) / SAMPLES, row + (sy + 0.5) / SAMPLES
                    hit = inside(x, y, outer, radius, corners)
                    if hit and edges is not None:
                        hit = not inside(x, y, inner, radius - 1, corners)
                    hits += hit
            pixels += bytes((255, 255, 255, round(255 * hits / SAMPLES ** 2)))
    # Uncompressed 32-bit TGA with a top-left origin.
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, size, size, 32, 0x28)
    (OUTPUT / f"{name}.tga").write_bytes(header + pixels)


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for suffix, (corners, edges) in SHAPES.items():
        write("fill" + suffix, 32, 6, corners)
        write("ring" + suffix, 32, 6, corners, edges)
    write("mask", 64, 10, SHAPES[""][0])
    write("minimap-mask", 256, 8, SHAPES["-bottom"][0])


if __name__ == "__main__":
    main()
