#!/usr/bin/env python3
"""Generate the blocky FOURSWORN title logo used by the FancyMenu title screen."""

from __future__ import annotations

import argparse
import logging
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

LETTERS: dict[str, list[str]] = {
    "F": [
        "11111",
        "10000",
        "10000",
        "11110",
        "10000",
        "10000",
        "10000",
    ],
    "O": [
        "01110",
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "01110",
    ],
    "U": [
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "01110",
    ],
    "R": [
        "11110",
        "10001",
        "10001",
        "11110",
        "10100",
        "10010",
        "10001",
    ],
    "S": [
        "01111",
        "10000",
        "10000",
        "01110",
        "00001",
        "00001",
        "11110",
    ],
    "W": [
        "10001",
        "10001",
        "10001",
        "10101",
        "10101",
        "10101",
        "01010",
    ],
    "N": [
        "10001",
        "11001",
        "11001",
        "10101",
        "10011",
        "10011",
        "10001",
    ],
}

TEXT = "FOURSWORN"
CELL = 32
PADDING = 40
DEPTH = 22
OUTLINE = 4
GOLD_RIM = 4


def dilate(mask: np.ndarray, radius: int) -> np.ndarray:
    if radius <= 0:
        return mask
    image = Image.fromarray(mask.astype(np.uint8) * 255, mode="L")
    image = image.filter(ImageFilter.MaxFilter(radius * 2 + 1))
    return np.asarray(image) > 127


def letter_mask() -> np.ndarray:
    gap = 1
    columns = len(TEXT) * 5 + (len(TEXT) - 1) * gap
    cells = np.zeros((7, columns), dtype=bool)
    for index, character in enumerate(TEXT):
        pattern = LETTERS[character]
        offset = index * (5 + gap)
        for y, row in enumerate(pattern):
            for x, value in enumerate(row):
                if value == "1":
                    cells[y, offset + x] = True
    return np.kron(cells, np.ones((CELL, CELL), dtype=bool))


def build_logo(seed: int = 416) -> Image.Image:
    front_small = letter_mask()
    height = front_small.shape[0]
    width = front_small.shape[1]

    canvas_width = width + PADDING * 2 + DEPTH + OUTLINE * 2
    canvas_height = height + PADDING * 2 + DEPTH + OUTLINE * 2

    front = np.zeros((canvas_height, canvas_width), dtype=bool)
    origin_y = PADDING + OUTLINE
    origin_x = PADDING + OUTLINE
    front[origin_y : origin_y + height, origin_x : origin_x + width] = front_small

    extrusion = np.zeros_like(front)
    for step in range(1, DEPTH + 1):
        shifted = np.zeros_like(front)
        shifted[step:, step:] = front[:-step, :-step]
        extrusion |= shifted
    extrusion &= ~front

    silhouette = dilate(front | extrusion, OUTLINE)
    rim = dilate(front, GOLD_RIM) & ~front

    canvas = np.zeros((canvas_height, canvas_width, 4), dtype=np.uint8)

    def paint(mask: np.ndarray, color: tuple[int, int, int], alpha: int = 255) -> None:
        canvas[mask, 0] = color[0]
        canvas[mask, 1] = color[1]
        canvas[mask, 2] = color[2]
        canvas[mask, 3] = alpha

    paint(silhouette, (11, 7, 20))

    rows = np.arange(canvas_height, dtype=np.float32)
    vertical = rows / max(canvas_height - 1, 1)
    for y in range(canvas_height):
        row_mask = extrusion[y]
        if not row_mask.any():
            continue
        shade = 1.0 - 0.55 * vertical[y]
        color = tuple(int(channel * shade) for channel in (86, 62, 32))
        canvas[y, row_mask, 0] = color[0]
        canvas[y, row_mask, 1] = color[1]
        canvas[y, row_mask, 2] = color[2]
        canvas[y, row_mask, 3] = 255

    for y in range(canvas_height):
        row_mask = rim[y]
        if not row_mask.any():
            continue
        shade = min(max(y / max(canvas_height - 1, 1), 0.0), 1.0)
        color = (
            int(255 - 57 * shade),
            int(217 - 69 * shade),
            int(102 - 57 * shade),
        )
        canvas[y, row_mask, 0] = color[0]
        canvas[y, row_mask, 1] = color[1]
        canvas[y, row_mask, 2] = color[2]
        canvas[y, row_mask, 3] = 255

    face_colors = np.zeros((canvas_height, canvas_width, 3), dtype=np.float32)
    top = np.array([239.0, 230.0, 214.0])
    bottom = np.array([196.0, 187.0, 186.0])
    face_colors[:] = top
    for y in range(canvas_height):
        t = min(max(y / max(canvas_height - 1, 1), 0.0), 1.0)
        face_colors[y] = top * (1.0 - t) + bottom * t

    rng = np.random.default_rng(seed)
    for block_y in range(0, canvas_height, CELL // 2):
        for block_x in range(0, canvas_width, CELL // 2):
            delta = float(rng.integers(-9, 10))
            face_colors[block_y : block_y + CELL // 2, block_x : block_x + CELL // 2] += delta
    speckle = rng.random((canvas_height, canvas_width)) < 0.015
    face_colors[speckle] -= 32.0

    for edge_y in range(3):
        highlight = np.zeros_like(front)
        highlight[origin_y + edge_y : origin_y + height, origin_x:origin_x + width] = True
        face_colors[front & highlight] += 18.0
    bottom_edge = np.zeros_like(front)
    bottom_edge[origin_y + height - 4 : origin_y + height, origin_x:origin_x + width] = True
    face_colors[front & bottom_edge] -= 34.0
    face_colors = np.clip(face_colors, 0, 255)

    canvas[front, 0] = face_colors[front, 0].astype(np.uint8)
    canvas[front, 1] = face_colors[front, 1].astype(np.uint8)
    canvas[front, 2] = face_colors[front, 2].astype(np.uint8)
    canvas[front, 3] = 255

    return Image.fromarray(canvas, mode="RGBA")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "output",
        nargs="?",
        default="config/fancymenu/assets/title_logo.png",
        help="Output PNG path.",
    )
    parser.add_argument("--preview", help="Optional background image to composite a preview onto.")
    args = parser.parse_args()

    logging.basicConfig(level=logging.INFO, format="%(message)s")
    logo = build_logo()
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    logo.save(output)
    logging.info("Wrote %s (%dx%d)", output, logo.width, logo.height)

    if args.preview:
        background_path = Path(args.preview)
        with Image.open(background_path) as background:
            background = background.convert("RGBA")
        target_width = int(background.width * 0.4)
        target_height = round(logo.height * target_width / logo.width)
        scaled = logo.resize((target_width, target_height), Image.Resampling.NEAREST)
        preview = background.copy()
        preview.alpha_composite(scaled, ((background.width - target_width) // 2, int(background.height * 0.1)))
        preview_path = output.with_name(output.stem + "_preview.png")
        preview.save(preview_path)
        logging.info("Wrote preview %s", preview_path)


if __name__ == "__main__":
    main()
