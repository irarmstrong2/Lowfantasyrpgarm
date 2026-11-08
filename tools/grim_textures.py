"""Copy art assets into the project with the Corvasse "grim pass" applied to their textures.

Desaturates, darkens and slightly flattens every texture, including PNGs embedded in .glb
files, so bright CC0 kits read as soot, wet stone and old cloth. Faction colours are added
later in-game as material tints.

Usage:  python -I tools/grim_textures.py <source_dir> <dest_dir> [--strength 1.0]
Copies the whole tree; .png and .glb files are processed, everything else is copied as-is.
"""
import argparse
import io
import json
import shutil
import struct
import sys
from pathlib import Path

from PIL import Image, ImageEnhance

SATURATION = 0.55
BRIGHTNESS = 0.72
CONTRAST = 0.92


def grim(png_bytes: bytes, strength: float) -> bytes:
    image = Image.open(io.BytesIO(png_bytes))
    alpha = image.getchannel("A") if image.mode in ("RGBA", "LA") else None
    rgb = image.convert("RGB")
    rgb = ImageEnhance.Color(rgb).enhance(1.0 - (1.0 - SATURATION) * strength)
    rgb = ImageEnhance.Brightness(rgb).enhance(1.0 - (1.0 - BRIGHTNESS) * strength)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.0 - (1.0 - CONTRAST) * strength)
    if alpha is not None:
        rgb.putalpha(alpha)
    out = io.BytesIO()
    rgb.save(out, "PNG")
    return out.getvalue()


def grim_glb(data: bytes, strength: float) -> bytes:
    """Rewrites embedded PNG images; appends them to the BIN chunk and repoints their bufferViews."""
    magic, version, _ = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF":
        return data
    json_len, json_type = struct.unpack_from("<I4s", data, 12)
    doc = json.loads(data[20:20 + json_len])
    bin_start = 20 + json_len
    bin_len, bin_type = struct.unpack_from("<I4s", data, bin_start)
    binary = bytearray(data[bin_start + 8:bin_start + 8 + bin_len])

    for image in doc.get("images", []):
        if "bufferView" not in image or image.get("mimeType") != "image/png":
            continue
        view = doc["bufferViews"][image["bufferView"]]
        offset = view.get("byteOffset", 0)
        processed = grim(bytes(binary[offset:offset + view["byteLength"]]), strength)
        while len(binary) % 4:
            binary.append(0)
        view["byteOffset"] = len(binary)
        view["byteLength"] = len(processed)
        binary.extend(processed)

    while len(binary) % 4:
        binary.append(0)
    doc["buffers"][0]["byteLength"] = len(binary)
    json_bytes = json.dumps(doc, separators=(",", ":")).encode()
    json_bytes += b" " * (-len(json_bytes) % 4)
    total = 12 + 8 + len(json_bytes) + 8 + len(binary)
    return (struct.pack("<4sII", b"glTF", version, total)
            + struct.pack("<I4s", len(json_bytes), b"JSON") + json_bytes
            + struct.pack("<I4s", len(binary), b"BIN\x00") + bytes(binary))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("source")
    parser.add_argument("dest")
    parser.add_argument("--strength", type=float, default=1.0)
    args = parser.parse_args()
    source, dest = Path(args.source), Path(args.dest)
    count = 0
    for path in source.rglob("*"):
        if path.is_dir() or path.suffix == ".import":
            continue
        target = dest / path.relative_to(source)
        target.parent.mkdir(parents=True, exist_ok=True)
        if path.suffix.lower() == ".png":
            target.write_bytes(grim(path.read_bytes(), args.strength))
        elif path.suffix.lower() == ".glb":
            target.write_bytes(grim_glb(path.read_bytes(), args.strength))
        else:
            shutil.copyfile(path, target)
        count += 1
    print(f"{count} files -> {dest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
