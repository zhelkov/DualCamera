"""Рендер иконки приложения DualCamera 1024x1024 по SVG-макету."""

import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
SS = 4  # суперсэмплинг
W = SIZE * SS


def hex_rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def gradient(size, start, end):
    """Диагональный градиент 135° от левого верхнего к правому нижнему углу."""
    x = np.linspace(0.0, 1.0, size, dtype=np.float32)[None, :]
    y = np.linspace(0.0, 1.0, size, dtype=np.float32)[:, None]
    t = np.clip((x + y) / 2.0, 0.0, 1.0)
    start_rgb = np.array(hex_rgb(start), dtype=np.float32)
    end_rgb = np.array(hex_rgb(end), dtype=np.float32)
    rgb = start_rgb[None, None, :] * (1 - t[:, :, None]) + end_rgb[None, None, :] * t[:, :, None]
    return Image.fromarray(rgb.astype(np.uint8), "RGB")


def rounded_mask(size, box, radius):
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle([c * SS for c in box], radius=radius * SS, fill=255)
    return mask


def blur_mask(box, radius, offset, blur, opacity):
    layer = Image.new("L", (W, W), 0)
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle(
        [(box[0] + offset[0]) * SS, (box[1] + offset[1]) * SS,
         (box[2] + offset[0]) * SS, (box[3] + offset[1]) * SS],
        radius=radius * SS, fill=int(255 * opacity))
    return layer.filter(ImageFilter.GaussianBlur(blur * SS))


canvas = gradient(W, "#0B1220", "#111827").convert("RGBA")

big_box = (128, 192, 128 + 768, 192 + 640)
pip_box = (568, 552, 568 + 280, 552 + 232)

# Мягкая тень под большим окном.
black = Image.new("RGBA", (W, W), (0, 0, 0, 0))
black.putalpha(blur_mask(big_box, 56, (0, 12), 16, 0.45))
canvas = Image.alpha_composite(canvas, black)

# Тень под окном PiP.
pip_shadow = Image.new("RGBA", (W, W), (11, 18, 32, int(255 * 0.35)))
canvas.paste(pip_shadow, (0, 0), rounded_mask(W, (574, 562, 854, 794), 32))

# Большое окно.
canvas.paste(gradient(W, "#3B82F6", "#06B6D4").convert("RGBA"), (0, 0),
             rounded_mask(W, big_box, 56))
draw = ImageDraw.Draw(canvas)
draw.rounded_rectangle([c * SS for c in big_box], radius=56 * SS,
                       outline=(248, 250, 252, 230), width=10 * SS)

# Окно PiP внутри большого.
canvas.paste(gradient(W, "#FB923C", "#EA580C").convert("RGBA"), (0, 0),
             rounded_mask(W, pip_box, 32))
draw = ImageDraw.Draw(canvas)
draw.rounded_rectangle([c * SS for c in pip_box], radius=32 * SS,
                       outline=(255, 255, 255, 255), width=12 * SS)

icon = canvas.convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)
output = sys.argv[1] if len(sys.argv) > 1 else "AppIcon-1024.png"
icon.save(output, "PNG")
print("saved", output, icon.size)
