"""Ingredients: raw, prepared (top view), cooked, bowls."""
import math, random
import numpy as np
from PIL import Image, ImageEnhance
from sketch import *

G, GD, GL = '#7fae62', '#4f7f48', '#a9cc84'


def leaf(a, x, y, L, W, rot, fill=G, veins=True, sw=None):
    a.begin(f'translate({x} {y}) rotate({rot})')
    a.shape(f'M0 0C{W} {-L * .2} {W * .9} {-L * .75} 0 {-L}C{-W * .9} {-L * .75} {-W} {-L * .2} 0 0Z', fill, sw=sw)
    if veins:
        k = (sw or a.sw) * .5
        a.line(f'M0 {-L * .05}L0 {-L * .85}', k, op=.6)
        for t in (.3, .5, .68):
            a.line(f'M0 {-L * t}L{W * .42} {-L * (t + .13)}M0 {-L * t}L{-W * .42} {-L * (t + .13)}', k * .8, op=.45)
    a.end()


def garlic(a):
    a.shape('M128 34C140 66 150 84 176 104C216 134 214 206 160 218C140 224 116 224 96 218C42 206 40 134 80 104C106 84 116 66 112 34Q120 26 128 34Z', '#f7ecdc')
    a.line('M124 80C104 120 98 170 108 214M126 80C150 120 156 170 148 214', 4, op=.5)


# ---------- raw (256) ----------
def r_tomato(a):
    a.shape(blob(128, 144, 92, 80, 3, .03), '#dd5a43')
    a.line('M74 120Q84 94 108 88', 7, '#ffd9c4', .8)
    for r in (-70, -30, 10, 50, 85):
        leaf(a, 128, 78, 44, 11, r, G, False, 4)
    a.line('M128 74Q130 56 142 46', 8, GD)


def r_onion(a):
    a.shape('M128 36C134 66 150 76 178 94C226 126 218 206 154 218Q128 224 102 218C38 206 30 126 78 94C106 76 122 66 128 36Z', '#b9668f')
    a.line('M126 72C92 110 84 168 106 216M130 72C164 110 172 168 150 216M128 70V218', 4, '#7d3a5f', .55)
    a.line('M112 222l-8 14M128 224v14M144 222l8 14', 4)


def r_mushroom(a):
    a.shape('M100 138Q104 190 92 208Q128 232 164 208Q152 190 156 138Z', '#f6ead6')
    a.shape('M30 142C28 78 76 40 128 40S228 78 226 142C210 164 46 164 30 142Z', '#c99f78')
    for x, y, r in ((92, 84, 13), (146, 70, 10), (176, 108, 14), (66, 120, 9)):
        a.flat(ell(x, y, r, r * .8), '#f3dfc3', .85)


def r_capsicum(a):
    a.shape('M128 70C100 44 50 58 44 112C40 168 70 222 100 220Q114 214 128 222Q142 214 156 220C186 222 216 168 212 112C206 58 156 44 128 70Z', '#76b257')
    a.line('M104 74C90 120 92 176 106 214M152 74C166 120 164 176 150 214', 5, GD, .6)
    a.shape('M112 70Q128 56 144 70Q140 82 128 82Q116 82 112 70Z', GD, 4)
    a.line('M128 66Q126 40 146 30', 11, GD)


def r_jalapeno(a):
    a.shape('M72 62C108 44 140 66 158 112C172 150 190 188 214 208C176 216 120 196 88 150C66 118 54 86 72 62Z', '#5f9c4e')
    a.shape('M60 74Q62 46 92 46Q104 56 98 68Q78 66 60 74Z', '#86b565', 4)
    a.line('M76 48Q64 34 48 34', 9, GD)
    a.line('M102 86Q126 132 160 168', 6, '#c9e6a6', .7)


def r_olive(a):
    leaf(a, 138, 92, 92, 18, 58)
    for x, y, r in ((92, 152, 46), (166, 162, 44)):
        a.shape(blob(x, y, r, r * 1.08, x, .02), '#5b4a5e')
        a.flat(ell(x - 14, y - 18, 9, 6), '#fff', .55)
        a.flat(ell(x + 8, y - r * .72, 6, 4), '#2f2433')


def r_corn(a):
    a.shape('M128 24C172 40 178 120 164 208H92C78 120 84 40 128 24Z', '#f5cf58')
    for i in range(8):
        y = 56 + i * 19
        a.line(f'M{92 + max(0, 30 - i * 14)} {y}Q128 {y + 10} {164 - max(0, 30 - i * 14)} {y}', 3.5, '#b98527', .7)
    a.line('M112 44Q104 120 108 204M128 32V206M144 44Q152 120 148 204', 3.5, '#b98527', .7)
    a.shape('M128 232C70 232 48 170 60 104C92 130 112 170 128 232Z', GL)
    a.shape('M128 232C186 232 208 170 196 104C164 130 144 170 128 232Z', G)


def r_pineapple(a):
    for r in (-52, -28, 28, 52, -10, 12):
        leaf(a, 128, 96, 82, 14, r, G, False, 5)
    a.shape(blob(128, 160, 62, 76, 4, .02), '#eeb749')
    a.line('M84 112L170 206M110 92L186 178M72 142L146 230M172 112L86 206M146 92L70 178M184 142L110 230', 3.5, '#a86f24', .6)


def r_basil(a):
    a.line('M128 226Q126 170 128 120', 8, GD)
    for x, y, L, W, r in ((128, 180, 92, 34, -68), (128, 180, 92, 34, 68), (128, 140, 88, 34, -32), (128, 140, 88, 34, 34), (128, 116, 78, 28, 0)):
        leaf(a, x, y, L, W, r, mix(G, GD, .25))


def r_spinach(a):
    for x, y, L, W, r in ((120, 226, 150, 48, -34), (136, 226, 150, 48, 34), (128, 230, 186, 54, 0)):
        a.line(f'M{x} {y}L{x + math.sin(math.radians(r)) * 40:.0f} {y - 40}', 10, GL)
        leaf(a, x + math.sin(math.radians(r)) * 30, y - 30, L, W, r, '#5f9a56')


def r_pepperoni(a):
    a.shape('M52 168L160 60Q196 46 210 78Q214 98 200 110L96 214Q54 222 46 190Z', '#bf4a3d')
    a.shape(ell(72, 190, 32, 32), '#d9705a')
    for x, y in ((62, 182), (80, 178), (72, 200), (88, 196)):
        a.flat(ell(x, y, 5), '#f6c3a6')
    a.line('M200 62Q222 40 232 46', 6)
    a.line('M108 112l36 36M132 88l36 36', 4, '#7c2a25', .6)


def r_sausage(a):
    a.shape('M36 118C44 92 78 92 86 112C112 150 152 150 176 116C186 92 222 96 222 124C214 196 60 212 36 118Z', '#b9653f')
    a.line('M66 138q10 16 24 24M108 160q18 6 36 0M164 148q16-8 24-22', 6, '#f0b78a', .7)
    a.line('M36 116l-14-16M222 120l14-18', 6)


def r_bacon(a):
    for dy, c in ((0, 0), (62, 1)):
        a.shape(f'M30 {70 + dy}Q62 {48 + dy} 94 {70 + dy}T158 {70 + dy}T226 {66 + dy}V{114 + dy}Q190 {138 + dy} 158 {116 + dy}T94 {116 + dy}T30 {118 + dy}Z', '#cf5c4c')
        a.line(f'M34 {86 + dy}Q62 {66 + dy} 94 {86 + dy}T158 {86 + dy}T222 {82 + dy}', 11, '#f8d9bd', .95)
        a.line(f'M34 {106 + dy}Q62 {88 + dy} 94 {106 + dy}T158 {106 + dy}T222 {102 + dy}', 5, '#f8d9bd', .9)


def r_chicken(a):
    a.shape('M40 150C36 92 90 56 142 66C198 76 226 122 212 160C196 204 132 208 98 198Q46 192 40 150Z', '#f3c3a6')
    a.line('M78 124Q116 96 158 102M84 156Q126 132 180 140', 5, '#c98669', .6)


def r_ham(a):
    a.shape(blob(120, 136, 88, 80, 8, .03), '#ef9f94')
    a.shape(blob(120, 136, 88, 80, 8, .03), 'none', 14, 0, '#f9dccb')
    a.line(blob(120, 136, 94, 86, 8, .03), 5)
    a.shape(ell(124, 130, 18, 16), '#fbeeda', 5)
    a.line('M66 150Q90 176 120 182M152 88Q176 100 180 130', 5, '#cf6f66', .6)


def r_shrimp(a):
    a.shape('M196 78C136 34 52 70 50 144C50 206 118 226 156 204Q164 190 150 178C118 186 98 166 106 136C116 108 158 104 190 118Q214 104 196 78Z', '#f1967c')
    a.line('M150 60Q140 84 148 108M106 68Q108 94 124 114M66 100Q86 112 106 132M54 148Q78 150 104 148M66 188Q88 180 106 168', 5, '#c45f4b', .7)
    a.shape('M150 180L188 168L180 192L198 214L154 206Z', '#e87a61', 5)
    a.raw(f'<circle cx="184" cy="84" r="6" fill="{INK}"/>')
    a.line('M198 80Q226 60 232 34M200 88Q230 82 240 66', 4)


def block(c, holes=None, rind=None):
    def f(a):
        a.shape('M34 150L150 70L224 104V168L110 226L34 196Z', c)
        a.shape('M34 150L150 70L224 104L112 176Z', mix(c, '#ffffff', .35), 5, .5)
        a.line('M112 176L110 226', 5)
        if rind:
            a.line('M36 152V196L110 226', 13, rind, .9)
        for x, y, r in holes or ():
            a.shape(ell(x, y, r, r * .8), mix(c, '#8a5a20', .35), 3, 0)
    return f


def r_mozzarella(a):
    a.shape(blob(128, 140, 88, 76, 2, .03), '#fdf6e6')
    a.line('M86 92Q128 74 168 92', 5, '#c8b79a', .7)
    a.shape('M108 70Q128 50 148 70Q140 84 128 84Q116 84 108 70Z', '#f6ead2', 5)


def r_blue(a):
    block('#f4efd8')(a)
    for x, y, r in ((66, 180, 9), (92, 200, 8), (140, 190, 10), (184, 164, 9), (120, 116, 8), (158, 106, 9), (88, 144, 7)):
        a.flat(blob(x, y, r, r * .7, x, .3), '#7fa3b5', .9)


def jar(c, speck=None):
    def f(a):
        a.shape('M62 92Q44 104 46 130V206Q48 228 72 228H184Q208 228 210 206V130Q212 104 194 92Z', mix(c, '#ffffff', .08))
        a.flat('M52 92H204V118Q128 130 52 118Z', '#ffffff', .25)
        a.line('M66 128V198', 8, '#fff', .5)
        for x, y in ((100, 150), (146, 140), (170, 180), (120, 196), (88, 186), (150, 206)):
            if speck: a.flat(blob(x, y, 8, 5, x, .25), speck, .85)
        a.shape(rect(56, 48, 144, 44, 12), '#e9d3a8')
        a.hatch(72, 54, 112, 32, 8, .3)
        a.shape(rect(90, 140, 78, 50, 8), '#fff4dc', 4, .4)
        a.flat(blob(129, 165, 18, 14, 3, .1), c)
    return f


def bottle(c, cap, tall=True):
    def f(a):
        a.shape('M104 40H152V86Q186 104 186 140V212Q186 228 168 228H88Q70 228 70 212V140Q70 104 104 86Z', c)
        a.shape(rect(98, 22, 60, 32, 8), cap, 5)
        a.shape(rect(76, 146, 104, 50, 6), '#fff4dc', 4, .4)
        a.flat(blob(128, 171, 20, 14, 2, .1), mix(c, cap, .5))
    return f


def r_butter(a):
    a.shape('M36 138L92 98H222V150L170 198H36Z', '#f8dc83')
    a.line('M36 138H170V198M170 138L222 98', 5)
    a.line('M78 140V196', 4, op=.5)


def r_spice(a):
    a.shape('M78 96H178L190 208Q190 228 170 228H86Q66 228 66 208Z', '#c9704a')
    a.shape('M72 100Q74 44 128 40Q182 44 184 100Z', '#d8d2c4')
    for x, y in ((104, 70), (128, 60), (152, 70), (116, 84), (142, 84)):
        a.flat(ell(x, y, 5), INK)
    a.shape(rect(86, 136, 84, 50, 6), '#fff4dc', 4, .4)
    a.flat('M112 172Q104 150 126 146Q150 148 146 166Q134 160 112 172Z', '#d9543f')


def r_dough(a):
    a.shape(blob(128, 142, 92, 76, 6, .04), '#f6e2b8')
    a.line('M78 120Q96 96 124 94M150 176Q172 170 184 150', 5, '#c59f64', .5)


RAW = dict(tomato=r_tomato, onion=r_onion, mushroom=r_mushroom, capsicum=r_capsicum, jalapeno=r_jalapeno, olive=r_olive,
           corn=r_corn, pineapple=r_pineapple, basil=r_basil, spinach=r_spinach, pepperoni=r_pepperoni, sausage=r_sausage,
           bacon=r_bacon, chicken=r_chicken, ham=r_ham, shrimp=r_shrimp, mozzarella=r_mozzarella,
           cheddar=block('#f2b04a', ((70, 182, 9), (150, 190, 11), (188, 160, 8))), parmesan=block('#f5e3a4', rind='#c99a4a'), blue_cheese=r_blue,
           tomato_sauce=jar('#d9543f', '#8fb36c'), pesto=jar('#86aa52', '#4f7f48'), white_sauce=jar('#f8efd9', '#c7b68f'), bbq=jar('#8d4a32', '#5f2c20'),
           garlic=garlic, milk=bottle('#f5f3ec', '#8fbdd3'), butter=r_butter, oil=bottle('#d9c25a', '#8a6a3a'), honey=bottle('#eba93c', '#a86f3d'),
           spice=r_spice, dough=r_dough)


# ---------- prepared pieces (160, from above) ----------
def p_tomato(a):
    a.shape(blob(80, 80, 62, 60, 3, .04), '#dd5a43')
    a.flat(blob(80, 80, 50, 48, 3, .04), '#f08a6c')
    for i in range(6):
        an = i * 60 + 12
        a.begin(f'rotate({an} 80 80)')
        a.flat('M80 70C66 56 68 40 80 38C92 40 94 56 80 70Z', '#c9452f')
        a.flat(ell(77, 50, 3, 4), '#ffe6b0'); a.flat(ell(84, 56, 3, 4), '#ffe6b0')
        a.end()


def ring(outer, band, inner_line, seed, rx=62, ry=58, w=17):
    """Ring with a see-through middle."""
    def f(a):
        o, i = blob(80, 80, rx, ry, seed, .04), blob(80, 80, rx - w, ry - w, seed, .04)
        a.raw(f'<path d="{o}{i}" fill="{band}" fill-rule="evenodd"/>')
        a.line(blob(80, 80, rx - w * .5, ry - w * .5, seed, .04), w * .28, mix(band, '#ffffff', .55), .8)
        a.line(o, 6, outer); a.line(i, 5, inner_line)
    return f


def p_mushroom(a):
    a.shape('M18 82C16 40 48 20 80 20S144 40 142 82C136 96 110 96 100 88Q98 120 104 134Q80 148 56 134Q62 120 60 88C50 96 24 96 18 82Z', '#f2e2c9')
    a.line('M28 78Q34 38 80 34Q126 38 132 78', 8, '#c99f78', .9)
    a.line('M62 84Q54 66 40 68M98 84Q106 66 120 68M80 60V118', 4, '#a5805c', .6)


def p_capsicum(a):
    a.line('M34 124C20 70 44 32 80 34C116 32 140 70 126 124', 30, INK)
    a.line('M34 124C20 70 44 32 80 34C116 32 140 70 126 124', 19, '#76b257')
    a.line('M38 118C28 74 50 42 80 43C108 42 130 72 122 112', 5, '#bfe29b', .9)


def p_jalapeno(a):
    a.shape(blob(80, 80, 54, 52, 3, .05), '#5f9c4e')
    a.shape(blob(80, 80, 37, 35, 3, .05), '#d4e8ae', 3, .3)
    for x, y in ((66, 70), (94, 70), (80, 96), (62, 90), (98, 90)):
        a.shape(ell(x, y, 6, 5), '#fff3cf', 2, 0)


def p_corn(a):
    for x, y, r in ((52, 60, -20), (100, 52, 25), (62, 108, 15), (112, 102, -30)):
        a.begin(f'rotate({r} {x} {y})')
        a.shape(f'M{x - 22} {y + 14}Q{x - 24} {y - 20} {x} {y - 22}Q{x + 24} {y - 20} {x + 22} {y + 14}Q{x} {y + 26} {x - 22} {y + 14}Z', '#f6cd4f', 5, .6)
        a.end()


def p_pineapple(a):
    a.shape('M40 34Q80 14 120 34L140 112Q80 144 20 112Z', '#f3c450')
    a.line('M52 46L38 106M80 38V122M108 46L122 106', 4, '#b67f25', .55)


def p_basil(a): leaf(a, 80, 146, 130, 52, 8, mix(G, GD, .25), sw=5)


def p_spinach(a):
    a.line('M80 150V120', 8, GL)
    a.shape('M80 132C40 130 18 96 36 64C40 34 66 14 80 14S120 34 124 64C142 96 120 130 80 132Z', '#5f9a56', 5)
    a.line('M80 126V34M80 100L50 78M80 100L110 78M80 72L58 52M80 72L102 52', 4, '#a9cc84', .8)


def p_pepperoni(a):
    a.shape(blob(80, 80, 62, 62, 2, .02), '#c44a3b')
    a.line(blob(80, 80, 52, 52, 2, .02), 4, '#8e2f28', .4)
    for x, y, r in ((62, 58, 7), (98, 64, 6), (78, 92, 8), (52, 92, 5), (106, 98, 6), (84, 44, 4)):
        a.flat(blob(x, y, r, r * .8, x, .2), '#f3b79b', .9)


def p_sausage(a):
    for x, y, r in ((56, 62, 34), (104, 74, 32), (72, 108, 32)):
        a.shape(blob(x, y, r, r * .85, x, .14), '#a8623f', 5)
        a.flat(ell(x - 8, y - 8, 5, 4), '#e2ab80'); a.flat(ell(x + 9, y + 5, 4, 3), '#6d3421', .7)


def p_bacon(a):
    d = 'M14 62Q38 36 62 62T108 62T148 54V98Q126 124 104 104T58 104T14 108Z'
    a.shape(d, '#c9503f', 5)
    a.line('M18 78Q38 54 62 78T108 78T144 70', 9, '#f8d9bd', .95)
    a.line('M18 96Q40 76 60 94T106 94T144 88', 4, '#f8d9bd', .9)


def p_chicken(a):
    a.shape('M24 88C20 52 56 26 92 34C130 40 146 76 132 104C116 136 72 132 54 124Q28 116 24 88Z', '#eebf8e')
    a.line('M44 64L70 112M72 48L98 118M102 48L122 98', 6, '#9a5f35', .55)


def p_ham(a):
    a.shape('M26 34Q78 22 132 32Q142 80 130 130Q78 140 30 128Q18 80 26 34Z', '#f0a298')
    a.line('M46 54Q70 70 66 108M96 46Q114 76 98 116', 5, '#fbdccc', .85)


def p_shrimp(a):
    a.shape('M126 40C88 12 24 36 24 86C26 130 76 146 104 130Q108 118 98 112C76 116 62 102 66 82C74 62 104 62 122 72Q142 60 126 40Z', '#f49a80', 5)
    a.line('M92 28Q88 46 94 62M58 38Q62 54 74 66M32 66Q50 72 64 82M28 98Q48 96 66 92', 4, '#c45f4b', .7)
    a.shape('M98 112L128 102L122 122L136 140L102 132Z', '#e87a61', 4, .4)


PIECES = dict(tomato=p_tomato, onion=ring('#7d3a5f', '#d79bbb', '#7d3a5f', 5), mushroom=p_mushroom, capsicum=p_capsicum, jalapeno=p_jalapeno,
              olive=ring('#33283a', '#5b4a5e', '#33283a', 4, 52, 50, 21), corn=p_corn, pineapple=p_pineapple, basil=p_basil, spinach=p_spinach,
              pepperoni=p_pepperoni, sausage=p_sausage, bacon=p_bacon, chicken=p_chicken, ham=p_ham, shrimp=p_shrimp)
CHEESE = dict(mozzarella='#fdf3d8', cheddar='#f3b24c', parmesan='#f3dd98', blue_cheese='#f1edda')
SAUCE = dict(tomato_sauce='#d4513c', pesto='#86aa52', white_sauce='#f8efd9', bbq='#85432d')


def cook(im):
    a = np.asarray(im, dtype=np.float32).copy()
    al = a[..., 3] / 255
    h, w = al.shape
    yy, xx = np.mgrid[:h, :w]
    edge = np.clip(np.hypot(xx - w / 2, yy - h / 2) / (w * .45), 0, 1) ** 2
    spots = np.clip(noise(h, w, 18, np.random.default_rng(4)) * 3 - .35, 0, 1)
    k = (edge * .30 + spots * .45 + .10)[..., None]
    a[..., :3] = a[..., :3] * (1 - k) + np.array([112, 60, 28]) * k
    return Image.fromarray(a.astype('uint8'), 'RGBA')


def bowl_front(a, c='#f3e3c4', band='#8fbdd3'):
    a.shape('M22 112Q160 168 298 112Q290 206 222 236Q160 250 98 236Q30 206 22 112Z', c)
    a.line('M33 150Q160 204 287 150', 11, band, .8)


def bowl(fill_fn):
    a = Art(320, 260, 6, 5, 7)
    a.shape(ell(160, 112, 138, 46), '#d9c29a', shade=.4)
    back = a.image(1)
    layer = Image.new('RGBA', (320, 260))
    fill_fn(layer)
    b = Art(320, 260, 6, 5, 7); bowl_front(b)
    back.alpha_composite(layer); back.alpha_composite(b.image(1))
    return back


def heap(piece, size=92, seed=1):
    def f(layer):
        r = random.Random(seed)
        spots = [(x, y) for y, xs in ((104, (62, 108, 160, 212, 258)), (84, (84, 134, 186, 236)), (62, (112, 160, 208)), (44, (140, 182)))
                 for x in xs] + [(x, 124) for x in (90, 135, 185, 230)]
        for x, y in spots:
            p = piece.resize((size, size), Image.LANCZOS).rotate(r.uniform(0, 360), Image.BICUBIC)
            p = p.resize((size, int(size * .8)))
            layer.alpha_composite(p, (max(0, min(320 - size, int(x - size / 2 + r.uniform(-5, 5)))), max(0, int(y - size * .4))))
    return f


def shreds(color, blue=False):
    def f(layer):
        a = Art(320, 260, 4, 4, 3)
        a.shape('M34 118C50 70 110 34 160 32S270 70 286 118Q160 168 34 118Z', mix(color, '#b07a30', .12), 5)
        r = random.Random(5)
        for i in range(70):
            x = r.gauss(160, 58); top = 40 + abs(x - 160) * .5
            if not 46 < x < 274: continue
            y = r.uniform(top, 128); an = r.uniform(0, math.pi); L = r.uniform(12, 20); bx, by = r.uniform(-8, 8), r.uniform(-8, 8)
            d = f'M{x - math.cos(an) * L:.0f} {y - math.sin(an) * L * .7:.0f}Q{x + bx:.0f} {y + by:.0f} {x + math.cos(an) * L:.0f} {y + math.sin(an) * L * .7:.0f}'
            a.line(d, 10, mix(color, '#6b4a20', .45)); a.line(d, 6.5, '#8fb0bf' if blue and i % 6 == 0 else mix(color, '#ffffff', r.uniform(0, .35)))
        layer.alpha_composite(a.image(1))
    return f


def sauce_pool(color):
    def f(layer):
        a = Art(320, 260, 5, 4, 3)
        a.shape(ell(160, 112, 128, 40), color, 4, .6)
        a.line('M90 108Q130 84 178 96Q214 108 186 120Q150 128 138 114', 6, mix(color, '#ffffff', .4), .8)
        a.line('M204 108L272 26', 17, INK); a.line('M204 108L272 26', 9, '#d9a566')
        layer.alpha_composite(a.image(1))
    return f


def build():
    for k, f in RAW.items():
        a = Art(256, 256, 7, 6, len(k) + 2); f(a); a.save(f'ingredients/raw/{k}')
    for k, f in PIECES.items():
        a = Art(160, 160, 6, 4, len(k) + 5); f(a)
        im = a.image(1); store(im, f'ingredients/prepared/{k}'); store(cook(im), f'ingredients/cooked/{k}')
        store(bowl(heap(im, 100 if k in ('corn', 'bacon', 'ham') else 92)), f'ingredients/bowls/{k}')
    for k, c in CHEESE.items(): store(bowl(shreds(c, k == 'blue_cheese')), f'ingredients/bowls/{k}')
    for k, c in SAUCE.items(): store(bowl(sauce_pool(c)), f'ingredients/bowls/{k}')
    store(bowl(lambda l: None), 'ingredients/bowls/empty')
