"""Brain Gym icon - realistic brain on top, bold dumbbell below, modern app style."""
import math, os
from PIL import Image, ImageDraw, ImageFilter

SIZES = [
    (20,"icon-20x20@1x.png"),(40,"icon-20x20@2x.png"),(60,"icon-20x20@3x.png"),
    (29,"icon-29x29@1x.png"),(58,"icon-29x29@2x.png"),(87,"icon-29x29@3x.png"),
    (40,"icon-40x40@1x.png"),(80,"icon-40x40@2x.png"),(120,"icon-40x40@3x.png"),
    (120,"icon-60x60@2x.png"),(180,"icon-60x60@3x.png"),
    (76,"icon-76x76@1x.png"),(152,"icon-76x76@2x.png"),
    (167,"icon-83.5x83.5@2x.png"),(1024,"icon-1024x1024@1x.png"),
]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "ios/Runner/Assets.xcassets/AppIcon.appiconset")

# Rich premium gradient: deep teal to navy
BG1 = (10, 55, 85)
BG2 = (5, 25, 50)
BRAIN = (248, 242, 235)    # warm off-white
BRAIN_DARK = (220, 200, 185)
BRAIN_LINE = (180, 160, 145)
ACCENT = (255, 200, 80)     # warm gold


def bg(size):
    img = Image.new("RGBA", (size, size))
    for y in range(size):
        t = y / size
        r = int(BG1[0] + (BG2[0] - BG1[0]) * t)
        g = int(BG1[1] + (BG2[1] - BG1[1]) * t)
        b = int(BG1[2] + (BG2[2] - BG1[2]) * t)
        for x in range(size):
            img.putpixel((x, y), (r, g, b, 255))
    return img


def rounded_mask(size, frac=0.22):
    r = int(size * frac)
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size, size], r, fill=255)
    return m


def ellipse_centered(draw, cx, cy, rx, ry, **kw):
    """Draw ellipse centered at cx,cy with radii rx,ry."""
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], **kw)


def draw_brain(draw, cx, cy, s):
    """Realistic brain: two hemispheres with cortical folds, bridge, stem."""
    # Base brain shape - two large overlapping ellipses
    rx = int(s * 170)
    ry = int(s * 130)
    gap = int(s * 30)

    # Left hemisphere
    ellipse_centered(draw, cx - gap, cy, rx, ry, fill=BRAIN)
    # Right hemisphere
    ellipse_centered(draw, cx + gap, cy, rx, ry, fill=BRAIN)

    # Central bridge (corpus callosum)
    bridge_w = int(s * 70)
    bridge_h = int(s * 40)
    bridge_y = cy + int(s * 35)
    ellipse_centered(draw, cx, bridge_y, bridge_w, bridge_h, fill=BRAIN)

    # Brain stem
    stem_w = int(s * 24)
    stem_h = int(s * 65)
    stem_y = cy + ry - int(s * 5)
    draw.rounded_rectangle(
        [cx - stem_w, stem_y, cx + stem_w, stem_y + stem_h],
        radius=int(s * 10), fill=BRAIN
    )
    # Stem center line
    draw.line([cx, int(stem_y + s*8), cx, int(stem_y + stem_h - s*8)],
              fill=(*BRAIN_LINE, 80), width=max(1, int(s * 3)))

    # Cortical folds (sulci) - curved lines on each hemisphere
    lw = max(1, int(s * 5))
    for side, ox in [(-1, cx - gap), (1, cx + gap)]:
        # Multiple fold lines on each side
        folds = [
            # (y_offset, rx, ry, start, end)
            (int(s * -50), int(s * 90), int(s * 40), 160, 380),
            (int(s * -15), int(s * 110), int(s * 35), 170, 370),
            (int(s * 20), int(s * 100), int(s * 35), 175, 365),
            (int(s * 55), int(s * 80), int(s * 30), 180, 360),
        ]
        for yo, frx, fry, start, end in folds:
            draw.arc(
                [ox - frx, cy + yo - fry, ox + frx, cy + yo + fry],
                start=start, end=end,
                fill=BRAIN_LINE, width=lw
            )

    # Highlight on top of brain
    highlight_rx = int(s * 80)
    highlight_ry = int(s * 60)
    for side, ox in [(-1, cx - gap), (1, cx + gap)]:
        ellipse_centered(draw, ox - int(s*20), cy - int(s*50),
                         highlight_rx, highlight_ry,
                         fill=(255, 255, 255, 30))


def draw_dumbbell(draw, cx, cy, s):
    """Bold gym dumbbell below the brain."""
    bar_w = int(s * 280)
    bar_h = int(s * 28)
    weight_r = int(s * 110)
    weight_h = int(s * 180)

    # Center bar
    draw.rounded_rectangle(
        [cx - bar_w, cy - bar_h//2, cx + bar_w, cy + bar_h//2],
        radius=bar_h//2, fill=(*BRAIN, 230)
    )
    # Bar grip knurling lines
    for i in range(-4, 5):
        lx = cx + i * int(s * 25)
        draw.line([lx, cy - bar_h//2 + 4, lx, cy + bar_h//2 - 4],
                  fill=(*BRAIN_LINE, 60), width=max(1, int(s * 2)))

    # Left weight plates
    for i in [-1, 0, 1]:
        px = cx - bar_w - weight_r + i * int(s * 5)
        draw.rounded_rectangle(
            [px - weight_r, cy - weight_h//2, px + weight_r, cy + weight_h//2],
            radius=int(s * 14), fill=ACCENT
        )
        # Plate center hole
        hole_r = int(s * 30)
        draw.ellipse(
            [px - hole_r, cy - hole_r, px + hole_r, cy + hole_r],
            fill=BG2
        )
        # Plate highlight
        draw.rounded_rectangle(
            [px - weight_r + int(s*8), cy - weight_h//2 + int(s*8),
             px + weight_r - int(s*8), cy + weight_h//2 - int(s*8)],
            radius=int(s * 10), fill=(*ACCENT, 80)
        )

    # Right weight plates
    for i in [-1, 0, 1]:
        px = cx + bar_w + weight_r + i * int(s * 5)
        draw.rounded_rectangle(
            [px - weight_r, cy - weight_h//2, px + weight_r, cy + weight_h//2],
            radius=int(s * 14), fill=ACCENT
        )
        hole_r = int(s * 30)
        draw.ellipse(
            [px - hole_r, cy - hole_r, px + hole_r, cy + hole_r],
            fill=BG2
        )
        draw.rounded_rectangle(
            [px - weight_r + int(s*8), cy - weight_h//2 + int(s*8),
             px + weight_r - int(s*8), cy + weight_h//2 - int(s*8)],
            radius=int(s * 10), fill=(*ACCENT, 80)
        )


def draw_glow(draw, size, s):
    """Soft radial glow behind the main content."""
    cx, cy = size / 2, size * 0.35
    step = max(1, int(s * 8))
    for r in range(int(s * 350), int(s * 50), -step):
        alpha = int(8 * (1 - r / max(1, s * 350)))
        draw.ellipse(
            [cx - r, cy - r, cx + r, cy + r],
            fill=(100, 200, 255, alpha)
        )


def generate_icon(size_px, path):
    img = bg(size_px)
    draw = ImageDraw.Draw(img)
    s = size_px / 1024.0

    # Soft glow
    draw_glow(draw, size_px, s)

    # Layout: brain top, dumbbell bottom
    cx = size_px / 2
    brain_cy = size_px * 0.32
    dumbbell_cy = size_px * 0.72

    # Brain
    draw_brain(draw, cx, brain_cy, s)

    # Dumbbell
    draw_dumbbell(draw, cx, dumbbell_cy, s)

    # iOS rounded corners
    img.putalpha(rounded_mask(size_px))
    img.save(path, "PNG")
    print(f"  OK {os.path.basename(path)}")


def main():
    os.makedirs(OUT, exist_ok=True)
    print(f"Generating {len(SIZES)} icons...\n")
    for sz, fn in SIZES:
        generate_icon(sz, os.path.join(OUT, fn))
    generate_icon(1024, os.path.join(OUT, "..", "icon_preview.png"))
    print("\nDone!")


if __name__ == "__main__":
    main()
