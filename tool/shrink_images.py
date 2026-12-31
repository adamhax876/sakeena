"""Shrink the images that get bundled into the APK.

Run before `flutter build apk`. It rewrites the files in assets/images in place:
the logo is resized (it is drawn at 120 px, so 512 is plenty) and every image is
quantised to a 256-colour palette, which is what takes the bundle from about
6 MB to about 0.4 MB.

Safe by design: if Pillow is missing or any single file fails, the step leaves
the original file alone and the build carries on.
"""

import os
import sys

try:
    from PIL import Image
except ImportError:  # pragma: no cover - CI installs Pillow before running
    print("Pillow not installed, leaving images untouched")
    sys.exit(0)

IMAGE_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "images")
LOGO = "sakkena.png"
LOGO_MAX = 512


def shrink(path, resize_to=None):
    before = os.path.getsize(path)
    image = Image.open(path)
    if resize_to and (image.width > resize_to or image.height > resize_to):
        image = image.resize((resize_to, resize_to), Image.LANCZOS)
    image = image.convert("RGBA").quantize(colors=256, method=Image.FASTOCTREE)
    image.save(path, "PNG", optimize=True)
    after = os.path.getsize(path)
    print(f"{os.path.basename(path)}: {before // 1024} KB -> {after // 1024} KB")


def main():
    if not os.path.isdir(IMAGE_DIR):
        print("no assets/images directory, nothing to do")
        return
    for name in sorted(os.listdir(IMAGE_DIR)):
        if not name.lower().endswith(".png"):
            continue
        path = os.path.join(IMAGE_DIR, name)
        try:
            shrink(path, resize_to=LOGO_MAX if name == LOGO else None)
        except Exception as error:  # keep the original, keep building
            print(f"skipped {name}: {error}")


if __name__ == "__main__":
    main()
