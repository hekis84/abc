"""Genererar ritbokssidor: stor bokstav + linjebild av ordbilden + ordet, och en etikettkarta
(ytans nummer i R+G) så att spelet kan fylla en hel yta med ett tryck.
Kör: EMOJI_COLRV1_TTF=<NotoColorEmoji COLRv1> python3 tools/make_coloring_pages.py"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage
import skia

ROOT = os.path.join(os.path.dirname(__file__), "..")
W, H = 900, 1100
LINE = 7
FRED = os.path.join(ROOT, "fonts", "Fredoka-Bold.ttf")
EMOJI = skia.Typeface.MakeFromFile(os.environ.get("EMOJI_COLRV1_TTF", "NotoColorEmoji_400Regular.ttf"))
OUT = os.path.join(ROOT, "images", "coloring")


def key(letter):
    return letter.lower().replace("ç", "c_cedilla").replace("ë", "e_umlaut")


def render_emoji(ch, size):
    s = skia.Surface(size, size)
    c = s.getCanvas(); c.clear(skia.ColorTRANSPARENT)
    blob = skia.TextBlob.MakeFromString(ch, skia.Font(EMOJI, size * 0.82)); b = blob.bounds()
    c.drawTextBlob(blob, (size - b.width()) / 2 - b.left(), (size - b.height()) / 2 - b.top(), skia.Paint(AntiAlias=True))
    arr = s.makeImageSnapshot().toarray()  # BGRA
    return Image.fromarray(arr[:, :, [2, 1, 0, 3]], "RGBA")


def picture_lines(ch, size):
    """Linjeteckning av en emoji: färgytor kvantiseras och gränserna blir linjer."""
    im = render_emoji(ch, size)
    alpha = np.array(im.split()[3]) > 128
    rgb = Image.new("RGB", im.size, (255, 255, 255)); rgb.paste(im, mask=im.split()[3])
    rgb = rgb.filter(ImageFilter.MedianFilter(7))
    q = np.array(rgb.quantize(colors=7, method=Image.Quantize.MEDIANCUT)).astype(np.int32)
    q[~alpha] = -1
    edge = np.zeros_like(alpha)
    edge[:, 1:] |= q[:, 1:] != q[:, :-1]
    edge[1:, :] |= q[1:, :] != q[:-1, :]
    edge = ndimage.binary_dilation(edge, iterations=2)
    return edge


def main():
    data = json.load(open(os.path.join(ROOT, "data", "alphabet_levels.json"), encoding="utf-8"))
    pages = []
    for si, st in enumerate(data["stations"]):
        for L in st["letters"]:
            letter, word, emoji = L["letter"], L["word_al"], L["emoji"]
            line = Image.new("L", (W, H), 0)
            d = ImageDraw.Draw(line)
            d.rounded_rectangle((12, 12, W - 12, H - 12), radius=60, outline=255, width=LINE)
            # stor bokstav uppe till vänster
            size = 270
            f = ImageFont.truetype(FRED, size)
            while f.getbbox(letter)[2] - f.getbbox(letter)[0] > 330:
                size -= 10; f = ImageFont.truetype(FRED, size)
            d.text((60, 40), letter, font=f, fill=0, stroke_width=LINE, stroke_fill=255)
            # ordet längst ner
            wsize = 150
            wf = ImageFont.truetype(FRED, wsize)
            while wf.getbbox(word)[2] - wf.getbbox(word)[0] > W - 120:
                wsize -= 8; wf = ImageFont.truetype(FRED, wsize)
            bb = wf.getbbox(word)
            d.text(((W - (bb[2] - bb[0])) / 2 - bb[0], H - 60 - (bb[3] - bb[1]) - bb[1]), word, font=wf, fill=0, stroke_width=LINE, stroke_fill=255)
            arr = np.array(line) > 128
            # bilden i mitten
            ps = 560
            pic = picture_lines(emoji, ps)
            ox, oy = W - ps - 50, 330
            arr[oy:oy + ps, ox:ox + ps] |= pic
            # ytor = sammanhängande områden som inte är linje
            labels, n = ndimage.label(~arr)
            # små smulor blir linje
            sizes = ndimage.sum(np.ones_like(labels), labels, index=np.arange(n + 1))
            small = np.isin(labels, np.where(sizes < 180)[0]) & (labels > 0)
            arr |= small
            labels, n = ndimage.label(~arr)
            lab = np.zeros((H, W, 3), np.uint8)
            lab[..., 0] = labels % 256
            lab[..., 1] = labels // 256
            k = key(letter)
            Image.fromarray(lab, "RGB").save(os.path.join(OUT, f"{k}_labels.png"))
            ln = Image.fromarray((arr * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8))
            rgba = Image.new("RGBA", (W, H), (43, 43, 52, 0)); rgba.putalpha(ln)
            rgba.save(os.path.join(OUT, f"{k}_lines.png"))
            pages.append({"letter": letter, "word": word, "station": si, "regions": int(n),
                          "lines": f"res://images/coloring/{k}_lines.png", "labels": f"res://images/coloring/{k}_labels.png"})
            print(letter, word, "ytor:", n)
    json.dump({"size": [W, H], "pages": pages}, open(os.path.join(ROOT, "data", "coloring_pages.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
