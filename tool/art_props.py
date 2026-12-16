"""Equipment, interface, icons, sprite sheets, backgrounds, app icon."""
import math, random
from PIL import Image, ImageDraw, ImageFont
from sketch import *
import art_food as F, art_people as P

WOOD, WD = '#dfae6f', '#a86f3d'


def grain(a, x, y, w, h, n, seed=1, c=WD, op=.35):
    r = random.Random(seed)
    for i in range(n):
        yy = y + h * (i + .5) / n + r.uniform(-4, 4); L = r.uniform(.4, .95) * w; x0 = x + r.uniform(0, w - L)
        a.line(f'M{x0:.0f} {yy:.0f}C{x0 + L * .3:.0f} {yy + r.uniform(-9, 9):.0f} {x0 + L * .7:.0f} {yy + r.uniform(-9, 9):.0f} {x0 + L:.0f} {yy:.0f}', r.uniform(2, 4), c, op)


def equipment():
    def mk(name, w, h, f, sw=8, wob=6, k=1): a = Art(w, h, sw, wob, 3); f(a); a.save('equipment/' + name, k)

    def board(a):
        a.shape(blob(450, 450, 425, 425, 1, .006, 14), '#d9a566'); grain(a, 110, 130, 680, 640, 22)
        a.line(blob(450, 450, 385, 385, 1, .006, 14), 5, WD, .5)
    mk('board', 900, 900, board, 11, 8)

    def chopping(a):
        a.shape(rect(24, 24, 712, 392, 44), '#e3b87c'); grain(a, 60, 50, 620, 340, 13); a.shape(ell(684, 76, 20), '#8c5a30', 6, .3)
    mk('chopping_board', 760, 440, chopping)

    def pin(a):
        for x in (14, 556): a.shape(rect(x, 44, 110, 42, 21), '#c9543f')
        a.shape(rect(104, 18, 472, 94, 34), WOOD); grain(a, 130, 26, 420, 78, 5)
    mk('rolling_pin', 680, 130, pin)

    def knife(a):
        a.shape('M60 24Q120 120 112 300H50Q36 140 60 24Z', '#dfe6ea'); a.line('M70 60Q100 150 98 290', 5, '#9fb0b8', .8)
        a.shape(rect(40, 296, 82, 26, 8), '#b8a58a', 6); a.shape('M52 320H110L118 470Q112 490 82 490Q52 490 46 470Z', '#9a5f35')
        for y in (356, 400, 444): a.flat(ell(81, y, 7), '#e9d3a8')
    mk('knife', 160, 510, knife)

    def grater(a):
        a.shape('M96 66Q96 14 160 14T224 66', 'none', 0, 0); a.line('M100 78Q98 22 160 22T220 78', 20, INK); a.line('M100 78Q98 22 160 22T220 78', 9, '#d9543f')
        a.shape('M78 76H242L288 440Q160 466 32 440Z', '#d3dadd')
        for r in range(7):
            for c in range(6):
                t = r / 6; w = 130 + 70 * t; x = 160 - w / 2 + w * c / 5 + (6 if r % 2 else -6); y = 122 + r * 44
                a.line(f'M{x - 9:.0f} {y}Q{x:.0f} {y + 13} {x + 9:.0f} {y}', 6, '#6d7a82')
    mk('grater', 320, 470, grater)

    def pot_back(a): a.shape(ell(260, 120, 214, 76), '#7f8f99', shade=.5); a.shape(ell(260, 126, 194, 62), '#4d5a63', 4, .3)
    def pot_front(a):
        for s in (-1, 1): a.line(f'M{260 + s * 206} 190Q{260 + s * 258} 180 {260 + s * 250} 226Q{260 + s * 236} 250 {260 + s * 196} 244', 24, INK); a.line(f'M{260 + s * 206} 190Q{260 + s * 258} 180 {260 + s * 250} 226Q{260 + s * 236} 250 {260 + s * 196} 244', 11, '#d9543f')
        a.shape('M46 124Q60 196 260 198T474 124Q478 300 420 346Q260 396 100 346Q42 300 46 124Z', '#9db0bb'); a.line('M62 212Q260 290 458 212', 10, '#7a8c97', .6)
    mk('pot_back', 520, 400, pot_back); mk('pot_front', 520, 400, pot_front)

    def spoon(a):
        a.shape(rect(48, 10, 26, 300, 12), WOOD); a.shape(ell(61, 340, 44, 56), WOOD); a.line(ell(61, 340, 28, 38), 4, WD, .5)
    mk('spoon', 124, 410, spoon)

    def pan(a):
        a.shape(rect(440, 190, 250, 52, 24), '#9a5f35'); a.flat(ell(660, 216, 9), INK); a.shape(ell(230, 216, 210, 196), '#66707a'); a.shape(ell(230, 216, 172, 160), '#4a5259', 5, .6)
    mk('pan', 710, 430, pan)

    def oven(a):
        a.shape('M20 500V250C20 90 160 20 320 20S620 90 620 250V500Q620 506 610 506H30Q20 506 20 500Z', '#d98d6a', 10)
        r = random.Random(2)
        for i in range(34):
            an = math.pi * (i % 17 + .5) / 17; R = 256 if i < 17 else 216
            x, y = 320 - math.cos(an) * R, 262 - math.sin(an) * R * .82
            a.begin(f'translate({x:.0f} {y:.0f}) rotate({math.degrees(an) - 90:.0f})'); a.shape(rect(-21, -17, 42, 34, 7), mix('#c9704f', '#efb08a', r.random()), 4, .5); a.end()
        for y in (300, 352, 404, 456):
            for x in (34, 558): a.shape(rect(x, y, 48, 42, 7), mix('#c9704f', '#efb08a', r.random()), 4, .5)
        a.shape('M110 490V270C110 160 210 112 320 112S530 160 530 270V490Z', '#5a3a30', 9, .4)
        a.flat('M132 490V290C132 200 220 150 320 150S508 200 508 290V490Z', '#3d2723'); a.flat(ell(320, 490, 188, 66), '#e8793a', .35)
        a.shape(rect(84, 474, 472, 34, 10), '#cfc3b2', 7)
    mk('oven', 640, 520, oven)

    def door(a):
        a.shape('M16 390V166C16 60 110 14 222 14S428 60 428 166V390Z', '#7b8891', 9); a.shape('M86 236V196Q96 122 222 118Q348 122 358 196V236Z', '#f2b45c', 7); a.line('M132 220Q140 150 190 140', 8, '#fff3cf', .7)
        a.line('M130 312H314', 26, INK); a.line('M130 312H314', 13, WOOD)
    mk('oven_door', 444, 404, door)

    def cutter(a):
        a.shape(rect(108, 10, 44, 190, 20), '#d9543f'); a.shape(rect(114, 180, 32, 60, 6), '#b8a58a', 6); a.shape(ell(130, 310, 98), '#dfe6ea'); a.line(ell(130, 310, 78), 4, '#9fb0b8'); a.shape(ell(130, 310, 16), '#b8a58a', 6, .4)
    mk('cutter', 260, 420, cutter)

    def box_open(a): a.shape(rect(20, 20, 680, 680, 30), '#e9cfa0', 10); a.shape(rect(56, 56, 608, 608, 20), '#f7e6c4', 6, .6); a.hatch(80, 600, 60, 40, 4, .25)
    mk('box_open', 720, 720, box_open)

    def box_closed(a):
        a.shape(rect(20, 20, 680, 680, 30), '#eed5a8', 10); a.line(rect(64, 64, 592, 592, 20), 5, '#d9543f', .8); a.shape(ell(360, 360, 176), '#fff4dc', 7, .6)
        P.pizza_slice(a, 360, 364, 0, 1.5)
    mk('box_closed', 720, 720, box_closed)

    def crate(a):
        for i, y in enumerate((96, 152, 208)): a.shape(rect(20, y, 360, 50, 8), mix(WOOD, WD, i * .12)); grain(a, 40, y + 8, 320, 34, 2, i)
        for x in (28, 338): a.shape(rect(x, 84, 34, 182, 8), '#c98f50')
    mk('crate', 400, 280, crate)


def ui():
    def mk(name, w, h, f, sw=6, wob=4): a = Art(w, h, sw, wob, 5); f(a); a.save('ui/' + name)
    mk('panel_paper', 300, 300, lambda a: a.shape(rect(10, 10, 280, 280, 34), '#fff4dc', shade=.7))
    mk('panel_cream', 300, 300, lambda a: a.shape(rect(10, 10, 280, 280, 34), '#fbe3bb', shade=.7))

    def wood(a): a.shape(rect(10, 10, 580, 380, 40), '#dcab6c', 8); grain(a, 50, 40, 500, 320, 12, 4, op=.22)
    mk('panel_wood', 600, 400, wood, 8)

    def ticket(a):
        z = ''.join(f'L{270 - i * 20 - 10} {370 if i % 2 == 0 else 352}' for i in range(12))
        a.shape(f'M30 26Q30 14 42 14H258Q270 14 270 26V356{z}L30 356Z', '#fffaf0', 5, .6)
    mk('ticket', 300, 390, ticket)
    mk('bubble', 300, 260, lambda a: a.shape('M56 12H256Q290 12 290 46V214Q290 248 256 248H56Q36 248 36 214V150L8 130L36 112V46Q36 12 56 12Z', '#fffaf0', 6, .6))
    for n, c in dict(red='#e0664d', green='#7fae62', yellow='#f3c253', cream='#fbe9c6', blue='#8fbfd8', grey='#cfc6b8').items():
        mk('btn_' + n, 300, 130, lambda a, c=c: (a.shape(rect(8, 18, 284, 104, 46), mix(c, '#5a2c20', .4), 7, 0), a.shape(rect(8, 8, 284, 98, 46), c, 7)))
        mk('round_' + n, 150, 156, lambda a, c=c: (a.shape(ell(75, 82, 66), mix(c, '#5a2c20', .4), 7, 0), a.shape(ell(75, 73, 66), c, 7)))

    a = Art(1000, 420, 10, 6, 8)
    a.shape('M60 110Q500 10 940 110L966 300Q500 220 34 300Z', '#d9543f', 11); a.line('M84 130Q500 34 916 130', 5, '#fff4dc', .7); a.line('M62 278Q500 198 938 278', 5, '#fff4dc', .7)
    a.shape('M180 268Q500 226 820 268L806 352Q500 310 194 352Z', '#f6cf6b', 9)
    im, font = a.image(1), os.path.join(ROOT, '..', 'fonts', 'Chewy-Regular.ttf')
    layer = Image.new('RGBA', im.size); d = ImageDraw.Draw(layer)
    for txt, y, size, gap, bend, fill, sw in (('PIZZA SHOP', 178, 168, 6, 46, '#fff4dc', 9), ('COOK  •  PREPARE  •  SERVE', 303, 46, 3, 20, INK, 0)):
        f = ImageFont.truetype(font, size); total = sum(d.textlength(c, f) + gap for c in txt); x = 500 - total / 2
        for c in txt:
            w = d.textlength(c, f); t = (x + w / 2 - 500) / 440
            d.text((x + w / 2, y + bend * t * t), c, font=f, fill=fill, anchor='mm', stroke_width=sw, stroke_fill=INK); x += w + gap
    im.alpha_composite(watercolour(layer, 3, .7)); store(im, 'ui/logo')


def icons(only=()):
    R, GR, Y, B, C = '#d9543f', '#6f9e5a', '#f3c253', '#8fbfd8', '#fff4dc'
    star = 'M64 12L80 46L116 50L90 76L97 113L64 94L31 113L38 76L12 50L48 46Z'

    def face(c, m, brow=''):
        def f(a): a.shape(ell(64, 64, 50), c); a.flat(ell(46, 54, 6, 8), INK); a.flat(ell(82, 54, 6, 8), INK); a.line(m, 6); brow and a.line(brow, 5)
        return f

    def clock(a): a.shape(ell(64, 66, 48), C); a.line('M64 66V38M64 66L84 76', 7)
    def gear(a):
        for i in range(8): a.begin(f'rotate({i * 45} 64 64)'); a.shape(rect(52, 8, 24, 30, 6), '#b9aca0', 5, .3); a.end()
        a.shape(ell(64, 64, 38), '#cbbfb2'); a.shape(ell(64, 64, 14), C, 5, 0)
    def lock(a): a.line('M40 60V42Q40 18 64 18T88 42V60', 18, INK); a.line('M40 60V42Q40 18 64 18T88 42V60', 8, '#cbbfb2'); a.shape(rect(24, 56, 80, 58, 12), Y); a.flat(ell(64, 80, 8), INK); a.line('M64 82V98', 6)
    def cart(a): a.line('M10 26H28L42 82H98', 7); a.shape('M32 38H114L100 74H42Z', R); a.shape(ell(50, 102, 9), '#cbbfb2', 5); a.shape(ell(90, 102, 9), '#cbbfb2', 5)
    def sound(a): a.shape('M16 48H38L66 22V106L38 80H16Z', B); a.line('M82 46Q94 64 82 82M96 32Q118 64 96 96', 7)
    def music(a): a.line('M48 92V28L102 18V82', 8); a.shape(ell(36, 94, 16, 13), R); a.shape(ell(90, 84, 16, 13), R)
    def trash(a): a.shape('M28 40H100L92 114H36Z', '#b9aca0'); a.shape(rect(20, 26, 88, 16, 7), '#cbbfb2'); a.line('M52 24Q52 12 64 12T76 24M50 56L54 98M78 56L74 98', 6)
    def wand(a): a.line('M24 106L78 50', 18, INK); a.line('M24 106L78 50', 8, WOOD); a.begin('translate(50 -6) scale(.62)'); a.shape(star, Y); a.end(); a.line('M36 30V46M28 38H44M106 88V102M99 95H113', 5)
    def rep(a): a.shape('M64 112C18 78 8 48 26 28C42 14 58 24 64 38C70 24 86 14 102 28C120 48 110 78 64 112Z', R)
    def paw(a): a.shape(blob(64, 82, 28, 24, 2, .05), WD); [a.shape(ell(x, y, 12, 14), WD, 5, .4) for x, y in ((26, 58), (48, 34), (80, 34), (102, 58))]
    def wrench(a): a.shape('M92 14Q70 12 62 32Q58 44 64 54L18 98Q12 110 22 114Q30 118 38 110L80 68Q100 72 112 54Q118 42 112 32L94 48L80 44L78 32Z', '#cbbfb2')
    def house(a): a.shape('M26 60H102V112H26Z', C); a.shape('M10 64L64 16L118 64L106 72L64 36L22 72Z', R); a.shape(rect(52, 76, 26, 36, 5), WD, 5)
    def xp(a): a.shape('M64 10L108 28V64Q104 100 64 118Q24 100 20 64V28Z', GR); a.begin('translate(27 28) scale(.58)'); a.shape(star, Y); a.end()
    def hand(a): a.shape('M50 116Q26 92 16 72Q20 60 34 68L46 78V22Q54 8 64 22V54Q74 46 82 58Q92 50 98 62Q108 58 112 70Q114 96 100 116Z', '#f3d2ae', 6, .6)
    def coin(a): a.shape(ell(64, 64, 52), Y); a.line(ell(64, 64, 38), 4, '#a8741f', .7); a.begin('translate(64 68) scale(.5)'); a.shape('M-46 -40Q0 -64 46 -40L4 56Q0 62 -4 56Z', '#eb9f3a', 9, .5); a.end()
    def check(a): a.line('M22 68L52 98L108 30', 26, INK); a.line('M22 68L52 98L108 30', 14, GR)
    def close(a): a.line('M30 30L98 98M98 30L30 98', 26, INK); a.line('M30 30L98 98M98 30L30 98', 14, R)
    def undo(a): a.line('M38 46H76Q106 48 106 76T76 104H44', 20, INK); a.shape('M50 16L10 46L50 78Z', Y); a.line('M42 46H76Q106 48 106 76T76 104H44', 9, Y)
    def pause(a): a.shape(rect(28, 22, 26, 84, 9), C); a.shape(rect(74, 22, 26, 84, 9), C)
    def flame(a): a.shape('M64 8C70 40 108 54 104 88C100 112 82 120 64 120S26 112 24 86C24 66 40 62 42 40C56 46 62 30 64 8Z', '#ee8b3f'); a.flat('M66 58C70 76 86 82 82 98Q78 112 64 112T46 98C46 82 62 78 66 58Z', '#f9dc7a')
    def bell(a): a.shape('M64 16C96 16 98 52 100 70Q102 86 114 96H14Q26 86 28 70C30 52 32 16 64 16Z', Y); a.shape(ell(64, 106, 12, 9), WD, 5)
    def bag(a): a.shape('M24 42H104L110 112H18Z', '#e3b87c'); a.line('M44 46Q44 16 64 16T84 46', 7); a.begin('translate(64 80) scale(.36)'); P.pizza_slice(a, 0, 0, 0); a.end()
    def trophy(a): a.line('M34 30Q10 30 16 52Q22 70 42 70M94 30Q118 30 112 52Q106 70 86 70', 7); a.shape('M32 16H96Q98 74 64 80Q30 74 32 16Z', Y); a.shape('M54 78H74L78 100H50Z', Y, 5); a.shape(rect(34, 98, 60, 16, 6), WD, 5)
    def leaf(a): F.leaf(a, 34, 110, 120, 48, 36)
    def sun(a): a.line(' '.join(f'M{64 + 44 * math.cos(t):.0f} {64 + 44 * math.sin(t):.0f}L{64 + 54 * math.cos(t):.0f} {64 + 54 * math.sin(t):.0f}' for t in (i * math.pi / 4 for i in range(8))), 9); a.shape(ell(64, 64, 30), Y)
    def moon(a): a.shape('M76 14C40 10 14 36 16 68C18 98 44 118 74 112C92 108 104 98 110 84C82 92 56 74 56 48C56 34 64 22 76 14Z', Y)
    table = dict(sun=sun, moon=moon, star=lambda a: a.shape(star, Y), star_empty=lambda a: a.shape(star, '#e6d8bd', shade=.4), coin=coin, pause=pause, play=lambda a: a.shape('M36 18Q30 14 30 24V104Q30 114 38 108L106 70Q112 64 106 58Z', GR),
                 check=check, close=close, undo=undo, trash=trash, wand=wand, settings=gear, lock=lock, cart=cart, sound=sound, music=music, clock=clock, heart=rep, people=paw,
                 upgrade=wrench, home=house, xp=xp, hand=hand, flame=flame, bell=bell, bag=bag, trophy=trophy, relax=leaf, back=lambda a: a.shape('M70 18L18 64L70 110V82H112V46H70Z', C),
                 mood_happy=face('#a9cc84', 'M40 76Q64 102 88 76'), mood_ok=face('#f3c253', 'M42 84H86'), mood_low=face('#ee8b73', 'M42 92Q64 74 86 92', 'M36 42L54 38M92 42L74 38'))
    for k, f in table.items():
        if only and k not in only: continue
        a = Art(128, 128, 7, 3, 6); f(a); a.save('icons/' + k)


def fx():
    fl, st = Image.new('RGBA', (1024, 128)), Image.new('RGBA', (1024, 128))
    for i in range(8):
        s, c = math.sin(i / 8 * 2 * math.pi), math.cos(i / 8 * 2 * math.pi)
        a = Art(128, 128, 3, 5, 10 + i)
        for x, h, w, k in ((32, 62 + 10 * s, 20, s), (92, 66 - 10 * s, 20, c), (62, 96 + 8 * c, 27, -s)):
            for q, col in ((1, '#ea6f35'), (.68, '#f6a53f'), (.38, '#fbe17f')):
                H2, W2 = h * q, w * q; a.flat(f'M{x - W2:.0f} 122C{x - W2:.0f} {122 - H2 * .5:.0f} {x - 4:.0f} {122 - H2 * .5:.0f} {x + 8 * k:.0f} {122 - H2:.0f}C{x + 6:.0f} {122 - H2 * .5:.0f} {x + W2:.0f} {122 - H2 * .5:.0f} {x + W2:.0f} 122Z', col, .95)
        fl.alpha_composite(a.image(1, .6), (i * 128, 0))
        a = Art(128, 128, 3, 3, 4)
        for j, x in enumerate((38, 64, 90)):
            p = ((i / 8) + j / 3) % 1; y = 116 - p * 76; k = math.sin((p + j * .3) * 2 * math.pi) * 7
            a.line(f'M{x + k:.0f} {y:.0f}Q{x + 13:.0f} {y - 11:.0f} {x:.0f} {y - 20:.0f}T{x - k:.0f} {y - 38:.0f}', 8, '#ffffff', round(math.sin(p * math.pi) * .75, 2))
        st.alpha_composite(a.image(1, 0), (i * 128, 0))
    store(fl, 'fx/flame'); store(st, 'fx/steam')


def cloud(a, x, y, k): a.begin(f'translate({x} {y}) scale({k})'); a.shape('M-90 30C-130 26 -126 -22 -84 -22C-80 -66 -18 -74 0 -38C28 -66 82 -46 76 -12C118 -14 122 28 84 30Z', '#fffaf0', 3, .7, '#a9b8bf'); a.end()


def tree(a, x, y, k, c='#7fae62'): a.begin(f'translate({x} {y}) scale({k})'); a.shape(rect(-12, -20, 24, 90, 8), '#9a6a42', 5); a.shape(blob(0, -80, 74, 84, int(x), .08), c, 5); a.end()


def backgrounds():
    W, H = 2560, 1440; INKS = '#8a6a52'
    a = Art(W, H, 5, 8, 2); r = random.Random(3)
    a.flat(f'M0 0H{W}V{H}H0Z', '#f9e7c8')
    for x in range(0, W, 160): a.flat(f'M{x} 0H{x + 80}V1000H{x}Z', '#f4dcb6', .55)
    for gy in range(9):  # oven-side tiles
        for gx in range(8): a.shape(rect(1640 + gx * 118, 60 + gy * 108, 112, 102, 10), mix('#cfe0dd', '#e8eee2', r.random()), 2.5, .4, '#9fb3b0')
    a.shape(rect(350, 150, 520, 620, 30), WOOD, 7, 1, INKS); a.shape(rect(384, 184, 452, 552, 18), '#bfe0ea', 5, .4, INKS)  # window
    cloud(a, 520, 290, .9); cloud(a, 730, 360, .6); a.flat('M386 620Q500 530 620 600T834 570V734H386Z', '#a9cc84'); a.shape(rect(640, 520, 120, 170, 6), '#ee8b73', 4, .6, INKS); a.shape('M620 528L700 450L780 528Z', '#a86f3d', 4, .6, INKS); tree(a, 470, 640, .9)
    a.line('M610 186V734M386 450H834', 13, WOOD)
    for i in range(7): a.shape(f'M{330 + i * 80} 128H{410 + i * 80}V210Q{370 + i * 80} 256 {330 + i * 80} 210Z', '#d9543f' if i % 2 == 0 else '#fff4dc', 5, .6, INKS)
    for y, items in ((330, 6), (600, 6)):  # shelf with jars and plants
        for i in range(items):
            x = 990 + i * 98; c = r.choice(['#d9543f', '#86aa52', '#f3c253', '#8fbfd8', '#c98667']); h = r.randint(78, 124)
            if i % 4 == 2: a.shape(f'M{x - 32} {y - 56}H{x + 32}L{x + 24} {y}H{x - 24}Z', '#d98a5c', 4, .7, INKS); [F.leaf(a, x, y - 54, 70, 17, q, '#86b565', False, 3) for q in (-50, -18, 20, 52)]
            else: a.shape(rect(x - 33, y - h, 66, h, 13), mix(c, '#fff4dc', .35), 4, .7, INKS); a.shape(rect(x - 27, y - h - 20, 54, 24, 7), '#e9d3a8', 4, .6, INKS)
        a.shape(rect(930, y, 640, 32, 8), '#cf985a', 5, 1, INKS)
        for x in (990, 1500): a.line(f'M{x} {y + 32}V{y + 66}Q{x + 2} {y + 34} {x + 38} {y + 32}', 8, '#a86f3d')
    a.line('M0 60Q320 150 640 60T1280 60T1920 60T2560 60', 4, INKS)
    for i in range(33): x = i * 80; y = 60 + 45 * math.sin((x % 1280) / 1280 * 2 * math.pi) ; a.shape(f'M{x - 24} {y:.0f}H{x + 24}L{x} {y + 50:.0f}Z', ['#ee8b73', '#8fbfd8', '#f3c253', '#a9cc84'][i % 4], 3, .5, INKS)
    a.shape(f'M-20 960H{W + 20}V1030H-20Z', '#e9bd80', 7, 1, INKS); a.shape(f'M-20 1030H{W + 20}V{H + 20}H-20Z', '#c98f50', 6, .6, INKS)
    for x in range(0, W, 320): a.line(f'M{x} 1034V{H}', 5, '#8a5a30', .5)
    grain(a, 0, 1040, W, 390, 18, 5, '#8a5a30', .25); grain(a, 0, 966, W, 60, 3, 6, '#a86f3d', .3)
    a.save('background/kitchen')

    a = Art(W, H, 8, 10, 6)
    a.flat(f'M0 0H{W}V{H}H0Z', '#fbe3bb'); a.flat(f'M0 0H{W}V700H0Z', '#f9d9a8', .0); a.flat(ell(2050, 330, 420), '#fdf0c8', .7); a.shape(ell(2050, 330, 150), '#fbd98a', 0, .6)
    a.flat(f'M0 0H{W}V420Q1280 620 0 420Z', '#bfe0ea', .65)
    cloud(a, 420, 230, 1.7); cloud(a, 1220, 160, 1.3); cloud(a, 2280, 250, 1.4)
    a.shape(f'M-20 900Q400 620 900 820T1800 760T{W + 20} 800V{H}H-20Z', '#b9d39a', 5, .6, INKS); a.shape(f'M-20 1060Q600 860 1300 1000T{W + 20} 960V{H + 20}H-20Z', '#93bb73', 5, .6, INKS)
    for x, y, k in ((150, 960, 1.6), (330, 1000, 1.2), (2430, 960, 1.7), (2260, 1010, 1.1)): tree(a, x, y, k)
    a.shape(f'M-20 1230Q1280 1150 {W + 20} 1230V{H + 20}H-20Z', '#efd3a0', 6, .5, INKS)
    a.shape(rect(1500, 560, 800, 640, 16), '#fbe9c6', 9)
    for i in range(16): a.shape(rect(1506 + (i * 173) % 720, 600 + (i * 97) % 560, 62, 30, 6), '#f0cfa0', 3, .3, INKS)
    a.shape('M1450 580L1560 400H2240L2350 580Z', '#c9704f', 9); [a.line(f'M{1500 + i * 50} {574 - i % 2 * 4}L{1590 + i * 38} 410', 4, '#8a3f30', .4) for i in range(17)]
    a.shape(rect(2080, 300, 90, 160, 10), '#d98d6a', 8); a.shape(rect(2066, 286, 118, 34, 8), '#c9704f', 7)
    a.shape(rect(1570, 780, 330, 280, 18), '#a86f3d', 8); a.shape(rect(1592, 802, 286, 236, 10), '#fbe3a0', 6, .5); a.line('M1735 804V1038M1594 920H1876', 10, WD)
    a.shape(rect(1990, 780, 230, 420, 24), '#6f9e5a', 9); a.shape(rect(2024, 816, 162, 170, 16), '#fbe3a0', 7, .5); a.shape(ell(2190, 1010, 13), '#f3c253', 5)
    for i in range(9): a.shape(f'M{1480 + i * 94} 690H{1574 + i * 94}V768Q{1527 + i * 94} 826 {1480 + i * 94} 768Z', '#d9543f' if i % 2 == 0 else '#fffaf0', 8)
    a.shape(rect(1462, 664, 876, 40, 12), '#b5432f', 8)
    a.shape(rect(1560, 1060, 350, 60, 12), '#c98f50', 7)
    for i in range(8): F.leaf(a, 1585 + i * 42, 1064, 46, 14, -20 + (i % 3) * 20, '#7fae62', False, 4); a.shape(ell(1590 + i * 42, 1026 + (i % 2) * 12, 16), ['#ee8b73', '#f3c253', '#fffaf0'][i % 3], 5, .5)
    a.save('background/home')

    a = Art(W, H, 5, 10, 9); r = random.Random(11)
    a.flat(f'M0 0H{W}V{H}H0Z', '#cfe0ab')
    for i in range(16): a.shape(blob(r.randint(0, W), r.randint(0, H), r.randint(220, 420), r.randint(120, 240), i, .12), mix('#c3d99d', '#dfe6b4', r.random()), 0, .5)
    d = 'M-40 300C500 200 700 620 1200 520S1900 900 2620 760'; a.line(d, 136, '#8fb9c9', .8); a.line(d, 118, '#b5dbe6'); a.line('M60 310Q200 280 320 330M900 520Q1040 560 1160 530M1700 640Q1840 720 1960 740', 7, '#fff', .7)
    for i in range(46): x, y = r.randint(40, W - 40), r.randint(90, H - 60); tree(a, x, y, r.uniform(.45, .8), mix('#86b565', '#a9cc84', r.random()))
    for i in range(60): x, y = r.randint(0, W), r.randint(0, H); a.flat(ell(x, y, 7), r.choice(['#ee8b73', '#fffaf0', '#f3c253']), .9)
    a.save('background/map')


def app_icon():
    a = Art(1024, 1024, 18, 10, 4); a.flat('M0 0H1024V1024H0Z', '#f3c253'); a.flat(ell(512, 560, 430), '#f9dc7a', .8)
    a.begin('translate(512 560) scale(5.4) rotate(12)'); a.sw = 5
    a.shape('M-54 -56Q0 -82 54 -56L5 78Q0 86 -5 78Z', '#fbdc82'); a.shape('M-62 -48Q-68 -76 -48 -80Q0 -102 48 -80Q68 -76 62 -48Q0 -74 -62 -48Z', '#d99a54')
    for x, y in ((-20, -34), (22, -26), (0, 12)): a.shape(ell(x, y, 14), '#c44a3b', 4, .5)
    F.leaf(a, 2, -18, 30, 11, 60, '#7fae62', False, 3.5); a.end()
    im = a.image(1).convert('RGB'); im.save(os.path.join(ROOT, '..', '..', 'tool', 'app_icon.png'))


def build(): equipment(); ui(); icons(); fx(); backgrounds(); app_icon()
