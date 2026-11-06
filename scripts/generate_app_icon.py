#!/usr/bin/env python3
import os
import shutil
import subprocess
from PIL import Image, ImageDraw, ImageFilter

def generate():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    project_dir = os.path.dirname(script_dir)
    assets_dir = os.path.join(project_dir, "assets")
    banner_path = os.path.join(assets_dir, "banner.jpg")
    
    if not os.path.exists(banner_path):
        raise FileNotFoundError(f"Banner image not found at {banner_path}")

    print("Reading banner image...")
    im = Image.open(banner_path).convert("RGBA")

    # Precise crop of the icon with glowing border from banner
    # Center (512, 140), radius 94 (box: 418, 46, 606, 234)
    box = (418, 46, 606, 234)
    cropped = im.crop(box)

    # Resize to 1024x1024 base
    im1024 = cropped.resize((1024, 1024), Image.Resampling.LANCZOS)
    im1024 = im1024.filter(ImageFilter.UnsharpMask(radius=2, percent=120, threshold=2))

    # Mask to macOS squircle (corner radius ~ 22.37% of size)
    mask = Image.new("L", (1024 * 4, 1024 * 4), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle([0, 0, 1024 * 4, 1024 * 4], radius=int(1024 * 4 * 0.2237), fill=255)
    mask = mask.resize((1024, 1024), Image.Resampling.LANCZOS)

    masked_icon = im1024.copy()
    masked_icon.putalpha(mask)

    # Apple standard macOS app icon canvas: 824x824 icon inside 1024x1024 with drop shadow
    canvas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    inner_size = 824
    pad = (1024 - inner_size) // 2
    scaled_icon = masked_icon.resize((inner_size, inner_size), Image.Resampling.LANCZOS)

    # Drop shadow
    alpha = scaled_icon.split()[-1]
    shadow_mask = Image.new("L", (1024, 1024), 0)
    shadow_mask.paste(alpha, (pad, pad + 12))
    shadow_layer = Image.new("RGBA", (1024, 1024), (0, 0, 0, 110))
    shadow_layer.putalpha(shadow_mask)
    shadow_blurred = shadow_layer.filter(ImageFilter.GaussianBlur(16))

    canvas = Image.alpha_composite(canvas, shadow_blurred)
    canvas.paste(scaled_icon, (pad, pad), scaled_icon)

    # Save master 1024x1024 icon
    app_icon_png = os.path.join(assets_dir, "AppIcon.png")
    canvas.save(app_icon_png, "PNG")
    print(f"Saved master icon: {app_icon_png}")

    # Generate iconset
    iconset_dir = os.path.join(assets_dir, "AppIcon.iconset")
    if os.path.exists(iconset_dir):
        shutil.rmtree(iconset_dir)
    os.makedirs(iconset_dir, exist_ok=True)

    sizes = [
        ("icon_16x16.png", 16),
        ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32),
        ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128),
        ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256),
        ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512),
        ("icon_512x512@2x.png", 1024),
    ]

    for name, s in sizes:
        resized = canvas.resize((s, s), Image.Resampling.LANCZOS)
        resized.save(os.path.join(iconset_dir, name), "PNG")

    # Run iconutil
    icns_path = os.path.join(assets_dir, "AppIcon.icns")
    subprocess.run(["iconutil", "-c", "icns", iconset_dir, "-o", icns_path], check=True)
    print(f"Successfully generated macOS icon: {icns_path}")

    # Clean up iconset folder
    shutil.rmtree(iconset_dir)

if __name__ == "__main__":
    generate()
