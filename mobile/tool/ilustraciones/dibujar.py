"""Genera las ilustraciones de ConstructX (materiales, categorías y banners) como SVG.

Uso:  python3 tool/ilustraciones/dibujar.py <carpeta_salida>
Luego `node tool/ilustraciones/a_png.js <carpeta_salida>` las convierte a PNG.
Todo se dibuja con figuras simples en isométrico: sin fotos de internet ni licencias.
"""
import math
import os
import random
import sys

C30, S30 = math.cos(math.radians(30)), 0.5


def iso(x, y, z, ox, oy, s):
    return ox + (x - y) * C30 * s, oy + (x + y) * S30 * s - z * s


def pts(lista):
    return ' '.join(f'{a:.1f},{b:.1f}' for a, b in lista)


def caja(x, y, z, w, d, h, ox, oy, s, top, left, right, borde='#00000022', extra=''):
    """Prisma rectangular isométrico (caras visibles: arriba, izquierda/frente, derecha)."""
    P = lambda a, b, c: iso(a, b, c, ox, oy, s)
    t = [P(x, y, z + h), P(x + w, y, z + h), P(x + w, y + d, z + h), P(x, y + d, z + h)]
    l = [P(x, y + d, z), P(x + w, y + d, z), P(x + w, y + d, z + h), P(x, y + d, z + h)]
    r = [P(x + w, y, z), P(x + w, y + d, z), P(x + w, y + d, z + h), P(x + w, y, z + h)]
    return (f'<polygon points="{pts(l)}" fill="{left}" stroke="{borde}" stroke-width="1.5"/>'
            f'<polygon points="{pts(r)}" fill="{right}" stroke="{borde}" stroke-width="1.5"/>'
            f'<polygon points="{pts(t)}" fill="{top}" stroke="{borde}" stroke-width="1.5"/>{extra}')


def fondo(w, h, c1='#F6EFE4', c2='#E9DCCB', piso='#DCC9B2'):
    return (f'<defs><linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c1}"/>'
            f'<stop offset="1" stop-color="{c2}"/></linearGradient></defs>'
            f'<rect width="{w}" height="{h}" fill="url(#f)"/>'
            f'<rect y="{h * .72:.0f}" width="{w}" height="{h * .28:.0f}" fill="{piso}"/>')


def sombra(cx, cy, rx, ry, a=.22):
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#3b2a1a" opacity="{a}"/>'


# ---------------------------------------------------------------- materiales

def saco(cx, cy, w, h, papel, papel_osc, banda, texto, sub, tinta='#fff', inclina=0):
    """Saco de papel de frente, ligeramente abombado."""
    x0, y0 = cx - w / 2, cy - h / 2
    cuerpo = (f'M{x0 + 10},{y0 + 14} Q{cx},{y0 - 6} {x0 + w - 10},{y0 + 14} '
              f'Q{x0 + w + 8},{cy} {x0 + w - 6},{y0 + h - 10} Q{cx},{y0 + h + 10} {x0 + 6},{y0 + h - 10} '
              f'Q{x0 - 8},{cy} {x0 + 10},{y0 + 14}Z')
    bh = h * .30
    by = cy - bh / 2 + h * .04
    return (f'<g transform="rotate({inclina} {cx} {cy})">'
            f'<path d="{cuerpo}" fill="{papel}" stroke="{papel_osc}" stroke-width="3"/>'
            f'<path d="M{x0 + w * .62},{y0 + 8} Q{x0 + w + 4},{cy} {x0 + w - 8},{y0 + h - 12}" fill="none" stroke="{papel_osc}" stroke-width="10" opacity=".25"/>'
            f'<path d="M{x0 + 14},{y0 + 12} L{x0 + w - 14},{y0 + 12}" stroke="{papel_osc}" stroke-width="3" stroke-dasharray="6 5"/>'
            f'<rect x="{x0 + 6}" y="{by}" width="{w - 12}" height="{bh}" fill="{banda}"/>'
            f'<text x="{cx}" y="{by + bh * .48}" text-anchor="middle" font-family="Arial Black,Arial,sans-serif" font-weight="900" font-size="{bh * .34:.0f}" fill="{tinta}">{texto}</text>'
            f'<text x="{cx}" y="{by + bh * .82}" text-anchor="middle" font-family="Arial,sans-serif" font-weight="700" font-size="{bh * .2:.0f}" fill="{tinta}" opacity=".9">{sub}</text>'
            f'</g>')


def pila_sacos(papel, papel_osc, banda, texto, sub, tinta='#fff'):
    s = fondo(800, 600) + sombra(400, 520, 300, 34)
    s += saco(250, 330, 250, 300, papel, papel_osc, banda, texto, sub, tinta, -6)
    s += saco(560, 330, 250, 300, papel, papel_osc, banda, texto, sub, tinta, 7)
    s += saco(400, 370, 280, 330, papel, papel_osc, banda, texto, sub, tinta, 0)
    return s


def varillas(grosor, etiqueta, n):
    s = fondo(800, 600) + sombra(400, 470, 340, 40)
    rnd = random.Random(n)
    for i in range(n):
        y = 300 + (i - n / 2) * grosor * 1.05 + rnd.uniform(-2, 2)
        x1, x2 = 70 + rnd.uniform(-10, 10), 730 + rnd.uniform(-10, 10)
        tono = rnd.choice(['#5b4a3f', '#6b5445', '#4d3f37', '#77604f'])
        s += (f'<g transform="rotate(-14 400 300)"><line x1="{x1}" y1="{y + 60}" x2="{x2}" y2="{y + 60}" stroke="{tono}" stroke-width="{grosor}" stroke-linecap="round"/>'
              f'<line x1="{x1}" y1="{y + 60}" x2="{x2}" y2="{y + 60}" stroke="#2c211b" stroke-width="{grosor * .9:.1f}" stroke-dasharray="2 {grosor * .9:.1f}" opacity=".55"/>'
              f'<line x1="{x1}" y1="{y + 60 - grosor * .25:.1f}" x2="{x2}" y2="{y + 60 - grosor * .25:.1f}" stroke="#b49b86" stroke-width="{max(1.5, grosor * .18):.1f}" opacity=".7"/></g>')
    for xa in (230, 560):
        s += (f'<g transform="rotate(-14 400 300)"><rect x="{xa}" y="{300 + 60 - n * grosor * .55:.0f}" width="16" height="{n * grosor * 1.1:.0f}" rx="6" fill="none" stroke="#9aa3ab" stroke-width="5"/></g>')
    s += (f'<g transform="translate(600 150) rotate(8)"><rect x="0" y="0" width="120" height="70" rx="10" fill="#E2600F"/>'
          f'<circle cx="18" cy="35" r="7" fill="#F6EFE4"/><text x="70" y="48" text-anchor="middle" font-family="Arial Black,Arial" font-weight="900" font-size="34" fill="#fff">{etiqueta}</text></g>')
    return s


def malla():
    s = fondo(800, 600) + sombra(400, 500, 330, 40)
    # panel recargado
    ox, oy = 140, 90
    s += f'<g transform="translate({ox} {oy}) skewX(-18)">'
    for i in range(0, 13):
        s += f'<line x1="{60 + i * 28}" y1="20" x2="{60 + i * 28}" y2="330" stroke="#7b8790" stroke-width="5"/>'
    for j in range(0, 12):
        s += f'<line x1="50" y1="{30 + j * 28}" x2="410" y2="{30 + j * 28}" stroke="#66717a" stroke-width="5"/>'
    s += '</g>'
    # rollo al frente
    cx, cy = 470, 420
    s += f'<rect x="{cx - 210}" y="{cy - 85}" width="420" height="170" fill="#c9ced2"/>'
    for i in range(0, 15):
        x = cx - 200 + i * 28
        s += f'<line x1="{x}" y1="{cy - 85}" x2="{x}" y2="{cy + 85}" stroke="#7b8790" stroke-width="4"/>'
    for j in range(-3, 4):
        s += f'<line x1="{cx - 210}" y1="{cy + j * 26}" x2="{cx + 210}" y2="{cy + j * 26}" stroke="#66717a" stroke-width="4"/>'
    s += f'<rect x="{cx - 210}" y="{cy - 85}" width="420" height="170" fill="url(#cil)" opacity=".5"/>'
    s += f'<ellipse cx="{cx + 210}" cy="{cy}" rx="44" ry="85" fill="#aeb5ba" stroke="#66717a" stroke-width="4"/>'
    for r in (70, 52, 34, 16):
        s += f'<ellipse cx="{cx + 210}" cy="{cy}" rx="{r * .52:.0f}" ry="{r}" fill="none" stroke="#5a646c" stroke-width="3"/>'
    s = s.replace('</defs>', '<linearGradient id="cil" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/><stop offset=".45" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".6"/></linearGradient></defs>', 1)
    return s


def alambre():
    s = fondo(800, 600) + sombra(400, 500, 250, 36)
    for i in range(46):
        rx, ry = 190 - i * .5, 210 - i * .6
        s += (f'<ellipse cx="{340 + i * 2.6:.1f}" cy="300" rx="{rx * .48:.1f}" ry="{ry:.1f}" fill="none" '
              f'stroke="{"#3d3a38" if i % 3 else "#6d6865"}" stroke-width="4"/>')
    s += '<ellipse cx="459" cy="300" rx="46" ry="110" fill="#E9DCCB" stroke="#3d3a38" stroke-width="4"/>'
    s += '<path d="M330 120 q-30 -60 40 -70 q60 -6 50 40" fill="none" stroke="#3d3a38" stroke-width="5"/>'
    s += ('<g transform="translate(560 120) rotate(10)"><rect width="140" height="70" rx="10" fill="#E2600F"/>'
          '<circle cx="18" cy="35" r="7" fill="#F6EFE4"/><text x="80" y="47" text-anchor="middle" font-family="Arial Black,Arial" font-weight="900" font-size="30" fill="#fff">Cal. 16</text></g>')
    return s


def pila_cajas(w, d, h, cols, filas, capas, top, left, right, hueco=None, s_=30, oy=250, sombra_=(400, 500, 330, 40)):
    s = fondo(800, 600) + sombra(*sombra_)
    # tarima
    s += caja(-.3, -.3, -0.6, cols * w + .6, filas * d + .6, .6, 400 - (cols * w - filas * d) * C30 * s_ / 2, oy, s_, '#c79a62', '#9c7140', '#b0814d')
    for z in range(capas):
        for i in range(cols):
            for j in range(filas):
                extra = ''
                if hueco and z == capas - 1:
                    P = lambda a, b, c: iso(a, b, c, 400 - (cols * w - filas * d) * C30 * s_ / 2, oy, s_)
                    x, y, zz = i * w, j * d, z * h + h
                    for k in range(2):
                        a0 = x + w * (.12 + k * .46)
                        q = [P(a0, y + d * .2, zz), P(a0 + w * .3, y + d * .2, zz), P(a0 + w * .3, y + d * .8, zz), P(a0, y + d * .8, zz)]
                        extra += f'<polygon points="{pts(q)}" fill="{hueco}"/>'
                s += caja(i * w, j * d, z * h, w, d, h, 400 - (cols * w - filas * d) * C30 * s_ / 2, oy, s_, top, left, right, '#00000030', extra)
    return s


def monton(base, sombra_c, piedra, rnd_seed, piedras, tam, pala=False):
    s = fondo(800, 600) + sombra(400, 505, 340, 38)
    s += f'<path d="M70 500 C150 380 260 170 400 160 C540 170 650 380 730 500 Z" fill="{base}"/>'
    s += f'<path d="M400 160 C540 170 650 380 730 500 L470 500 C470 360 440 230 400 160Z" fill="{sombra_c}" opacity=".55"/>'
    rnd = random.Random(rnd_seed)
    for _ in range(piedras):
        x = rnd.uniform(90, 710)
        techo = 500 - (1 - abs(x - 400) / 330) ** 1.3 * 335
        y = rnd.uniform(techo + 8, 498)
        r = rnd.uniform(tam * .5, tam)
        c = rnd.choice(piedra)
        s += f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{r:.1f}" ry="{r * .72:.1f}" fill="{c}"/>'
    if pala:
        s += ('<g transform="rotate(28 560 260)"><rect x="552" y="90" width="14" height="250" rx="6" fill="#9c6b3c"/>'
              '<rect x="538" y="80" width="42" height="18" rx="8" fill="#2b2b2b"/>'
              '<path d="M520 330 h80 v40 q-40 60 -80 0z" fill="#7b8790" stroke="#4b545b" stroke-width="3"/></g>')
    return s


def polines():
    s = fondo(800, 600) + sombra(400, 500, 330, 40)
    ox, oy, k = 540, 295, 38
    rnd = random.Random(7)
    for z in range(3):
        for j in range(4 - z):
            y = j * 1.15 + z * .58
            s += caja(-5, y, z * 1.15, 10, 1.1, 1.1, ox, oy, k, '#e3b979', '#c8955a', '#d9a868', '#7a522b55')
            # vetas en el frente
            P = lambda a, b, c: iso(a, b, c, ox, oy, k)
            for v in range(3):
                zz = z * 1.15 + .25 + v * .3 + rnd.uniform(-.05, .05)
                a, b = P(-5, y + 1.1, zz), P(5, y + 1.1, zz)
                s += f'<line x1="{a[0]:.0f}" y1="{a[1]:.0f}" x2="{b[0]:.0f}" y2="{b[1]:.0f}" stroke="#a87440" stroke-width="2" opacity=".6"/>'
            # anillos en la cara de corte (derecha)
            c = P(5, y + .55, z * 1.15 + .55)
            for r in (13, 9, 5):
                s += f'<ellipse cx="{c[0]:.0f}" cy="{c[1]:.0f}" rx="{r * .9:.0f}" ry="{r:.0f}" fill="none" stroke="#a87440" stroke-width="1.6" transform="skewY(-30 {c[0]:.0f} {c[1]:.0f})"/>'
    return s


MATERIALES = {
    'cem-50kg': lambda: pila_sacos('#c9c6c1', '#8f8a84', '#E2600F', 'CEMENTO', 'GRIS CPC 30R · 50 kg'),
    'cal-25kg': lambda: pila_sacos('#f4f2ee', '#b9b3aa', '#2f6db3', 'CAL', 'HIDRATADA · 25 kg'),
    'mor-50kg': lambda: pila_sacos('#d8c3a0', '#9f8762', '#b3261e', 'MORTERO', 'ALBAÑILERÍA · 50 kg'),
    'var-3-8': lambda: varillas(12, '3/8"', 16),
    'var-1-2': lambda: varillas(17, '1/2"', 12),
    'mal-6x6': malla,
    'alm-rec': alambre,
    'blk-15': lambda: pila_cajas(2, 1, 1, 3, 2, 3, '#b9b7b2', '#8e8b86', '#a5a29d', hueco='#6d6a66', s_=58, oy=262),
    'lad-rojo': lambda: pila_cajas(1.6, .8, .45, 4, 3, 6, '#c8613d', '#9a3f24', '#b3502f', s_=56, oy=245),
    'tab-rojo': lambda: pila_cajas(1.8, .9, .6, 3, 3, 4, '#e4ddd0', '#b9b0a1', '#cfc6b7', s_=60, oy=250),
    'are-m3': lambda: monton('#e0b97f', '#b8894c', ['#c99d61', '#efcf9b', '#b8894c'], 3, 900, 3, pala=True),
    'gra-m3': lambda: monton('#9c9891', '#6c6862', ['#b5b0a8', '#85817b', '#cfcac2', '#6c6862'], 4, 650, 11),
    'pol-4x4': polines,
}


# ---------------------------------------------------------------- banners

def camion(x, y, k=1.0):
    g = f'<g transform="translate({x} {y}) scale({k})">'
    g += '<rect x="0" y="40" width="330" height="120" rx="8" fill="#E2600F"/>'
    g += '<path d="M0 40 L30 0 H300 L330 40Z" fill="#f08a45"/>'
    g += '<path d="M40 70 h250" stroke="#b84a06" stroke-width="6"/><path d="M40 105 h250" stroke="#b84a06" stroke-width="6"/>'
    g += '<path d="M340 60 h70 l50 50 v50 h-120z" fill="#f2ede6"/><path d="M355 72 h52 l36 38 h-88z" fill="#5b7f99"/>'
    g += '<rect x="-10" y="160" width="480" height="22" rx="6" fill="#2b2622"/>'
    for cx in (70, 150, 390):
        g += f'<circle cx="{cx}" cy="190" r="34" fill="#1d1916"/><circle cx="{cx}" cy="190" r="14" fill="#9aa3ab"/>'
    g += '<text x="165" y="96" text-anchor="middle" font-family="Arial Black,Arial" font-weight="900" font-size="30" fill="#fff">CONSTRUCTX</text>'
    return g + '</g>'


def escena(w, h, cuerpo, cielo=('#3b2a20', '#6b3d1f')):
    return (f'<defs><linearGradient id="c" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{cielo[0]}"/>'
            f'<stop offset="1" stop-color="{cielo[1]}"/></linearGradient></defs><rect width="{w}" height="{h}" fill="url(#c)"/>'
            + cuerpo)


def ciudad(w, base, color='#00000033', semilla=1):
    rnd = random.Random(semilla)
    s, x = '', 0
    while x < w:
        bw, bh = rnd.uniform(60, 140), rnd.uniform(80, 260)
        s += f'<rect x="{x:.0f}" y="{base - bh:.0f}" width="{bw:.0f}" height="{bh:.0f}" fill="{color}"/>'
        x += bw + rnd.uniform(4, 20)
    return s


def grua(x, base, alto, k=1):
    s = f'<g stroke="#f2b134" stroke-width="{6 * k}" fill="none" opacity=".9">'
    s += f'<path d="M{x} {base} V{base - alto} M{x + 24 * k} {base} V{base - alto}"/>'
    for i in range(int(alto // (30 * k))):
        yy = base - i * 30 * k
        s += f'<path d="M{x} {yy} L{x + 24 * k} {yy - 30 * k}"/>'
    s += f'<path d="M{x - 140 * k} {base - alto} H{x + 320 * k} M{x + 12 * k} {base - alto - 50 * k} L{x - 140 * k} {base - alto} M{x + 12 * k} {base - alto - 50 * k} L{x + 320 * k} {base - alto}"/>'
    s += f'<path d="M{x + 250 * k} {base - alto} V{base - alto + 140 * k}" stroke-width="{3 * k}"/></g>'
    return s


def anidar(nombre, x, y, w, h):
    """Inserta un dibujo de material (800x600) dentro de un banner."""
    cuerpo = MATERIALES[nombre]()
    cuerpo = cuerpo.replace('id="f"', f'id="f{nombre}"').replace('url(#f)', f'url(#f{nombre})')
    cuerpo = cuerpo.replace('id="cil"', f'id="cil{nombre}"').replace('url(#cil)', f'url(#cil{nombre})')
    # sin fondo claro: quitamos el rectángulo de cielo y el piso
    cuerpo = cuerpo.replace(f'<rect width="800" height="600" fill="url(#f{nombre})"/>', '')
    cuerpo = cuerpo.replace('<rect y="432" width="800" height="168" fill="#DCC9B2"/>', '')
    return f'<svg x="{x}" y="{y}" width="{w}" height="{h}" viewBox="0 0 800 600">{cuerpo}</svg>'


BANNERS = {
    'hero-1': (1600, 900, lambda: escena(1600, 900, ciudad(1600, 620, '#00000040', 2) + grua(1180, 620, 420)
              + '<rect y="620" width="1600" height="280" fill="#2a1d15"/>' + camion(700, 470, 1.25))),
    'hero-2': (1600, 900, lambda: escena(1600, 900, '<rect y="640" width="1600" height="260" fill="#2a1d15"/>'
              + anidar('cem-50kg', 560, 160, 680, 510) + anidar('mor-50kg', 940, 250, 580, 435) + anidar('cal-25kg', 420, 320, 480, 360),
              ('#2e221b', '#5a3b26'))),
    'hero-3': (1600, 900, lambda: escena(1600, 900, ciudad(1600, 640, '#00000035', 5) + grua(300, 640, 460, .9)
              + '<rect y="640" width="1600" height="260" fill="#2a1d15"/>' + anidar('var-1-2', 520, 280, 840, 630),
              ('#232a33', '#5a3b26'))),
    'cat-cementantes': (900, 1100, lambda: escena(900, 1100, anidar('cem-50kg', 30, 260, 840, 630))),
    'cat-acero': (900, 1100, lambda: escena(900, 1100, anidar('var-3-8', 30, 260, 840, 630), ('#232a33', '#5a3b26'))),
    'cat-mamposteria': (900, 1100, lambda: escena(900, 1100, anidar('lad-rojo', 30, 260, 840, 630))),
    'cat-agregados': (900, 1100, lambda: escena(900, 1100, anidar('gra-m3', 30, 260, 840, 630), ('#2d2a27', '#5a3b26'))),
    'cat-madera': (900, 1100, lambda: escena(900, 1100, anidar('pol-4x4', 30, 260, 840, 630))),
    'nosotros': (1200, 800, lambda: escena(1200, 800, ciudad(1200, 560, '#00000040', 9) + grua(880, 560, 380, .8)
              + '<rect y="560" width="1200" height="240" fill="#2a1d15"/>' + camion(300, 400, 1.1))),
}


def main():
    salida = sys.argv[1]
    os.makedirs(salida, exist_ok=True)
    for nombre, f in MATERIALES.items():
        with open(os.path.join(salida, f'{nombre}.svg'), 'w') as fh:
            fh.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="800" height="600" viewBox="0 0 800 600">{f()}</svg>')
    for nombre, (w, h, f) in BANNERS.items():
        with open(os.path.join(salida, f'{nombre}.svg'), 'w') as fh:
            fh.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{f()}</svg>')
    print(f'{len(MATERIALES) + len(BANNERS)} ilustraciones en {salida}')


if __name__ == '__main__':
    main()
