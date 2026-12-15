"""Small hand-drawn illustration toolkit: shapes -> SVG -> PNG -> watercolour pass -> WebP."""
import io, math, os, random, subprocess
import numpy as np
from PIL import Image

INK = '#4b352a'
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'images')


def mix(a, b, t):
    a, b = a.lstrip('#'), b.lstrip('#')
    ca = [int(a[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b[i:i + 2], 16) for i in (0, 2, 4)]
    return '#%02x%02x%02x' % tuple(round(x + (y - x) * t) for x, y in zip(ca, cb))


def smooth(pts, closed=True):
    """Catmull-Rom spline through points."""
    n = len(pts)
    g = (lambda i: pts[i % n]) if closed else (lambda i: pts[max(0, min(n - 1, i))])
    d = 'M%.1f %.1f' % pts[0]
    for i in range(n if closed else n - 1):
        p0, p1, p2, p3 = g(i - 1), g(i), g(i + 1), g(i + 2)
        d += 'C%.1f %.1f %.1f %.1f %.1f %.1f' % (
            p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6,
            p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1])
    return d + ('Z' if closed else '')


def ell(cx, cy, rx, ry=None):
    ry = rx if ry is None else ry
    return f'M{cx - rx} {cy}A{rx} {ry} 0 1 0 {cx + rx} {cy}A{rx} {ry} 0 1 0 {cx - rx} {cy}Z'


def blob(cx, cy, rx, ry=None, seed=0, amp=.06, n=9):
    ry = rx if ry is None else ry
    r = random.Random(seed)
    return smooth([(cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k)
                   for a, k in ((2 * math.pi * i / n, 1 + r.uniform(-amp, amp)) for i in range(n))])


def rect(x, y, w, h, r=12):
    r = min(r, w / 2, h / 2)
    return (f'M{x + r} {y}H{x + w - r}Q{x + w} {y} {x + w} {y + r}V{y + h - r}Q{x + w} {y + h} {x + w - r} {y + h}'
            f'H{x + r}Q{x} {y + h} {x} {y + h - r}V{y + r}Q{x} {y} {x + r} {y}Z')


class Art:
    def __init__(self, w, h, sw=6, wobble=5, seed=1):
        self.w, self.h, self.sw, self.wobble, self.seed = w, h, sw, wobble, seed
        self.out, self.defs, self._id = [], [], 0

    def raw(self, s):
        self.out.append(s)
        return self

    def begin(self, transform):
        return self.raw(f'<g transform="{transform}">')

    def end(self):
        return self.raw('</g>')

    def shape(self, d, fill, sw=None, shade=1.0, ink=INK, op=1):
        """Filled shape with automatic lower-right shade, upper-left light and a doubled pencil line."""
        sw = self.sw if sw is None else sw
        self._id += 1
        c = f'c{self._id}'
        self.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
        o = [f'<g opacity="{op}"><path d="{d}" fill="{fill}"/>']
        if shade:
            s = max(6, self.sw * 2.2) * shade
            o.append(f'<g clip-path="url(#{c})" fill="none">'
                     f'<path d="{d}" stroke="{mix(fill, "#6b2f3a", .55)}" stroke-opacity=".30" stroke-width="{s * 2.6:.1f}" transform="translate({-s:.1f} {-s * 1.1:.1f})"/>'
                     f'<path d="{d}" stroke="#fffdf0" stroke-opacity=".42" stroke-width="{s * 1.5:.1f}" transform="translate({s * .55:.1f} {s * .6:.1f})"/></g>')
        if sw:
            o.append(f'<g fill="none" stroke="{ink}" stroke-linejoin="round" stroke-linecap="round">'
                     f'<path d="{d}" stroke-width="{sw}"/>'
                     f'<path d="{d}" stroke-width="{sw * .35:.2f}" stroke-opacity=".55" transform="translate({sw * .55:.1f} {-sw * .45:.1f})"/></g>')
        o.append('</g>')
        return self.raw(''.join(o))

    def flat(self, d, fill, op=1):
        return self.raw(f'<path d="{d}" fill="{fill}" opacity="{op}"/>')

    def line(self, d, sw=None, ink=INK, op=1):
        sw = self.sw if sw is None else sw
        return self.raw(f'<path d="{d}" fill="none" stroke="{ink}" stroke-width="{sw}" opacity="{op}" '
                        f'stroke-linecap="round" stroke-linejoin="round"/>')

    def hatch(self, x, y, w, h, n=5, op=.35, sw=None, lean=.4):
        for i in range(n):
            px = x + w * i / max(1, n - 1)
            self.line(f'M{px:.1f} {y + h:.1f}L{px + h * lean:.1f} {y:.1f}', sw or self.sw * .4, op=op)
        return self

    def text(self, s, x, y, size, fill, font='Chewy', stroke=None, sw=0):
        st = f'stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" paint-order="stroke"' if stroke else ''
        return self.raw(f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" fill="{fill}" text-anchor="middle" {st}>{s}</text>')

    def svg(self):
        f = (f'<filter id="wob" x="0" y="0" width="{self.w}" height="{self.h}" filterUnits="userSpaceOnUse">'
             f'<feTurbulence type="fractalNoise" baseFrequency="{4.5 / max(min(self.w, self.h), 200):.4f}" numOctaves="3" seed="{self.seed}" result="n"/>'
             f'<feDisplacementMap in="SourceGraphic" in2="n" scale="{self.wobble}" xChannelSelector="R" yChannelSelector="G"/></filter>')
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}">'
                f'<defs>{f}{"".join(self.defs)}</defs><g filter="url(#wob)">{"".join(self.out)}</g></svg>')

    def image(self, scale=1.0, texture=1.0):
        png = subprocess.run(['rsvg-convert', '-z', str(scale)], input=self.svg().encode(),
                             stdout=subprocess.PIPE, check=True).stdout
        return watercolour(Image.open(io.BytesIO(png)).convert('RGBA'), self.seed, texture)

    def save(self, name, scale=1.0, texture=1.0):
        return store(self.image(scale, texture), name)


def noise(h, w, cell, rng):
    gh, gw = max(2, int(h / cell) + 2), max(2, int(w / cell) + 2)
    g = Image.fromarray((rng.random((gh, gw)) * 255).astype('uint8'))
    return np.asarray(g.resize((w, h), Image.BICUBIC), dtype=np.float32) / 255 - .5


def watercolour(im, seed=1, amount=1.0):
    a = np.asarray(im, dtype=np.float32).copy()
    h, w = a.shape[:2]
    rng = np.random.default_rng(seed)
    m = min(h, w)
    tone = noise(h, w, m / 5, rng) * .11 + noise(h, w, m / 14, rng) * .07
    grain = noise(h, w, 2.2, rng) * .075
    a[..., :3] *= (1 + (tone + grain)[..., None] * amount)
    a[..., 0] += tone * 26 * amount
    a[..., 2] -= tone * 22 * amount
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGBA')


def store(im, name, quality=88):
    p = os.path.join(ROOT, name + '.webp')
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im.save(p, 'WEBP', quality=quality, method=5)
    return im
