from pathlib import Path
import json

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT.parent / "assets" / "Gemini_Generated_Image_4bwork4bwork4bwo.png"
BRAND = ROOT / "assets" / "branding"
BRAND.mkdir(parents=True, exist_ok=True)


def prepare_master() -> Image.Image:
    if not SOURCE.is_file():
        raise FileNotFoundError(f"Logo source image was not found: {SOURCE}")

    original = Image.open(SOURCE).convert("RGB")
    # The supplied artwork is square. Crop out its checkerboard margin while
    # keeping the white rounded logo panel and the complete JR mark.
    width, height = original.size
    side = min(width, height)
    left = (width - side) // 2
    top = (height - side) // 2
    crop = original.crop((left, top, left + side, top + side))
    panel = crop.crop((round(side * 0.10), round(side * 0.10), round(side * 0.90), round(side * 0.90)))

    # The rounded white panel is the icon artwork; make the checkerboard
    # outside its corners white so it does not appear in the installed icon.
    size = 1024
    panel = panel.resize((size, size), Image.Resampling.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), radius=round(size * 0.19), fill=255)
    background = Image.new("RGB", (size, size), "white")
    background.paste(panel, mask=mask)
    return background


master = prepare_master()
master.save(BRAND / "jr_futsal.png", optimize=True)


def save_icon(path: Path, size: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    master.resize((size, size), Image.Resampling.LANCZOS).save(path, optimize=True)


# Android launcher density buckets.
android_sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
for density, size in android_sizes.items():
    save_icon(ROOT / "android/app/src/main/res" / f"mipmap-{density}" / "ic_launcher.png", size)

# iOS and macOS asset catalogs declare their required icon filenames and sizes.
for catalog in (
    ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset",
    ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset",
):
    manifest = json.loads((catalog / "Contents.json").read_text(encoding="utf-8"))
    for item in manifest["images"]:
        filename = item.get("filename")
        if not filename:
            continue
        scale = int(item.get("scale", "1x").removesuffix("x"))
        pixels = round(float(item["size"].split("x")[0]) * scale)
        save_icon(catalog / filename, pixels)

# Windows executable icon.
master.save(
    ROOT / "windows/runner/resources/app_icon.ico",
    format="ICO",
    sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
)

# Flutter web/PWA icons and favicon.
web_icons = {
    "Icon-192.png": 192,
    "Icon-512.png": 512,
    "Icon-maskable-192.png": 192,
    "Icon-maskable-512.png": 512,
    "favicon.png": 32,
}
for filename, size in web_icons.items():
    save_icon(ROOT / "web" / ("icons" if filename != "favicon.png" else "") / filename, size)
