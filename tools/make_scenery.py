#!/usr/bin/env python3
"""Writes WonderBuild's simple scenery scenes from primitive meshes.

Run from the repository root:  python3 tools/make_scenery.py
- scenes/challenges/props_*.tscn: extra ground for challenges (StaticBody3D on the world layer).
- scenes/zones/decor_*.tscn: themed-zone decorations (meshes only: no collision, no shadows,
  so they never get in the way of building and stay cheap to draw).
Everything is made here, so there are no third-party assets.
"""
import os

MATS = {
    "bank": (0.78, 0.66, 0.48), "stone": (0.66, 0.66, 0.70), "water": (0.24, 0.66, 0.86),
    "wood": (0.62, 0.44, 0.30), "stripe": (0.98, 0.85, 0.30), "leaf": (0.30, 0.62, 0.32),
    "petal": (0.98, 0.62, 0.72), "reed": (0.55, 0.68, 0.32), "lily": (0.36, 0.70, 0.40),
    "red": (0.92, 0.36, 0.32), "blue": (0.36, 0.56, 0.95), "yellow": (0.98, 0.82, 0.30),
    "brass": (0.82, 0.64, 0.30), "steel": (0.62, 0.66, 0.72), "cloud": (0.97, 0.97, 1.0),
    "white": (0.95, 0.95, 0.92),
}
# Shared materials saved as resources (WB-029): grass-topped ground whose top is at y = 2,
# matching the island's banks.
EXT_MATS = {"ground2": "res://resources/materials/ground_bank.tres"}


def mesh_res(i, kind, size, mat):
    head = f'[sub_resource type="{ {"box": "BoxMesh", "cyl": "CylinderMesh", "cone": "CylinderMesh", "ball": "SphereMesh"}[kind] }" id="mesh_{i}"]\nmaterial = {f'ExtResource("ext_{mat}")' if mat in EXT_MATS else f'SubResource("mat_{mat}")'}\n'
    if kind == "box":
        return head + f"size = Vector3({size[0]}, {size[1]}, {size[2]})\n"
    if kind in ("cyl", "cone"):
        top = 0.0 if kind == "cone" else size[0]
        return head + f"top_radius = {top}\nbottom_radius = {size[0]}\nheight = {size[1]}\nradial_segments = 12\nrings = 1\n"
    return head + f"radius = {size[0]}\nheight = {size[0] * 2}\nradial_segments = 12\nrings = 6\n"


def basis(rot):
    """rot: None, ('x', deg) or ('z', deg) or ('y', deg)."""
    import math
    if not rot:
        return "1, 0, 0, 0, 1, 0, 0, 0, 1"
    axis, deg = rot
    c, s = round(math.cos(math.radians(deg)), 6), round(math.sin(math.radians(deg)), 6)
    if axis == "x":
        return f"1, 0, 0, 0, {c}, {s}, 0, {-s}, {c}"
    if axis == "z":
        return f"{c}, {s}, 0, {-s}, {c}, 0, 0, 0, 1"
    return f"{c}, 0, {-s}, 0, 1, 0, {s}, 0, {c}"


def scene(path, root, items, solid_default=False):
    """items: (name, kind, center, size, mat[, solid[, rot]])"""
    items = [tuple(it) + (solid_default, None)[len(it) - 5:] if len(it) < 7 else it for it in items]
    mats = sorted({it[4] for it in items if it[4] not in EXT_MATS})
    exts = sorted({it[4] for it in items if it[4] in EXT_MATS})
    subs = [f'[sub_resource type="StandardMaterial3D" id="mat_{m}"]\nalbedo_color = Color({MATS[m][0]}, {MATS[m][1]}, {MATS[m][2]}, 1)\nroughness = {0.15 if m == "water" else 0.8}\n' for m in mats]
    ext_lines = [f'[ext_resource type="Material" path="{EXT_MATS[m]}" id="ext_{m}"]\n' for m in exts]
    nodes = [f'[node name="{root}" type="Node3D"]\n']
    for i, (name, kind, c, size, mat, solid, rot) in enumerate(items):
        subs.append(mesh_res(i, kind, size, mat))
        t = f"Transform3D({basis(rot)}, {c[0]}, {c[1]}, {c[2]})"
        if solid:
            subs.append(f'[sub_resource type="BoxShape3D" id="shape_{i}"]\nsize = Vector3({size[0]}, {size[1]}, {size[2]})\n')
            nodes.append(f'[node name="{name}" type="StaticBody3D" parent="."]\ntransform = {t}\n')
            nodes.append(f'[node name="Mesh" type="MeshInstance3D" parent="{name}"]\nmesh = SubResource("mesh_{i}")\n')
            nodes.append(f'[node name="Collision" type="CollisionShape3D" parent="{name}"]\nshape = SubResource("shape_{i}")\n')
        else:
            nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="."]\ntransform = {t}\ncast_shadow = 0\nmesh = SubResource("mesh_{i}")\n')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        head = f"[gd_scene load_steps={len(subs) + len(ext_lines) + 1} format=3]\n\n"
        f.write(head + ("".join(ext_lines) + "\n" if ext_lines else "") + "\n".join(subs) + "\n" + "\n".join(nodes))
    print(path)


def tree(name, x, z, h=2.2, leaf="leaf"):
    return [(f"{name}Trunk", "cyl", (x, h * 0.3, z), (0.18, h * 0.6), "wood"),
            (f"{name}Top", "ball", (x, h * 0.75, z), (0.8,), leaf)]


def main():
    # --- Challenge ground ---------------------------------------------------------
    scene("scenes/challenges/props_long_crossing.tscn", "LongCrossingProps", [
        ("WestShore", "box", (2.5, 1, 13), (5, 2, 6), "ground2", True),
        ("StepPillar", "box", (10, 1, 13), (1.5, 2, 1.5), "stone", True),
        ("EastShore", "box", (17.5, 1, 13), (5, 2, 6), "ground2", True),
        ("River", "box", (10, 0.02, 13), (10, 0.04, 6), "water", False),
    ])
    scene("scenes/challenges/props_lookout.tscn", "LookoutProps", [
        ("Lookout", "box", (14, 1, 12), (6, 2, 6), "ground2", True),
        ("LookoutRail", "box", (16.85, 2.35, 12), (0.3, 0.7, 6), "wood", True),
    ])
    scene("scenes/challenges/props_delivery.tscn", "DeliveryProps", [
        ("StartLine", "box", (12, 0.01, 4), (6, 0.02, 0.3), "stripe", False),
        ("Lane", "box", (12, 0.005, 9), (6.2, 0.01, 18), "stone", False),
    ])

    # --- Themed zone decorations (edges of the island, visual only) ----------------
    meadow = tree("TreeA", -18, 18) + tree("TreeB", -15.5, 18.5, 1.8) + tree("TreeC", 18, -18, 2.4) + [
        ("FlowerA", "ball", (-12, 0.15, 18.5), (0.2,), "petal"),
        ("FlowerB", "ball", (-11.2, 0.15, 18.8), (0.2,), "yellow"),
        ("FlowerC", "ball", (-17.5, 0.15, 15.5), (0.2,), "petal"),
    ]
    scene("scenes/zones/decor_meadowworks.tscn", "MeadowworksDecor", meadow)
    scene("scenes/zones/decor_waterway.tscn", "WaterwayDecor", [
        ("Dock", "box", (-1.5, 0.15, -18.5), (3, 0.3, 2), "wood"),
        ("DockPostA", "cyl", (-2.8, 0.4, -17.6), (0.1, 0.8), "wood"),
        ("DockPostB", "cyl", (-0.2, 0.4, -17.6), (0.1, 0.8), "wood"),
        ("Boat", "box", (1.8, 0.25, -18.8), (1.2, 0.4, 2.4), "red"),
        ("ReedA", "cyl", (4.5, 0.5, -18.5), (0.06, 1.0), "reed"),
        ("ReedB", "cyl", (4.8, 0.6, -18.2), (0.06, 1.2), "reed"),
        ("ReedC", "cyl", (5.1, 0.45, -18.7), (0.06, 0.9), "reed"),
        ("LilyA", "cyl", (-5, 0.03, -18.6), (0.5, 0.04), "lily"),
        ("LilyB", "cyl", (-6.2, 0.03, -18.1), (0.4, 0.04), "lily"),
    ])
    festival = [
        ("PoleA", "cyl", (-18.5, 1.5, -6), (0.08, 3), "white"),
        ("PoleB", "cyl", (-18.5, 1.5, 6), (0.08, 3), "white"),
        ("Bunting", "box", (-18.5, 2.9, 0), (0.04, 0.04, 12), "white"),
    ]
    for i, z in enumerate(range(-5, 6, 2)):
        festival.append((f"Flag{i}", "cone", (-18.5, 2.65, z), (0.25, 0.45), ["red", "yellow", "blue"][i % 3], False, ("x", 180)))
    festival += [
        ("BalloonA", "ball", (-17.5, 3.6, -3), (0.45,), "red"),
        ("BalloonB", "ball", (-17.8, 3.9, 2.5), (0.45,), "blue"),
        ("BalloonC", "ball", (-17.2, 3.4, 4), (0.45,), "yellow"),
    ]
    scene("scenes/zones/decor_festival_park.tscn", "FestivalParkDecor", festival)
    scene("scenes/zones/decor_skyfoundry.tscn", "SkyFoundryDecor", [
        ("TowerLeg", "cyl", (18.5, 2.5, 4), (0.25, 5), "steel"),
        ("TowerTop", "box", (18.5, 5.1, 4), (1.6, 0.2, 1.6), "steel"),
        ("Beacon", "ball", (18.5, 5.5, 4), (0.3,), "yellow"),
        ("CloudA", "ball", (16, 9, -6), (1.2,), "cloud"),
        ("CloudB", "ball", (17.2, 9.3, -5.2), (0.9,), "cloud"),
        ("Blimp", "ball", (12, 11, 16), (1.0,), "blue"),
    ])
    gears = [("GearPost", "cyl", (18.5, 1.5, -12), (0.12, 3), "steel")]
    for i, (y, r, mat) in enumerate([(2.2, 1.0, "brass"), (1.0, 0.6, "steel")]):
        gears.append((f"Gear{i}", "cyl", (18.3, y, -12 - i * 1.4), (r, 0.2), mat, False, ("z", 90)))
        for t in range(6):
            import math
            a = math.radians(t * 60)
            gears.append((f"Gear{i}Tooth{t}", "box", (18.3, y + math.sin(a) * r, -12 - i * 1.4 + math.cos(a) * r), (0.2, 0.25, 0.25), mat))
    scene("scenes/zones/decor_geargarden.tscn", "GeargardenDecor", gears)


if __name__ == "__main__":
    main()
