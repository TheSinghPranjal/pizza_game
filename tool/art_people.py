"""Original woodland-town customers and Chef Bruno."""
from sketch import *

W, H = 480, 560


def eyes(a, mood, y=226, dx=52, big=1.0):
    for s in (-1, 1):
        x = 240 + s * dx
        if mood in ('happy', 'eating'):
            a.line(f'M{x - 20} {y + 6}Q{x} {y - 20} {x + 20} {y + 6}', 8)
        else:
            r = 15 * big
            a.flat(ell(x, y, r, r * 1.2), '#3a2a24'); a.flat(ell(x - r * .3, y - r * .45, r * .36), '#fff'); a.flat(ell(x + r * .35, y + r * .4, r * .2), '#fff', .8)
        if mood == 'worried':
            a.line(f'M{x - 18} {y - (28 if s < 0 else 40)}L{x + 18} {y - (40 if s < 0 else 28)}', 6)
    if mood != 'worried':
        for s in (-1, 1): a.flat(ell(240 + s * (dx + 34), y + 40, 22, 14), '#ef8f7d', .5)


def mouth(a, mood, y=292, w=24):
    if mood == 'happy':
        a.shape(f'M{240 - w} {y - 2}Q240 {y + 6} {240 + w} {y - 2}Q{238 + w} {y + 34} 240 {y + 34}Q{242 - w} {y + 34} {240 - w} {y - 2}Z', '#9c3b3b', 6, .3)
        a.flat(ell(240, y + 25, w * .5, 7), '#f09a90')
    elif mood == 'worried':
        a.line(f'M{240 - w} {y + 10}Q{240 - w / 2} {y - 4} 240 {y + 8}T{240 + w} {y + 6}', 6)
    elif mood == 'eating':
        a.line(f'M{240 - w * .6} {y + 4}Q240 {y + 16} {240 + w * .6} {y + 4}', 6)
    else:
        a.line(f'M{240 - w} {y}Q240 {y + 18} {240 + w} {y}', 6)


def nose(a, y=258, w=20, c='#4b352a'):
    a.shape(f'M{240 - w} {y - 8}Q240 {y - 18} {240 + w} {y - 8}Q{240 + w * .6} {y + 12} 240 {y + 13}Q{240 - w * .6} {y + 12} {240 - w} {y - 8}Z', c, 4, .4)
    a.line(f'M240 {y + 12}V{y + 28}', 5)


def pizza_slice(a, x, y, rot, k=1.0):
    a.begin(f'translate({x} {y}) rotate({rot}) scale({k})')
    a.shape('M-46 -56Q0 -78 46 -56L4 66Q0 72 -4 66Z', '#f6cf6b', 6)
    a.shape('M-52 -50Q-58 -72 -42 -76Q0 -94 42 -76Q58 -72 52 -50Q0 -72 -52 -50Z', '#d99a54', 6)
    for px, py in ((-16, -32), (18, -26), (0, 8)):
        a.shape(ell(px, py, 12), '#c44a3b', 4, .4)
    a.end()


def body(a, fur, shirt, style='shirt', accent='#fff4dc'):
    a.begin('translate(0 -129) scale(1 1.234)')
    a.shape('M112 560C100 450 140 372 240 368C340 372 380 450 368 560Z', shirt, 8)
    if style == 'stripe':
        for y in (430, 474, 518): a.line(f'M{122 if y > 440 else 136} {y}Q240 {y + 24} {358 if y > 440 else 344} {y}', 13, accent, .85)
    if style == 'overall':
        a.shape('M166 560V452Q240 436 314 452V560Z', accent, 7); a.line('M172 456L164 386M308 456L316 386', 15, accent); a.line('M160 456L150 392M320 456L330 392', 3)
        for x in (178, 302): a.shape(ell(x, 462, 9), '#f6cf6b', 4, .3)
    if style == 'jacket':
        a.shape('M204 372L240 452L276 372Q240 360 204 372Z', accent, 6); a.line('M240 452V556', 6); a.line('M204 374L222 452L240 452L258 452L276 374', 6)
    if style == 'scarf':
        a.shape('M150 372Q240 342 330 372Q338 404 324 414Q240 440 156 414Q142 404 150 372Z', accent, 7); a.shape('M268 412L318 406L326 506Q300 516 278 504Z', accent, 7)
        a.line('M282 486V508M298 488V512M312 484V508', 4)
    if style == 'apron':
        a.shape('M164 560V444Q240 462 316 444V560Z', accent, 7); a.line('M166 446L188 384M314 446L292 384', 9, accent)
        a.shape('M176 376Q240 420 304 376L296 404L258 412L276 452L240 430L206 452L224 412L184 404Z', '#d9543f', 6)
    if style == 'pearls':
        for i in range(9):
            t = i / 8; a.shape(ell(170 + t * 140, 392 + 44 * (1 - (2 * t - 1) ** 2), 11), '#fffaf0', 4, .4)
    a.end()


def paws(a, fur, mood):
    if mood == 'eating':
        pizza_slice(a, 240, 396, 0, .95)
        for x, r in ((176, 20), (304, -20)): a.shape(blob(x, 412, 36, 30, 3, .05), fur, 7)
    elif mood == 'happy':
        for x, s in ((98, 1), (382, -1)):
            a.shape(f'M{x + s * 50} 500Q{x + s * 6} 452 {x - s * 18} 392Q{x - s * 10} 356 {x + s * 22} 364Q{x + s * 40} 376 {x + s * 44} 420Q{x + s * 66} 440 {x + s * 74} 470Z', fur, 7)
    else:
        for x in (150, 330): a.shape(blob(x, 530, 40, 32, 3, .05), fur, 7)


def head(a, fur, rx=134, ry=116, cy=226): a.shape(blob(240, cy, rx, ry, 2, .012, 10), fur, 8)


def mouse(a, m):
    for x in (122, 358): a.shape(ell(x, 122, 66), '#b9b0ac', 8); a.flat(ell(x, 126, 42), '#f2b5ab')
    head(a, '#c7beb9', 124, 108); a.flat(ell(240, 276, 60, 44), '#f5ece2')
    eyes(a, m, 224, 50, 1.2); nose(a, 262, 14, '#e87a72'); mouth(a, m, 292, 18)
    a.line('M150 268L96 258M152 284L100 292M330 268L384 258M328 284L380 292', 4, op=.6)
    a.shape('M150 132Q176 78 240 76Q304 78 330 132Q240 100 150 132Z', '#e9b23f', 7)
    a.shape('M300 112Q362 108 388 140Q340 142 318 130Z', '#e9b23f', 6)


def rabbit(a, m):
    for x, r in ((178, -9), (302, 12)):
        a.begin(f'rotate({r} {x} 150)'); a.shape(f'M{x - 34} 160C{x - 50} 60 {x - 20} 10 {x} 12C{x + 20} 10 {x + 50} 60 {x + 34} 160Z', '#f3e2cc', 8)
        a.flat(f'M{x - 14} 150C{x - 24} 70 {x - 8} 36 {x} 36C{x + 8} 36 {x + 24} 70 {x + 14} 150Z', '#f2b5ab'); a.end()
    head(a, '#f3e2cc'); a.flat(ell(240, 284, 62, 42), '#fffaf0')
    eyes(a, m); nose(a, 262, 14, '#e87a72'); mouth(a, m, 292, 20)
    for x, y in ((330, 140), (356, 128), (344, 158)): a.shape(ell(x, y, 15), '#8fbfe0', 4, .5)
    a.flat(ell(343, 141, 7), '#f6cf6b')


def fox(a, m):
    for s in (-1, 1):
        x = 240 + s * 92
        a.shape(f'M{x - 52} 168L{x + s * 22} 36L{x + 52} 160Z', '#e0813f', 8); a.flat(f'M{x - 24} 146L{x + s * 16} 74L{x + 26} 142Z', '#5a3b33')
    head(a, '#e0813f')
    a.flat('M108 236C130 252 170 244 240 268C310 244 350 252 372 236C366 310 306 342 240 342S114 310 108 236Z', '#fdf1dd')
    a.line(blob(240, 226, 134, 116, 2, .012, 10), 8)
    eyes(a, m, 222); nose(a, 266, 18); mouth(a, m, 298, 22)


def frog(a, m):
    for x in (160, 320): a.shape(ell(x, 122, 54), '#86b565', 8)
    a.shape(blob(240, 232, 150, 106, 2, .012, 10), '#86b565', 8)
    for x in (160, 320):
        a.shape(ell(x, 122, 36), '#fffaf0', 5, .3)
        if m in ('happy', 'eating'): a.line(f'M{x - 20} 128Q{x} 102 {x + 20} 128', 8)
        else: a.flat(ell(x + (4 if x < 240 else -4), 126, 18, 20), '#3a2a24'); a.flat(ell(x - 4, 118, 6), '#fff')
        if m == 'worried': a.line(f'M{x - 26} {76 if x > 200 else 64}L{x + 26} {64 if x > 200 else 76}', 6)
        a.flat(ell(x + (-34 if x < 240 else 34), 246, 22, 14), '#ef8f7d', .5)
    a.line('M228 222v5M252 222v5', 6)
    if m == 'happy': mouth(a, m, 258, 60)
    elif m == 'worried': mouth(a, m, 270, 44)
    else: a.line('M160 258Q240 304 320 258', 7)
    for x, y in ((190, 196), (296, 206), (278, 186)): a.flat(ell(x, y, 9, 6), '#5f9a56', .6)


def cat(a, m):
    for s in (-1, 1):
        x = 240 + s * 88
        a.shape(f'M{x - 50} 172L{x + s * 24} 56L{x + 50} 168Z', '#8d8f9c', 8); a.flat(f'M{x - 22} 152L{x + s * 16} 92L{x + 26} 150Z', '#f2b5ab')
    head(a, '#9c9eab'); a.flat(ell(240, 284, 64, 42), '#fffaf0')
    a.line('M240 118V160M212 122L218 154M268 122L262 154M112 214L146 220M368 214L334 220M112 244L142 244M368 244L338 244', 9, '#6d6f7e', .8)
    eyes(a, m); nose(a, 262, 15, '#e87a72'); mouth(a, m, 292, 22)
    a.line('M172 280L112 274M172 294L116 304M308 280L368 274M308 294L364 304', 4, op=.6)
    for x in (188, 292): a.line(ell(x, 226, 38), 6, '#a8503f')
    a.line('M226 222Q240 212 254 222', 6, '#a8503f')


def pig(a, m):
    for s in (-1, 1): a.shape(f'M{240 + s * 130} 168Q{240 + s * 140} 84 {240 + s * 70} 108Q{240 + s * 66} 152 {240 + s * 92} 172Z', '#ea9f95', 8)
    head(a, '#f3b5aa', 140, 120)
    eyes(a, m, 214, 62); a.shape(ell(240, 268, 50, 34), '#ea9388', 7)
    for x in (222, 258): a.flat(ell(x, 268, 8, 12), '#8a4640')
    mouth(a, m, 312, 24)
    a.shape('M134 136Q140 52 240 50Q340 52 346 136Q240 108 134 136Z', '#6f9e5a', 7); a.shape(ell(240, 48, 16), '#f6cf6b', 5, .5)


def owl(a, m):
    for s in (-1, 1): a.shape(f'M{240 + s * 60} 130L{240 + s * 128} 60L{240 + s * 134} 190Z', '#8f6a4c', 8)
    a.shape(blob(240, 232, 140, 128, 2, .012, 10), '#a67f5d', 8)
    for x in (182, 298): a.shape(ell(x, 222, 62), '#f6e6c8', 7, .6)
    for x in (182, 298):
        if m in ('happy', 'eating'): a.line(f'M{x - 26} 230Q{x} 196 {x + 26} 230', 9)
        else: a.flat(ell(x, 224, 27), '#3a2a24'); a.flat(ell(x - 8, 214, 9), '#fff')
        a.line(ell(x, 222, 46), 5, '#c9932f')
    if m == 'worried': a.line('M132 158L214 136M348 158L266 136', 9)
    if m == 'happy': a.shape('M214 250Q240 238 266 250Q262 300 240 304Q218 300 214 250Z', '#eba93c', 6); a.line('M222 270Q240 280 258 270', 5)
    else: a.shape('M216 250Q240 236 264 250Q254 286 240 292Q226 286 216 250Z', '#eba93c', 6)
    for x, y in ((170, 322), (206, 334), (240, 338), (274, 334), (310, 322)): a.line(f'M{x - 12} {y - 8}Q{x} {y + 8} {x + 12} {y - 8}', 5, '#6f4e36', .7)


def panda(a, m):
    for x in (132, 348): a.shape(ell(x, 124, 50), '#4d4548', 8)
    head(a, '#fbf6ea', 142, 120)
    for x, r in ((184, 24), (296, -24)):
        a.begin(f'rotate({r} {x} 226)'); a.flat(ell(x, 228, 36, 46), '#4d4548'); a.end()
    for x in (186, 294):
        if m in ('happy', 'eating'): a.line(f'M{x - 20} 230Q{x} 204 {x + 20} 230', 8, '#fff')
        else: a.flat(ell(x, 224, 17, 20), '#fff'); a.flat(ell(x, 227, 12, 14), '#2a2022'); a.flat(ell(x - 4, 221, 5), '#fff')
        a.flat(ell(x + (-52 if x < 240 else 52), 276, 20, 13), '#ef8f7d', .5)
    if m == 'worried': a.line('M160 176L204 160M320 176L276 160', 7)
    nose(a, 264, 17); mouth(a, m, 294, 22)
    a.shape('M120 134Q150 92 240 88Q330 92 360 134Q240 112 120 134Z', '#b9668f', 7); a.shape('M168 104Q178 34 240 32Q302 34 312 104Q240 84 168 104Z', '#c97ba0', 7)
    a.shape('M290 92Q300 54 344 56Q340 92 308 104Z', '#f6cf6b', 5)


def duck(a, m):
    a.line('M232 112Q214 62 240 46M244 112Q252 66 276 60', 10, '#e9b23f')
    head(a, '#f9dc7a', 128, 122)
    eyes(a, m, 208, 56)
    if m == 'happy':
        a.shape('M168 262Q240 222 312 262Q300 322 240 328Q180 322 168 262Z', '#e9863c', 7); a.flat('M194 270Q240 254 286 270Q276 308 240 312Q204 308 194 270Z', '#9c3b3b')
    else:
        a.shape('M164 272Q190 236 240 236T316 272Q296 306 240 306T164 272Z', '#ee9a45', 7); a.line('M172 274Q240 288 308 274' if m != 'worried' else 'M176 280Q240 262 304 280', 6)
    a.line('M226 252h1M254 252h1', 7)


def badger(a, m):
    for x in (138, 342): a.shape(ell(x, 130, 36), '#55504f', 8)
    head(a, '#f6efe2', 136, 118)
    a.flat('M152 136Q186 112 206 118Q224 200 198 286Q158 306 124 270Q100 200 152 136Z', '#55504f'); a.flat('M328 136Q294 112 274 118Q256 200 282 286Q322 306 356 270Q380 200 328 136Z', '#55504f')
    for x in (176, 304):
        if m in ('happy', 'eating'): a.line(f'M{x - 20} 230Q{x} 204 {x + 20} 230', 8, '#fff')
        else: a.flat(ell(x, 222, 18, 20), '#fff'); a.flat(ell(x, 225, 12, 14), '#2a2022'); a.flat(ell(x - 4, 219, 5), '#fff')
    if m == 'worried': a.line('M150 180L198 164M330 180L282 164', 7, '#fff')
    nose(a, 264, 20); mouth(a, m, 296, 24)
    a.shape('M126 124Q240 88 354 124Q362 142 344 144Q240 112 136 144Q118 142 126 124Z', '#4a5470', 7); a.shape('M172 106L164 18Q240 -2 316 18L308 106Q240 88 172 106Z', '#4a5470', 7); a.line('M172 88Q240 70 310 88', 15, '#d9543f')


CAST = dict(
    pip=(mouse, '#c7beb9', '#8fbfe0', 'stripe', '#fffaf0'), hazel=(rabbit, '#f3e2cc', '#ee8b73', 'pearls', None),
    rusty=(fox, '#e0813f', '#6f9e5a', 'scarf', '#f6cf6b'), fern=(frog, '#86b565', '#f0c95f', 'overall', '#7ba7c9'),
    maple=(cat, '#9c9eab', '#c98667', 'jacket', '#fff4dc'), truffle=(pig, '#f3b5aa', '#7ba7c9', 'overall', '#d98a5c'),
    quill=(owl, '#8f6a4c', '#7d6a8f', 'jacket', '#f6e6c8'), lotus=(panda, '#4d4548', '#b9668f', 'pearls', None),
    puddle=(duck, '#f9dc7a', '#7ba7c9', 'stripe', '#fffaf0'), monty=(badger, '#55504f', '#4a5470', 'jacket', '#fffaf0'))


def chef(pose):
    a = Art(W, H, 9, 8, 4); fur = '#a9744a'
    body(a, fur, '#fffaf0', 'apron', '#fbe9c6')
    for x in (136, 344): a.shape(ell(x, 144, 44), fur, 9); a.flat(ell(x, 148, 24), '#e3b58b')
    head(a, fur, 136, 114, 238); a.shape(ell(240, 290, 66, 50), '#f0d3ac', 6, .5)
    m = 'happy' if pose == 'cheer' else 'neutral'
    eyes(a, m, 226); nose(a, 270, 20); mouth(a, 'happy' if pose != 'point' else 'neutral', 300, 22)
    a.shape('M148 138C96 120 102 50 160 54C176 8 250 -2 274 34C326 14 384 56 350 108Q342 130 330 138Q240 112 148 138Z', '#fffdf6', 9)
    a.shape('M144 132Q240 102 336 132L332 172Q240 144 148 172Z', '#fffdf6', 8); a.line('M200 60Q206 88 202 108M278 52Q274 84 280 108', 5, op=.35)
    arm = lambda d: a.shape(d, '#fffaf0', 8)
    if pose == 'wave':
        arm('M336 436Q398 420 404 352L446 362Q446 470 352 494Z'); a.shape(blob(426, 334, 38, 36, 3, .05), fur, 8); a.shape(blob(140, 520, 42, 34, 3, .05), fur, 8)
    elif pose == 'point':
        arm('M330 424Q378 440 398 420L412 460Q370 494 324 486Z'); a.shape('M396 412Q410 396 430 406L464 402Q474 412 462 420L438 428Q440 456 412 458Q392 448 396 412Z', fur, 8); a.shape(blob(140, 520, 42, 34, 3, .05), fur, 8)
    else:
        arm('M140 440Q84 420 78 352L36 362Q34 470 126 496Z'); arm('M340 440Q396 420 402 352L444 362Q446 470 354 496Z')
        for x in (56, 424): a.shape(blob(x, 334, 38, 36, 3, .05), fur, 8)
    a.save(f'characters/chef_{pose}', 1)


def build():
    for k, (f, fur, shirt, style, acc) in CAST.items():
        for m in ('neutral', 'happy', 'worried', 'eating'):
            a = Art(W, H, 9, 8, len(k)); body(a, fur, shirt, style, acc or '#fff4dc'); f(a, m); paws(a, fur, m)
            a.save(f'characters/{k}_{m}', .9)
    for p in ('wave', 'point', 'cheer'): chef(p)
