"""Generate pixel art sprites for Hoppy - enhanced high-resolution versions.

Writes PNGs into ../assets/ using only the stdlib.
"""

import os
import struct
import zlib

ASSETS = os.path.join(os.path.dirname(__file__), "..", "assets")
os.makedirs(ASSETS, exist_ok=True)


def write_png(path, pixels, width, height):
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            r, g, b, a = pixels[y * width + x]
            raw += bytes((r, g, b, a))

    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    sig = b"\x89PNG\r\n\x1a\n"
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)
    png = sig + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


T = (0, 0, 0, 0)


def setp(pixels, x, y, color, W, H):
    if 0 <= x < W and 0 <= y < H:
        pixels[y * W + x] = color


def filled_circle(pixels, cx, cy, r, color, W, H):
    for y in range(max(0, cy - r - 1), min(H, cy + r + 2)):
        for x in range(max(0, cx - r - 1), min(W, cx + r + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                pixels[y * W + x] = color


def filled_ellipse(pixels, cx, cy, rx, ry, color, W, H):
    if rx <= 0 or ry <= 0:
        return
    for y in range(max(0, cy - ry - 1), min(H, cy + ry + 2)):
        for x in range(max(0, cx - rx - 1), min(W, cx + rx + 2)):
            if (x - cx) ** 2 / rx ** 2 + (y - cy) ** 2 / ry ** 2 <= 1.0:
                pixels[y * W + x] = color


def fill_rect(pixels, x0, y0, x1, y1, color, W, H):
    for y in range(max(0, y0), min(H, y1)):
        for x in range(max(0, x0), min(W, x1)):
            pixels[y * W + x] = color


def outline_shape(pixels, outline_color, W, H):
    """Set edge pixels (opaque adjacent to transparent) to outline_color."""
    result = pixels[:]
    for y in range(H):
        for x in range(W):
            if pixels[y * W + x] != T:
                for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                    nx, ny = x + dx, y + dy
                    if not (0 <= nx < W and 0 <= ny < H) or pixels[ny * W + nx] == T:
                        result[y * W + x] = outline_color
                        break
    pixels[:] = result


# ---------------------------------------------------------------------------
# Mouse enemy sprite  (32x32, faces left — goomba.png replacement)
# ---------------------------------------------------------------------------
W, H = 32, 32
mouse_px = [T] * (W * H)

MGY = (190, 190, 195, 255)   # mouse gray body
LGY = (218, 218, 224, 255)   # light gray belly highlight
DGY = (78, 78, 88, 255)      # dark gray outline
PNK = (255, 185, 195, 255)   # pink ear inner
BLK = (20, 20, 25, 255)      # near-black
WHT = (255, 255, 255, 255)   # white eye highlight

# Body (right-center of sprite)
filled_ellipse(mouse_px, 19, 21, 10, 7, MGY, W, H)
# Belly highlight
filled_ellipse(mouse_px, 19, 22, 7, 4, LGY, W, H)

# Head (left-center)
filled_circle(mouse_px, 12, 15, 9, MGY, W, H)
# Cheek / chin lighter area
filled_ellipse(mouse_px, 10, 18, 5, 3, LGY, W, H)

# Ear
filled_circle(mouse_px, 10, 7, 5, MGY, W, H)
filled_circle(mouse_px, 10, 7, 3, PNK, W, H)

# Legs (four small ellipses at bottom)
for lx, ly in [(9, 27), (15, 28), (20, 27), (26, 28)]:
    filled_ellipse(mouse_px, lx, ly, 4, 2, MGY, W, H)

# Add outline to all opaque regions
outline_shape(mouse_px, BLK, W, H)

# --- Fine details on top of outline ---

# Eyes (2×2 black, 1px white highlight)
for ey in [12, 13]:
    for ex in [6, 7]:
        setp(mouse_px, ex, ey, BLK, W, H)
setp(mouse_px, 5, 11, WHT, W, H)
setp(mouse_px, 6, 11, WHT, W, H)

# Nose (pink dot)
setp(mouse_px, 3, 16, PNK, W, H)
setp(mouse_px, 4, 16, PNK, W, H)
setp(mouse_px, 3, 17, PNK, W, H)

# Whiskers (thin dark lines)
for wx, wy in [(1, 14), (0, 13), (2, 13), (1, 18), (0, 19), (2, 19)]:
    setp(mouse_px, wx, wy, DGY, W, H)

# Tail (thin curve to upper-right)
for tx, ty in [(28, 20), (29, 19), (30, 18), (31, 17), (31, 16), (30, 15)]:
    setp(mouse_px, tx, ty, DGY, W, H)

write_png(os.path.join(ASSETS, "goomba.png"), mouse_px, W, H)


# ---------------------------------------------------------------------------
# Ground tile  (16x16, grass top + dirt body)
# ---------------------------------------------------------------------------
W, H = 16, 16
ground_px = [T] * (W * H)

GRS  = (106, 190, 75, 255)   # grass
DGS  = (78,  145, 52, 255)   # dark grass edge
LGS  = (148, 222, 108, 255)  # light grass highlight
DRT  = (160,  98, 48, 255)   # dirt body
LDR  = (188, 128, 72, 255)   # light dirt patch
DDR  = (112,  65, 25, 255)   # dark dirt pebble
GRT  = (88,   58, 18, 255)   # grass-to-dirt transition

# Grass top layer
fill_rect(ground_px, 0,  0, 16,  1, LGS, W, H)   # top highlight
fill_rect(ground_px, 0,  1, 16,  4, GRS, W, H)   # main grass
fill_rect(ground_px, 0,  4, 16,  5, DGS, W, H)   # dark grass edge

# Dirt body
fill_rect(ground_px, 0,  5, 16, 16, DRT, W, H)

# Light patches scattered in dirt
for lx, ly in [(2, 6), (9, 7), (5, 10), (13, 9), (1, 13), (8, 12), (14, 6), (4, 14)]:
    fill_rect(ground_px, lx, ly, min(16, lx + 2), min(16, ly + 2), LDR, W, H)

# Dark pebbles
for dpx, dpy in [(5, 8), (11, 6), (7, 11), (12, 13), (3, 9), (10, 10)]:
    setp(ground_px, dpx, dpy, DDR, W, H)

write_png(os.path.join(ASSETS, "tile_ground.png"), ground_px, W, H)


# ---------------------------------------------------------------------------
# Stone / platform tile  (16x16, two-row staggered stone blocks)
# ---------------------------------------------------------------------------
W, H = 16, 16
stone_px = [T] * (W * H)

STN = (138, 142, 152, 255)   # stone medium
LST = (172, 176, 188, 255)   # light stone face
DST = (82,  85,  95, 255)    # mortar / shadow
HST = (200, 204, 215, 255)   # top-left highlight

# Fill all with mortar
fill_rect(stone_px, 0, 0, 16, 16, DST, W, H)

# Row 1 blocks: two blocks side by side at y 1-6
for bx in [1, 9]:
    fill_rect(stone_px, bx,     1, bx + 6, 7, STN, W, H)  # face
    fill_rect(stone_px, bx,     1, bx + 6, 2, LST, W, H)  # top highlight
    fill_rect(stone_px, bx,     1, bx + 1, 7, LST, W, H)  # left highlight
    setp(stone_px, bx, 1, HST, W, H)                       # corner highlight

# Row 2 blocks: offset by 4px, three partial blocks at y 9-15
for bx in [-3, 5, 13]:
    x0 = max(0, bx)
    x1 = min(16, bx + 6)
    if x1 > x0:
        fill_rect(stone_px, x0, 9, x1, 15, STN, W, H)
        fill_rect(stone_px, x0, 9, x1, 10, LST, W, H)      # top highlight
        if bx >= 0:
            fill_rect(stone_px, x0, 9, x0 + 1, 15, LST, W, H)  # left highlight
            setp(stone_px, x0, 9, HST, W, H)

write_png(os.path.join(ASSETS, "tile_stone.png"), stone_px, W, H)


# ---------------------------------------------------------------------------
# Goal flag  (16x64, grey pole + coloured pennant + gold finial)
# ---------------------------------------------------------------------------
W, H = 16, 64
flag_px = [T] * (W * H)

PLR = (65,  70,  80, 255)    # pole dark
LPL = (118, 124, 135, 255)   # pole light stripe
YLW = (255, 215,  50, 255)   # gold finial
DYL = (190, 150,  15, 255)   # dark gold
FR  = (220,  55,  55, 255)   # flag red
FRL = (255,  95,  85, 255)   # flag red light
FRD = (165,  30,  30, 255)   # flag red dark
FW  = (238, 238, 238, 255)   # flag white stripe

# Pole (x 7-8, full height)
fill_rect(flag_px, 7,  0,  9, 64, PLR, W, H)
fill_rect(flag_px, 7,  0,  8, 64, LPL, W, H)   # highlight stripe

# Gold finial (small circle at very top)
filled_circle(flag_px, 8, 2, 2, YLW, W, H)
setp(flag_px, 8, 3, DYL, W, H)                  # bottom shadow on finial

# Pennant (x 9-15, y 4-20) — rectangular with shading
fill_rect(flag_px, 9,  4, 16, 20, FR,  W, H)
fill_rect(flag_px, 9,  4, 10, 20, FRL, W, H)    # left highlight
fill_rect(flag_px, 9,  4, 16,  5, FRL, W, H)    # top highlight
fill_rect(flag_px, 9, 10, 16, 13, FW,  W, H)    # white stripe across middle
fill_rect(flag_px, 9, 18, 16, 20, FRD, W, H)    # bottom shadow

write_png(os.path.join(ASSETS, "flag.png"), flag_px, W, H)


# ---------------------------------------------------------------------------
# Coin  (kept for backwards compat — the game uses chocolate_icecream.png)
# ---------------------------------------------------------------------------
W, H = 16, 16
coin_px = [T] * (W * H)

CON = (255, 185, 30, 255)
DCN = (195, 130, 10, 255)
LCN = (255, 230, 120, 255)

filled_circle(coin_px, 8, 8, 6, CON, W, H)
filled_circle(coin_px, 7, 7, 2, LCN, W, H)
outline_shape(coin_px, DCN, W, H)

write_png(os.path.join(ASSETS, "coin.png"), coin_px, W, H)


print("Sprites written to", os.path.abspath(ASSETS))
