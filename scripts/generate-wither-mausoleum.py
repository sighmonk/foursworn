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

WIDTH = 31
HEIGHT = 40
DEPTH = 31
DATA_VERSION = 3955  # Minecraft 1.21.1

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


def chest_nbt() -> bytes:
    return _compound(
        [
            _string_tag("id", "minecraft:chest"),
            _string_tag("LootTable", "sighmonk:chests/wither_mausoleum"),
        ]
    )


def build() -> tuple[Palette, Blocks]:
    palette = Palette()
    blocks = Blocks(palette)
    air = palette.state("minecraft:air")

    # The capsule. A normalized ellipse gives a rounded obsidian shell instead
    # of a square box, while keeping a flat floor for the fight.
    cx, cz = 15.0, 15.0
    rx, rz = 12.0, 12.0
    for x in range(2, 29):
        for z in range(2, 29):
            dx = (x - cx) / rx
            dz = (z - cz) / rz
            distance = math.sqrt(dx * dx + dz * dz)
            if distance > 1.02:
                continue
            for y in range(0, 14):
                if y == 0 or y == 13 or distance > 0.78:
                    blocks.set(x, y, z, "minecraft:obsidian")
                else:
                    blocks.set(x, y, z, "minecraft:air")

    # Floor and inner accents.
    for x in range(4, 27):
        for z in range(4, 27):
            dx = (x - cx) / 11.0
            dz = (z - cz) / 11.0
            if dx * dx + dz * dz <= 1.0:
                blocks.set(x, 1, z, "minecraft:polished_blackstone_bricks")
    for x in range(6, 25):
        for z in range(6, 25):
            if (x - 15) % 5 == 0 or (z - 15) % 5 == 0:
                blocks.set(x, 1, z, "minecraft:cracked_polished_blackstone_bricks")

    # Crying obsidian veins in the shell.
    for x, z in ((4, 8), (5, 21), (25, 7), (26, 20), (9, 4), (20, 26), (8, 25), (23, 5)):
        for y in range(2, 12):
            blocks.set(x, y, z, "minecraft:crying_obsidian")

    # Eight wall pilasters and their soul lanterns.
    for angle in range(0, 360, 45):
        radians = math.radians(angle)
        x = round(cx + math.cos(radians) * 10.4)
        z = round(cz + math.sin(radians) * 10.4)
        for y in range(2, 13):
            blocks.set(x, y, z, "minecraft:polished_blackstone_bricks")
        blocks.set(x, 11, z, "minecraft:chiseled_polished_blackstone")
        if angle % 90 == 0:
            blocks.set(x, 10, z, "minecraft:soul_lantern", hanging="true")

    # Statue: two skulls and one deliberately empty neck.
    for x in range(12, 19):
        for z in range(6, 11):
            blocks.set(x, 2, z, "minecraft:polished_blackstone")
    for y in range(3, 5):
        for x in range(13, 18):
            for z in range(7, 10):
                blocks.set(x, y, z, "minecraft:blackstone")
    for x in range(13, 18):
        blocks.set(x, 3, 7, "minecraft:gilded_blackstone")
        blocks.set(x, 4, 9, "minecraft:gilded_blackstone")
    for x in (12, 18):
        for y in range(3, 5):
            blocks.set(x, y, 8, "minecraft:blackstone")
    for x in (13, 15, 17):
        blocks.set(x, 5, 8, "minecraft:blackstone")
    blocks.set(13, 6, 8, "minecraft:wither_skeleton_skull", rotation="0")
    blocks.set(17, 6, 8, "minecraft:wither_skeleton_skull", rotation="0")
    blocks.set(15, 6, 8, "minecraft:air")
    for y in range(7, 12):
        blocks.set(15, y, 8, "minecraft:chain", axis="y")
    blocks.set(15, 7, 8, "minecraft:soul_lantern", hanging="true")
    for x in (14, 15, 16):
        blocks.set(x, 2, 10, "minecraft:polished_blackstone")
        blocks.set(x, 2, 11, "minecraft:polished_blackstone")
    for x in (12, 18):
        blocks.set(x, 2, 10, "minecraft:soul_sand")
        blocks.set(x, 3, 10, "minecraft:soul_fire")

    # Soul sand altar. The player supplies the third skull.
    for x in (14, 15, 16):
        blocks.set(x, 2, 14, "minecraft:soul_sand")
    for x in range(13, 18):
        blocks.set(x, 1, 14, "minecraft:chiseled_polished_blackstone")
    for x in (13, 17):
        blocks.set(x, 2, 14, "minecraft:polished_blackstone_bricks")
        blocks.set(x, 3, 14, "minecraft:soul_lantern", hanging="false")

    # Chest and reading corner.
    blocks.set(9, 2, 20, "minecraft:chest", chest_nbt(), facing="north")
    blocks.set(9, 1, 20, "minecraft:polished_blackstone_bricks")
    blocks.set(8, 2, 20, "minecraft:blackstone")
    blocks.set(10, 2, 20, "minecraft:blackstone")
    blocks.set(9, 3, 20, "minecraft:soul_lantern", hanging="false")

    # Hanging chains and lanterns around the room.
    for x, z in ((8, 8), (22, 8), (8, 22), (22, 22)):
        for y in range(9, 13):
            blocks.set(x, y, z, "minecraft:chain", axis="y")
        blocks.set(x, 8, z, "minecraft:soul_lantern", hanging="true")

    # Entrance shaft on the south side.
    for y in range(13, 39):
        for x in range(14, 17):
            for z in range(24, 27):
                blocks.set(x, y, z, "minecraft:air")
    for y in range(13, 39):
        for x in range(13, 18):
            for z in range(23, 28):
                if x in (13, 17) or z in (23, 27):
                    blocks.set(x, y, z, "minecraft:polished_blackstone_bricks")
    # A full-height ladder lets the player leave the capsule without building.
    for y in range(2, 39):
        blocks.set(13, y, 25, "minecraft:polished_blackstone_bricks")
        blocks.set(14, y, 25, "minecraft:ladder", facing="east")
    for y in range(13, 16):
        for x in range(13, 18):
            blocks.set(x, y, 23, "minecraft:blackstone")
    blocks.set(15, 13, 25, "minecraft:air")

    # Surface platform and broken arch.
    for x in range(11, 20):
        for z in range(21, 30):
            blocks.set(x, 39, z, "minecraft:cracked_polished_blackstone_bricks")
    for x in range(14, 17):
        for z in range(24, 27):
            blocks.set(x, 39, z, "minecraft:air")
    for x in (12, 18):
        for y in range(36, 39):
            blocks.set(x, y, 22, "minecraft:polished_blackstone_bricks")
    for x in range(12, 19):
        blocks.set(x, 38, 22, "minecraft:polished_blackstone_bricks")
    for x in (12, 18):
        blocks.set(x, 37, 22, "minecraft:chiseled_polished_blackstone")
        blocks.set(x, 36, 22, "minecraft:soul_lantern", hanging="true")
    # Make sure every unset position inside the capsule is air, not terrain.
    for x in range(2, 29):
        for z in range(2, 29):
            dx = (x - cx) / rx
            dz = (z - cz) / rz
            if math.sqrt(dx * dx + dz * dz) <= 0.78:
                for y in range(2, 13):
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
