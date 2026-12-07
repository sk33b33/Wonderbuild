#!/usr/bin/env python3
"""Draws the part palette icons (WB-031): a simple, chunky side view of each part in its toy colour
(thin parts are drawn thicker than they are, so they read at button size).

Run from the repository root:  python3 tools/make_icons.py   (needs Pillow; not shipped)
Writes assets/icons/part_<id>.png (96 x 96, transparent). Colours match the toy materials in
tools/make_meshes.gd; change both together. Drawn here, so there are no third-party assets.
"""
import os
from PIL import Image, ImageDraw

SIZE, SS = 96, 4  # final size, supersampling for smooth edges
COLOURS = {
    "block": (0.98, 0.76, 0.25), "beam": (0.86, 0.61, 0.37), "long_beam": (0.74, 0.50, 0.30),
    "panel": (0.22, 0.68, 0.74), "pillar": (0.95, 0.91, 0.82), "ramp": (0.96, 0.49, 0.40),
    "cart_chassis": (0.88, 0.29, 0.27), "tyre": (0.17, 0.18, 0.22), "hub": (0.99, 0.80, 0.26),
}
OUTLINE = (34, 44, 74, 255)


def rgb(name, shade=1.0):
    r, g, b = COLOURS[name]
    return (int(min(r * shade, 1) * 255), int(min(g * shade, 1) * 255), int(min(b * shade, 1) * 255), 255)


def box(d, xy, colour, radius=10):
    """Rounded block with a darker lower edge, like the toy parts."""
    x0, y0, x1, y1 = [v * SS for v in xy]
    w = 3 * SS
    d.rounded_rectangle((x0, y0, x1, y1), radius * SS, fill=OUTLINE)
    d.rounded_rectangle((x0 + w, y0 + w, x1 - w, y1 - w), (radius - 3) * SS, fill=rgb(colour, 0.8))
    d.rounded_rectangle((x0 + w, y0 + w, x1 - w, y1 - w - 5 * SS), (radius - 3) * SS, fill=rgb(colour))


def wheel(d, cx, cy, r):
    c, k = cx * SS, cy * SS
    for radius, fill in ((r, OUTLINE), (r - 3, rgb("tyre")), (r * 0.48, OUTLINE), (r * 0.48 - 3, rgb("hub"))):
        d.ellipse((c - radius * SS, k - radius * SS, c + radius * SS, k + radius * SS), fill=fill)


def draw(part):
    img = Image.new("RGBA", (SIZE * SS, SIZE * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if part == "block":
        box(d, (18, 18, 78, 78), "block", 12)
    elif part == "beam":
        box(d, (12, 28, 84, 68), "beam", 10)
    elif part == "long_beam":
        box(d, (2, 32, 94, 64), "long_beam", 9)
    elif part == "panel":
        box(d, (6, 36, 90, 60), "panel", 8)
    elif part == "pillar":
        box(d, (30, 4, 66, 92), "pillar", 10)
    elif part == "ramp":
        pts = [(8, 82), (88, 82), (8, 18)]
        d.polygon([(x * SS, y * SS) for x, y in pts], fill=OUTLINE)
        inner = [(14, 77), (75, 77), (14, 31)]
        d.polygon([(x * SS, y * SS) for x, y in inner], fill=rgb("ramp"))
    elif part == "wheel":
        wheel(d, 48, 48, 38)
    elif part == "cart_chassis":
        box(d, (4, 34, 92, 62), "cart_chassis", 8)
        wheel(d, 24, 70, 14)
        wheel(d, 72, 70, 14)
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def toggle(on, faded):
    """Settings switch for the navy panels: a pill with a knob, yellow when on."""
    w, h = 60, 32
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    a = 110 if faded else 255
    track = (255, 204, 61, a) if on else (120, 136, 176, a)
    d.rounded_rectangle((0, 0, w * SS - 1, h * SS - 1), h * SS // 2, fill=(250, 247, 235, a))
    d.rounded_rectangle((3 * SS, 3 * SS, (w - 3) * SS, (h - 3) * SS), (h - 6) * SS // 2, fill=track)
    cx = (w - h / 2) if on else h / 2
    r = h / 2 - 6
    d.ellipse(((cx - r) * SS, (h / 2 - r) * SS, (cx + r) * SS, (h / 2 + r) * SS), fill=(250, 247, 235, a))
    if on:  # a tick, so on/off isn't shown by colour alone
        d.line([((cx - 5) * SS, (h / 2) * SS), ((cx - 1) * SS, (h / 2 + 4) * SS), ((cx + 6) * SS, (h / 2 - 5) * SS)],
               fill=(34, 44, 74, a), width=3 * SS)
    return img.resize((w, h), Image.LANCZOS)


def main():
    os.makedirs("assets/icons", exist_ok=True)
    for on in (True, False):
        for faded in (False, True):
            path = "assets/icons/toggle_%s%s.png" % ("on" if on else "off", "_disabled" if faded else "")
            toggle(on, faded).save(path)
            print(path)
    for part in ["block", "beam", "long_beam", "panel", "ramp", "pillar", "wheel", "cart_chassis"]:
        path = f"assets/icons/part_{part}.png"
        draw(part).save(path)
        print(path)


if __name__ == "__main__":
    main()
