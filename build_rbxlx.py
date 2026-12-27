#!/usr/bin/env python3
"""
build_rbxlx.py
Generates GlendaleMeteorMiners.rbxlx — a complete, ready-to-play multiplayer Roblox
Studio place modeled on Glendale, CA (Mark Keppel Elementary to the West,
Nibley Park to the East, Verdugo Foothills to the North, Brand Blvd HQ in the center).
"""

import math
import os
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
):
    props = [
        f'<bool name="Anchored">{"true" if anchored else "false"}</bool>',
        f'<bool name="CanCollide">{"true" if can_collide else "false"}</bool>',
        f'<bool name="CastShadow">{"false" if transparency > 0.5 else "true"}</bool>',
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


def build_glendale_map(workspace_node):
    gmap = workspace_node.add(make_folder("GlendaleMap"))

    # 1. BASE VALLEY FLOOR (1220 x 920 studs: West=-610..East=+610, North=-460..South=+460)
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
        ("BoundWest", (-608, 35, 0), (12, 80, 940)),
        ("BoundEast", (608, 35, 0), (12, 80, 940)),
        ("BoundNorth", (0, 65, -455), (1240, 90, 12)),
        ("BoundSouth", (0, 35, 455), (1240, 80, 12)),
    ]:
        ground_folder.add(make_part(bname, bpos, bsize, (150, 150, 150), transparency=1.0))

    # Decorative distant Southern Glendale / 134 Freeway low retaining wall along South border
    ground_folder.add(
        make_part("SouthRetainingWall", (0, 3.5, 446), (1200, 7.0, 6.0), (185, 180, 170), material="Concrete")
    )

    # 2. VERDUGO FOOTHILLS (North Rim: Z = -270 to -450, smooth driveable slope matching GameConfig.GetGroundY!)
    hills = gmap.add(make_folder("VerdugoFoothills"))
    # Main driveable slope wedge: length 160 (Z=-270 low to Z=-430 high), height 34 (Y=0 to Y=34)
    # WedgePart rises from -Z to +Z by default, so rotate 180 deg around Y to rise toward -Z (North)!
    hills.add(
        make_wedge(
            "VerdugoSlopeMain",
            (0, 17.0, -350.0),
            (1200, 34.0, 160.0),
            (142, 134, 86),
            material="Grass",
            rot=(0, 180, 0),
        )
    )
    # Scenic summit plateau along the top of the Verdugo ridge (Z=-430 to -455, Y=34)
    hills.add(
        make_part(
            "VerdugoSummitPlateau",
            (0, 17.0, -442.5),
            (1200, 34.0, 26.0),
            (132, 124, 82),
            material="Ground",
        )
    )
    # Dramatic decorative mountain peaks behind the northern boundary for California skyline feel!
    for idx, (px, ph, pw) in enumerate([(-430, 95, 290), (-140, 125, 320), (180, 115, 310), (450, 100, 280)]):
        hills.add(
            make_wedge(
                f"VerdugoPeak{idx}",
                (px, 34 + ph / 2, -478),
                (pw, ph, 70),
                (120, 115, 82),
                material="Rock",
                rot=(0, 180, 0),
                can_collide=False,
            )
        )
    # 2 Neon Turbo Stunt Ramps on the foothills (flush north entry at Y=18.7 + solid rock pier under launch!)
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
    # Foothill boulders & chaparral trees
    for bx, bz in [(-490, -320), (-360, -370), (-110, -395), (90, -365), (340, -380), (490, -330)]:
        by = max(0.0, min(1.0, (-270 - bz) / 160.0)) * 34.0
        hills.add(
            make_part(
                "FoothillBoulder",
                (bx, by + 3.5, bz),
                (12, 8, 10),
                (148, 138, 122),
                material="Rock",
                shape="Ball",
            )
        )
    make_landmark_sign(
        hills,
        "VerdugoSign",
        (0, 34.0, -432),
        46,
        10,
        "VERDUGO FOOTHILLS - COSMIC METEORS!",
        bg_rgb=(55, 26, 78),
        text_rgb=(255, 120, 235),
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

    # 4. BRAND BLVD METEOR HQ & MULTIPLAYER GARAGE PLAZA (Widened to X=-150..+150 so all 6 Plots sit flush!)
    hq = gmap.add(make_folder("BrandBlvdHQ"))
    hq.add(make_part("HQ_PlazaPad", (0, 0.18, 40), (300, 0.3, 160), (216, 218, 224), material="Pavement"))
    hq.add(make_part("HQ_CenterCircle", (0, 0.34, 40), (0.15, 58, 58), (44, 54, 82), material="SmoothPlastic", shape="Cylinder", rot=(0, 0, 90)))
    hq.add(make_part("HQ_GlowRing", (0, 0.37, 40), (0.12, 62, 62), (70, 215, 255), material="Neon", shape="Cylinder", rot=(0, 0, 90), can_collide=False))

    # 4 Multiplayer Spawn Pads around the HQ center circle!
    for i, (sx, sz) in enumerate([(-22, 40), (22, 40), (0, 18), (0, 62)]):
        hq.add(make_spawn(f"SpawnPad_{i+1}", (sx, 0.6, sz), size=(10, 0.6, 10), rgb=(65, 215, 255)))

    # HQ Garage Building on the North side of Plaza (3 symmetrical wide bays!)
    hq.add(make_part("HQ_GarageBack", (0, 13, -24), (84, 26, 22), (42, 52, 78), material="Metal"))
    hq.add(make_part("HQ_GarageRoof", (0, 27, -18), (90, 3, 36), (255, 175, 45), material="SmoothPlastic"))
    for bx in (-40, -13, 13, 40):
        hq.add(make_part(f"HQ_BayPillar_{bx}", (bx, 11, -2), (3, 22, 3), (70, 220, 255), material="Neon"))

    # Glowing Cyan Interactive ShopPad (West side of HQ Plaza)
    shop_pad = make_part("ShopPad", (-64, 0.45, 22), (24, 0.5, 24), (60, 195, 255), material="Neon")
    add_surface_sign(shop_pad, "SHOP & GARAGE\nUPGRADES", bg_rgb=(18, 42, 82), text_rgb=(255, 255, 255), face="Top")
    hq.add(shop_pad)

    # Glowing Emerald Drive-In SELL PAD (East side of HQ Plaza — step or drive straight over to cash in!)
    sell_pad = make_part("SellPad", (64, 0.45, 22), (32, 0.5, 32), (55, 235, 110), material="Neon")
    add_surface_sign(sell_pad, "$ SELL METEORS $\n+25% DRIVE-IN BONUS!", bg_rgb=(18, 92, 46), text_rgb=(255, 245, 110), face="Top")
    hq.add(sell_pad)

    # Tall Sell Refinery Arch + soft green sky beacon so kids can spot HQ Sell Pad from across Glendale!
    hq.add(make_part("SellPillarL", (46, 11, 22), (2.6, 22, 2.6), (55, 235, 110), material="Neon"))
    hq.add(make_part("SellPillarR", (82, 11, 22), (2.6, 22, 2.6), (55, 235, 110), material="Neon"))
    sell_sign = make_part("SellSign", (64, 24, 22), (40, 8.5, 2.2), (16, 78, 40), material="SmoothPlastic")
    add_surface_sign(sell_sign, "$ SELL METEOR PIECES HERE $", bg_rgb=(16, 78, 40), text_rgb=(255, 235, 80), face="Front")
    add_surface_sign(sell_sign, "$ SELL METEOR PIECES HERE $", bg_rgb=(16, 78, 40), text_rgb=(255, 235, 80), face="Back")
    hq.add(sell_sign)
    hq.add(
        make_part(
            "SellSkyBeacon",
            (64, 110, 22),
            (180, 4.5, 4.5),
            (60, 245, 115),
            material="Neon",
            shape="Cylinder",
            rot=(0, 0, 90),
            transparency=0.72,
            can_collide=False,
        )
    )

    # 6 Personal HQ Refinery Plots (auto-assigned to players on join by PlotManager!)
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
        ref_plots.add(make_part(f"Plot_{idx}", (px, 0.36, pz), (34, 0.4, 30), (54, 62, 82), material="Concrete"))
        ref_plots.add(make_part(f"PlotTrim_{idx}", (px, 0.38, pz), (35.2, 0.25, 31.2), (65, 200, 255), material="Neon", can_collide=False))

    # HQ Rooftop Banner Sign
    hq_sign = make_part("HQ_MainSign", (0, 35, -2), (76, 12, 2.0), (22, 32, 58), material="SmoothPlastic")
    add_surface_sign(hq_sign, "GLENDALE METEOR MINERS HQ", bg_rgb=(22, 32, 58), text_rgb=(255, 225, 70), face="Front")
    add_surface_sign(hq_sign, "GLENDALE METEOR MINERS HQ", bg_rgb=(22, 32, 58), text_rgb=(255, 225, 70), face="Back")
    hq.add(hq_sign)

    # Helpful Welcome Board on North-West side of HQ Plaza (clear of all 6 Refinery Plots!)
    guide_board = make_part("HQ_GuideSign", (-68, 8.5, -16), (34, 13, 1.5), (26, 36, 62), material="SmoothPlastic", rot=(0, -18, 0))
    add_surface_sign(
        guide_board,
        "1. DRILL METEORS -> SELL AT GREEN PAD (+25% IN VEHICLE!)\n2. UPGRADE YOUR HQ REFINERY PLOT FOR PASSIVE $!\n3. REACH $500K FOR COSMIC REBIRTH MULTIPLIERS!",
        bg_rgb=(26, 36, 62),
        text_rgb=(170, 240, 255),
        face="Front",
    )
    hq.add(guide_board)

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

    # 7. GLENDALE SPANISH-REVIVAL NEIGHBORHOOD HOUSES (Rossmoyne, Mountain St & Glenoaks!)
    houses = gmap.add(make_folder("NeighborhoodHouses"))
    palettes = [
        (246, 234, 208),  # Warm California cream
        (244, 218, 192),  # Soft peach stucco
        (248, 238, 190),  # Butter yellow
        (238, 226, 214),  # Sand stucco
        (242, 206, 194),  # Dusty rose terracotta
    ]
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
        # Mid-West residential block (between Pacific/Glenwood & Central Ave)
        (-310, -15, 90, False), (-310, 65, 90, False),
        (-250, 65, -90, True),
        # South of Glenoaks Blvd (classic Glendale neighborhoods)
        (-490, 245, 0, False),  (-300, 245, 0, True),
        (-110, 245, 0, False),  (95, 245, 0, False),
        (295, 245, 0, True),    (465, 245, 0, False),
        (-260, 395, 180, False),(120, 395, 180, False), (430, 395, 180, False),
    ]
    for i, (hx, hz, rot, pool) in enumerate(house_specs):
        make_spanish_house(houses, f"GlendaleHome_{i+1}", hx, hz, rot_y=rot, wall_rgb=palettes[i % len(palettes)], has_pool=pool)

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

    # Sunny Southern California afternoon Lighting!
    lighting = XmlNode(
        "Lighting",
        "Lighting",
        [
            '<string name="TimeOfDay">14:30:00</string>',
            '<float name="Brightness">2.4</float>',
            '<Color3 name="Ambient"><R>0.38</R><G>0.38</G><B>0.42</B></Color3>',
            '<Color3 name="OutdoorAmbient"><R>0.54</R><G>0.56</G><B>0.62</B></Color3>',
            '<Color3 name="ColorShift_Top"><R>1.0</R><G>0.96</G><B>0.88</B></Color3>',
            '<bool name="GlobalShadows">true</bool>',
            '<token name="Technology">3</token>',  # ShadowMap — crisp & fast on all devices
        ],
    )
    lighting.add(
        XmlNode(
            "Atmosphere",
            "CaliforniaSkyHaze",
            [
                '<float name="Density">0.24</float>',
                '<float name="Offset">0.15</float>',
                '<Color3 name="Color"><R>0.78</R><G>0.89</G><B>1.0</B></Color3>',
                '<Color3 name="Decay"><R>0.68</R><G>0.78</G><B>0.92</B></Color3>',
                '<float name="Glare">0.18</float>',
                '<float name="Haze">1.1</float>',
            ],
        )
    )

    # ReplicatedStorage: GameConfig + Remotes
    rs = XmlNode("ReplicatedStorage", "ReplicatedStorage")
    rs.add(make_script_node("ModuleScript", "GameConfig", "ReplicatedStorage/GameConfig.lua"))
    remotes = rs.add(make_folder("Remotes"))
    for rname in ["MineHit", "FireBlaster", "ShopAction", "SpawnVehicle", "BossAlert", "WorldEvent", "VehicleFire", "VisualFX"]:
        remotes.add(XmlNode("RemoteEvent", rname))

    # ServerScriptService
    sss = XmlNode("ServerScriptService", "ServerScriptService")
    sss.add(make_script_node("ModuleScript", "PlayerState", "ServerScriptService/PlayerState.lua"))
    sss.add(make_script_node("ModuleScript", "CombatBridge", "ServerScriptService/CombatBridge.lua"))
    sss.add(make_script_node("Script", "PlayerDataManager", "ServerScriptService/PlayerDataManager.server.lua"))
    sss.add(make_script_node("Script", "PlotManager", "ServerScriptService/PlotManager.server.lua"))
    sss.add(make_script_node("Script", "ToolManager", "ServerScriptService/ToolManager.server.lua"))
    sss.add(make_script_node("Script", "MeteorManager", "ServerScriptService/MeteorManager.server.lua"))
    sss.add(make_script_node("Script", "SlimeBattleManager", "ServerScriptService/SlimeBattleManager.server.lua"))
    sss.add(make_script_node("Script", "VehicleManager", "ServerScriptService/VehicleManager.server.lua"))
    sss.add(make_script_node("Script", "DogWalkingManager", "ServerScriptService/DogWalkingManager.server.lua"))
    sss.add(make_script_node("Script", "WorldEventManager", "ServerScriptService/WorldEventManager.server.lua"))

    # StarterPlayer -> StarterPlayerScripts
    sp = XmlNode("StarterPlayer", "StarterPlayer")
    sps = sp.add(XmlNode("StarterPlayerScripts", "StarterPlayerScripts"))
    sps.add(make_script_node("LocalScript", "ClientHUDAndShop", "StarterPlayerScripts/ClientHUDAndShop.client.lua"))
    sps.add(make_script_node("LocalScript", "VehicleController", "StarterPlayerScripts/VehicleController.client.lua"))
    sps.add(make_script_node("LocalScript", "ToolClient", "StarterPlayerScripts/ToolClient.client.lua"))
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
