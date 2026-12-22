#!/usr/bin/env python3
"""Draw the touch-button words in Dikas Studio's "Pixel Space" and pack them as one picture in play/js/tclabels.js.

usage: python3 tools/labels.py /path/to/PixelSpace.ttf   (run from the repository root)

The font is free for personal, unpaid projects only and is not part of this repository: only pictures of the words are.
"""
import sys, io, json, base64
from PIL import Image, ImageDraw, ImageFont
EM, SS = 72, 4                                    # letter size in the picture; drawn 4 times larger first
F = ImageFont.truetype(sys.argv[1], EM * SS)
WORDS = '''KULLAN ATEŞ ZIPLA FENER ŞARJÖR SİLAH TUŞ SEÇ ÇIK KOŞ ORTAK YAKIN GÖSTER KAYIT YAKLAŞ
USE SHOOT JUMP LIGHT RELOAD WEAPON KEYS SELECT EXIT RUN COMMON NEAR SHOW LOG BACK ZOOM Atla Sahneyi atla Skip scene
İngiliz anahtarı İşaret tabancası Tabanca Pompalı tüfek Plazma kesici Darbe tüfeği
Wrench Flare gun Pistol Shotgun Plasma cutter Pulse rifle II ? ‹ › L Z Q 0 1 2 3 4 5 6 7 8 9 /'''.split()
A, D = int(EM * SS * 1.0), int(EM * SS * .34)     # room above and below the baseline
def raw(ch):
    w = int(round(F.getlength(ch))); im = Image.new('L', (w, A + D)); ImageDraw.Draw(im).text((0, A), ch, font=F, fill=255, anchor='ls'); return im
ST = raw('l').getbbox(); ST = ST[2] - ST[0]       # width of one stroke
def glyph(ch):
    base = {'Ş': 'S', 'ş': 's', 'Ğ': 'G', 'ğ': 'g', 'İ': 'I'}.get(ch)
    if not base: return raw(ch)
    im = raw(base); d = ImageDraw.Draw(im); b = im.getbbox(); mid = (b[0] + b[2]) / 2; q = ST * .82
    def sq(x, y, s=q): d.rounded_rectangle([x, y, x + s, y + s], radius=s * .22, fill=255)
    if ch in 'Şş':                                # the font's own cedilla, taken from its Ç
        ced = raw('Ç'); ced.paste(0, (0, 0, ced.width, raw('C').getbbox()[3] + 1)); c = ced.getbbox(); part = ced.crop(c); im.paste(255, (int(mid - part.width / 2), c[1]), part)
    elif ch == 'İ': sq(mid - q / 2, b[1] - q * 1.7)
    else: y = b[1] - q * 2.5; sq(mid - q * 1.45, y); sq(mid + q * .45, y); sq(mid - q * .5, y + q * .85)
    return im
def word(t):
    gs = [glyph(c) for c in t]; im = Image.new('L', (sum(g.width for g in gs), A + D)); x = 0
    for g in gs: im.paste(g, (x, 0)); x += g.width
    return im.resize((max(1, round(im.width / SS)), round((A + D) / SS)), Image.LANCZOS)
ims = {w: word(w) for w in dict.fromkeys(WORDS)}; W, x, y, pos = 1024, 0, 0, {}; h = next(iter(ims.values())).height
for w, im in ims.items():
    if x + im.width > W: x, y = 0, y + h + 2
    pos[w] = [x, y, im.width]; x += im.width + 2
sheet = Image.new('L', (W, y + h)); [sheet.paste(im, tuple(pos[w][:2])) for w, im in ims.items()]
out = Image.new('LA', sheet.size, 255); out.putalpha(sheet); b = io.BytesIO(); out.save(b, 'PNG', optimize=True)
cap = raw('E').getbbox(); info = {'em': EM, 'h': h, 'base': round(A / SS), 'cap': round((cap[3] - cap[1]) / SS), 'words': pos}
open('play/js/tclabels.js', 'w', encoding='utf-8').write("'use strict';\n/* made by tools/labels.py: pictures of the touch-button words, lettering \"Pixel Space\" by Dikas Studio (personal, unpaid use only) */\n"
  "J.TCLAB = " + json.dumps(info, ensure_ascii=False) + ";\nJ.TCLAB.src = 'data:image/png;base64," + base64.b64encode(b.getvalue()).decode() + "';\n")
print(len(pos), 'words', sheet.size, len(b.getvalue()), 'bytes', info['cap']); bg = Image.new('L', sheet.size, 20); bg.paste(255, (0, 0), sheet); bg.save('/tmp/claude-0/s/307881317195/scratchpad/fs/sheet.png') if len(sys.argv) > 2 else None
