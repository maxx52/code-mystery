"""Build a read-only contact sheet from the saved TripoSR tower stages."""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def load_font(size):
    for candidate in ("/mnt/c/Windows/Fonts/arial.ttf",
                      "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        if Path(candidate).is_file():
            return ImageFont.truetype(candidate, size)
    return ImageFont.load_default()


def fit_image(path, box, background=(47, 51, 61)):
    image = Image.open(path).convert("RGBA")
    if image.getchannel("A").getextrema()[0] < 255:
        matte = Image.new("RGBA", image.size, (*background, 255))
        image = Image.alpha_composite(matte, image)
    image = image.convert("RGB")
    image.thumbnail(box, Image.Resampling.LANCZOS)
    canvas = Image.new("RGB", box, background)
    canvas.paste(image, ((box[0] - image.width) // 2, (box[1] - image.height) // 2))
    return canvas


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    root = args.project.resolve()
    source = root / "assets/source/sf3d-benchmark/tower-reference.png"
    generated = root / "assets/source/triposr-efbed6100bb74fedb105440459d8af6e/0"
    raw_preview = root / ".graphics/model-eAdcnR/source-front.png"
    glb_preview = root / ".graphics/model-5nGm4y/front.png"
    glb_three_quarter = root / ".graphics/model-5nGm4y/three-quarter.png"
    cards = [
        ("1. Исходный референс", "512 × 512 RGBA; объект целиком, bbox по центру", source),
        ("2. Вход TripoSR", "434 × 434 RGB; alpha crop/pad, масштаб 0.85, серый фон", generated / "input.png"),
        ("3. Сетка из OBJ", "До очистки и LOD: 188 192 треугольника", raw_preview),
        ("4. Запечённая текстура", "512 × 512; UV-атлас TripoSR", generated / "texture.png"),
        ("5. Первый GLB · спереди", "7 279 000 байт; исходная геометрия", glb_preview),
        ("6. Первый GLB · 3/4", "Та же сетка, другой ракурс", glb_three_quarter),
    ]
    for _, _, path in cards:
        if not path.is_file():
            raise FileNotFoundError(path)

    width, height = 1920, 1260
    margin, gap = 48, 28
    card_w = (width - 2 * margin - 2 * gap) // 3
    card_h = 520
    canvas = Image.new("RGB", (width, height), (22, 25, 33))
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, 24), "TripoSR · диагностика потери формы башни",
              font=load_font(38), fill=(242, 243, 247))
    draw.text((margin, 76), "Сохранённые этапы одной попытки · без повторной генерации и обработки сетки",
              font=load_font(22), fill=(172, 181, 195))

    for index, (title, detail, path) in enumerate(cards):
        col, row = index % 3, index // 3
        x = margin + col * (card_w + gap)
        y = 124 + row * (card_h + gap)
        draw.rounded_rectangle((x, y, x + card_w, y + card_h), radius=18,
                               fill=(37, 42, 53), outline=(68, 76, 91), width=2)
        draw.text((x + 20, y + 16), title, font=load_font(24), fill=(244, 215, 164))
        draw.text((x + 20, y + 52), detail, font=load_font(17), fill=(192, 201, 214))
        image = fit_image(path, (card_w - 32, card_h - 112))
        canvas.paste(image, (x + 16, y + 88))

    draw.text((margin, height - 30),
              "Файлы игры и исходная генерация не изменялись во время этого анализа.",
              font=load_font(18), fill=(172, 181, 195))
    destination = args.output or root / "docs/graphics/triposr-tower-stages.png"
    destination.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(destination, format="PNG", optimize=True)
    print(destination)


if __name__ == "__main__":
    main()
