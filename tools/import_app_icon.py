"""Готовит иконку приложения 1024x1024 из присланного исходника.

Использование:
    python tools/import_app_icon.py <исходник.png> <назначение.png>
"""

import sys
from PIL import Image

SIZE = 1024


def main(source, destination):
    image = Image.open(source)
    if image.mode != "RGB":
        # Иконка лежит на белом фоне: прозрачные углы заливаем белым,
        # иначе после системного скругления они станут чёрными.
        background = Image.new("RGB", image.size, (255, 255, 255))
        if image.mode in ("RGBA", "LA"):
            background.paste(image, mask=image.getchannel("A"))
            image = background
        else:
            image = image.convert("RGB")

    image = image.resize((SIZE, SIZE), Image.LANCZOS)
    image.save(destination, "PNG")
    print("saved", destination, image.size, image.mode)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
