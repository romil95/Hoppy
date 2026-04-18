"""Generate smooth cat animation frames from the existing cat_idle/walk/jump PNGs.

Walk cycle (4 frames): alternates between walk-pose and idle-pose so the legs
visually shift, plus a subtle body-bob via vertical offset.
Idle cycle (2 frames): idle pose + slight upward shift (breathing).
"""

import os
from PIL import Image

ASSETS = os.path.join(os.path.dirname(__file__), "..", "assets")


def crop_to_content(img, margin=40):
    """Return a copy cropped tightly around non-transparent pixels."""
    W, H = img.size
    px = img.load()
    min_x, min_y, max_x, max_y = W, H, 0, 0
    for y in range(H):
        for x in range(W):
            if px[x, y][3] > 10:
                if x < min_x: min_x = x
                if y < min_y: min_y = y
                if x > max_x: max_x = x
                if y > max_y: max_y = y
    if min_x > max_x:
        return img  # no content — return as-is
    return img.crop((
        max(0, min_x - margin),
        max(0, min_y - margin),
        min(W, max_x + margin + 1),
        min(H, max_y + margin + 1),
    ))


def normalize_to_height(img, target_h):
    """Scale image so its height == target_h, preserving aspect ratio."""
    w = max(1, int(img.width * target_h / img.height))
    return img.resize((w, target_h), Image.LANCZOS)


def pad_to_size(img, W, H):
    """Return new RGBA image of size (W, H) with img centered."""
    result = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ox = (W - img.width) // 2
    oy = (H - img.height) // 2
    result.paste(img, (ox, max(0, oy)))
    return result


def shift_vertical(img, dy):
    """Shift content up (dy>0) or down (dy<0), keeping canvas size."""
    result = Image.new("RGBA", img.size, (0, 0, 0, 0))
    if dy > 0:                          # content moves up on screen
        src = img.crop((0, dy, img.width, img.height))
        result.paste(src, (0, 0))
    elif dy < 0:                        # content moves down on screen
        dy = -dy
        src = img.crop((0, 0, img.width, img.height - dy))
        result.paste(src, (0, dy))
    return result


# ---------------------------------------------------------------------------
# Load and crop source images
# ---------------------------------------------------------------------------
idle_raw = Image.open(os.path.join(ASSETS, "cat_idle.png")).convert("RGBA")
walk_raw = Image.open(os.path.join(ASSETS, "cat_walk.png")).convert("RGBA")
jump_raw = Image.open(os.path.join(ASSETS, "cat_jump.png")).convert("RGBA")

idle_c = crop_to_content(idle_raw)
walk_c = crop_to_content(walk_raw)
jump_c = crop_to_content(jump_raw)

# ---------------------------------------------------------------------------
# Normalize all to a common height so the game scale stays consistent
# ---------------------------------------------------------------------------
TARGET_H = 800   # pixels tall — matches proportional size across all frames

idle_n = normalize_to_height(idle_c, TARGET_H)
walk_n = normalize_to_height(walk_c, TARGET_H)
jump_n = normalize_to_height(jump_c, TARGET_H)

# All frames get the same canvas size (max width × height)
max_w = max(idle_n.width, walk_n.width, jump_n.width)
canvas = (max_w, TARGET_H)

idle_f = pad_to_size(idle_n, *canvas)
walk_f = pad_to_size(walk_n, *canvas)
jump_f = pad_to_size(jump_n, *canvas)

# ---------------------------------------------------------------------------
# Walk cycle: 4 frames
#   1 — walk pose,       normal body height
#   2 — idle pose,       body up 18px  (other leg; transition)
#   3 — walk pose,       body up 10px  (mid-stride apex)
#   4 — idle pose,       body normal   (return)
# ---------------------------------------------------------------------------
walk_frames = [
    walk_f,
    shift_vertical(idle_f, 18),
    shift_vertical(walk_f, 10),
    idle_f,
]

for i, frame in enumerate(walk_frames, start=1):
    path = os.path.join(ASSETS, f"cat_walk_{i}.png")
    frame.save(path)
    print(f"  saved {os.path.basename(path)}  ({frame.size[0]}x{frame.size[1]})")

# ---------------------------------------------------------------------------
# Idle cycle: 2 frames (subtle breathing bob)
# ---------------------------------------------------------------------------
idle_frames = [
    idle_f,
    shift_vertical(idle_f, 8),
]

for i, frame in enumerate(idle_frames, start=1):
    path = os.path.join(ASSETS, f"cat_idle_{i}.png")
    frame.save(path)
    print(f"  saved {os.path.basename(path)}  ({frame.size[0]}x{frame.size[1]})")

# ---------------------------------------------------------------------------
# Jump frame (single, cropped/normalized)
# ---------------------------------------------------------------------------
jump_path = os.path.join(ASSETS, "cat_jump_1.png")
jump_f.save(jump_path)
print(f"  saved cat_jump_1.png  ({jump_f.size[0]}x{jump_f.size[1]})")

print("Cat frames generated.")
