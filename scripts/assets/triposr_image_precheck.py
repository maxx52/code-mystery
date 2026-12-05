"""Check composition and object visibility before local single-image 3D reconstruction."""
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageOps


def inspect(path: Path) -> dict:
    image = ImageOps.exif_transpose(Image.open(path)).convert("RGBA")
    width, height = image.size
    has_alpha = image.getchannel("A").getextrema()[0] < 250
    if has_alpha:
        mask = image.getchannel("A").point(lambda value: 255 if value > 24 else 0)
        mask_method = "alpha"
    else:
        rgb = image.convert("RGB")
        thickness = max(1, min(width, height) // 50)
        # Border averaging includes dark zeros; calculate the actual border-color mean.
        border_colors = [rgb.getpixel((x, y)) for x, y in _sample_points(width, height)
                         if x < thickness or y < thickness or x >= width - thickness or y >= height - thickness]
        bg = tuple(sum(color[i] for color in border_colors) / max(1, len(border_colors))
                   for i in range(3))
        threshold = 26
        background = Image.new("RGB", (width, height), tuple(round(c) for c in bg))
        mask = ImageChops.difference(rgb, background).convert("L").point(
            lambda value: 255 if value > threshold else 0)
        mask_method = "estimated-from-border"

    bbox = mask.getbbox()
    errors, warnings = [], []
    if min(width, height) < 128:
        errors.append("minimum dimension is below 128 pixels")
    aspect = width / height if height else 0
    if not 0.67 <= aspect <= 1.5:
        warnings.append("image is not close to square; center the object in a square canvas where possible")
    if not bbox:
        errors.append("no foreground object could be detected")
        bbox = (0, 0, width, height)
    left, top, right, bottom = bbox
    bw, bh = right - left, bottom - top
    fill = mask.histogram()[255] / max(1, width * height)
    cx, cy = (left + right) / (2 * width), (top + bottom) / (2 * height)
    margins = {"left": left / width, "top": top / height,
               "right": (width - right) / width, "bottom": (height - bottom) / height}
    cropped = min(margins.values()) < 0.012
    centered = abs(cx - 0.5) <= 0.08 and abs(cy - 0.5) <= 0.08
    if cropped:
        warnings.append("foreground touches the image edge and may be cropped")
    if not centered:
        warnings.append("foreground bounding box is off-center")
    if fill < 0.06:
        warnings.append("foreground occupies little of the image; crop closer while keeping a safety margin")
    if fill > 0.82:
        warnings.append("foreground nearly fills the canvas; check that extremities are not clipped")
    if bw / width > 0.96 or bh / height > 0.96:
        warnings.append("foreground nearly reaches the canvas boundary")
    if not has_alpha:
        warnings.append("source has no transparency; foreground detection is estimated from border colors")
    return {
        "file": str(path), "width": width, "height": height, "aspect_ratio": round(aspect, 4),
        "has_transparency": has_alpha, "foreground_detection": mask_method,
        "foreground_bbox_px": [left, top, right, bottom], "foreground_occupancy": round(fill, 4),
        "foreground_center_normalized": [round(cx, 4), round(cy, 4)],
        "margins_normalized": {key: round(value, 4) for key, value in margins.items()},
        "possibly_cropped": cropped, "centered": centered,
        "status": "blocked" if errors else ("review" if warnings else "ready"),
        "errors": errors, "warnings": warnings,
    }


def _sample_points(width, height, step=8):
    for y in range(0, height, step):
        for x in range(0, width, step):
            yield x, y


if __name__ == "__main__":
    result = inspect(Path(sys.argv[1]))
    print(json.dumps(result, ensure_ascii=False, indent=2))
    sys.exit(2 if result["status"] == "blocked" else 0)
