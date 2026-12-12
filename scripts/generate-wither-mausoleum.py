#!/usr/bin/env python3
"""Generate the Wither Mausoleum structure template.

The output is a vanilla structure NBT file. It is generated from code so the
layout is reviewable and can be regenerated after a palette or placement change.
No third-party Python packages are required.
"""

from __future__ import annotations

import gzip
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "config" / "paxi" / "datapacks" / "sighmonk-boss-arenas" / "data" / "sighmonk" / "structure" / "wither_mausoleum.nbt"

WIDTH = 56
HEIGHT = 46
DEPTH = 56
DATA_VERSION = 3955  # Minecraft 1.21.1

# Vertical layout. Block y=0 is the shell floor, y=1 the walkable floor and
# CEILING_Y the dome; SURFACE_Y carries the broken platform above ground, so the
# structure origin has to sit SURFACE_Y blocks below the surface heightmap.
CEILING_Y = 17
SURFACE_Y = HEIGHT - 1

# Ellipse ratios: INNER_RATIO marks the walkable edge of the shell, the rest of
# the radius is the obsidian wall (about four blocks thick at the waist).
INNER_RATIO = 0.80
FLOOR_R = 21.7

TAG_BYTE = 1
TAG_SHORT = 2
TAG_INT = 3
TAG_STRING = 8
TAG_LIST = 9
TAG_COMPOUND = 10


def _string(value: str) -> bytes:
    encoded = value.encode("utf-8")
    return struct.pack(">H", len(encoded)) + encoded


def _named(tag_id: int, name: str, payload: bytes) -> bytes:
    return bytes([tag_id]) + _string(name) + payload


def _compound(items: list[bytes]) -> bytes:
    return b"".join(items) + b"\x00"


def _list(element_id: int, payloads: list[bytes]) -> bytes:
    return bytes([element_id]) + struct.pack(">i", len(payloads)) + b"".join(payloads)


def _int(value: int) -> bytes:
    return struct.pack(">i", value)


def _string_tag(name: str, value: str) -> bytes:
    return _named(TAG_STRING, name, _string(value))


def _int_tag(name: str, value: int) -> bytes:
    return _named(TAG_INT, name, _int(value))


def _compound_tag(name: str, items: list[bytes]) -> bytes:
    return _named(TAG_COMPOUND, name, _compound(items))


def _int_list_tag(name: str, values: list[int]) -> bytes:
    return _named(TAG_LIST, name, _list(TAG_INT, [_int(v) for v in values]))


class Palette:
    def __init__(self) -> None:
        self._entries: list[tuple[str, tuple[tuple[str, str], ...]]] = []
        self._index: dict[tuple[str, tuple[tuple[str, str], ...]], int] = {}

    def state(self, name: str, **properties: str) -> int:
        key = (name, tuple(sorted(properties.items())))
        if key not in self._index:
            self._index[key] = len(self._entries)
            self._entries.append(key)
        return self._index[key]

    def as_nbt(self) -> bytes:
        entries: list[bytes] = []
        for name, properties in self._entries:
            items = [_string_tag("Name", name)]
            if properties:
                items.append(
                    _compound_tag(
                        "Properties",
                        [_string_tag(key, value) for key, value in properties],
                    )
                )
            entries.append(_compound(items))
        return _named(TAG_LIST, "palette", _list(TAG_COMPOUND, entries))


class Blocks:
    def __init__(self, palette: Palette) -> None:
        self.palette = palette
        self._blocks: dict[tuple[int, int, int], tuple[int, bytes | None]] = {}

    def set(self, x: int, y: int, z: int, name: str, nbt: bytes | None = None, **properties: str) -> None:
        if 0 <= x < WIDTH and 0 <= y < HEIGHT and 0 <= z < DEPTH:
            self._blocks[(x, y, z)] = (self.palette.state(name, **properties), nbt)

    def get(self, x: int, y: int, z: int) -> str | None:
        entry = self._blocks.get((x, y, z))
        return None if entry is None else self.palette._entries[entry[0]][0]

    def as_nbt(self) -> bytes:
        entries: list[bytes] = []
        for (x, y, z), (state, nbt) in sorted(self._blocks.items()):
            items = [
                _int_list_tag("pos", [x, y, z]),
                _int_tag("state", state),
            ]
            if nbt is not None:
                items.append(_named(TAG_COMPOUND, "nbt", nbt))
            entries.append(_compound(items))
        return _named(TAG_LIST, "blocks", _list(TAG_COMPOUND, entries))


def build() -> tuple[Palette, Blocks]:
    palette = Palette()
    blocks = Blocks(palette)

    # The capsule. A normalized ellipse gives a rounded obsidian shell instead
    # of a square box, while keeping a flat floor for the fight.
    cx, cz = 27.5, 27.5
    rx, rz = 23.0, 23.0
    for x in range(3, 53):
        for z in range(3, 53):
            dx = (x - cx) / rx
            dz = (z - cz) / rz
            distance = math.sqrt(dx * dx + dz * dz)
            if distance > 1.02:
                continue
            for y in range(0, CEILING_Y + 1):
                if y == 0 or y == CEILING_Y or distance > INNER_RATIO:
                    blocks.set(x, y, z, "minecraft:obsidian")
                else:
                    blocks.set(x, y, z, "minecraft:air")

    # Floor and inner accents, clipped to the floor disc so no brick floats in
    # the wall or outside the shell.
    for x in range(4, 52):
        for z in range(4, 52):
            dx = (x - cx) / FLOOR_R
            dz = (z - cz) / FLOOR_R
            if dx * dx + dz * dz > 1.0:
                continue
            if (x - 27) % 5 == 0 or (z - 27) % 5 == 0:
                blocks.set(x, 1, z, "minecraft:cracked_polished_blackstone_bricks")
            else:
                blocks.set(x, 1, z, "minecraft:polished_blackstone_bricks")

    # Crying obsidian veins on the inner face of the shell.
    def wall_cell(angle: float, y: int) -> tuple[int, int] | None:
        """First solid shell cell walked outward from the room centre."""
        radians = math.radians(angle)
        for step in range(40):
            radius = INNER_RATIO * rx + step * 0.25
            x = round(cx + math.cos(radians) * radius)
            z = round(cz + math.sin(radians) * radius)
            if blocks.get(x, y, z) not in (None, "minecraft:air"):
                return x, z
        return None

    for angle in range(0, 360, 30):
        cell = wall_cell(angle, 10)
        if cell is None:
            continue
        x, z = cell
        for y in range(2, CEILING_Y):
            blocks.set(x, y, z, "minecraft:crying_obsidian")

    # Eight wall pilasters and their soul lanterns, seated flush with the room.
    for angle in range(0, 360, 45):
        cell = wall_cell(angle, 10)
        if cell is None:
            continue
        x, z = cell
        for y in range(2, CEILING_Y):
            blocks.set(x, y, z, "minecraft:polished_blackstone_bricks")
        blocks.set(x, CEILING_Y - 2, z, "minecraft:chiseled_polished_blackstone")
        if angle % 90 == 0:
            blocks.set(x, CEILING_Y - 3, z, "minecraft:soul_lantern", hanging="true")

    # Statue on the north wall: one wither skeleton skull on the centre neck,
    # the two flanking necks snapped off, so the arena holds a single skull.
    for x in range(23, 32):
        for z in range(12, 21):
            blocks.set(x, 2, z, "minecraft:polished_blackstone")
    for y in range(3, 5):
        for x in range(24, 31):
            for z in range(13, 20):
                blocks.set(x, y, z, "minecraft:blackstone")
    for x in range(24, 31):
        blocks.set(x, 3, 13, "minecraft:gilded_blackstone")
        blocks.set(x, 4, 19, "minecraft:gilded_blackstone")
    for x in (23, 31):
        for y in range(3, 5):
            blocks.set(x, y, 16, "minecraft:blackstone")
    for x in (24, 27, 30):
        blocks.set(x, 5, 16, "minecraft:blackstone")
    blocks.set(27, 6, 16, "minecraft:wither_skeleton_skull", rotation="0")
    for y in range(7, CEILING_Y):
        blocks.set(27, y, 16, "minecraft:chain", axis="y")
    blocks.set(27, 7, 16, "minecraft:soul_lantern", hanging="true")
    for x in range(25, 30):
        blocks.set(x, 2, 21, "minecraft:polished_blackstone")
    for x in (22, 32):
        blocks.set(x, 2, 21, "minecraft:soul_sand")
        blocks.set(x, 3, 21, "minecraft:soul_fire")

    # Soul sand altar in the middle of the room. The player takes the single
    # statue skull and brings two more to summon the Wither here.
    for x in (26, 27, 28):
        blocks.set(x, 2, 27, "minecraft:soul_sand")
    for x in range(24, 31):
        blocks.set(x, 1, 27, "minecraft:chiseled_polished_blackstone")
    for x in (24, 30):
        for y in range(2, 4):
            blocks.set(x, y, 27, "minecraft:polished_blackstone_bricks")
        blocks.set(x, 4, 27, "minecraft:soul_lantern")

    # Hanging chains and lanterns around the room.
    for x, z in ((19, 19), (36, 19), (19, 36), (36, 36)):
        for y in range(CEILING_Y - 4, CEILING_Y):
            blocks.set(x, y, z, "minecraft:chain", axis="y")
        blocks.set(x, CEILING_Y - 5, z, "minecraft:soul_lantern", hanging="true")

    # Entrance shaft on the south side.
    for y in range(CEILING_Y, SURFACE_Y):
        for x in range(25, 30):
            for z in range(43, 48):
                blocks.set(x, y, z, "minecraft:air")
    for y in range(CEILING_Y, SURFACE_Y):
        for x in range(24, 31):
            for z in range(42, 49):
                if x in (24, 30) or z in (42, 48):
                    blocks.set(x, y, z, "minecraft:polished_blackstone_bricks")
    # A full-height ladder lets the player leave the capsule without building.
    for y in range(2, SURFACE_Y):
        blocks.set(24, y, 45, "minecraft:polished_blackstone_bricks")
        blocks.set(25, y, 45, "minecraft:ladder", facing="east")
    # Blackstone trim around the mouth in the dome.
    for x in range(23, 32):
        for z in range(41, 50):
            if x in (23, 31) or z in (41, 49):
                blocks.set(x, CEILING_Y, z, "minecraft:blackstone")

    # Surface platform and broken arch.
    for x in range(21, 35):
        for z in range(39, 50):
            blocks.set(x, SURFACE_Y, z, "minecraft:cracked_polished_blackstone_bricks")
    for x in range(25, 30):
        for z in range(43, 48):
            blocks.set(x, SURFACE_Y, z, "minecraft:air")
    for x in (21, 34):
        for y in range(SURFACE_Y - 3, SURFACE_Y):
            blocks.set(x, y, 41, "minecraft:polished_blackstone_bricks")
    for x in range(21, 35):
        blocks.set(x, SURFACE_Y - 1, 41, "minecraft:polished_blackstone_bricks")
    for x in (21, 34):
        blocks.set(x, SURFACE_Y - 2, 41, "minecraft:chiseled_polished_blackstone")
        blocks.set(x, SURFACE_Y - 3, 41, "minecraft:soul_lantern", hanging="true")
    # Make sure every unset position inside the capsule is air, not terrain.
    for x in range(3, 53):
        for z in range(3, 53):
            dx = (x - cx) / rx
            dz = (z - cz) / rz
            if math.sqrt(dx * dx + dz * dz) <= INNER_RATIO:
                for y in range(2, CEILING_Y):
                    if (x, y, z) not in blocks._blocks:
                        blocks.set(x, y, z, "minecraft:air")
    return palette, blocks


def write_structure(path: Path) -> None:
    palette, blocks = build()
    root = _compound(
        [
            _int_tag("DataVersion", DATA_VERSION),
            _int_list_tag("size", [WIDTH, HEIGHT, DEPTH]),
            palette.as_nbt(),
            blocks.as_nbt(),
            _named(TAG_LIST, "entities", _list(TAG_COMPOUND, [])),
        ]
    )
    payload = bytes([TAG_COMPOUND]) + _string("") + root
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("wb") as raw:
        # mtime=0 keeps the output byte-for-byte reproducible.
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw, mtime=0) as handle:
            handle.write(payload)
    print(f"wrote {path} ({len(payload)} bytes uncompressed, {len(blocks._blocks)} blocks)")


if __name__ == "__main__":
    write_structure(OUT)
