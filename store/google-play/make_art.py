from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
src = Image.open('/home/claude/fracture-core/public/menu/fracture-city.jpg').convert('RGB')
F = '/tmp/play/Rajdhani-Bold.ttf'

def glow_text(img, xy, text, size, fill, glow, anchor='mm', spacing=0):
    font = ImageFont.truetype(F, size)
    layer = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.text(xy, text, font=font, fill=glow, anchor=anchor)
    blur = layer.filter(ImageFilter.GaussianBlur(size * 0.18))
    img.alpha_composite(blur); img.alpha_composite(blur)
    d2 = ImageDraw.Draw(img)
    d2.text(xy, text, font=font, fill=fill, anchor=anchor, stroke_width=max(1, size // 40), stroke_fill=(20, 8, 40, 255))

# ---- feature graphic 1024x500: the key art, the title over the street between the towers
fg = src.crop((0, 40, 1280, 665)).resize((1024, 500), Image.LANCZOS)
fg = ImageEnhance.Contrast(fg).enhance(1.12)
fg = ImageEnhance.Color(fg).enhance(1.15).convert('RGBA')
shade = Image.new('RGBA', fg.size, (0, 0, 0, 0))
sd = ImageDraw.Draw(shade)
for y in range(500):
    a = int(150 * max(0, (y - 230) / 270) ** 1.3)
    sd.line([(0, y), (1024, y)], fill=(6, 4, 18, a))
fg.alpha_composite(shade)
glow_text(fg, (512, 318), 'WORLD FRACTURE', 112, (245, 236, 255, 255), (190, 90, 255, 230))
glow_text(fg, (512, 392), 'OPEN-WORLD  ·  NEON CITIES  ·  RACING  ·  RAIDS', 30, (225, 210, 255, 255), (140, 60, 220, 180))
fg.convert('RGB').save('/tmp/play/out/feature-graphic-1024x500.png')

# ---- icon 512x512: the rift over the street, two towers either side, a hard "WF"
ic = src.crop((300, 60, 980, 740)).resize((512, 512), Image.LANCZOS)
ic = ImageEnhance.Contrast(ic).enhance(1.25)
ic = ImageEnhance.Color(ic).enhance(1.35)
ic = ImageEnhance.Brightness(ic).enhance(1.12).convert('RGBA')
import numpy as np
yy, xx = np.mgrid[0:512, 0:512]
r = np.sqrt((xx - 256) ** 2 + (yy - 256) ** 2) / 362.0
alpha = (np.clip((r - 0.45) / 0.55, 0, 1) ** 1.6 * 190).astype(np.uint8)
v = Image.fromarray(np.dstack([np.full((512, 512), 4, np.uint8), np.full((512, 512), 2, np.uint8), np.full((512, 512), 14, np.uint8), alpha]), 'RGBA')
ic.alpha_composite(v)
glow_text(ic, (256, 372), 'WF', 210, (250, 244, 255, 255), (200, 100, 255, 255))
ic.convert('RGB').save('/tmp/play/out/icon-512.png')
print('ok')
