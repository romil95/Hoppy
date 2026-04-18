"""Generate pixel-art background sprites: mountains, clouds, trees, waterfall."""

import os, struct, zlib, math, random

ASSETS = os.path.join(os.path.dirname(__file__), "..", "assets")
os.makedirs(ASSETS, exist_ok=True)


def write_png(path, pixels, W, H):
    raw = bytearray()
    for y in range(H):
        raw.append(0)
        for x in range(W):
            r, g, b, a = pixels[y * W + x]
            raw += bytes((r, g, b, a))

    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    sig = b"\x89PNG\r\n\x1a\n"
    ihdr = struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)
    png = sig + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


T = (0, 0, 0, 0)


def setp(px, x, y, c, W, H):
    if 0 <= x < W and 0 <= y < H:
        px[y * W + x] = c


def fill_rect(px, x0, y0, x1, y1, c, W, H):
    for y in range(max(0, y0), min(H, y1)):
        for x in range(max(0, x0), min(W, x1)):
            px[y * W + x] = c


def filled_circle(px, cx, cy, r, c, W, H):
    for y in range(max(0, cy - r - 1), min(H, cy + r + 2)):
        for x in range(max(0, cx - r - 1), min(W, cx + r + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                px[y * W + x] = c


def draw_mountain_range(px, peaks, base_y, W, H):
    """peaks = list of (x, y) silhouette points. Fills from silhouette to base_y."""
    pts = [(0, base_y)] + list(peaks) + [(W - 1, base_y)]
    for x in range(W):
        y_surf = base_y
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]
            x1, y1 = pts[i + 1]
            if x0 <= x <= x1:
                t = (x - x0) / (x1 - x0) if x1 != x0 else 0
                y_surf = int(y0 + t * (y1 - y0))
                break
        for y in range(max(0, y_surf), min(H, base_y + 1)):
            if px[y * W + x] == T:
                pass  # caller sets color per call; see below
            px[y * W + x] = px[y * W + x]  # placeholder — see below

    # Actually fill with the peak logic above — rewrite properly:
    for x in range(W):
        y_surf = base_y
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]
            x1, y1 = pts[i + 1]
            if x0 <= x <= x1:
                t = (x - x0) / (x1 - x0) if x1 != x0 else 0
                y_surf = int(y0 + t * (y1 - y0))
                break
        return y_surf  # can't return inside nested loop easily

# Rewrite as a proper helper
def fill_mountain(px, peaks, base_y, color, W, H):
    pts = [(0, base_y)] + list(peaks) + [(W - 1, base_y)]
    for x in range(W):
        y_surf = base_y
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]
            x1, y1 = pts[i + 1]
            if x0 <= x <= x1:
                t = (x - x0) / (x1 - x0) if x1 != x0 else 0.0
                y_surf = int(y0 + t * (y1 - y0))
                break
        for y in range(max(0, y_surf), min(H, base_y + 1)):
            px[y * W + x] = color


def outline_shape(px, outline_color, W, H):
    result = px[:]
    for y in range(H):
        for x in range(W):
            if px[y * W + x] != T:
                for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                    nx, ny = x + dx, y + dy
                    if not (0 <= nx < W and 0 <= ny < H) or px[ny * W + nx] == T:
                        result[y * W + x] = outline_color
                        break
    px[:] = result


# =============================================================================
# BACKGROUND MOUNTAINS  (256 × 128)
# =============================================================================
W, H = 256, 128

# Colors
SKY_T  = (160, 195, 245,   0)   # transparent (sky from ColorRect shows through)
FM_MID = (148, 140, 195, 185)   # far mountain mid
FM_LIT = (175, 168, 215, 180)   # far mountain lit face
FM_DRK = (108, 100, 155, 195)   # far mountain dark face
FM_SNW = (235, 233, 248, 200)   # far mountain snow
NM_MID = (102,  94, 148, 220)   # near mountain mid
NM_LIT = (130, 122, 172, 215)   # near mountain lit
NM_DRK = ( 72,  65, 118, 230)   # near mountain dark
NM_SNW = (242, 240, 252, 235)   # near snow
GRN_B  = ( 65, 115,  55, 255)   # green base strip (grass line at bottom)
GRN_L  = (100, 155,  78, 255)   # lighter grass

mountain_px = [T] * (W * H)

# --- Far mountains (lighter, higher) ---
far_peaks = [
    (0, H), (18, 58), (45, 32), (72, 52), (100, 18),
    (128, 42), (158, 22), (190, 48), (220, 35), (255, H)
]
fill_mountain(mountain_px, far_peaks[1:-1], H, FM_MID, W, H)

# Lit (left) face highlight on far mountains
for x in range(W):
    y_top = None
    for y in range(H):
        if mountain_px[y * W + x] == FM_MID:
            y_top = y
            break
    if y_top is not None:
        # Find slope direction
        nx = min(x + 1, W - 1)
        for y2 in range(H):
            if mountain_px[y2 * W + nx] == FM_MID:
                if y2 < y_top:  # slope going up to the right → this is right face (dark)
                    mountain_px[y_top * W + x] = FM_DRK
                else:
                    mountain_px[y_top * W + x] = FM_LIT
                break

# Far snow caps (top ~20% of each peak)
for x in range(W):
    for y in range(H):
        if mountain_px[y * W + x] in (FM_MID, FM_LIT, FM_DRK):
            # Find local peak depth
            peak_y = y
            snow_depth = max(1, (H - peak_y) // 8)
            if y - peak_y <= snow_depth:
                mountain_px[y * W + x] = FM_SNW
            break

# --- Near mountains (darker, lower, in front) ---
near_peaks = [
    (0, H), (20, 75), (55, 50), (90, 68), (120, 38),
    (148, 60), (180, 44), (210, 62), (255, H)
]
fill_mountain(mountain_px, near_peaks[1:-1], H, NM_MID, W, H)

# Near mountain shading & snow
for x in range(W):
    for y in range(H):
        if mountain_px[y * W + x] == NM_MID:
            peak_y = y
            snow_depth = max(1, (H - peak_y) // 7)
            if y - peak_y <= snow_depth:
                mountain_px[y * W + x] = NM_SNW
            elif y - peak_y <= snow_depth + 4:
                mountain_px[y * W + x] = NM_LIT
            break

# Near mountain left-face lit
for x in range(1, W):
    for y in range(H):
        if mountain_px[y * W + x] == NM_MID:
            if mountain_px[y * W + x - 1] in (NM_LIT, NM_SNW, T):
                mountain_px[y * W + x] = NM_LIT
            break

# Green base strip
fill_rect(mountain_px, 0, H - 8, W, H, GRN_B, W, H)
fill_rect(mountain_px, 0, H - 8, W, H - 5, GRN_L, W, H)

write_png(os.path.join(ASSETS, "bg_mountain.png"), mountain_px, W, H)
print("bg_mountain.png")


# =============================================================================
# CLOUD  (96 × 48)
# =============================================================================
W, H = 96, 48
cloud_px = [T] * (W * H)

CW  = (252, 252, 255, 255)   # cloud white
CS  = (215, 218, 230, 220)   # cloud shadow
CHL = (255, 255, 255, 255)   # cloud highlight

# Build cloud from overlapping circles
bubbles = [
    (22, 30, 12), (38, 22, 16), (55, 20, 18), (72, 24, 14),
    (82, 32, 10), (15, 36, 9),  (45, 34, 14), (65, 33, 12),
]
for cx, cy, r in bubbles:
    filled_circle(cloud_px, cx, cy, r, CW, W, H)

# Shadow on bottom half
for y in range(H):
    for x in range(W):
        if cloud_px[y * W + x] == CW:
            # Find topmost pixel in this column
            top_y = H
            for ty in range(H):
                if cloud_px[ty * W + x] == CW:
                    top_y = ty
                    break
            bot_y = 0
            for ty in range(H - 1, -1, -1):
                if cloud_px[ty * W + x] == CW:
                    bot_y = ty
                    break
            span = bot_y - top_y + 1
            if span > 0 and y > top_y + span * 0.55:
                cloud_px[y * W + x] = CS

# Thin darker outline
outline_shape(cloud_px, (190, 195, 215, 200), W, H)

# Bright top highlights
for x in range(W):
    for y in range(H):
        if cloud_px[y * W + x] == CW:
            cloud_px[y * W + x] = CHL
            break

write_png(os.path.join(ASSETS, "bg_cloud.png"), cloud_px, W, H)
print("bg_cloud.png")


# =============================================================================
# TREE  (32 × 80)
# =============================================================================
W, H = 32, 80
tree_px = [T] * (W * H)

TRK = (100,  65,  28, 255)   # trunk brown
TRL = (130,  88,  40, 255)   # trunk light
DGN = ( 38, 110,  48, 255)   # dark green foliage
MGN = ( 58, 148,  65, 255)   # mid green
LGN = ( 95, 185,  85, 255)   # light green highlight
VDG = ( 22,  72,  32, 255)   # very dark green (depth)

# Trunk (x 13-18, y 62-80)
fill_rect(tree_px, 13, 62, 19, 80, TRK, W, H)
fill_rect(tree_px, 13, 62, 15, 80, TRL, W, H)  # light stripe

# Foliage: 3 tiers (triangles, widening as we go down)
# Tier 1 (top): peak at (16, 4), base at y=22, half-width=6
# Tier 2 (mid): peak at (16, 16), base at y=38, half-width=10
# Tier 3 (low): peak at (16, 30), base at y=52, half-width=14
tiers = [(16, 4, 22, 6), (16, 16, 40, 10), (16, 30, 56, 14)]
for px_c, py_t, py_b, hw in tiers:
    for y in range(py_t, py_b):
        t = (y - py_t) / (py_b - py_t)
        w = int(hw * t)
        for x in range(px_c - w, px_c + w + 1):
            if 0 <= x < W:
                tree_px[y * W + x] = MGN

# Dark depth on right side of each tier
for px_c, py_t, py_b, hw in tiers:
    for y in range(py_t, py_b):
        t = (y - py_t) / (py_b - py_t)
        w = int(hw * t)
        # Right-half darker
        for x in range(px_c, px_c + w + 1):
            if 0 <= x < W and tree_px[y * W + x] == MGN:
                tree_px[y * W + x] = DGN
        # Very top/left = lighter
        for x in range(px_c - w, px_c - max(0, w - 2)):
            if 0 <= x < W and tree_px[y * W + x] == MGN:
                tree_px[y * W + x] = LGN

# Thin dark outline
outline_shape(tree_px, VDG, W, H)

write_png(os.path.join(ASSETS, "bg_tree.png"), tree_px, W, H)
print("bg_tree.png")


# =============================================================================
# WATERFALL  (32 × 128)
# =============================================================================
W, H = 32, 128
wfall_px = [T] * (W * H)

WR  = ( 85, 145, 210, 255)   # water blue
WL  = (140, 195, 245, 245)   # water light
WW  = (220, 238, 255, 255)   # water white foam
WD  = ( 55, 110, 175, 255)   # water dark
SK  = (180, 220, 250,  80)   # mist semi-transparent
RK  = ( 90,  88,  95, 255)   # rock gray
RKL = (130, 128, 138, 255)   # rock light

# Rocky cliff edges
fill_rect(wfall_px, 0,  0,  5, H - 15, RK, W, H)
fill_rect(wfall_px, 0,  0,  3, H - 15, RKL, W, H)
fill_rect(wfall_px, 27, 0, 32, H - 15, RK, W, H)
fill_rect(wfall_px, 29, 0, 32, H - 15, RKL, W, H)

# Water columns (vertical blue/white stripes with shimmer)
for x in range(5, 27):
    for y in range(0, H - 15):
        # Alternating blue-white columns for water streaks
        if (x + y // 4) % 6 < 1:
            wfall_px[y * W + x] = WW
        elif (x + y // 3) % 4 < 1:
            wfall_px[y * W + x] = WL
        elif (x + y // 5) % 5 == 2:
            wfall_px[y * W + x] = WD
        else:
            wfall_px[y * W + x] = WR

# Pool / splash at bottom (last 20 rows)
for y in range(H - 20, H):
    dy = y - (H - 20)
    width = 32 - dy // 3
    x_off = dy // 6
    for x in range(x_off, min(32, x_off + width)):
        wfall_px[y * W + x] = WL if (x + y) % 3 == 0 else WR

# Mist / spray in pool area
for y in range(H - 25, H - 10):
    for x in range(2, 30):
        if (x * 7 + y * 3) % 5 == 0:
            wfall_px[y * W + x] = SK

# Rocks at base of waterfall
for rx, ry, rw, rh in [(2, H-14, 8, 8), (12, H-12, 6, 6), (22, H-15, 7, 9)]:
    fill_rect(wfall_px, rx, ry, rx+rw, ry+rh, RK, W, H)
    fill_rect(wfall_px, rx, ry, rx+rw, ry+2, RKL, W, H)
    fill_rect(wfall_px, rx, ry, rx+2, ry+rh, RKL, W, H)

# Top edge where water pours over (bright white)
fill_rect(wfall_px, 5, 0, 27, 4, WW, W, H)

write_png(os.path.join(ASSETS, "bg_waterfall.png"), wfall_px, W, H)
print("bg_waterfall.png")

print("All background sprites written.")
