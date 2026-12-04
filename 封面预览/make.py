"""脑洞王 封面：游戏 4:3 (1200x900) + 视频 16:9 (1920x1080)。全部用游戏内像素素材，最近邻放大。"""
import math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

S = '/tmp/claude-0/s/884812899979/scratchpad/cover/'
SRC = S + 'src/'
FONT = SRC + 'pixel.ttf'
BG = (9, 8, 16)
GOLD = (255, 226, 120)
PINK = (255, 120, 150)
GREEN = (120, 230, 130)


def load(name):
    return Image.open(SRC + name).convert('RGBA')


def crop(im):
    return im.crop(im.getbbox())


def up(im, k):
    return im.resize((round(im.width * k), round(im.height * k)), Image.NEAREST)


WQY = '/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc'
STYLES = {  # 名字: (字体, 字号, ttc 序号, 横向加粗, 纵向加粗)
    'game': (FONT, 12, 0, 0, 0),     # 游戏里的像素字体（只用来写 Story Jam）
    'title': (WQY, 24, 0, 1, 1),
    'body': (WQY, 16, 1, 1, 0),      # 文泉驿点阵正黑 16px
}


def pixel_text(text, style, k, fill, outline=(20, 10, 30), shadow=(0, 0, 0), ol=1, sh=2):
    """按原始像素尺寸、不抗锯齿地画字（可加粗），再整数倍放大：保证是干净的像素块。"""
    path, size, idx, bx, by = STYLES[style]
    f = ImageFont.truetype(path, size, index=idx)
    l, t, r, b = f.getbbox(text)
    pad = ol + sh + 2
    w, h = r - l + pad * 2 + bx, b - t + pad * 2 + by
    a = Image.new('L', (w, h), 0)
    d = ImageDraw.Draw(a)
    d.fontmode = '1'
    d.text((pad - l, pad - t), text, font=f, fill=255)
    mask = a.copy()
    for dx in range(bx + 1):
        for dy in range(by + 1):
            mask = ImageChops.lighter(mask, ImageChops.offset(a, dx, dy))
    # 描边 = mask 膨胀
    ol_mask = mask.filter(ImageFilter.MaxFilter(ol * 2 + 1)) if ol else mask
    out = Image.new('RGBA', (w + sh, h + sh), (0, 0, 0, 0))
    out.paste(Image.new('RGBA', (w, h), shadow + (255,)), (sh, sh), ol_mask)
    out.paste(Image.new('RGBA', (w, h), outline + (255,)), (0, 0), ol_mask)
    if isinstance(fill, list):  # 上下两色渐变（按像素行硬切，保持像素感）
        grad = Image.new('RGBA', (w, h))
        gd = ImageDraw.Draw(grad)
        bb = mask.getbbox()
        for y in range(h):
            tt = min(1, max(0, (y - bb[1]) / max(1, bb[3] - bb[1] - 1)))
            c = fill[0] if tt < 0.55 else fill[1]
            gd.line([(0, y), (w, y)], fill=c + (255,))
        out.paste(grad, (0, 0), mask)
    else:
        out.paste(Image.new('RGBA', (w, h), fill + (255,)), (0, 0), mask)
    return up(out, k)


def split_face(k, angle_dx=0.35):
    """女孩 / 蜥蜴人 同一姿势的两张头像，斜着一刀拼起来。"""
    girl = load('ROMART_npc0.png')
    liz = load('caracter_lizard_girl_pp_蜥蜴人大头像.png')
    w, h = girl.size
    m = Image.new('L', (w, h), 0)
    d = ImageDraw.Draw(m)
    cx = w // 2 + 2
    d.polygon([(cx + h * angle_dx / 2, 0), (w, 0), (w, h), (cx - h * angle_dx / 2, h)], fill=255)
    face = girl.copy()
    face.paste(liz, (0, 0), ImageChops.multiply(m, liz.getchannel('A')))
    # 裂缝：沿切线画一条亮线
    seam = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(seam)
    sd.line([(cx + h * angle_dx / 2, 0), (cx - h * angle_dx / 2, h)], fill=GOLD + (255,), width=1)
    seam = Image.composite(seam, Image.new('RGBA', (w, h), (0, 0, 0, 0)), face.getchannel('A'))
    face.alpha_composite(seam)
    return up(face, k)


def glow(size, center, radius, color, strength=120):
    g = Image.new('RGBA', size, (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    x, y = center
    d.ellipse([x - radius, y - radius, x + radius, y + radius], fill=color + (strength,))
    return g.filter(ImageFilter.GaussianBlur(radius * 0.45))


def background(size, seed):
    W, H = size
    im = Image.new('RGBA', size, BG + (255,))
    # 电梯井砖墙：最近邻放大平铺，压暗
    shaft = load('envirment_tiles_电梯井.png')
    k = 4
    tile = up(shaft.crop((20, 40, 213, 230)), k)
    tile = Image.blend(Image.new('RGBA', tile.size, BG + (255,)), tile, 0.18)
    for y in range(0, H, tile.height):
        for x in range(0, W, tile.width):
            im.alpha_composite(tile, (x, y))
    # 速度线（扔东西的感觉）
    rnd = random.Random(seed)
    d = ImageDraw.Draw(im)
    for _ in range(46):
        y = rnd.randrange(0, H)
        x = rnd.randrange(-200, W)
        ln = rnd.randrange(80, 360)
        c = rnd.choice([(60, 50, 90), (80, 60, 110), (50, 70, 90)])
        d.rectangle([x, y, x + ln, y + rnd.choice([4, 4, 8])], fill=c + (rnd.randrange(60, 140),))
    return im


def thrown(name, k, rot):
    im = up(crop(load(name)), k)
    return im.rotate(rot, Image.NEAREST, expand=True)


def place(canvas, im, cx, cy, shadow=True):
    x, y = int(cx - im.width / 2), int(cy - im.height / 2)
    if shadow:
        sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
        sh.paste((0, 0, 0, 150), (0, 0), im.getchannel('A'))
        canvas.alpha_composite(sh, (x + 10, y + 12))
    canvas.alpha_composite(im, (x, y))


def tag(text, k, bg, fg=(255, 255, 255)):
    t = pixel_text(text, 'body', k, fg, outline=bg, shadow=bg, ol=0, sh=0)
    pw, ph = 6 * k, 3 * k
    box = Image.new('RGBA', (t.width + pw * 2, t.height + ph * 2), bg + (255,))
    # 像素圆角：切掉四个角各一块
    c = k
    for (x, y) in [(0, 0), (box.width - c, 0), (0, box.height - c), (box.width - c, box.height - c)]:
        box.paste((0, 0, 0, 0), (x, y, x + c, y + c))
    box.alpha_composite(t, (pw, ph))
    return box


def vignette(im, amt=170):
    W, H = im.size
    v = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(v)
    d.ellipse([-W * 0.25, -H * 0.3, W * 1.25, H * 1.3], fill=255)
    v = v.filter(ImageFilter.GaussianBlur(min(W, H) * 0.12))
    dark = Image.new('RGBA', (W, H), (0, 0, 0, amt))
    dark.putalpha(ImageChops.invert(v).point(lambda p: p * amt // 255))
    im.alpha_composite(dark)


# ---------------------------------------------------------------- 16:9 视频封面
def video_cover():
    W, H = 1920, 1080
    im = background((W, H), 7)
    im.alpha_composite(glow((W, H), (1380, 560), 470, (120, 60, 160), 150))
    im.alpha_composite(glow((W, H), (1520, 520), 260, (60, 160, 90), 90))

    # 被扔的东西（先画在后面）
    for name, k, rot, x, y in [
        ('Branch_toilet_副本.png', 3, -18, 1010, 250),
        ('Branch_bucket_副本.png', 3, 24, 1810, 170),
        ('Branch_broom_副本.png', 3, -55, 1830, 900),
        ('Branch_Subject_UI14_副本.png', 2, 30, 640, 880),
        ('Branch_chair_副本.png', 2.5, 14, 900, 860),
        ('Branch_water_bottle_2_副本.png', 5, 70, 1060, 470),
    ]:
        place(im, thrown(name, k, rot), x, y)

    face = split_face(7)
    place(im, face, 1390, H - face.height // 2 + 4, shadow=False)

    # 左侧文字
    title = pixel_text('脑洞王', 'title', 8, [GOLD, (255, 170, 70)], outline=(40, 12, 40), shadow=(0, 0, 0), ol=1, sh=1)
    im.alpha_composite(title, (70, 120))
    sub = pixel_text('电梯里的她，变成了蜥蜴人？', 'body', 4, (255, 255, 255), ol=1, sh=1)
    im.alpha_composite(sub, (86, 120 + title.height + 20))
    y = 120 + title.height + 20 + sub.height + 40
    x = 92
    for text, c in [('两条故事线', (150, 60, 120)), ('三个结局', (40, 110, 70)), ('扔东西 · 音游 · 打怪', (60, 70, 140))]:
        t = tag(text, 3, c)
        im.alpha_composite(t, (x, y))
        x += t.width + 24

    # 角落里的跳舞箭头
    place(im, up(crop(load('Branch_绿箭头.png')), 2.5), 120, 930, shadow=False)
    place(im, up(crop(load('Branch_红箭头.png')), 2.5).rotate(180), 240, 930, shadow=False)
    sj = pixel_text('Story Jam', 'game', 4, (200, 190, 230), ol=1, sh=1)
    im.alpha_composite(sj, (310, 930 - sj.height // 2))

    vignette(im)
    im.convert('RGB').save(S + '脑洞王_视频封面_1920x1080.png')


# ---------------------------------------------------------------- 4:3 游戏封面
def game_cover():
    W, H = 1200, 900
    im = background((W, H), 3)
    im.alpha_composite(glow((W, H), (600, 520), 360, (120, 60, 160), 150))
    im.alpha_composite(glow((W, H), (690, 500), 200, (60, 160, 90), 90))

    for name, k, rot, x, y in [
        ('Branch_toilet_副本.png', 2.5, -20, 150, 470),
        ('Branch_bucket_副本.png', 2.5, 22, 1060, 430),
        ('Branch_broom_副本.png', 2.5, -50, 1060, 820),
        ('Branch_Subject_UI14_副本.png', 1.8, 30, 150, 770),
        ('Branch_water_bottle_2_副本.png', 4, 65, 290, 640),
        ('Branch_chair_副本.png', 2, -12, 1110, 610),
    ]:
        place(im, thrown(name, k, rot), x, y)

    face = split_face(4.8)
    place(im, face, 600, H - face.height // 2 + 4, shadow=False)

    title = pixel_text('脑洞王', 'title', 7, [GOLD, (255, 170, 70)], outline=(40, 12, 40), shadow=(0, 0, 0), ol=1, sh=1)
    im.alpha_composite(title, ((W - title.width) // 2, 34))
    sub = pixel_text('两条故事线 · 三个结局', 'body', 3, (255, 255, 255), ol=1, sh=1)
    im.alpha_composite(sub, ((W - sub.width) // 2, 34 + title.height + 8))

    vignette(im, 150)
    im.convert('RGB').save(S + '脑洞王_游戏封面_1200x900.png')


video_cover()
game_cover()
print('ok')
