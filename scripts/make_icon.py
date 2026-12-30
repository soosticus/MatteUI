#!/usr/bin/env python3
"""Draw the MatteUI icon: layered matte slabs settling into one accent base.

The slabs widen and brighten toward the bottom, echoing flat matte surfaces
that come together in a single bottom bar. Needs Pillow. Writes the in-game
icon (MatteUI/Media/Icon.tga) and the CurseForge project avatar (docs/icon.png).
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
CANVAS = 1024

# The default "Django-inspired" theme from MatteUI.lua.
BACKGROUND = (9, 26, 20)
BORDER = (46, 94, 74)
ACCENT = (102, 199, 143)

# Left, top, right, bottom on a 512 grid, from the faintest slab down to the base.
SLABS = ((150, 150, 362, 186), (118, 214, 394, 256), (86, 284, 426, 334), (56, 362, 456, 420))


def scale(box):
    return tuple(round(value * CANVAS / 512) for value in box)


def blend(start, end, amount):
    return tuple(round(a + (b - a) * amount) for a, b in zip(start, end))


def draw_icon():
    image = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    unit = CANVAS // 512
    draw.rounded_rectangle(scale((16, 16, 496, 496)), radius=104 * unit, fill=BACKGROUND,
                           outline=BORDER, width=10 * unit)
    for index, box in enumerate(SLABS):
        last = index == len(SLABS) - 1
        color = ACCENT if last else blend(blend(BACKGROUND, BORDER, 0.55), BORDER, index / (len(SLABS) - 2))
        draw.rounded_rectangle(scale(box), radius=(box[3] - box[1]) // 2 * unit, fill=color)
    return image


def main():
    icon = draw_icon()
    media = ROOT / "MatteUI" / "Media" / "Icon.tga"
    icon.resize((64, 64), Image.LANCZOS).save(media)
    docs = ROOT / "docs" / "icon.png"
    icon.resize((400, 400), Image.LANCZOS).save(docs)
    print(f"Wrote {media.relative_to(ROOT)} and {docs.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
