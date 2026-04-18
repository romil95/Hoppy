"""Generate Godot 4 .import + .ctex + .md5 files for new PNG assets.

Run with:  py tools/gen_imports.py   (from project root)

The ctex binary format (56-byte header + lossless WebP):
  [0-3]   b"GST2" magic
  [4-7]   uint32 LE  version = 1
  [8-11]  uint32 LE  width
  [12-15] uint32 LE  height
  [16-19] bytes      0x00 0x00 0x00 0x0D  (constant)
  [20-23] bytes      0xFF 0xFF 0xFF 0xFF  (constant)
  [24-35] bytes      12 zeros
  [36-39] uint32 LE  2  (constant)
  [40-41] uint16 LE  width
  [42-43] uint16 LE  height
  [44-47] uint32 LE  0
  [48-51] uint32 LE  5  (DATA_FORMAT_LOSSLESS_WEBP)
  [52-55] uint32 LE  data_size
  [56+]             lossless WebP bytes
"""

import os, io, struct, hashlib, random, string
from PIL import Image

ROOT     = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
ASSETS   = os.path.join(ROOT, "assets")
IMPORTED = os.path.join(ROOT, ".godot", "imported")

NEW_PNGS = [
    "bg_mountain.png",
    "bg_cloud.png",
    "bg_tree.png",
    "bg_waterfall.png",
    "cat_idle_1.png",
    "cat_idle_2.png",
    "cat_walk_1.png",
    "cat_walk_2.png",
    "cat_walk_3.png",
    "cat_walk_4.png",
    "cat_jump_1.png",
]

_UID_CHARS = string.ascii_lowercase + string.digits


def _uid() -> str:
    return "uid://" + "".join(random.choices(_UID_CHARS, k=12))


def _make_ctex(img: Image.Image) -> bytes:
    if img.mode != "RGBA":
        img = img.convert("RGBA")
    w, h = img.size

    buf = io.BytesIO()
    img.save(buf, "WEBP", lossless=True, quality=100)
    webp = buf.getvalue()

    hdr = bytearray(56)
    hdr[0:4] = b"GST2"
    struct.pack_into("<I", hdr,  4, 1)
    struct.pack_into("<I", hdr,  8, w)
    struct.pack_into("<I", hdr, 12, h)
    hdr[16:20] = bytes([0x00, 0x00, 0x00, 0x0D])
    hdr[20:24] = bytes([0xFF, 0xFF, 0xFF, 0xFF])
    struct.pack_into("<I", hdr, 36, 2)
    struct.pack_into("<H", hdr, 40, w)
    struct.pack_into("<H", hdr, 42, h)
    struct.pack_into("<I", hdr, 48, 5)
    struct.pack_into("<I", hdr, 52, len(webp))
    return bytes(hdr) + webp


def _make_import(png_name: str, ctex_name: str, uid: str) -> str:
    return f"""\
[remap]

importer="texture"
type="CompressedTexture2D"
uid="{uid}"
path="res://.godot/imported/{ctex_name}"
metadata={{
"vram_texture": false
}}

[deps]

source_file="res://assets/{png_name}"
dest_files=["res://.godot/imported/{ctex_name}"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""


os.makedirs(IMPORTED, exist_ok=True)

for png_name in NEW_PNGS:
    png_path = os.path.join(ASSETS, png_name)
    if not os.path.exists(png_path):
        print(f"  SKIP (missing): {png_name}")
        continue

    png_bytes = open(png_path, "rb").read()
    img       = Image.open(io.BytesIO(png_bytes)).convert("RGBA")

    ctex_data   = _make_ctex(img)
    path_hash   = hashlib.md5(f"res://assets/{png_name}".encode()).hexdigest()
    ctex_name   = f"{png_name}-{path_hash}.ctex"
    uid         = _uid()

    # Write ctex
    ctex_path = os.path.join(IMPORTED, ctex_name)
    open(ctex_path, "wb").write(ctex_data)

    # Write md5 sidecar
    src_md5  = hashlib.md5(png_bytes).hexdigest()
    dest_md5 = hashlib.md5(ctex_data).hexdigest()
    md5_path = ctex_path.replace(".ctex", ".md5")
    open(md5_path, "w").write(f'source_md5="{src_md5}"\ndest_md5="{dest_md5}"\n')

    # Write .import
    import_path = os.path.join(ASSETS, png_name + ".import")
    open(import_path, "w").write(_make_import(png_name, ctex_name, uid))

    w, h = img.size
    print(f"  {png_name}  {w}x{h}  ctex={len(ctex_data)}b")

print("Done.")
