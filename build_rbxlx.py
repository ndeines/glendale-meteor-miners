#!/usr/bin/env python3
"""
build_rbxlx.py
Generates GlendaleMeteorMiners.rbxlx — a complete, ready-to-play multiplayer Roblox
Studio place modeled on Glendale, CA (Mark Keppel Elementary to the West,
Nibley Park to the East, Verdugo Foothills to the North, Brand Blvd HQ in the center).
"""

import math
import os
import random
from xml.sax.saxutils import escape

ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
SRC_DIR = os.path.join(ROOT_DIR, "src")
OUT_FILE = os.path.join(ROOT_DIR, "GlendaleMeteorMiners.rbxlx")

# Official Roblox Enum.Material integer tokens
MAT = {
    "Plastic": 256,
    "SmoothPlastic": 272,
    "Neon": 288,
    "Wood": 512,
    "WoodPlanks": 528,
    "Slate": 800,
    "Concrete": 816,
    "Granite": 832,
    "Brick": 848,
    "Cobblestone": 880,
    "Rock": 896,
    "Sandstone": 912,
    "Pavement": 836,
    "DiamondPlate": 1056,
    "Metal": 1088,
    "Grass": 1280,
    "LeafyGrass": 1284,
    "Sand": 1296,
    "Fabric": 1312,
    "Ground": 1360,
    "Asphalt": 1376,
    "Glass": 1568,
}

# Official Roblox Enum.PartType tokens
SHAPE = {
    "Ball": 0,
    "Block": 1,
    "Cylinder": 2,
}

# Official Roblox Enum.NormalId tokens for SurfaceGui.Face
FACE = {
    "Right": 0,
    "Top": 1,
    "Back": 2,
    "Left": 3,
    "Bottom": 4,
    "Front": 5,
}

_ref_counter = 0


def next_ref():
    global _ref_counter
    _ref_counter += 1
    return f"RBX{_ref_counter:08X}"


def color3uint8(r, g, b):
    return (0xFF << 24) | ((r & 0xFF) << 16) | ((g & 0xFF) << 8) | (b & 0xFF)


def cframe_matrix(x, y, z, rx_deg=0.0, ry_deg=0.0, rz_deg=0.0):
    """Returns 3x3 rotation matrix R = Ry * Rx * Rz (standard Roblox Euler YXZ)."""
    rx = math.radians(rx_deg)
    ry = math.radians(ry_deg)
    rz = math.radians(rz_deg)

    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)

    # Ry * Rx * Rz
    r00 = cy * cz + sy * sx * sz
    r01 = -cy * sz + sy * sx * cz
    r02 = sy * cx

    r10 = cx * sz
    r11 = cx * cz
    r12 = -sx

    r20 = -sy * cz + cy * sx * sz
    r21 = sy * sz + cy * sx * cz
    r22 = cy * cx

    return (
        f"<CoordinateFrame name=\"CFrame\">"
        f"<X>{x:.4f}</X><Y>{y:.4f}</Y><Z>{z:.4f}</Z>"
        f"<R00>{r00:.6f}</R00><R01>{r01:.6f}</R01><R02>{r02:.6f}</R02>"
        f"<R10>{r10:.6f}</R10><R11>{r11:.6f}</R11><R12>{r12:.6f}</R12>"
        f"<R20>{r20:.6f}</R20><R21>{r21:.6f}</R21><R22>{r22:.6f}</R22>"
        f"</CoordinateFrame>"
    )


class XmlNode:
    def __init__(self, cls_name, name, props=None, children=None, referent=None):
        self.cls_name = cls_name
        self.name = name
        self.props = props or []
        self.children = children or []
        self.referent = referent or next_ref()

    def add(self, child):
        self.children.append(child)
        return child

    def render(self, indent=1):
        pad = "\t" * indent
        lines = [f'{pad}<Item class="{self.cls_name}" referent="{self.referent}">']
        lines.append(f"{pad}\t<Properties>")
        lines.append(f'{pad}\t\t<string name="Name">{escape(self.name)}</string>')
        for p in self.props:
            lines.append(f"{pad}\t\t{p}")
        lines.append(f"{pad}\t</Properties>")
        for ch in self.children:
            lines.append(ch.render(indent + 1))
        lines.append(f"{pad}</Item>")
        return "\n".join(lines)


def make_folder(name):
    return XmlNode("Folder", name)


def make_part(
    name,
    pos,
    size,
    rgb,
    material="SmoothPlastic",
    shape="Block",
    rot=(0.0, 0.0, 0.0),
    anchored=True,
    can_collide=True,
    transparency=0.0,
    cls_name="Part",
    cast_shadow=None,
):
    if cast_shadow is None:
        cast_shadow = not (transparency > 0.5 or material == "Neon" or (size[1] <= 0.45 and shape == "Block"))
    props = [
        f'<bool name="Anchored">{"true" if anchored else "false"}</bool>',
        f'<bool name="CanCollide">{"true" if can_collide else "false"}</bool>',
        f'<bool name="CastShadow">{"true" if cast_shadow else "false"}</bool>',
        cframe_matrix(pos[0], pos[1], pos[2], rot[0], rot[1], rot[2]),
        f'<Color3uint8 name="Color3uint8">{color3uint8(*rgb)}</Color3uint8>',
        f'<token name="Material">{MAT[material]}</token>',
        f'<float name="Transparency">{transparency:.3f}</float>',
        '<token name="TopSurface">0</token>',
        '<token name="BottomSurface">0</token>',
        '<token name="FrontSurface">0</token>',
        '<token name="BackSurface">0</token>',
        '<token name="LeftSurface">0</token>',
        '<token name="RightSurface">0</token>',
        f'<Vector3 name="size"><X>{size[0]:.4f}</X><Y>{size[1]:.4f}</Y><Z>{size[2]:.4f}</Z></Vector3>',
    ]
    if cls_name == "Part":
        props.append(f'<token name="shape">{SHAPE[shape]}</token>')
    return XmlNode(cls_name, name, props)


def make_wedge(name, pos, size, rgb, material="SmoothPlastic", rot=(0.0, 0.0, 0.0), can_collide=True):
    return make_part(
        name,
        pos,
        size,
        rgb,
        material=material,
        rot=rot,
        can_collide=can_collide,
        cls_name="WedgePart",
    )


def verdugo_ground_y(z):
    """Exact elevation matching GameConfig.GetGroundY(x, z) across all 4 Verdugo Mountain tiers."""
    if z >= -270.0:
        return 0.0
    if z >= -430.0:
        return ((-270.0 - z) / 160.0) * 34.0
    if z >= -530.0:
        return 34.0
    if z >= -730.0:
        return 34.0 + ((-530.0 - z) / 200.0) * 38.0
    return 72.0


def verdugo_slope_m(z):
    """Returns dy/(-dz) slope grade at z (0.0 on flat plateaus, positive on north-rising slopes)."""
    if -430.0 < z < -270.0:
        return 34.0 / 160.0
    if -730.0 < z < -530.0:
        return 38.0 / 200.0
    return 0.0


def hill_basis(m, dx, dz):
    """Returns right-handed orthonormal basis (right, up, fwd) lying flush on a north-rising slope."""
    up_norm = math.hypot(1.0, m)
    up = (0.0, 1.0 / up_norm, m / up_norm)
    fx, fy, fz = dx, -m * dz, dz
    flen = math.sqrt(fx * fx + fy * fy + fz * fz)
    if flen < 1e-6:
        fwd = (0.0, 0.0, 1.0)
    else:
        fwd = (fx / flen, fy / flen, fz / flen)
    right = (
        up[1] * fwd[2] - up[2] * fwd[1],
        up[2] * fwd[0] - up[0] * fwd[2],
        up[0] * fwd[1] - up[1] * fwd[0],
    )
    return right, up, fwd


def make_oriented_part(
    name,
    pos,
    size,
    rgb,
    right,
    up,
    fwd,
    material="Ground",
    shape="Block",
    anchored=True,
    can_collide=False,
    transparency=0.0,
    cast_shadow=False,
):
    cf = (
        f'<CoordinateFrame name="CFrame">'
        f'<X>{pos[0]:.4f}</X><Y>{pos[1]:.4f}</Y><Z>{pos[2]:.4f}</Z>'
        f'<R00>{right[0]:.6f}</R00><R01>{up[0]:.6f}</R01><R02>{fwd[0]:.6f}</R02>'
        f'<R10>{right[1]:.6f}</R10><R11>{up[1]:.6f}</R11><R12>{fwd[1]:.6f}</R12>'
        f'<R20>{right[2]:.6f}</R20><R21>{up[2]:.6f}</R21><R22>{fwd[2]:.6f}</R22>'
        f'</CoordinateFrame>'
    )
    props = [
        f'<bool name="Anchored">{"true" if anchored else "false"}</bool>',
        f'<bool name="CanCollide">{"true" if can_collide else "false"}</bool>',
        f'<bool name="CastShadow">{"true" if cast_shadow else "false"}</bool>',
        cf,
        f'<Color3uint8 name="Color3uint8">{color3uint8(*rgb)}</Color3uint8>',
        f'<token name="Material">{MAT[material]}</token>',
        f'<float name="Transparency">{transparency:.3f}</float>',
        '<token name="TopSurface">0</token>',
        '<token name="BottomSurface">0</token>',
        '<token name="FrontSurface">0</token>',
        '<token name="BackSurface">0</token>',
        '<token name="LeftSurface">0</token>',
        '<token name="RightSurface">0</token>',
        f'<Vector3 name="size"><X>{size[0]:.4f}</X><Y>{size[1]:.4f}</Y><Z>{size[2]:.4f}</Z></Vector3>',
        f'<token name="shape">{SHAPE[shape]}</token>',
    ]
    return XmlNode("Part", name, props)


def add_hill_patch(folder, name, cx, cz, width, length, yaw_deg, rgb, material="LeafyGrass", lift=0.08):
    """Places a thin non-colliding textured ground patch mathematically flush on any hill slope or plateau."""
    m = verdugo_slope_m(cz)
    yaw = math.radians(yaw_deg)
    right, up, fwd = hill_basis(m, math.sin(yaw), math.cos(yaw))
    by = verdugo_ground_y(cz)
    pos = (cx + up[0] * lift, by + up[1] * lift, cz + up[2] * lift)
    folder.add(
        make_oriented_part(
            name,
            pos,
            (width, 0.12, length),
            rgb,
            right,
            up,
            fwd,
            material=material,
            can_collide=False,
            cast_shadow=False,
        )
    )


def add_dirt_road_segment(folder, name, p1, p2, width=20.0, lift=0.20, overlap=5.0):
    """Connects two (x, z) points on the same hillside tier with a flush graded dirt road + sandy crown."""
    x1, z1 = p1
    x2, z2 = p2
    y1, y2 = verdugo_ground_y(z1), verdugo_ground_y(z2)
    cz = 0.5 * (z1 + z2)
    m = verdugo_slope_m(cz)
    dx, dz = x2 - x1, z2 - z1
    dy = y2 - y1
    seg_len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if seg_len < 1.0:
        return
    right, up, fwd = hill_basis(m, dx, dz)
    mx, my, mz = 0.5 * (x1 + x2), 0.5 * (y1 + y2), 0.5 * (z1 + z2)
    # Main graded decomposed-granite dirt fire road
    pos_main = (mx + up[0] * lift, my + up[1] * lift, mz + up[2] * lift)
    folder.add(
        make_oriented_part(
            f"{name}_Dirt",
            pos_main,
            (width, 0.14, seg_len + overlap),
            (172, 134, 92),
            right,
            up,
            fwd,
            material="Ground",
            can_collide=False,
            cast_shadow=False,
        )
    )
    # Lighter sandy center crown for dual-track California motorway realism
    crown_lift = lift + 0.04
    pos_crown = (mx + up[0] * crown_lift, my + up[1] * crown_lift, mz + up[2] * crown_lift)
    folder.add(
        make_oriented_part(
            f"{name}_Crown",
            pos_crown,
            (width * 0.34, 0.10, seg_len + overlap * 0.6),
            (196, 166, 122),
            right,
            up,
            fwd,
            material="Sand",
            can_collide=False,
            cast_shadow=False,
        )
    )


def make_spawn(name, pos, size=(12, 1, 12), rgb=(60, 215, 255)):
    props = [
        '<bool name="Anchored">true</bool>',
        '<bool name="CanCollide">true</bool>',
        '<bool name="Neutral">true</bool>',
        '<int name="Duration">0</int>',
        cframe_matrix(pos[0], pos[1], pos[2]),
        f'<Color3uint8 name="Color3uint8">{color3uint8(*rgb)}</Color3uint8>',
        f'<token name="Material">{MAT["Neon"]}</token>',
        '<token name="TopSurface">0</token>',
        '<token name="BottomSurface">0</token>',
        f'<Vector3 name="size"><X>{size[0]:.4f}</X><Y>{size[1]:.4f}</Y><Z>{size[2]:.4f}</Z></Vector3>',
    ]
    return XmlNode("SpawnLocation", name, props)


def add_surface_sign(part, text, bg_rgb=(24, 34, 58), text_rgb=(255, 235, 95), face="Front"):
    sg = XmlNode(
        "SurfaceGui",
        f"Sign_{face}",
        [
            f'<token name="Face">{FACE[face]}</token>',
            '<token name="SizingMode">1</token>',
            '<Vector2 name="CanvasSize"><X>800</X><Y>220</Y></Vector2>',
            '<bool name="AlwaysOnTop">false</bool>',
        ],
    )
    lbl = XmlNode(
        "TextLabel",
        "Label",
        [
            '<UDim2 name="Size"><XS>1</XS><XO>0</XO><YS>1</YS><YO>0</YO></UDim2>',
            f'<Color3 name="BackgroundColor3"><R>{bg_rgb[0]/255:.4f}</R><G>{bg_rgb[1]/255:.4f}</G><B>{bg_rgb[2]/255:.4f}</B></Color3>',
            '<float name="BackgroundTransparency">0.05</float>',
            f'<Color3 name="TextColor3"><R>{text_rgb[0]/255:.4f}</R><G>{text_rgb[1]/255:.4f}</G><B>{text_rgb[2]/255:.4f}</B></Color3>',
            '<float name="TextStrokeTransparency">0.2</float>',
            f'<string name="Text">{escape(text)}</string>',
            '<bool name="TextScaled">true</bool>',
            '<bool name="TextWrapped">true</bool>',
            '<Font name="FontFace"><Family><url>rbxasset://fonts/families/FredokaOne.json</url></Family><Weight>400</Weight><Style>Normal</Style></Font>',
        ],
    )
    sg.add(lbl)
    part.add(sg)


def make_landmark_sign(folder, name, pos, width, height, text, bg_rgb=(24, 38, 66), text_rgb=(255, 230, 80), rot_y=0.0):
    # Two support posts + signboard with double-sided SurfaceGui
    board = make_part(
        name,
        (pos[0], pos[1] + height / 2 + 4.5, pos[2]),
        (width, height, 1.2),
        bg_rgb,
        material="SmoothPlastic",
        rot=(0, rot_y, 0),
    )
    add_surface_sign(board, text, bg_rgb=bg_rgb, text_rgb=text_rgb, face="Front")
    add_surface_sign(board, text, bg_rgb=bg_rgb, text_rgb=text_rgb, face="Back")
    folder.add(board)

    rad = math.radians(rot_y)
    dx_unit, dz_unit = math.cos(rad), -math.sin(rad)
    for side in (-1, 1):
        px = pos[0] + dx_unit * (width * 0.36 * side)
        pz = pos[2] + dz_unit * (width * 0.36 * side)
        folder.add(
            make_part(
                f"{name}_Post",
                (px, pos[1] + 2.5, pz),
                (1.1, 5.2, 1.1),
                (95, 72, 52),
                material="Wood",
                rot=(0, rot_y, 0),
            )
        )


def make_palm_tree(folder, x, y, z, height=22.0):
    # Classic tall Glendale California Fan Palm!
    folder.add(
        make_part(
            "PalmTrunk",
            (x, y + height / 2, z),
            (height, 2.0, 2.0),
            (132, 98, 68),
            material="Wood",
            shape="Cylinder",
            rot=(0, 0, 90),
        )
    )
    crown_y = y + height
    # 6 drooping lush palm fronds
    for i in range(6):
        ang = i * 60.0
        rad = math.radians(ang)
        fx = x + math.sin(rad) * 4.5
        fz = z + math.cos(rad) * 4.5
        folder.add(
            make_part(
                "PalmFrond",
                (fx, crown_y + 0.5, fz),
                (2.2, 0.5, 9.5),
                (66, 148, 62),
                material="Grass",
                rot=(-20, ang, 0),
                can_collide=False,
            )
        )


def make_shade_tree(folder, x, y, z, scale=1.0):
    # California Live Oak / Park shade tree (for Nibley Park & Rossmoyne streets!)
    h = 9.0 * scale
    folder.add(
        make_part(
            "OakTrunk",
            (x, y + h / 2, z),
            (h, 2.4 * scale, 2.4 * scale),
            (110, 78, 52),
            material="Wood",
            shape="Cylinder",
            rot=(0, 0, 90),
        )
    )
    folder.add(
        make_part(
            "OakCanopy1",
            (x, y + h + 3.2 * scale, z),
            (12.5 * scale, 8.5 * scale, 12.5 * scale),
            (58, 128, 56),
            material="LeafyGrass",
            shape="Ball",
            can_collide=False,
        )
    )
    folder.add(
        make_part(
            "OakCanopy2",
            (x + 3.0 * scale, y + h + 2.0 * scale, z + 2.0 * scale),
            (8.5 * scale, 6.5 * scale, 8.5 * scale),
            (72, 145, 64),
            material="LeafyGrass",
            shape="Ball",
            can_collide=False,
        )
    )


def make_spanish_house(folder, name, x, z, rot_y=0.0, wall_rgb=(245, 232, 206), has_pool=False):
    """Builds a charming Glendale Spanish-Revival stucco house with terracotta tile roof."""
    w, h, d = 28.0, 14.0, 22.0
    roof_rgb = (182, 82, 54)
    rad = math.radians(rot_y)
    cos_r, sin_r = math.cos(rad), math.sin(rad)

    def local_to_world(lx, ly, lz):
        wx = x + lx * cos_r + lz * sin_r
        wz = z - lx * sin_r + lz * cos_r
        return (wx, ly, wz)

    # Lawn pad
    folder.add(
        make_part(
            f"{name}_Lawn",
            local_to_world(0, 0.1, 0),
            (38, 0.2, 34),
            (92, 160, 72),
            material="Grass",
            rot=(0, rot_y, 0),
        )
    )
    # Main stucco body
    folder.add(
        make_part(
            f"{name}_Walls",
            local_to_world(0, h / 2, 0),
            (w, h, d),
            wall_rgb,
            material="Concrete",
            rot=(0, rot_y, 0),
        )
    )
    # Pitched Spanish terracotta roof (2 WedgeParts meeting at ridge along X)
    folder.add(
        make_wedge(
            f"{name}_RoofA",
            local_to_world(0, h + 3.0, -d / 4 - 0.6),
            (w + 2.4, 6.0, d / 2 + 1.4),
            roof_rgb,
            material="Brick",
            rot=(0, rot_y, 0),
        )
    )
    folder.add(
        make_wedge(
            f"{name}_RoofB",
            local_to_world(0, h + 3.0, d / 4 + 0.6),
            (w + 2.4, 6.0, d / 2 + 1.4),
            roof_rgb,
            material="Brick",
            rot=(0, rot_y + 180, 0),
        )
    )
    # Wooden garage door + front doorway + blue-glass windows
    folder.add(
        make_part(
            f"{name}_GarageDoor",
            local_to_world(-7.0, 4.2, d / 2 + 0.15),
            (10.5, 8.2, 0.4),
            (156, 114, 78),
            material="WoodPlanks",
            rot=(0, rot_y, 0),
        )
    )
    folder.add(
        make_part(
            f"{name}_FrontDoor",
            local_to_world(4.5, 4.2, d / 2 + 0.15),
            (4.0, 8.0, 0.4),
            (112, 68, 42),
            material="Wood",
            rot=(0, rot_y, 0),
        )
    )
    for wx in (-7.0, 4.5, 10.0):
        folder.add(
            make_part(
                f"{name}_Window",
                local_to_world(wx, 10.4, d / 2 + 0.15),
                (3.8, 3.2, 0.35),
                (140, 210, 245),
                material="Glass",
                rot=(0, rot_y, 0),
                transparency=0.25,
            )
        )
    # Concrete driveway
    folder.add(
        make_part(
            f"{name}_Driveway",
            local_to_world(-7.0, 0.14, d / 2 + 6.5),
            (11.5, 0.2, 13.0),
            (196, 194, 186),
            material="Concrete",
            rot=(0, rot_y, 0),
        )
    )
    if has_pool:
        # Sparkling SoCal backyard pool!
        folder.add(
            make_part(
                f"{name}_PoolDeck",
                local_to_world(2, 0.16, -d / 2 - 6.5),
                (18, 0.25, 11),
                (218, 212, 198),
                material="Pavement",
                rot=(0, rot_y, 0),
            )
        )
        folder.add(
            make_part(
                f"{name}_PoolWater",
                local_to_world(2, 0.22, -d / 2 - 6.5),
                (14.5, 0.2, 7.5),
                (45, 195, 245),
                material="Glass",
                rot=(0, rot_y, 0),
                transparency=0.15,
            )
        )


def make_glendale_apartment(
    folder,
    name,
    x,
    z,
    rot_y=0.0,
    stories=2,
    wall_rgb=(242, 236, 222),
    accent_rgb=(36, 152, 156),
    has_pool=False,
):
    """Builds a lightweight 2- or 3-story mid-century Glendale stucco apartment building (28x22 footprint)."""
    w, d = 28.0, 22.0
    floor_h = 10.0
    h = floor_h * stories
    rad = math.radians(rot_y)
    cos_r, sin_r = math.cos(rad), math.sin(rad)

    def local_to_world(lx, ly, lz):
        wx = x + lx * cos_r + lz * sin_r
        wz = z - lx * sin_r + lz * cos_r
        return (wx, ly, wz)

    # Courtyard lawn pad (identical 38x34 footprint so roads & Astro-Pup front yards stay clear)
    folder.add(
        make_part(
            f"{name}_Lawn",
            local_to_world(0, 0.1, 0),
            (38, 0.2, 34),
            (92, 160, 72),
            material="Grass",
            rot=(0, rot_y, 0),
            cast_shadow=False,
        )
    )
    # Concrete entry walkway leading up to the lobby
    folder.add(
        make_part(
            f"{name}_Walkway",
            local_to_world(0.5, 0.14, d / 2 + 6.0),
            (7.5, 0.2, 12.0),
            (204, 200, 192),
            material="Concrete",
            rot=(0, rot_y, 0),
            cast_shadow=False,
        )
    )
    # Main 2- or 3-story stucco body
    folder.add(
        make_part(
            f"{name}_Walls",
            local_to_world(0, h / 2, 0),
            (w, h, d),
            wall_rgb,
            material="Concrete",
            rot=(0, rot_y, 0),
        )
    )
    # Flat mid-century parapet roof trim + compact rooftop HVAC housing
    folder.add(
        make_part(
            f"{name}_RoofParapet",
            local_to_world(0, h + 0.9, 0),
            (w + 1.2, 1.8, d + 1.2),
            accent_rgb,
            material="SmoothPlastic",
            rot=(0, rot_y, 0),
        )
    )
    folder.add(
        make_part(
            f"{name}_RoofHVAC",
            local_to_world(6.0, h + 3.0, -3.5),
            (6.5, 2.4, 5.5),
            (172, 178, 184),
            material="Metal",
            rot=(0, rot_y, 0),
        )
    )
    # Iconic 1960s SoCal vertical stairwell accent fin on front left corner
    folder.add(
        make_part(
            f"{name}_AccentFin",
            local_to_world(-11.4, (h + 2.0) / 2, d / 2 + 0.55),
            (2.8, h + 2.0, 1.1),
            accent_rgb,
            material="SmoothPlastic",
            rot=(0, rot_y, 0),
            can_collide=False,
        )
    )
    # Glass lobby doors + cantilevered Googie entrance canopy
    folder.add(
        make_part(
            f"{name}_LobbyDoor",
            local_to_world(0.5, 4.0, d / 2 + 0.18),
            (6.8, 7.8, 0.4),
            (110, 188, 224),
            material="Glass",
            rot=(0, rot_y, 0),
            transparency=0.22,
            can_collide=False,
            cast_shadow=False,
        )
    )
    folder.add(
        make_part(
            f"{name}_EntryCanopy",
            local_to_world(0.5, 8.4, d / 2 + 2.1),
            (10.5, 0.75, 4.2),
            accent_rgb,
            material="SmoothPlastic",
            rot=(0, rot_y, 0),
            can_collide=False,
        )
    )
    # Ground-floor flanking windows
    for wx in (-7.2, 8.8):
        folder.add(
            make_part(
                f"{name}_WinG",
                local_to_world(wx, 5.0, d / 2 + 0.18),
                (4.6, 3.8, 0.35),
                (142, 206, 238),
                material="Glass",
                rot=(0, rot_y, 0),
                transparency=0.22,
                can_collide=False,
                cast_shadow=False,
            )
        )
    # Story dividers (wrap-around balcony slabs) + upper-story ribbon windows
    for floor_idx in range(1, stories):
        ledge_y = floor_idx * floor_h
        win_y = ledge_y + 5.2
        folder.add(
            make_part(
                f"{name}_BalconyLedge_{floor_idx}",
                local_to_world(0, ledge_y, 0),
                (w + 1.4, 0.7, d + 1.4),
                (224, 220, 210),
                material="Concrete",
                rot=(0, rot_y, 0),
                can_collide=False,
            )
        )
        # Front wide apartment windows
        for wx in (-4.4, 6.8):
            folder.add(
                make_part(
                    f"{name}_WinF_{floor_idx}",
                    local_to_world(wx, win_y, d / 2 + 0.18),
                    (7.4, 4.0, 0.35),
                    (142, 206, 238),
                    material="Glass",
                    rot=(0, rot_y, 0),
                    transparency=0.22,
                    can_collide=False,
                    cast_shadow=False,
                )
            )
        # Back wide apartment windows
        for wx in (-6.5, 6.5):
            folder.add(
                make_part(
                    f"{name}_WinB_{floor_idx}",
                    local_to_world(wx, win_y, -d / 2 - 0.18),
                    (8.4, 4.0, 0.35),
                    (142, 206, 238),
                    material="Glass",
                    rot=(0, rot_y, 0),
                    transparency=0.22,
                    can_collide=False,
                    cast_shadow=False,
                )
            )
        # Left & right side windows so every street perspective shows multi-story floors
        for sx in (-w / 2 - 0.18, w / 2 + 0.18):
            folder.add(
                make_part(
                    f"{name}_WinS_{floor_idx}",
                    local_to_world(sx, win_y, 0),
                    (0.35, 4.0, 11.5),
                    (142, 206, 238),
                    material="Glass",
                    rot=(0, rot_y, 0),
                    transparency=0.22,
                    can_collide=False,
                    cast_shadow=False,
                )
            )
    if has_pool:
        # Courtyard apartment pool (identical rear placement to residential pools)
        folder.add(
            make_part(
                f"{name}_PoolDeck",
                local_to_world(2, 0.16, -d / 2 - 6.5),
                (18, 0.25, 11),
                (218, 212, 198),
                material="Pavement",
                rot=(0, rot_y, 0),
                cast_shadow=False,
            )
        )
        folder.add(
            make_part(
                f"{name}_PoolWater",
                local_to_world(2, 0.22, -d / 2 - 6.5),
                (14.5, 0.2, 7.5),
                (45, 195, 245),
                material="Glass",
                rot=(0, rot_y, 0),
                transparency=0.15,
                cast_shadow=False,
            )
        )


def build_glendale_map(workspace_node):
    gmap = workspace_node.add(make_folder("GlendaleMap"))

    # 1. BASE VALLEY FLOOR (1220 x 1360 studs: West=-610..East=+610, North=-905..South=+460)
    ground_folder = gmap.add(make_folder("GroundAndBounds"))
    ground_folder.add(
        make_part(
            "GlendaleValleyFloor",
            (0, -2.0, 10),
            (1240, 4.0, 940),
            (108, 158, 78),
            material="Grass",
        )
    )
    # Invisible perimeter walls so vehicles can never fall into the void
    for bname, bpos, bsize in [
        ("BoundWest", (-608, 70, -225), (12, 160, 1380)),
        ("BoundEast", (608, 70, -225), (12, 160, 1380)),
        ("BoundNorth", (0, 120, -904), (1240, 160, 12)),
        ("BoundSouth", (0, 35, 455), (1240, 80, 12)),
    ]:
        ground_folder.add(make_part(bname, bpos, bsize, (150, 150, 150), transparency=1.0))

    # Decorative distant Southern Glendale / 134 Freeway low retaining wall along South border
    ground_folder.add(
        make_part("SouthRetainingWall", (0, 3.5, 446), (1200, 7.0, 6.0), (185, 180, 170), material="Concrete")
    )

    # 2. EXPANDED VERDUGO MOUNTAINS (Z = -270 to -906, 4 smooth tiers rising to Y = 72!)
    hills = gmap.add(make_folder("VerdugoFoothills"))

    # Tier A: Lower Verdugo Foothills slope (Z=-270.. -430, Y=0 -> 34, 12.0 deg grade)
    hills.add(
        make_wedge(
            "VerdugoSlopeLower",
            (0, 17.0, -350.0),
            (1200, 34.0, 160.0),
            (146, 138, 86),
            material="Grass",
            rot=(0, 180, 0),
        )
    )
    # Tier B: Mid-Ridge Chaparral Terrace (Z=-430..-530, flat Y=34)
    hills.add(
        make_part(
            "VerdugoMidTerrace",
            (0, 17.0, -480.0),
            (1200, 34.0, 100.0),
            (134, 128, 82),
            material="LeafyGrass",
        )
    )
    # Tier C: Upper Verdugo Mountain climb (Z=-530..-730, Y=34 -> 72, gentle 10.7 deg grade)
    hills.add(
        make_part(
            "VerdugoSlopeUpperBase",
            (0, 17.0, -630.0),
            (1200, 34.0, 200.0),
            (118, 110, 88),
            material="Rock",
        )
    )
    hills.add(
        make_wedge(
            "VerdugoSlopeUpper",
            (0, 53.0, -630.0),
            (1200, 38.0, 200.0),
            (142, 128, 88),
            material="Ground",
            rot=(0, 180, 0),
        )
    )
    # Tier D: High Verdugo Summit Plateau (Z=-730..-906, flat Y=72 overlooking all of Glendale!)
    hills.add(
        make_part(
            "VerdugoSummitPlateau",
            (0, 36.0, -818.0),
            (1200, 72.0, 176.0),
            (142, 134, 94),
            material="Grass",
        )
    )

    # Dramatic multi-toned Verdugo mountain backdrop peaks behind the summit boundary!
    backdrop_peaks = [
        (-470, 125, 300, (124, 118, 92), "Rock"),
        (-215, 160, 320, (136, 122, 90), "Sandstone"),
        (35,   175, 340, (118, 114, 94), "Slate"),
        (285,  150, 310, (132, 122, 88), "Rock"),
        (490,  120, 280, (120, 118, 86), "Rock"),
    ]
    for idx, (px, ph, pw, prgb, pmat) in enumerate(backdrop_peaks):
        hills.add(
            make_wedge(
                f"VerdugoPeak{idx}",
                (px, 72.0 + ph / 2.0, -938.0),
                (pw, ph, 86.0),
                prgb,
                material=pmat,
                rot=(0, 180, 0),
                can_collide=False,
            )
        )

    # 2A. ORGANIC GROUND TEXTURE VARIABILITY (Multi-material chaparral, golden grass, shale, granite & ochre scree!)
    textures_folder = hills.add(make_folder("HillsideTextures"))
    rng = random.Random(2026063)
    hill_swatches = [
        ("Grass",      (168, 154, 90)),   # Sun-baked California golden grass
        ("Grass",      (152, 144, 80)),   # Warm hillside dry grass
        ("LeafyGrass", (92, 116, 70)),    # Deep Verdugo sagebrush scrub
        ("LeafyGrass", (108, 128, 82)),   # Coastal chaparral green
        ("Ground",     (160, 128, 90)),   # Dusty ochre fire-break earth
        ("Sand",       (182, 156, 114)),  # Decomposed granite (DG) gravel patch
        ("Sandstone",  (166, 142, 106)),  # Layered ochre foothill rock bed
        ("Rock",       (136, 128, 116)),  # Exposed Verdugo granite shelf
        ("Slate",      (112, 106, 102)),  # Dark canyon shale outcrop
    ]
    # (tier_name, z_min, z_max, count, min_dim, max_dim)
    texture_bands = [
        ("Lower",  -416, -284, 22, 34, 78),
        ("Mid",    -516, -444, 14, 34, 70),
        ("Upper",  -714, -546, 24, 38, 88),
        ("Summit", -886, -746, 18, 36, 82),
    ]
    patch_counter = 0
    for band_name, z_lo, z_hi, count, min_d, max_d in texture_bands:
        for idx in range(count):
            patch_counter += 1
            # Spread evenly across X with natural jitter so no big bare strip remains
            base_x = -540.0 + (1080.0 * (idx + 0.5) / count)
            cx = max(-545.0, min(545.0, base_x + rng.uniform(-38.0, 38.0)))
            pw = rng.uniform(min_d, max_d)
            pl = rng.uniform(min_d * 0.72, max_d * 0.85)
            # Clamp cz so rotated patch corners never cross a slope hinge!
            half_span = 0.5 * math.hypot(pw, pl)
            safe_lo = min(z_hi - 4.0, z_lo + half_span * 0.65)
            safe_hi = max(safe_lo, z_hi - half_span * 0.65)
            cz = rng.uniform(safe_lo, safe_hi)
            yaw = rng.uniform(-75.0, 75.0)
            mat, rgb = hill_swatches[(patch_counter * 7 + idx) % len(hill_swatches)]
            # Staggered vertical lift (0.05..0.11) prevents Z-fighting where organic patches overlap
            lift = 0.05 + (patch_counter % 4) * 0.018
            add_hill_patch(
                textures_folder,
                f"Patch_{band_name}_{idx+1}",
                cx,
                cz,
                pw,
                pl,
                yaw,
                rgb,
                material=mat,
                lift=lift,
            )

    # 2B. VERDUGO MOTORWAY — CONNECTED WINDING DIRT FIRE ROAD NETWORK!
    dirt_roads = hills.add(make_folder("VerdugoDirtRoads"))
    dirt_segments = [
        # Lower Foothill Climbs (connect directly to Kenneth Rd at Z=-268!)
        ("LowerWest",      (-380, -268), (-355, -430), 20.0),
        ("LowerCenter",    (0,    -268), (0,    -430), 22.0),
        ("LowerEast",      (360,  -268), (355,  -430), 20.0),
        # Mid-Ridge Crossroads Terrace (Y=34)
        ("MidEntryW",      (-355, -430), (-370, -480), 20.0),
        ("MidEntryC",      (0,    -430), (0,    -480), 22.0),
        ("MidEntryE",      (355,  -430), (370,  -480), 20.0),
        ("MidRidgeW",      (-470, -480), (0,    -480), 20.0),
        ("MidRidgeE",      (0,    -480), (470,  -480), 20.0),
        ("MidExitW",       (-370, -480), (-425, -530), 19.0),
        ("MidExitC",       (0,    -480), (-70,  -530), 20.0),
        ("MidExitE",       (370,  -480), (425,  -530), 19.0),
        # Upper Mountain Switchback Climbs (Z=-530..-730, Y=34 -> 72)
        ("UpperWest1",     (-425, -530), (-255, -630), 19.0),
        ("UpperWest2",     (-255, -630), (-425, -730), 19.0),
        ("UpperCenter1",   (-70,  -530), (85,   -630), 20.0),
        ("UpperCenter2",   (85,   -630), (0,    -730), 20.0),
        ("UpperEast1",     (425,  -530), (260,  -630), 19.0),
        ("UpperEast2",     (260,  -630), (425,  -730), 19.0),
        # High Summit Panorama Motorway & Landmark Spurs (Y=72)
        ("SummitEntryW",   (-425, -730), (-435, -768), 20.0),
        ("SummitEntryC",   (0,    -730), (0,    -768), 22.0),
        ("SummitEntryE",   (425,  -730), (435,  -768), 20.0),
        ("SummitHwyW",     (-465, -768), (0,    -768), 20.0),
        ("SummitHwyE",     (0,    -768), (465,  -768), 20.0),
        ("SpurCrater",     (-435, -768), (-435, -804), 18.0),
        ("SpurObservatory",(0,    -768), (0,    -808), 22.0),
        ("SpurLookout",    (435,  -768), (435,  -804), 18.0),
    ]
    for sname, sp1, sp2, sw in dirt_segments:
        add_dirt_road_segment(dirt_roads, sname, sp1, sp2, width=sw)

    # Rustic wooden trailhead mileposts along key switchback bends (non-colliding, shadow-free!)
    trail_posts = [
        (-368, -280), (14, -280), (374, -280),
        (-386, -468), (16, -468), (386, -468),
        (-240, -630), (100, -630), (245, -630),
        (-452, -756), (18, -756), (452, -756),
    ]
    for idx, (tx, tz) in enumerate(trail_posts):
        ty = verdugo_ground_y(tz)
        dirt_roads.add(
            make_part(
                f"TrailPost_{idx+1}",
                (tx, ty + 2.4, tz),
                (0.9, 4.8, 0.9),
                (128, 86, 52),
                material="Wood",
                can_collide=False,
                cast_shadow=False,
            )
        )
        dirt_roads.add(
            make_part(
                f"TrailMarker_{idx+1}",
                (tx, ty + 4.2, tz),
                (1.05, 0.7, 1.05),
                (255, 205, 55),
                material="Neon",
                can_collide=False,
                cast_shadow=False,
            )
        )

    # 2C. STUNT RAMPS (2 Classic Lower Foothill Ramps + 1 Epic 72-Stud Summit Sky-Jump Ramp!)
    for idx, rx in enumerate((-240, 240)):
        hills.add(
            make_part(
                f"StuntRampPier_{idx}",
                (rx, 15.8, -345.0),
                (22, 6.0, 26),
                (118, 110, 96),
                material="Rock",
            )
        )
        hills.add(
            make_wedge(
                f"StuntRamp_{idx}",
                (rx, 22.8, -345.0),
                (22, 8.2, 26),
                (255, 165, 35),
                material="Neon",
                rot=(0, 0, 0),  # Faces South so driving downhill launches you over Glendale!
            )
        )
    # Summit Sky-Jump Ramp perched on the high ridge rim overlooking the entire Glendale valley!
    hills.add(
        make_part(
            "SummitJumpBase",
            (115, 72.5, -738.0),
            (24, 1.2, 28),
            (118, 114, 108),
            material="Rock",
        )
    )
    hills.add(
        make_wedge(
            "SummitSkyJump",
            (115, 77.4, -738.0),
            (22, 8.8, 26),
            (45, 235, 225),
            material="Neon",
            rot=(0, 0, 0),  # Launches South from Y=72 down across the Verdugo Mountains!
        )
    )

    # 2D. VERDUGO BOULDERS & CHAPARRAL SHRUBS (Varied across all 4 hill tiers, clear of dirt roads!)
    boulder_specs = [
        # Lower slope
        (-490, -320, 12, 8, 10), (-150, -330, 10, 7, 9), (145, -340, 11, 7.5, 10), (490, -330, 13, 8.5, 11),
        (-465, -395, 10, 6.5, 9), (-110, -395, 12, 8, 10), (115, -395, 10, 7, 9), (470, -390, 11, 7, 10),
        # Mid-Terrace
        (-520, -455, 14, 9, 12), (-205, -455, 11, 7, 9), (515, -460, 13, 8.5, 11),
        # Upper slope
        (-515, -585, 15, 10, 13), (-165, -600, 13, 8.5, 11), (175, -605, 14, 9, 12), (515, -595, 15, 10, 12),
        (-495, -685, 13, 8.5, 11), (-165, -695, 12, 8, 10), (195, -690, 14, 9, 11), (515, -685, 14, 9.5, 12),
        # Summit rim rocks
        (-545, -805, 16, 11, 14), (-225, -830, 14, 9, 12), (225, -835, 15, 10, 13), (545, -810, 16, 11, 14),
    ]
    for idx, (bx, bz, bw, bh, bd) in enumerate(boulder_specs):
        by = verdugo_ground_y(bz)
        b_rgb = (146, 136, 118) if idx % 3 == 0 else ((128, 122, 112) if idx % 3 == 1 else (158, 138, 108))
        b_mat = "Sandstone" if idx % 3 == 2 else "Rock"
        hills.add(
            make_part(
                f"FoothillBoulder_{idx+1}",
                (bx, by + bh * 0.42, bz),
                (bw, bh, bd),
                b_rgb,
                material=b_mat,
                shape="Ball",
            )
        )
    # Low chaparral sagebrush bushes (non-colliding, shadow-free, natural California hillside color!)
    shrub_spots = [
        (-440, -305), (-295, -365), (-85, -315), (95, -315), (295, -365), (440, -305),
        (-495, -505), (-260, -505), (-95, -455), (275, -505), (495, -505),
        (-340, -575), (-140, -560), (145, -560), (355, -575),
        (-310, -680), (-110, -675), (145, -680), (320, -680),
        (-285, -795), (-165, -795), (175, -795), (295, -795),
    ]
    for idx, (sx, sz) in enumerate(shrub_spots):
        sy = verdugo_ground_y(sz)
        s_rgb = (78, 108, 62) if idx % 2 == 0 else (98, 122, 74)
        hills.add(
            make_part(
                f"ChaparralShrub_{idx+1}",
                (sx, sy + 2.0, sz),
                (8.5, 4.8, 8.0),
                s_rgb,
                material="LeafyGrass",
                shape="Ball",
                can_collide=False,
                cast_shadow=False,
            )
        )

    # 2E. VERDUGO MOTORWAY TRAILHEAD ARCH (Frames Center Fire Road at Y=34 with 20-stud drive-through clearance!)
    arch = hills.add(make_folder("VerdugoTrailheadArch"))
    arch.add(make_part("ArchPostL", (-17, 45.0, -434), (2.4, 22.0, 2.4), (118, 76, 44), material="Wood"))
    arch.add(make_part("ArchPostR", (17, 45.0, -434), (2.4, 22.0, 2.4), (118, 76, 44), material="Wood"))
    arch_beam = make_part("ArchSignBoard", (0, 56.5, -434), (42.0, 7.2, 2.6), (48, 30, 68), material="SmoothPlastic")
    add_surface_sign(arch_beam, "VERDUGO MOUNTAINS\nMOTORWAY • OBSERVATORY • CRATER", bg_rgb=(48, 28, 74), text_rgb=(255, 225, 95), face="Back")
    add_surface_sign(arch_beam, "GLENDALE VALLEY OVERLOOK", bg_rgb=(32, 76, 86), text_rgb=(255, 238, 120), face="Front")
    arch.add(arch_beam)

    # 2F. MID-RIDGE RANGER CAMP & TRAIL CROSSROADS (X=+165, Z=-454, Y=34)
    camp = hills.add(make_folder("MidRidgeRangerCamp"))
    camp.add(make_part("CampPad", (165, 34.15, -454), (44, 0.3, 30), (178, 150, 112), material="Sand", cast_shadow=False))
    # Wooden shade ramada
    for px, pz in [(149, -462), (165, -462), (149, -448), (165, -448)]:
        camp.add(make_part("RamadaPost", (px, 39.5, pz), (1.2, 11.0, 1.2), (122, 82, 48), material="Wood"))
    camp.add(make_part("RamadaRoof", (157, 45.4, -455), (20.0, 1.0, 18.0), (156, 98, 56), material="WoodPlanks"))
    # Camp picnic table & supply crates
    camp.add(make_part("CampTableTop", (157, 37.2, -455), (8.0, 0.6, 4.0), (148, 102, 62), material="WoodPlanks"))
    camp.add(make_part("CampCrateA", (175, 35.8, -461), (3.8, 3.6, 3.8), (196, 138, 56), material="WoodPlanks"))
    camp.add(make_part("CampCrateB", (180, 35.4, -459), (3.0, 2.8, 3.0), (46, 146, 148), material="Metal"))
    # Stone campfire ring with glowing warm embers
    camp.add(make_part("CampfireRing", (176, 34.8, -447), (1.4, 6.2, 6.2), (128, 122, 114), material="Rock", shape="Cylinder", rot=(0, 0, 90)))
    camp.add(make_part("CampfireGlow", (176, 35.1, -447), (0.8, 3.6, 3.6), (255, 128, 35), material="Neon", shape="Cylinder", rot=(0, 0, 90), can_collide=False, cast_shadow=False))
    make_landmark_sign(
        camp,
        "CrossroadsSign",
        (165, 34.0, -440),
        34,
        8,
        "VERDUGO RANGER CAMP\n<-- CRATER | OBSERVATORY ^ | RADIO PEAK -->",
        bg_rgb=(54, 82, 54),
        text_rgb=(255, 236, 120),
        rot_y=180,
    )

    # 2G. DISTANT SPECIAL LOCATION 1: V.S.A. OBSERVATORY PEAK (Center Summit: X=0, Z=-848, Y=72)
    obs = hills.add(make_folder("VSAObservatoryPeak"))
    obs.add(make_part("ObsPlazaDeck", (0, 72.4, -846), (78, 0.8, 68), (218, 214, 204), material="Concrete"))
    obs.add(make_part("ObsTealRing", (0, 72.85, -848), (0.2, 48, 48), (36, 188, 178), material="Neon", shape="Cylinder", rot=(0, 0, 90), can_collide=False, cast_shadow=False))
    # Main cylindrical mid-century observatory drum + white hemispherical dome!
    obs.add(make_part("ObsTowerBase", (0, 84.0, -848), (24.0, 38.0, 38.0), (242, 238, 228), material="Concrete", shape="Cylinder", rot=(0, 0, 90)))
    obs.add(make_part("ObsTrimBand", (0, 95.5, -848), (2.2, 40.2, 40.2), (36, 152, 156), material="SmoothPlastic", shape="Cylinder", rot=(0, 0, 90)))
    obs.add(make_part("ObsDome", (0, 97.5, -848), (38.0, 34.0, 38.0), (248, 248, 252), material="SmoothPlastic", shape="Ball"))
    # Dark dome shutter slit & gleaming brass/silver telescope tube aiming South & skyward!
    obs.add(make_part("ObsShutterSlit", (0, 106.0, -834), (6.5, 16.0, 12.0), (34, 42, 56), material="Metal", rot=(-32, 0, 0), can_collide=False))
    obs.add(make_part("ObsTelescopeTube", (0, 111.0, -830.0), (20.0, 4.6, 4.6), (225, 188, 76), material="Metal", shape="Cylinder", rot=(0, -90, 36), can_collide=False))
    obs.add(make_part("ObsTelescopeLens", (0, 117.0, -821.8), (1.0, 4.2, 4.2), (85, 230, 255), material="Neon", shape="Cylinder", rot=(0, -90, 36), can_collide=False, cast_shadow=False))
    # Side Mission Telemetry Wing + glowing console windows
    obs.add(make_part("ObsControlWing", (-26, 78.5, -848), (22, 13, 18), (228, 232, 236), material="Concrete"))
    obs.add(make_part("ObsWingRoof", (-26, 85.6, -848), (24, 1.4, 20), (36, 152, 156), material="SmoothPlastic"))
    obs.add(make_part("ObsWingGlass", (-26, 79.5, -838.8), (15, 5.2, 0.4), (95, 225, 245), material="Neon", transparency=0.2, can_collide=False, cast_shadow=False))
    # Towering Golden Sky-Beacon Spire (visible all the way from Brand Blvd HQ!)
    obs.add(make_part("ObsBeaconMast", (26, 98.0, -856), (52.0, 2.2, 2.2), (218, 224, 232), material="Metal", shape="Cylinder", rot=(0, 0, 90)))
    obs.add(make_part("ObsBeaconOrb", (26, 126.0, -856), (6.8, 6.8, 6.8), (255, 215, 75), material="Neon", shape="Ball", can_collide=False, cast_shadow=False))
    obs.add(make_part("ObsDishMount", (26, 86.0, -842), (10.0, 2.0, 10.0), (188, 194, 202), material="Metal"))
    obs.add(make_part("ObsRadarDish", (26, 91.0, -840), (2.0, 12.0, 12.0), (242, 244, 248), material="SmoothPlastic", shape="Cylinder", rot=(0, 0, 48), can_collide=False))
    make_landmark_sign(
        obs,
        "ObservatorySign",
        (0, 72.0, -812),
        42,
        9,
        "V.S.A. OBSERVATORY PEAK\nTIER 6 RIFT CORES & SKY-JUMP!",
        bg_rgb=(20, 44, 68),
        text_rgb=(85, 245, 230),
        rot_y=180,
    )

    # 2H. DISTANT SPECIAL LOCATION 2: STARFALL CRATER SANCTUARY (West Summit: X=-440, Z=-848, Y=72)
    crater = hills.add(make_folder("StarfallCraterSanctuary"))
    crater.add(make_part("CraterFloor", (-440, 72.3, -848), (0.6, 76.0, 76.0), (46, 42, 54), material="Slate", shape="Cylinder", rot=(0, 0, 90), cast_shadow=False))
    crater.add(make_part("CraterGlowCore", (-440, 72.65, -848), (0.25, 28.0, 28.0), (225, 75, 235), material="Neon", shape="Cylinder", rot=(0, 0, 90), can_collide=False, cast_shadow=False))
    # Jagged basalt crater rim boulders + glowing Star-Crystal Spires encircling the impact basin!
    for rim_i in range(10):
        ang = rim_i * 36.0
        rad = math.radians(ang)
        rx = -440.0 + math.sin(rad) * 37.0
        rz = -848.0 + math.cos(rad) * 37.0
        # Leave a clear vehicle entrance gap facing South toward the dirt spur!
        if abs(ang) < 25.0 or abs(ang - 360.0) < 25.0:
            continue
        crater.add(
            make_part(
                f"CraterRim_{rim_i}",
                (rx, 77.5, rz),
                (15.0, 12.0, 11.0),
                (64, 58, 72),
                material="Rock",
                rot=(18, ang, 0),
            )
        )
    for cry_i in range(6):
        ang = 35.0 + cry_i * 58.0
        rad = math.radians(ang)
        cx = -440.0 + math.sin(rad) * 28.0
        cz = -848.0 + math.cos(rad) * 28.0
        c_rgb = (245, 80, 235) if cry_i % 2 == 0 else (75, 235, 255)
        crater.add(
            make_part(
                f"StarCrystal_{cry_i}",
                (cx, 81.5, cz),
                (4.2, 18.0, 4.2),
                c_rgb,
                material="Neon",
                rot=(22, ang, 10),
                can_collide=False,
                cast_shadow=False,
            )
        )
    # Crashed Vintage V.S.A. Explorer-9 Space Probe half-buried in the crater center!
    crater.add(make_part("ProbeBody", (-440, 77.0, -848), (11.0, 7.6, 7.6), (220, 224, 232), material="Metal", shape="Cylinder", rot=(0, 30, 62)))
    crater.add(make_part("ProbeGoldFoil", (-437, 79.8, -846), (3.2, 8.2, 8.2), (242, 192, 58), material="Metal", shape="Cylinder", rot=(0, 30, 62)))
    crater.add(make_part("ProbeWingL", (-447, 77.5, -851), (11.0, 0.5, 4.5), (38, 78, 152), material="Glass", rot=(15, 24, -18), can_collide=False))
    crater.add(make_part("ProbeWingR", (-433, 76.2, -845), (10.0, 0.5, 4.5), (38, 78, 152), material="Glass", rot=(-12, 28, 22), can_collide=False))
    crater.add(make_part("ProbeBeacon", (-435, 83.2, -845), (2.6, 2.6, 2.6), (255, 165, 40), material="Neon", shape="Ball", can_collide=False, cast_shadow=False))
    make_landmark_sign(
        crater,
        "CraterSign",
        (-440, 72.0, -808),
        38,
        9,
        "STARFALL CRATER SANCTUARY\nEXPLORER-9 IMPACT SITE!",
        bg_rgb=(66, 22, 86),
        text_rgb=(255, 145, 245),
        rot_y=180,
    )

    # 2I. DISTANT SPECIAL LOCATION 3: TONGVA RADIO PEAK & FIRE LOOKOUT (East Summit: X=+440, Z=-848, Y=72)
    lookout = hills.add(make_folder("TongvaRadioPeak"))
    lookout.add(make_part("LookoutPad", (442, 72.25, -846), (116, 0.5, 66), (176, 154, 122), material="Sand", cast_shadow=False))
    # Iconic Glendale Red-and-White Broadcast Radio Tower (68 studs tall -> tip at Y=142, visible from Nibley Park!)
    lookout.add(make_part("RadioBase", (450, 75.0, -856), (14, 6.0, 14), (168, 166, 160), material="Concrete"))
    for seg_i in range(6):
        seg_w = max(2.2, 8.8 - seg_i * 1.15)
        seg_y = 83.0 + seg_i * 10.0
        seg_rgb = (224, 58, 48) if seg_i % 2 == 0 else (244, 244, 248)
        lookout.add(make_part(f"RadioTowerSeg_{seg_i}", (450, seg_y, -856), (seg_w, 10.0, seg_w), seg_rgb, material="Metal"))
    lookout.add(make_part("RadioDishL", (444, 118.0, -856), (1.8, 7.5, 7.5), (242, 244, 248), material="SmoothPlastic", shape="Cylinder", can_collide=False))
    lookout.add(make_part("RadioDishR", (456, 108.0, -856), (1.8, 7.5, 7.5), (242, 244, 248), material="SmoothPlastic", shape="Cylinder", can_collide=False))
    lookout.add(make_part("RadioAviationBeacon", (450, 140.5, -856), (4.6, 4.6, 4.6), (255, 55, 55), material="Neon", shape="Ball", can_collide=False, cast_shadow=False))
    # Classic Timber Fire Lookout Tower on stilts!
    for lx, lz in [(397, -852), (411, -852), (397, -838), (411, -838)]:
        lookout.add(make_part("LookoutLeg", (lx, 80.5, lz), (1.8, 17.0, 1.8), (116, 78, 46), material="Wood"))
    lookout.add(make_part("LookoutDeck", (404, 89.2, -845), (20.0, 1.2, 20.0), (142, 98, 58), material="WoodPlanks"))
    lookout.add(make_part("LookoutCabin", (404, 94.5, -845), (13.0, 9.5, 13.0), (236, 224, 198), material="WoodPlanks"))
    lookout.add(make_part("LookoutGlassBand", (404, 95.5, -845), (13.4, 3.6, 13.4), (125, 205, 238), material="Glass", transparency=0.25, can_collide=False, cast_shadow=False))
    lookout.add(make_part("LookoutRoof", (404, 100.6, -845), (17.5, 2.6, 17.5), (48, 108, 66), material="SmoothPlastic"))
    # Classic Glendale Hillside Water Tank ("V.S.A. TANK #4")
    lookout.add(make_part("WaterTankBody", (486, 81.0, -834), (18.0, 26.0, 26.0), (156, 172, 184), material="Metal", shape="Cylinder", rot=(0, 0, 90)))
    lookout.add(make_part("WaterTankStripe", (486, 82.0, -834), (3.0, 26.6, 26.6), (36, 166, 162), material="SmoothPlastic", shape="Cylinder", rot=(0, 0, 90), can_collide=False))
    lookout.add(make_part("WaterTankRoof", (486, 90.6, -834), (1.4, 27.4, 27.4), (132, 146, 158), material="Metal", shape="Cylinder", rot=(0, 0, 90)))
    make_landmark_sign(
        lookout,
        "LookoutSign",
        (435, 72.0, -808),
        38,
        9,
        "TONGVA RADIO PEAK\nVERDUGO FIRE LOOKOUT & RELAY!",
        bg_rgb=(118, 46, 26),
        text_rgb=(255, 232, 110),
        rot_y=180,
    )

    # 3. SIMPLIFIED GLENDALE ROAD NETWORK
    roads = gmap.add(make_folder("Roads"))
    road_color = (56, 60, 68)
    sidewalk_color = (206, 204, 198)
    stripe_color = (245, 205, 55)

    def add_ew_road(rname, z, width=26, x_start=-590, x_end=590, median=False):
        length = x_end - x_start
        cx = (x_start + x_end) / 2
        # Sidewalks
        roads.add(make_part(f"{rname}_SW", (cx, 0.08, z), (length, 0.16, width + 8), sidewalk_color, material="Concrete"))
        # Asphalt
        roads.add(make_part(f"{rname}_Asphalt", (cx, 0.14, z), (length, 0.14, width), road_color, material="Asphalt"))
        if median:
            roads.add(make_part(f"{rname}_Median", (cx, 0.24, z), (length - 40, 0.24, 5.0), (88, 152, 72), material="Grass"))
        else:
            for sx in range(int(x_start + 20), int(x_end - 20), 28):
                roads.add(
                    make_part(
                        f"{rname}_Dash",
                        (sx, 0.23, z),
                        (12, 0.05, 0.8),
                        stripe_color,
                        material="SmoothPlastic",
                        can_collide=False,
                    )
                )

    def add_ns_road(rname, x, width=26, z_start=-270, z_end=435, median=False):
        length = z_end - z_start
        cz = (z_start + z_end) / 2
        roads.add(make_part(f"{rname}_SW", (x, 0.08, cz), (width + 8, 0.16, length), sidewalk_color, material="Concrete"))
        roads.add(make_part(f"{rname}_Asphalt", (x, 0.14, cz), (width, 0.14, length), road_color, material="Asphalt"))
        if median:
            # Split median around Brand Blvd HQ plaza
            for seg_z1, seg_z2 in [(-255, -95), (185, 420)]:
                scz = (seg_z1 + seg_z2) / 2
                roads.add(make_part(f"{rname}_Median", (x, 0.24, scz), (5.0, 0.24, seg_z2 - seg_z1), (88, 152, 72), material="Grass"))
        else:
            for sz in range(int(z_start + 20), int(z_end - 20), 28):
                roads.add(
                    make_part(
                        f"{rname}_Dash",
                        (x, 0.23, sz),
                        (0.8, 0.05, 12),
                        stripe_color,
                        material="SmoothPlastic",
                        can_collide=False,
                    )
                )

    # Major Glendale East-West Corridors
    add_ew_road("KennethRd", -260, width=24)
    add_ew_road("MountainSt", -80, width=26, x_start=-590, x_end=375)  # Leads straight into Nibley Park!
    add_ew_road("GlenoaksBlvd", 160, width=32, median=True)            # Iconic palm-lined Glenoaks!
    add_ew_road("StockerSouthRd", 340, width=24)

    # Major Glendale North-South Corridors
    add_ns_road("GlenwoodPacificAve", -380, width=26)   # Borders Mark Keppel Elementary
    add_ns_road("CentralAve", -180, width=24)
    add_ns_road("NorthBrandBlvd", 0, width=34, median=True)  # Grand central spine!
    add_ns_road("RossmoyneVerdugoRd", 220, width=26)
    add_ns_road("DonJoseParkRd", 360, width=22, z_start=-260, z_end=160)  # Borders Nibley Park

    # Glowing Cyan Road Turbo Boost Pads along Mountain St, Glenoaks Blvd & N. Brand Blvd (clear of all median palms!)
    boost_pads = roads.add(make_folder("BoostPads"))
    boost_specs = [
        # (name, x, z, sx, sz, rot_y)
        ("BoostPad_MountainW",  -280,  -80, 22, 14,  0),
        ("BoostPad_MountainE",   280,  -80, 22, 14,  0),
        ("BoostPad_GlenoaksW1", -270,  152, 20, 10,  0),
        ("BoostPad_GlenoaksW2", -270,  168, 20, 10,  0),
        ("BoostPad_GlenoaksE1",  175,  152, 20, 10,  0),
        ("BoostPad_GlenoaksE2",  175,  168, 20, 10,  0),
        ("BoostPad_BrandN1",      -9, -165, 20, 10, 90),
        ("BoostPad_BrandN2",       9, -165, 20, 10, 90),
        ("BoostPad_BrandS1",      -9,  270, 20, 10, 90),
        ("BoostPad_BrandS2",       9,  270, 20, 10, 90),
    ]
    for bname, bx, bz, bsx, bsz, brot in boost_specs:
        bpad = make_part(bname, (bx, 0.28, bz), (bsx, 0.14, bsz), (45, 225, 255), material="Neon", rot=(0, brot, 0), can_collide=False)
        add_surface_sign(bpad, ">> TURBO >>", bg_rgb=(12, 85, 135), text_rgb=(255, 245, 110), face="Top")
        boost_pads.add(bpad)

    # Uphill Verdugo Motorway & Summit Sky-Jump Turbo Boost Pads (flush on hill slopes!)
    hill_boosts = [
        # (name, x, z, dir_x, dir_z, width, length)
        ("BoostPad_VerdugoLowerC",   0.0,   -350.0,   0.0,  -1.0, 14.0, 22.0),
        ("BoostPad_VerdugoUpperC",   7.5,   -580.0, 155.0, -100.0, 14.0, 22.0),
        ("BoostPad_VerdugoUpperW", -340.0,  -580.0, 170.0, -100.0, 14.0, 22.0),
        ("BoostPad_VerdugoUpperE",  342.5,  -580.0, -165.0, -100.0, 14.0, 22.0),
        ("BoostPad_SummitSkyJump",  115.0,  -764.0,   0.0,   1.0, 16.0, 22.0),
    ]
    for bname, bx, bz, dx, dz, bw, bl in hill_boosts:
        m = verdugo_slope_m(bz)
        right, up, fwd = hill_basis(m, dx, dz)
        by = verdugo_ground_y(bz)
        lift = 0.30
        bpos = (bx + up[0] * lift, by + up[1] * lift, bz + up[2] * lift)
        bpad = make_oriented_part(
            bname, bpos, (bw, 0.14, bl), (45, 225, 255), right, up, fwd,
            material="Neon", can_collide=False, cast_shadow=False,
        )
        add_surface_sign(bpad, ">> TURBO >>", bg_rgb=(12, 85, 135), text_rgb=(255, 245, 110), face="Top")
        boost_pads.add(bpad)

    # 4. VERDUGO SPACE AGENCY (V.S.A.) — BRAND BLVD GOOGIE MISSION CONTROL HQ!
    hq = gmap.add(make_folder("BrandBlvdHQ"))
    hq.add(make_part("HQ_PlazaPad", (0, 0.18, 40), (300, 0.3, 160), (226, 222, 212), material="Concrete"))
    hq.add(make_part("HQ_CenterCircle", (0, 0.34, 40), (0.15, 58, 58), (28, 42, 64), material="SmoothPlastic", shape="Cylinder", rot=(0, 0, 90)))
    hq.add(make_part("HQ_GlowRing", (0, 0.33, 40), (0.12, 62, 62), (36, 188, 178), material="Neon", shape="Cylinder", rot=(0, 0, 90), can_collide=False))
    # Mid-Century Atomic Starburst Emblem inlaid into HQ Center Circle!
    for star_rot in (0, 45, 90, 135):
        hq.add(make_part(f"HQ_StarRay_{star_rot}", (0, 0.43, 40), (38, 0.08, 2.2), (245, 190, 65), material="Neon", rot=(0, star_rot, 0), can_collide=False))

    # 4 Multiplayer Spawn Pads around the HQ center circle (Googie Teal!)
    for i, (sx, sz) in enumerate([(-22, 40), (22, 40), (0, 18), (0, 62)]):
        hq.add(make_spawn(f"SpawnPad_{i+1}", (sx, 0.6, sz), size=(10, 0.6, 10), rgb=(36, 188, 178)))

    # V.S.A. Googie Mission Control Building on North side of Plaza (brushed aluminum + alabaster arches!)
    hq.add(make_part("HQ_GarageBack", (0, 13, -24), (86, 26, 22), (212, 218, 226), material="Metal"))
    hq.add(make_part("HQ_GarageTrim", (0, 23.5, -12.6), (88, 2.2, 1.2), (36, 180, 168), material="Neon", can_collide=False))
    hq.add(make_part("HQ_GarageRoof", (0, 27, -18), (94, 2.8, 38), (244, 238, 226), material="SmoothPlastic"))
    # Brushed-aluminum bay pillars + golden accent ribs
    for bx in (-40, -13, 13, 40):
        hq.add(make_part(f"HQ_BayPillar_{bx}", (bx, 11, -2), (3.2, 22, 3.2), (195, 206, 218), material="Metal"))
        hq.add(make_part(f"HQ_BayLight_{bx}", (bx, 11, -0.3), (0.8, 18, 0.6), (36, 205, 195), material="Neon", can_collide=False))

    # Sweeping White Googie Parabolic Roof Arches over the Mission Control Hangar (clean non-intersecting bays!)
    for arch_idx, ax in enumerate((-29.0, 0.0, 29.0)):
        hq.add(make_part(f"HQ_GoogieArchTop_{arch_idx}", (ax, 33.5, -16), (18.0, 2.0, 28), (248, 244, 236), material="SmoothPlastic"))
        hq.add(make_part(f"HQ_GoogieArchL_{arch_idx}", (ax - 10.6, 29.8, -16), (7.4, 2.0, 28), (248, 244, 236), material="SmoothPlastic", rot=(0, 0, 32)))
        hq.add(make_part(f"HQ_GoogieArchR_{arch_idx}", (ax + 10.6, 29.8, -16), (7.4, 2.0, 28), (248, 244, 236), material="SmoothPlastic", rot=(0, 0, -32)))
        hq.add(make_part(f"HQ_ArchGlass_{arch_idx}", (ax, 30.45, -2.5), (17.0, 4.1, 0.8), (120, 215, 225), material="Glass", transparency=0.35, can_collide=False))

    # Iconic Rooftop JPL Deep-Space Radar Dish Tower (animated smoothly by NPCManager!)
    radar = hq.add(make_folder("HQ_Radar"))
    radar.add(make_part("RadarBase", (-29.0, 39.0, -20), (10, 10, 10), (226, 228, 234), material="Metal"))
    radar.add(make_part("RadarCollar", (-29.0, 44.5, -20), (11.5, 1.4, 11.5), (36, 188, 178), material="Neon", can_collide=False))
    radar.add(make_part("RadarDish", (-29.0, 50.5, -20), (2.2, 18, 18), (235, 240, 246), material="Metal", shape="Cylinder", rot=(0, 0, 58)))
    radar.add(make_part("RadarFeed", (-26.62, 54.32, -20), (1.0, 7.5, 1.0), (245, 185, 55), material="Neon", rot=(0, 0, -32), can_collide=False))

    # Glowing Googie Teal Interactive ShopPad (West side of HQ Plaza)
    shop_pad = make_part("ShopPad", (-64, 0.45, 22), (24, 0.5, 24), (36, 195, 188), material="Neon")
    add_surface_sign(shop_pad, "V.S.A. HANGAR & LAB\nUPGRADES", bg_rgb=(20, 44, 68), text_rgb=(255, 245, 215), face="Top")
    hq.add(shop_pad)

    # Glowing Emerald-Gold Drive-In LAUNCH BAY SELL PAD (East side of HQ Plaza!)
    sell_pad = make_part("SellPad", (64, 0.45, 22), (32, 0.5, 32), (50, 225, 145), material="Neon")
    add_surface_sign(sell_pad, "$ V.S.A. LAUNCH BAY SELL $\n+25% AEROSPACE DRIVE-IN!", bg_rgb=(18, 76, 62), text_rgb=(255, 232, 105), face="Top")
    hq.add(sell_pad)

    # Retro-Futuristic Sell Refinery Arch + golden-teal sky beacon!
    hq.add(make_part("SellPillarL", (46, 11, 22), (2.8, 22, 2.8), (212, 220, 230), material="Metal"))
    hq.add(make_part("SellPillarR", (82, 11, 22), (2.8, 22, 2.8), (212, 220, 230), material="Metal"))
    hq.add(make_part("SellTrimL", (46, 11, 23.6), (0.8, 20, 0.6), (55, 235, 155), material="Neon", can_collide=False))
    hq.add(make_part("SellTrimR", (82, 11, 23.6), (0.8, 20, 0.6), (55, 235, 155), material="Neon", can_collide=False))
    sell_sign = make_part("SellSign", (64, 24, 22), (42, 8.5, 2.2), (22, 54, 68), material="SmoothPlastic")
    add_surface_sign(sell_sign, "$ SELL STAR-ORE HERE $", bg_rgb=(22, 54, 68), text_rgb=(255, 222, 85), face="Front")
    add_surface_sign(sell_sign, "$ SELL STAR-ORE HERE $", bg_rgb=(22, 54, 68), text_rgb=(255, 222, 85), face="Back")
    hq.add(sell_sign)
    hq.add(
        make_part(
            "SellSkyBeacon",
            (64, 110, 22),
            (180, 4.5, 4.5),
            (55, 235, 165),
            material="Neon",
            shape="Cylinder",
            rot=(0, 0, 90),
            transparency=0.74,
            can_collide=False,
        )
    )

    # 6 Personal V.S.A. Mission Control Refinery Plots (auto-assigned to players on join!)
    ref_plots = hq.add(make_folder("RefineryPlots"))
    plot_coords = [
        (-76, 94),
        (-30, 94),
        (30, 94),
        (76, 94),
        (-128, 36),
        (128, 36),
    ]
    for idx, (px, pz) in enumerate(plot_coords, start=1):
        ref_plots.add(make_part(f"Plot_{idx}", (px, 0.36, pz), (34, 0.4, 30), (62, 70, 86), material="Concrete"))
        ref_plots.add(make_part(f"PlotTrim_{idx}", (px, 0.38, pz), (35.2, 0.25, 31.2), (36, 195, 188), material="Neon", can_collide=False))

    # V.S.A. Rooftop Banner Sign (cleanly raised on brushed-aluminum struts above the Googie arches!)
    hq.add(make_part("HQ_SignStrutL", (-29.0, 34.9, -2.2), (1.8, 2.2, 1.8), (195, 206, 218), material="Metal"))
    hq.add(make_part("HQ_SignStrutR", (29.0, 34.9, -2.2), (1.8, 2.2, 1.8), (195, 206, 218), material="Metal"))
    hq_sign = make_part("HQ_MainSign", (0, 40.6, -2.0), (82, 11.5, 2.0), (24, 38, 62), material="SmoothPlastic")
    add_surface_sign(hq_sign, "VERDUGO SPACE AGENCY • BRAND BLVD HQ", bg_rgb=(24, 38, 62), text_rgb=(255, 218, 90), face="Front")
    add_surface_sign(hq_sign, "VERDUGO SPACE AGENCY • BRAND BLVD HQ", bg_rgb=(24, 38, 62), text_rgb=(255, 218, 90), face="Back")
    hq.add(hq_sign)

    # V.S.A. Mission Briefing Board on North-West side of HQ Plaza (readable from both sides!)
    guide_board = make_part("HQ_GuideSign", (-68, 8.5, -16), (36, 13, 1.5), (24, 38, 62), material="SmoothPlastic", rot=(0, -18, 0))
    briefing_text = (
        "V.S.A. MISSION BRIEFING:\n"
        "1. HEAD WEST FOR STAR-ORE -> SELL AT LAUNCH BAY (+25% IN ROVER!)\n"
        "2. UPGRADE YOUR CONTROL BAY & LAUNCH APOLLO-GLENDALE ($500K)!"
    )
    add_surface_sign(guide_board, briefing_text, bg_rgb=(24, 38, 62), text_rgb=(175, 245, 238), face="Front")
    add_surface_sign(guide_board, briefing_text, bg_rgb=(24, 38, 62), text_rgb=(175, 245, 238), face="Back")
    hq.add(guide_board)

    # Mark Keppel V.S.A. Field Science Outpost (Brass Telescope + Rover Table for Dr. Maya Chen!)
    keppel_outpost = hq.add(make_folder("KeppelScienceOutpost"))
    keppel_outpost.add(make_part("ScienceTable", (-418, 2.2, 42), (7, 0.6, 3.6), (242, 236, 222), material="SmoothPlastic"))
    keppel_outpost.add(make_part("TableLegL", (-421, 1.1, 42), (0.6, 2.2, 3.2), (175, 185, 198), material="Metal"))
    keppel_outpost.add(make_part("TableLegR", (-415, 1.1, 42), (0.6, 2.2, 3.2), (175, 185, 198), material="Metal"))
    keppel_outpost.add(make_part("TelescopeTripod", (-412, 2.2, 46), (1.2, 4.4, 1.2), (48, 56, 70), material="Metal"))
    keppel_outpost.add(make_part("TelescopeTube", (-412, 4.8, 45.5), (5.2, 1.1, 1.1), (225, 178, 65), material="Metal", shape="Cylinder", rot=(0, 20, 28)))

    # Nibley Park V.S.A. Seismic Monitor Station (for Scoutmaster Gus!)
    nibley_station = hq.add(make_folder("NibleySeismicStation"))
    nibley_station.add(make_part("SeismicPod", (388, 2.5, -52), (4.5, 5.0, 3.5), (236, 232, 220), material="Metal"))
    nibley_station.add(make_part("SeismicScreen", (388, 3.6, -50.1), (3.4, 2.0, 0.3), (36, 220, 195), material="Neon", can_collide=False))
    nibley_station.add(make_part("SeismicAntenna", (388, 7.5, -52), (0.5, 5.5, 0.5), (245, 185, 55), material="Metal"))

    # 5. WEST ANCHOR — MARK KEPPEL ELEMENTARY CAMPUS (X = -580..-400, Z = -170..+145)
    keppel = gmap.add(make_folder("MarkKeppelSchool"))
    # Campus base yard
    keppel.add(make_part("Keppel_CampusGround", (-490, 0.1, -15), (175, 0.2, 315), (105, 168, 78), material="Grass"))

    # Iconic California Spanish-Mission School Buildings (cream stucco + red tile roofs)
    stucco = (244, 232, 204)
    tile = (186, 78, 50)
    # Main Classroom Wing (along north-east side of campus)
    keppel.add(make_part("Keppel_MainHall", (-465, 10, -105), (115, 20, 26), stucco, material="Concrete"))
    keppel.add(make_wedge("Keppel_RoofA", (-465, 23.5, -112), (120, 7, 15), tile, material="Brick", rot=(0, 0, 0)))
    keppel.add(make_wedge("Keppel_RoofB", (-465, 23.5, -98), (120, 7, 15), tile, material="Brick", rot=(0, 180, 0)))
    # West Arts Magnet Wing
    keppel.add(make_part("Keppel_ArtsWing", (-550, 9, -45), (26, 18, 95), stucco, material="Concrete"))
    keppel.add(make_wedge("Keppel_ArtsRoofA", (-557, 21, -45), (99, 6, 15), tile, material="Brick", rot=(0, 90, 0)))
    keppel.add(make_wedge("Keppel_ArtsRoofB", (-543, 21, -45), (99, 6, 15), tile, material="Brick", rot=(0, -90, 0)))
    # Classroom windows along main hall
    for wx in range(-510, -415, 16):
        keppel.add(make_part("Keppel_Win", (wx, 12, -91.8), (8, 5.5, 0.4), (130, 205, 245), material="Glass", transparency=0.25))
        keppel.add(make_part("Keppel_Door", (wx, 4.2, -91.8), (4, 8.0, 0.4), (42, 118, 148), material="SmoothPlastic"))

    # Schoolyard Blacktop + Basketball Hoops + Four-Square!
    keppel.add(make_part("Keppel_Blacktop", (-470, 0.16, -28), (115, 0.18, 86), (82, 86, 94), material="Asphalt"))
    # Painted bright yellow four-square grid
    for fx, fz, fw, fd in [(-495, -28, 22, 0.7), (-495, -28, 0.7, 22), (-495, -39, 22, 0.7), (-495, -17, 22, 0.7)]:
        keppel.add(make_part("FourSquareLine", (fx, 0.27, fz), (fw, 0.04, fd), (255, 225, 65), can_collide=False))
    # 2 Schoolyard Basketball Hoops
    for hx in (-430, -430):
        pass
    for hz in (-54, -4):
        keppel.add(make_part("SchoolHoopPole", (-428, 6.5, hz), (1.0, 13, 1.0), (190, 195, 205), material="Metal"))
        keppel.add(make_part("SchoolBackboard", (-430, 11.5, hz), (0.6, 4.5, 6.5), (245, 245, 245), material="SmoothPlastic"))
        keppel.add(make_part("SchoolRim", (-432, 10.2, hz), (2.4, 0.35, 2.4), (240, 95, 35), material="Neon"))

    # Grassy Kickball / Soccer Field (South half of Keppel Campus: Z = +25..+135 — prime Starter Meteor Zone!)
    keppel.add(make_part("Keppel_Field", (-485, 0.15, 80), (150, 0.16, 105), (78, 172, 72), material="Grass"))
    # Crisp white field boundary & midfield lines
    for lx, lz, lw, ld in [
        (-485, 34, 136, 0.9), (-485, 126, 136, 0.9),
        (-553, 80, 0.9, 92), (-417, 80, 0.9, 92),
        (-485, 80, 0.9, 92),
    ]:
        keppel.add(make_part("FieldLine", (lx, 0.25, lz), (lw, 0.04, ld), (255, 255, 255), can_collide=False))

    make_landmark_sign(
        keppel,
        "KeppelSign",
        (-402, 0, -100),
        34,
        9,
        "MARK KEPPEL CAMPUS\nSTARDUST METEORS",
        bg_rgb=(28, 72, 124),
        text_rgb=(255, 230, 85),
        rot_y=-90,
    )

    # 6. EAST ANCHOR — NIBLEY PARK (X = +375..+585, Z = -225..+95)
    nibley = gmap.add(make_folder("NibleyPark"))
    # Lush bright park lawn
    nibley.add(make_part("Nibley_MainLawn", (480, 0.12, -65), (205, 0.24, 325), (72, 168, 76), material="Grass"))
    # Winding tan gravel/concrete park pathways
    nibley.add(make_part("Nibley_PathNS", (475, 0.24, -65), (10, 0.12, 290), (218, 206, 182), material="Sand"))
    nibley.add(make_part("Nibley_PathEW", (475, 0.24, -75), (185, 0.12, 10), (218, 206, 182), material="Sand"))

    # 2 Official Nibley Park Tennis Courts (North-West section of park: X=390..505, Z=-215..-142)
    for tc_idx, tcx in enumerate((418, 476)):
        tcz = -178
        # Outer green court & inner blue playing surface
        nibley.add(make_part(f"TennisOuter_{tc_idx}", (tcx, 0.24, tcz), (48, 0.16, 70), (54, 130, 82), material="Concrete"))
        nibley.add(make_part(f"TennisInner_{tc_idx}", (tcx, 0.34, tcz), (34, 0.06, 56), (48, 118, 178), material="SmoothPlastic"))
        # Crisp white tennis lines
        for lx, lz, lw, ld in [
            (tcx, tcz - 28, 34, 0.5), (tcx, tcz + 28, 34, 0.5),
            (tcx - 17, tcz, 0.5, 56), (tcx + 17, tcz, 0.5, 56),
            (tcx, tcz - 14, 28, 0.4), (tcx, tcz + 14, 28, 0.4),
            (tcx, tcz, 0.4, 28),
        ]:
            nibley.add(make_part("TennisLine", (lx, 0.39, lz), (lw, 0.03, ld), (255, 255, 255), can_collide=False))
        # Tennis net & posts
        nibley.add(make_part(f"TennisNet_{tc_idx}", (tcx, 2.0, tcz), (38, 3.2, 0.35), (242, 245, 250), material="Fabric", transparency=0.3))
        for side in (-19.5, 19.5):
            nibley.add(make_part("NetPost", (tcx + side, 2.2, tcz), (0.8, 4.2, 0.8), (38, 86, 54), material="Metal"))

    # 1 Outdoor Basketball Half-Court (North-East section of Nibley Park: X=545, Z=-178)
    nibley.add(make_part("Nibley_BBallPad", (546, 0.25, -178), (44, 0.18, 46), (176, 176, 174), material="Concrete"))
    nibley.add(make_part("Nibley_BBallKey", (546, 0.36, -190), (14, 0.05, 18), (218, 108, 52), material="SmoothPlastic"))
    nibley.add(make_part("Nibley_HoopPole", (546, 6.5, -199), (1.1, 13, 1.1), (70, 74, 82), material="Metal"))
    nibley.add(make_part("Nibley_Backboard", (546, 11.5, -197), (7.5, 4.8, 0.5), (250, 250, 250), material="SmoothPlastic"))
    nibley.add(make_part("Nibley_Rim", (546, 10.2, -195), (2.4, 0.35, 2.4), (245, 95, 35), material="Neon"))

    # Central Nibley Park Boss Arena Lawn Marker (X=475, Z=-75)
    nibley.add(
        make_part(
            "BossArenaRing",
            (475, 0.32, -75),
            (0.14, 54, 54),
            (255, 205, 55),
            material="Neon",
            shape="Cylinder",
            rot=(0, 0, 90),
            transparency=0.45,
            can_collide=False,
        )
    )

    # 2 Colorful Playgrounds (South half of Nibley Park: Z = +15..+78)
    # Playground 1: Big Kids Climber (5-12) with towers, bridge & bright red slide!
    nibley.add(make_part("PlaySand_Big", (432, 0.24, 42), (62, 0.2, 54), (234, 212, 162), material="Sand"))
    nibley.add(make_part("PlayTowerA", (418, 5.5, 42), (10, 11, 10), (55, 145, 235), material="SmoothPlastic"))
    nibley.add(make_part("PlayRoofA", (418, 12.5, 42), (12, 3, 12), (255, 200, 45), material="SmoothPlastic"))
    nibley.add(make_part("PlayTowerB", (446, 5.5, 42), (10, 11, 10), (240, 85, 75), material="SmoothPlastic"))
    nibley.add(make_part("PlayBridge", (432, 6.2, 42), (18, 1.2, 6), (245, 195, 55), material="WoodPlanks"))
    nibley.add(make_wedge("PlaySlide", (457, 4.5, 42), (5, 8.5, 14), (245, 70, 65), material="SmoothPlastic", rot=(0, -90, 0)))

    # Playground 2: Tot Playground (2-5) & Picnic Tables
    nibley.add(make_part("PlaySand_Tot", (530, 0.24, 42), (52, 0.2, 46), (234, 212, 162), material="Sand"))
    nibley.add(make_part("TotFort", (526, 3.8, 42), (9, 7.5, 9), (80, 205, 120), material="SmoothPlastic"))
    nibley.add(make_wedge("TotSlide", (536, 3.0, 42), (4, 5.5, 10), (255, 195, 45), material="SmoothPlastic", rot=(0, -90, 0)))

    # Picnic Tables under shade trees
    for px, pz in [(410, -18), (435, -18), (520, -18), (545, -18), (485, 40), (485, 62)]:
        nibley.add(make_part("PicnicTop", (px, 3.2, pz), (7.5, 0.6, 3.5), (156, 108, 66), material="WoodPlanks"))
        nibley.add(make_part("PicnicBenchL", (px, 1.8, pz - 2.6), (7.5, 0.5, 1.2), (156, 108, 66), material="WoodPlanks"))
        nibley.add(make_part("PicnicBenchR", (px, 1.8, pz + 2.6), (7.5, 0.5, 1.2), (156, 108, 66), material="WoodPlanks"))

    make_landmark_sign(
        nibley,
        "NibleySign",
        (380, 0, -80),
        34,
        9,
        "NIBLEY PARK\nSOLAR METEORS & BOSS ARENA!",
        bg_rgb=(36, 98, 56),
        text_rgb=(255, 232, 85),
        rot_y=90,
    )

    # 7. GLENDALE NEIGHBORHOOD ARCHITECTURE
    # - Between Mark Keppel (X=-380) and Brand Blvd HQ (X=-180): 2- & 3-story mid-century Glendale apartments!
    # - Rossmoyne, Brand Blvd North/South & West of Keppel: classic California Spanish-Revival homes!
    houses = gmap.add(make_folder("NeighborhoodHouses"))
    palettes = [
        (246, 234, 208),  # Warm California cream
        (244, 218, 192),  # Soft peach stucco
        (248, 238, 190),  # Butter yellow
        (238, 226, 214),  # Sand stucco
        (242, 206, 194),  # Dusty rose terracotta
    ]
    apt_palettes = [
        ((242, 236, 222), (36, 152, 156)),   # Alabaster stucco + Googie teal trim
        ((235, 222, 198), (198, 96, 66)),    # Sunbaked sand + terracotta rust trim
        ((218, 230, 218), (54, 66, 78)),     # Pale sage stucco + charcoal trim
        ((242, 218, 192), (44, 72, 108)),    # Warm apricot + mid-century navy trim
        ((245, 236, 196), (62, 134, 118)),   # Soft buttercream + olive-teal trim
    ]
    apt_story_pattern = [3, 2, 2, 3, 3, 2, 3, 2, 3]
    house_specs = [
        # Mountain St / Kenneth Rd corridor (North-West & North-Central blocks)
        (-310, -210, 0, True),  (-250, -210, 0, False),
        (-310, -135, 180, False), (-250, -135, 180, True),
        (-115, -210, 0, False), (-60, -210, 0, True),
        (60, -210, 0, True),    (125, -210, 0, False),
        (170, -135, 180, False), (105, -135, 180, False),
        # Rossmoyne Spanish Hills (East residential strip between Rossmoyne Rd & Don Jose Dr)
        (285, -210, -90, True), (285, -140, -90, False),
        (285, -15, -90, False), (285, 65, -90, True),
        # Mid-West apartment block (between Pacific/Glenwood & Central Ave)
        (-310, -15, 90, False), (-310, 65, 90, False),
        (-250, 65, -90, True),
        # South of Glenoaks Blvd (classic Glendale neighborhoods)
        (-490, 245, 0, False),  (-300, 245, 0, True),
        (-110, 245, 0, False),  (95, 245, 0, False),
        (295, 245, 0, True),    (465, 245, 0, False),
        (-260, 395, 180, False),(120, 395, 180, False), (430, 395, 180, False),
    ]
    apt_idx = 0
    for i, (hx, hz, rot, pool) in enumerate(house_specs):
        if -380 < hx < -180:
            wall_rgb, accent_rgb = apt_palettes[apt_idx % len(apt_palettes)]
            stories = apt_story_pattern[apt_idx % len(apt_story_pattern)]
            apt_idx += 1
            make_glendale_apartment(
                houses,
                f"GlendaleApt_{apt_idx}",
                hx,
                hz,
                rot_y=rot,
                stories=stories,
                wall_rgb=wall_rgb,
                accent_rgb=accent_rgb,
                has_pool=pool,
            )
        else:
            make_spanish_house(
                houses,
                f"GlendaleHome_{i+1}",
                hx,
                hz,
                rot_y=rot,
                wall_rgb=palettes[i % len(palettes)],
                has_pool=pool,
            )

    # 8. ICONIC GLENDALE PALM TREES & PARK SHADE TREES
    trees = gmap.add(make_folder("TreesAndPalms"))
    # Tall Fan Palms lining N. Brand Blvd!
    for pz in [-240, -190, -140, -105, 195, 245, 295, 385]:
        make_palm_tree(trees, 0, 0.25, pz, height=24.0)
    # Tall Fan Palms lining Glenoaks Blvd median!
    for px in range(-540, 560, 75):
        if abs(px) > 35:
            make_palm_tree(trees, px, 0.25, 160, height=22.0)
    # Palms framing Mark Keppel & HQ Plaza (clear of all 6 Refinery Plots!)
    for px, pz in [(-398, -140), (-398, -50), (-398, 40), (-398, 120), (-108, -28), (108, -28), (-108, 120), (108, 120)]:
        make_palm_tree(trees, px, 0.0, pz, height=21.0)
    # Shady Oak Trees in Nibley Park & Rossmoyne!
    for tx, tz, sc in [
        (394, -120, 1.15), (445, -122, 1.0), (520, -120, 1.1), (566, -110, 1.2),
        (396, -35, 1.1), (566, -35, 1.15), (485, 10, 1.05), (565, 82, 1.1),
        (250, -180, 0.95), (250, 25, 0.95), (-145, -160, 0.95),
    ]:
        make_shade_tree(trees, tx, 0.0, tz, scale=sc)

    # 9. V.S.A. ASTRO-PUP K-9 PATROL TREAT HYDRANTS (AP-03: 5 stations x 3 shadow-free parts = +15 parts!)
    hydrants = gmap.add(make_folder("K9PatrolHydrants"))
    hydrant_spots = [
        ("Hydrant_HQ",          52,   64),
        ("Hydrant_Keppel",    -416,   95),
        ("Hydrant_Nibley",     414,  -28),
        ("Hydrant_Rossmoyne",  250,  -58),
        ("Hydrant_MidRidge",   158, -444),
    ]
    for hname, hx, hz in hydrant_spots:
        hy = verdugo_ground_y(hz)
        # Sleek mid-century teal cylinder body + gold space dome cap + glowing treat ring
        hydrants.add(
            make_part(
                f"{hname}_Body",
                (hx, hy + 2.2, hz),
                (4.4, 2.1, 2.1),
                (36, 178, 172),
                material="Metal",
                shape="Cylinder",
                rot=(0, 0, 90),
                can_collide=False,
                cast_shadow=False,
            )
        )
        hydrants.add(
            make_part(
                f"{hname}_Cap",
                (hx, hy + 4.3, hz),
                (2.2, 2.2, 2.2),
                (248, 198, 68),
                material="Metal",
                shape="Ball",
                can_collide=False,
                cast_shadow=False,
            )
        )
        hydrants.add(
            make_part(
                f"{hname}_GlowRing",
                (hx, hy + 0.3, hz),
                (0.25, 6.2, 6.2),
                (95, 245, 195),
                material="Neon",
                shape="Cylinder",
                rot=(0, 0, 90),
                can_collide=False,
                cast_shadow=False,
            )
        )


def read_script(rel_path):
    full = os.path.join(SRC_DIR, rel_path)
    with open(full, "r", encoding="utf-8") as f:
        return f.read()


def make_script_node(cls_name, name, rel_path):
    code = read_script(rel_path)
    # Safely escape CDATA closing sequence if ever present
    code_safe = code.replace("]]>", "]]]]><![CDATA[>")
    props = [f'<ProtectedString name="Source"><![CDATA[{code_safe}]]></ProtectedString>']
    if cls_name in ("Script", "LocalScript"):
        props.append('<bool name="Disabled">false</bool>')
    return XmlNode(cls_name, name, props)


def build_map_model():
    """Exports the 3D GlendaleMap Folder as assets/GlendaleMap.rbxmx for Rojo."""
    dummy_parent = XmlNode("Workspace", "Dummy")
    build_glendale_map(dummy_parent)
    gmap_node = dummy_parent.children[0]

    os.makedirs(os.path.join(ROOT_DIR, "assets"), exist_ok=True)
    map_file = os.path.join(ROOT_DIR, "assets", "GlendaleMap.rbxmx")
    xml_parts = [
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
        '\t<Meta name="ExplicitAutoJoints">true</Meta>',
        "\t<External>null</External>",
        "\t<External>nil</External>",
        gmap_node.render(indent=1),
        "</roblox>\n",
    ]
    content = "\n".join(xml_parts)
    with open(map_file, "w", encoding="utf-8") as f:
        f.write(content)
    print(f"Generated {map_file} ({len(content):,} bytes)")


def build_place():
    # Export modular 3D map model for Rojo
    build_map_model()

    # Standalone fallback place build (prefer `rojo build` when Rojo is installed)
    ws_cam_ref = next_ref()
    ws = XmlNode(
        "Workspace",
        "Workspace",
        [
            f'<Ref name="CurrentCamera">{ws_cam_ref}</Ref>',
            '<float name="FallenPartsDestroyHeight">-200</float>',
            '<float name="Gravity">196.199997</float>',
            '<bool name="StreamingEnabled">false</bool>',
        ],
    )
    cam = XmlNode(
        "Camera",
        "Camera",
        [
            cframe_matrix(0, 75, 165, -24, 0, 0),
            '<float name="FieldOfView">70</float>',
            '<token name="CameraType">0</token>',
        ],
        referent=ws_cam_ref,
    )
    ws.add(cam)
    build_glendale_map(ws)

    # JPL Golden-Hour Southern California Lighting!
    lighting = XmlNode(
        "Lighting",
        "Lighting",
        [
            '<string name="TimeOfDay">16:45:00</string>',
            '<float name="Brightness">2.6</float>',
            '<Color3 name="Ambient"><R>0.42</R><G>0.38</G><B>0.36</B></Color3>',
            '<Color3 name="OutdoorAmbient"><R>0.62</R><G>0.56</G><B>0.54</B></Color3>',
            '<Color3 name="ColorShift_Top"><R>1.0</R><G>0.84</G><B>0.62</B></Color3>',
            '<bool name="GlobalShadows">true</bool>',
            '<token name="Technology">3</token>',
        ],
    )
    lighting.add(
        XmlNode(
            "Atmosphere",
            "GoldenHourAtmosphere",
            [
                '<float name="Density">0.27</float>',
                '<float name="Offset">0.18</float>',
                '<Color3 name="Color"><R>0.96</R><G>0.82</G><B>0.68</B></Color3>',
                '<Color3 name="Decay"><R>0.58</R><G>0.54</G><B>0.72</B></Color3>',
                '<float name="Glare">0.45</float>',
                '<float name="Haze">1.55</float>',
            ],
        )
    )
    lighting.add(XmlNode("SunRaysEffect", "VerdugoSunRays", ['<bool name="Enabled">true</bool>', '<float name="Intensity">0.14</float>', '<float name="Spread">0.65</float>']))
    lighting.add(XmlNode("BloomEffect", "ArtifactBloom", ['<bool name="Enabled">true</bool>', '<float name="Intensity">0.48</float>', '<float name="Size">20</float>', '<float name="Threshold">1.18</float>']))
    lighting.add(XmlNode("ColorCorrectionEffect", "MidCenturyGrade", ['<bool name="Enabled">true</bool>', '<float name="Brightness">0.02</float>', '<float name="Contrast">0.06</float>', '<float name="Saturation">0.09</float>', '<Color3 name="TintColor"><R>1.0</R><G>0.97</G><B>0.92</B></Color3>']))

    # ReplicatedStorage: GameConfig + SoundConfig + Remotes
    rs = XmlNode("ReplicatedStorage", "ReplicatedStorage")
    rs.add(make_script_node("ModuleScript", "GameConfig", "ReplicatedStorage/GameConfig.lua"))
    rs.add(make_script_node("ModuleScript", "SoundConfig", "ReplicatedStorage/SoundConfig.lua"))
    rs.add(make_script_node("ModuleScript", "HangarPreviewBuilder", "ReplicatedStorage/HangarPreviewBuilder.lua"))
    remotes = rs.add(make_folder("Remotes"))
    for rname in ["MineHit", "FireBlaster", "ShopAction", "SpawnVehicle", "BossAlert", "WorldEvent", "VehicleFire", "VisualFX", "NPCDialogue"]:
        remotes.add(XmlNode("RemoteEvent", rname))

    # ServerScriptService
    sss = XmlNode("ServerScriptService", "ServerScriptService")
    sss.add(make_script_node("ModuleScript", "PlayerState", "ServerScriptService/PlayerState.lua"))
    sss.add(make_script_node("ModuleScript", "CombatBridge", "ServerScriptService/CombatBridge.lua"))
    sss.add(make_script_node("Script", "PlayerDataManager", "ServerScriptService/PlayerDataManager.server.lua"))
    sss.add(make_script_node("Script", "PlotManager", "ServerScriptService/PlotManager.server.lua"))
    sss.add(make_script_node("Script", "NPCManager", "ServerScriptService/NPCManager.server.lua"))
    sss.add(make_script_node("Script", "ToolManager", "ServerScriptService/ToolManager.server.lua"))
    sss.add(make_script_node("Script", "MeteorManager", "ServerScriptService/MeteorManager.server.lua"))
    sss.add(make_script_node("Script", "SlimeBattleManager", "ServerScriptService/SlimeBattleManager.server.lua"))
    sss.add(make_script_node("Script", "VehicleManager", "ServerScriptService/VehicleManager.server.lua"))
    sss.add(make_script_node("Script", "DogWalkingManager", "ServerScriptService/DogWalkingManager.server.lua"))
    sss.add(make_script_node("Script", "WorldEventManager", "ServerScriptService/WorldEventManager.server.lua"))
    sss.add(make_script_node("Script", "SummitLandmarkManager", "ServerScriptService/SummitLandmarkManager.server.lua"))

    # StarterPlayer -> StarterPlayerScripts
    sp = XmlNode("StarterPlayer", "StarterPlayer")
    sps = sp.add(XmlNode("StarterPlayerScripts", "StarterPlayerScripts"))
    sps.add(make_script_node("LocalScript", "ClientHUDAndShop", "StarterPlayerScripts/ClientHUDAndShop.client.lua"))
    sps.add(make_script_node("LocalScript", "VehicleController", "StarterPlayerScripts/VehicleController.client.lua"))
    sps.add(make_script_node("LocalScript", "ToolClient", "StarterPlayerScripts/ToolClient.client.lua"))
    sps.add(make_script_node("LocalScript", "AudioDirector", "StarterPlayerScripts/AudioDirector.client.lua"))
    sp.add(XmlNode("StarterCharacterScripts", "StarterCharacterScripts"))

    # Standard empty services
    starter_gui = XmlNode("StarterGui", "StarterGui")
    starter_pack = XmlNode("StarterPack", "StarterPack")
    sound_service = XmlNode("SoundService", "SoundService")

    xml_parts = [
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
        '\t<Meta name="ExplicitAutoJoints">true</Meta>',
        "\t<External>null</External>",
        "\t<External>nil</External>",
    ]
    for svc in [ws, lighting, rs, sss, starter_gui, starter_pack, sp, sound_service]:
        xml_parts.append(svc.render(indent=1))
    xml_parts.append("</roblox>\n")

    content = "\n".join(xml_parts)
    with open(OUT_FILE, "w", encoding="utf-8") as f:
        f.write(content)

    print(f"Generated {OUT_FILE} ({len(content):,} bytes, {_ref_counter} Roblox instances)")


if __name__ == "__main__":
    build_place()
