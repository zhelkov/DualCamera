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


def drop_shadow(box, radius, offset, blur, opacity):
    """Тень фигуры: размытие альфы, сдвиг по Y и ослабление альфы."""
    layer = Image.new("L", (W, W), 0)
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle(
        [box[0] * SS, (box[1] + offset) * SS, box[2] * SS, (box[3] + offset) * SS],
        radius=radius * SS, fill=int(255 * opacity))
    return layer.filter(ImageFilter.GaussianBlur(blur * SS))


canvas = Image.new("RGBA", (W, W), (255, 255, 255, 255))

big_box = (212, 112, 212 + 600, 112 + 800)
pip_box = (260, 160, 260 + 220, 160 + 220)

# Тень большого окна — единственное, что отделяет его от белого фона.
shadow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
shadow.putalpha(drop_shadow(big_box, 56, 16, 22, 0.32))
canvas = Image.alpha_composite(canvas, shadow)

# Тень окна PiP.
pip_shadow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
pip_shadow.putalpha(drop_shadow(pip_box, 28, 6, 10, 0.30))
canvas = Image.alpha_composite(canvas, pip_shadow)

# Большое окно — вертикальный прямоугольник.
canvas.paste(gradient(W, "#3B82F6", "#06B6D4").convert("RGBA"), (0, 0),
             rounded_mask(W, big_box, 56))

# Окно PiP в левом верхнем углу большого.
canvas.paste(gradient(W, "#FB923C", "#EA580C").convert("RGBA"), (0, 0),
             rounded_mask(W, pip_box, 28))

draw = ImageDraw.Draw(canvas)
draw.rounded_rectangle([c * SS for c in pip_box], radius=28 * SS,
                       outline=(255, 255, 255, 255), width=12 * SS)

icon = canvas.convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)
output = sys.argv[1] if len(sys.argv) > 1 else "AppIcon-1024.png"
icon.save(output, "PNG")
print("saved", output, icon.size)
