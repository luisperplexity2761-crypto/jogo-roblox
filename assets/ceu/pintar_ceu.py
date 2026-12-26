"""Pinta o ceu do Campinho (quadro pintado, 2D) e recorta nas 6 faces do Sky do Roblox.

Uso: python pintar_ceu.py [pasta_de_saida] [rascunho]   (rascunho = pequeno e rapido, para olhar)
Arte original, feita por codigo. Direcoes medidas no Studio com um cubo de letras:
  Ft = -Z (gol)   Lf = +X   Bk = +Z   Rt = -X   (sem espelhar)
  Up: direita = -Z, topo = +X, esquerda = +Z, base = -X
Azimute: 0 = -Z, 90 = +X, 180 = +Z, 270 = -X.
"""
import sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SAIDA = sys.argv[1] if len(sys.argv) > 1 else "campinho"
RASCUNHO = "rascunho" in sys.argv[2:]
FACE = 512 if RASCUNHO else 1024
SS = 1 if RASCUNHO else 2  # pinta em dobro e reduz

# ---------------- cores (ajuste aqui) ----------------
def c(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255

CEU = [(-90, "#2f9fd8"), (0, "#d9f2fb"), (4, "#bfe8fb"), (12, "#86cff7"), (28, "#44a6f0"), (55, "#1f7fe0"), (90, "#1767c9")]
MAR = [(-90, "#2a93cf"), (-25, "#35a5da"), (-8, "#58c0e6"), (-2, "#8cd8ef"), (0, "#c4eef8")]
NUVEM_LUZ, NUVEM_MEIO, NUVEM_SOMBRA = c("#ffffff"), c("#e3ecfd"), c("#adbcec")
BRUMA = c("#d6f1fb")


def rampa(paradas, x):
    p = [a for a, _ in paradas]
    k = np.array([c(h) for _, h in paradas])
    return np.stack([np.interp(x, p, k[:, i]) for i in range(3)], -1)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ruido1(n, passos, semente):
    """Ruido que fecha a volta, valores -1..1."""
    r = np.random.default_rng(semente)
    x = np.linspace(0, 1, n, endpoint=False)
    y = np.zeros(n)
    for f, a in passos:
        v = r.uniform(-1, 1, f)
        i = x * f
        k = i.astype(int)
        t = i - k
        t = t * t * (3 - 2 * t)
        y += a * (v[k % f] * (1 - t) + v[(k + 1) % f] * t)
    return y


# ---------------- faixa do horizonte (cilindro) ----------------
LARG, GRAUS = (6144 if RASCUNHO else 8192), 360
PPG = LARG / GRAUS  # pixels por grau
EL_TOPO, EL_BASE = 26, -3
ALT = int((EL_TOPO - EL_BASE) * PPG)


def y_de(el):
    return (EL_TOPO - el) * PPG


def pintar_horizonte():
    rgb = np.zeros((ALT, LARG, 3), "f4")
    alfa = np.zeros((ALT, LARG), "f4")
    el = EL_TOPO - (np.arange(ALT) + 0.5)[:, None] / PPG
    x = np.arange(LARG)
    az = x / PPG

    def por(cor, a):
        nonlocal rgb, alfa
        a3 = a[..., None]
        rgb = rgb * (1 - a3) + cor * a3
        alfa = alfa + a * (1 - alfa)

    def colorir(topo, base, altura, el):
        t = np.clip(el / np.maximum(altura, 0.1), 0, 1)[..., None]
        return base * (1 - t) + topo * t

    # 1) montanhas: triangulos com um lado claro e um escuro, neve no topo
    def serra(picos, luz, sombra, neve, base, dentes, semente):
        d = ruido1(LARG, [(180, .55), (420, .3), (900, .15)], semente) * dentes
        for paz, alto, meia in picos:
            dx = (az - paz + 180) % 360 - 180
            col = np.where(np.abs(dx) < meia)[0]  # so as colunas desta montanha
            dx = dx[col]
            h = alto * (1 - np.abs(dx) / meia) + d[col] * np.clip(1 - np.abs(dx) / meia, 0, 1) ** .35
            m = suave(0, 1.6 / PPG, h[None, :] - el) * (np.abs(dx) < meia)
            # a crista desce em ziguezague e separa luz de sombra
            crista = (np.sin((alto - el) * 2.1 + paz) * .55 + np.sin((alto - el) * 4.7) * .22) * np.clip((alto - el) / 4, 0, 1)
            lado = suave(-.12, .12, dx[None, :] - crista)[..., None]
            cor = luz * (1 - lado) + sombra * lado
            if neve:
                borda = alto * .70 + np.sin(dx * 3.4 + paz)[None, :] * .55 + np.sin(dx * 8.1)[None, :] * .28
                n = suave(-.06, .06, el - borda)[..., None]
                cor = cor * (1 - n) + (c("#ffffff") * (1 - lado) + c("#c9d8f7") * lado) * n
            f = suave(alto * .62, 0, el)[..., None] * .8
            cor = cor * (1 - f) + base * f
            m = m[..., None]
            rgb[:, col] = rgb[:, col] * (1 - m) + cor * m
            alfa[:, col] = alfa[:, col] + m[..., 0] * (1 - alfa[:, col])

    longe = [(18, 13.5, 21), (352, 9.5, 17), (47, 9.8, 18), (96, 11.5, 20), (118, 15.5, 24), (142, 10, 17), (196, 10.5, 19),
             (222, 16.5, 25), (248, 11, 19), (286, 12, 21), (308, 15, 23), (331, 10.5, 16), (72, 7, 14), (168, 7.5, 15), (268, 8, 14)]
    longe.sort(key=lambda p: -p[1])
    serra(longe, c("#a9c6f2"), c("#8aabe4"), True, c("#c6e4f8"), .5, 3)
    perto = [(5, 6.8, 15), (33, 7.4, 17), (62, 6.6, 15), (84, 8, 16), (107, 7, 15), (133, 7.8, 17), (156, 6.2, 14), (182, 7.6, 17),
             (207, 7.2, 15), (236, 8.2, 18), (259, 6.6, 15), (278, 7.4, 16), (300, 7.2, 16), (322, 8, 17), (345, 6.4, 14)]
    serra(perto, c("#8fbfe6"), c("#74a8d8"), False, c("#b4dcee"), .35, 5)

    # 2) morros redondos em camadas, cada vez mais verdes e perto
    def morros(alto, varia, topo, base, semente, arvores, tam):
        h = alto + ruido1(LARG, [(9, varia), (21, varia * .45), (47, varia * .15)], semente)
        h = np.maximum(h, .5)
        im = Image.new("L", (LARG, ALT), 0)
        d = ImageDraw.Draw(im)
        clar = Image.new("L", (LARG, ALT), 0)
        dc = ImageDraw.Draw(clar)
        r = np.random.default_rng(semente + 50)
        for _ in range(arvores):
            cx = r.uniform(0, 360)
            for k in range(r.integers(2, 6)):
                ax = (cx + r.normal(0, 1.1)) % 360
                s = tam * r.uniform(.6, 1.25)
                hy = h[int(ax * PPG) % LARG] + s * .45
                for ox, oy, q in ((0, .25, 1), (-.55, -.1, .75), (.55, -.1, .78)):
                    px, py, pr = (ax + ox * s) * PPG, y_de(hy + oy * s), q * s * .62 * PPG
                    d.ellipse((px - pr, py - pr, px + pr, py + pr), fill=255)
                    dc.ellipse((px - pr * .9, py - pr * .95, px + pr * .35, py + pr * .3), fill=255)
        cop = np.asarray(im, float) / 255
        luz = np.asarray(clar.filter(ImageFilter.GaussianBlur(tam * PPG * .16)), float) / 255
        cor = colorir(topo, base, h[None, :], el)
        # manchas de campo, como pinceladas
        faixa = np.sin(el * 5.5 + ruido1(LARG, [(30, 3.0)], semente + 9)[None, :]) * .5 + .5
        cor = cor * (1 + .035 * (suave(.55, .7, faixa) - .5))[..., None]
        por(cor, suave(0, 1.6 / PPG, h[None, :] - el))
        esc, cl = topo * .86, topo * .55 + c("#f2ffd0") * .45
        por(esc * (1 - luz[..., None]) + cl * luz[..., None], cop)
        return h

    morros(3.9, 1.5, c("#86cfb4"), c("#b6e4d8"), 11, 120, .55)

    # 3) cidadezinha pintada, nas cores dos predios do Campinho, com um estadio ao longe
    im = Image.new("RGBA", (LARG, ALT), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(21)
    paredes = ["#f3a9b8", "#a9dfd0", "#c3b1ef", "#f6d59a", "#a5cdf3", "#f3bd9c", "#fdf0dc"]
    telhado = ["#e58a86", "#d98b6b", "#8fa6dc", "#a98fd8"]
    for ini, fim in ((22, 58), (112, 146), (205, 243), (296, 330)):
        a = ini
        while a < fim:
            w = r.uniform(.9, 2.0)
            meio = 1 - abs((a - (ini + fim) / 2) / ((fim - ini) / 2))
            h = 3.3 + meio * 2.6 + r.uniform(-.6, 1.3)
            x0, x1, y0, y1 = a * PPG, (a + w) * PPG, y_de(h), y_de(0)
            d.rectangle((x0, y0, x1, y1), fill=paredes[r.integers(len(paredes))])
            d.rectangle((x0 + (x1 - x0) * .72, y0, x1, y1), fill=(90, 110, 190, 46))
            if r.random() < .6:
                d.polygon([(x0 - 5, y0), (x1 + 5, y0), ((x0 + x1) / 2, y0 - .75 * PPG)], fill=telhado[r.integers(len(telhado))])
            jy = y0 + .32 * PPG
            while jy < y1:
                for q in np.arange(x0 + .16 * PPG, x1 - .22 * PPG, .36 * PPG):
                    d.rectangle((q, jy, q + .15 * PPG, jy + .24 * PPG), fill=(120, 170, 225, 255))
                jy += .52 * PPG
            a += w + r.uniform(-.1, .35)
    for m in (76, 262):  # estadio com refletores e bandeirinhas
        Y = y_de
        X = lambda g: (m + g) * PPG
        d.ellipse((X(-6), Y(6.2), X(6), Y(3.6)), fill="#dfe9fb")
        d.rectangle((X(-6), Y(4.9), X(6), Y(0)), fill="#eef4ff")
        for i in range(12):
            d.rectangle((X(-5.7 + i), Y(4.3), X(-5.2 + i), Y(2.6)), fill="#8db8ee")
        d.rectangle((X(-6), Y(5.0), X(6), Y(4.65)), fill="#f6c95e")
        for g in (-5.4, -2.2, 2.2, 5.4):
            d.rectangle((X(g) - 4, Y(8.3), X(g) + 4, Y(5)), fill="#a9b8dc")
            d.rectangle((X(g - .55), Y(8.9), X(g + .55), Y(8.1)), fill="#ffffff")
    cid = np.asarray(im.filter(ImageFilter.GaussianBlur(1.6)), float) / 255
    ver = c("#c4e6f6")
    cor = cid[..., :3] * .78 + ver * .22
    por(cor, cid[..., 3])

    # 4) morros da frente, por cima dos pes da cidade
    morros(2.5, 1.0, c("#6fcb86"), c("#a4e0b0"), 31, 170, .75)
    morros(1.25, .5, c("#57bd6b"), c("#8fd998"), 41, 120, .6)

    # 5) praia e bruma na linha da agua
    por(np.broadcast_to(c("#f6e8c0"), rgb.shape), suave(.36, .28, el) * suave(-.04, .04, el) * np.ones((1, LARG)))
    b = (suave(5.5, 0, el) * .42 * (el > 0))[..., None]
    rgb = rgb * (1 - b) + BRUMA * b
    alfa = np.where(el > 0, alfa, 0)
    # canto de tinta: leve variacao, sem contorno preto
    return rgb, alfa


MAR_FUNDO = 14  # graus de agua com riscos de luz


def pintar_mar():
    im = Image.new("L", (LARG, int(MAR_FUNDO * PPG)), 0)
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(77)
    for _ in range(1500):
        e = .25 + 12 * r.random() ** 1.9
        w, h = (.5 + e * .33) * r.uniform(.5, 1.5), .035 + e * .016
        cx, tom = r.uniform(0, 360), int(r.uniform(90, 210) * (1 - e / 14))
        for j in range(r.integers(1, 4)):  # cada brilho sao 1 a 3 riscos desencontrados
            x, y = (cx + r.normal(0, w * .5)) * PPG, (e + j * h * 3.2) * PPG
            q = w * r.uniform(.4, 1) / 2 * PPG
            d.ellipse((x - q, y - h * PPG, x + q, y + h * PPG), fill=tom)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(PPG * .03)), float) / 255


# ---------------- nuvens ----------------
def fazer_nuvem(semente, larg=1000, alto=520, gomos=26, achatada=1.0):
    r = np.random.default_rng(semente)
    yy, xx = np.mgrid[0:alto, 0:larg].astype(float)
    # borda levemente tremida, como pincel
    def onda(f, a, s):
        q = np.random.default_rng(s).uniform(0, 6.28, 4)
        return a * (np.sin(xx * f + q[0] + 2 * np.sin(yy * f * .7 + q[1])) + .6 * np.sin(yy * f * 1.7 + q[2] + np.sin(xx * f * 1.3 + q[3])))
    px, py = xx + onda(.045, 2.6, semente + 1), yy + onda(.05, 2.6, semente + 2)
    base = alto * .80
    picos = [(r.uniform(.3, .7), 1.0)] + [(r.uniform(.12, .88), r.uniform(.45, .8)) for _ in range(3)]
    def perfil(u):
        borda = np.clip(np.sin(np.pi * np.clip(u, 0, 1)), 0, 1) ** .6
        return borda * max(a * np.exp(-((u - m) / .17) ** 2) for m, a in picos)
    bolas = []
    for i in range(gomos):  # corpo
        u = .09 + .82 * (i + r.uniform(-.3, .3)) / (gomos - 1)
        h = perfil(u) * alto * .56 * achatada
        for k in range(1 + int(h / 62)):
            rad = r.uniform(38, 64) * (.62 + .5 * np.sin(np.pi * np.clip(u, 0, 1)))
            cy = base - rad * .55 - (h - rad * .4) * (k + r.uniform(0, .5)) / (1 + int(h / 62)) if h > rad else base - rad * .55
            bolas.append((larg * u + r.uniform(-14, 14), cy, rad, r.uniform(-20, 20) + (cy - base) * -.12))
    prof = np.full((alto, larg), -1e9)
    luz = np.zeros((alto, larg))
    cob = np.zeros((alto, larg))
    L = np.array([-.42, -.80, .43])
    L /= np.linalg.norm(L)
    for cx, cy, rad, z in bolas:
        dx, dy = (px - cx) / rad, (py - cy) / rad
        d2 = dx * dx + dy * dy
        nz = np.sqrt(np.clip(1 - d2, 0, 1))
        pr = np.where(d2 < 1, z + nz * rad, -1e9)
        m = pr > prof
        prof = np.where(m, pr, prof)
        luz = np.where(m, dx * L[0] + dy * L[1] + nz * L[2], luz)
        cob = np.maximum(cob, np.clip((1 - np.sqrt(d2)) * rad / 1.6, 0, 1))
    # base reta e macia
    cob *= suave(base + 16 + onda(.03, 4, semente + 5), base - 6, yy)
    img = Image.fromarray((np.clip(luz * .5 + .5, 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(3.2))
    luz = np.asarray(img, float) / 255 * 2 - 1
    baixo = suave(base - alto * .30, base + 6, yy)
    t = luz - baixo * .62
    a, b = suave(-.28, -.02, t)[..., None], suave(.06, .34, t)[..., None]
    cor = NUVEM_SOMBRA * (1 - a) + NUVEM_MEIO * a
    cor = cor * (1 - b) + NUVEM_LUZ * b
    return cor, cob


# (azimute, elevacao do meio, largura em graus, semente, achatada, transparencia, espelhar)
NUVENS = [
    # paredao de nuvens fofas subindo atras das montanhas
    (12, 15, 44, 101, 1, 1, 0), (58, 13, 36, 102, 1, 1, 1), (103, 17, 46, 103, 1, 1, 0), (150, 14, 40, 104, 1, 1, 0),
    (200, 15, 42, 105, 1, 1, 1), (240, 18, 48, 106, 1, 1, 0), (291, 14, 38, 107, 1, 1, 1), (334, 17, 44, 108, 1, 1, 0),
    # soltas no meio do ceu
    (36, 31, 26, 201, .7, 1, 0), (80, 36, 20, 202, .6, 1, 1), (128, 33, 30, 203, .8, 1, 0), (176, 37, 24, 204, .7, 1, 1),
    (218, 40, 18, 205, .6, 1, 0), (264, 34, 28, 206, .75, 1, 0), (312, 39, 22, 207, .65, 1, 1), (350, 42, 26, 208, .8, 1, 0),
    # poucas perto do topo, para o voo da bola
    (60, 58, 22, 301, .6, .95, 0), (185, 61, 26, 302, .65, .95, 1), (290, 57, 20, 303, .55, .95, 0),
]


def direcao(az, el):
    a, e = np.radians(az), np.radians(el)
    return np.array([np.sin(a) * np.cos(e), np.sin(e), -np.cos(a) * np.cos(e)])


def amostra(img, x, y):
    """Bilinear; fora da imagem repete a borda."""
    h, w = img.shape[:2]
    x, y = np.clip(x, 0, w - 1.001), np.clip(y, 0, h - 1.001)
    i, j = x.astype(int), y.astype(int)
    fx, fy = x - i, y - j
    if img.ndim == 3:
        fx, fy = fx[..., None], fy[..., None]
    return (img[j, i] * (1 - fx) + img[j, i + 1] * fx) * (1 - fy) + (img[j + 1, i] * (1 - fx) + img[j + 1, i + 1] * fx) * fy


def face(nome, faixa, sprites):
    n = FACE * SS
    # encosta exatamente na borda (sem costura entre as faces)
    s = np.linspace(-1, 1, n)
    u, v = np.meshgrid(s, -s)  # u direita, v cima
    um = np.ones_like(u)
    D = {"Ft": (u, v, -um), "Lf": (um, v, u), "Bk": (-u, v, um), "Rt": (-um, v, -u),
         "Up": (v, um, -u), "Dn": (u, -um, -v)}[nome]
    D = np.stack(D, -1)
    D /= np.linalg.norm(D, axis=-1, keepdims=True)
    el = np.degrees(np.arcsin(np.clip(D[..., 1], -1, 1)))
    az = np.degrees(np.arctan2(D[..., 0], -D[..., 2])) % 360
    cor = rampa(CEU, el)
    mar = rampa(MAR, el)
    if nome not in ("Up", "Dn"):  # brilhos pintados na agua, so perto do horizonte
        agua = (el < -.05) & (el > -MAR_FUNDO + .1)
        k = np.zeros(el.shape)
        k[agua] = amostra(faixa[2], az[agua] * PPG - .5, -el[agua] * PPG - .5)
        mar = mar + k[..., None] * np.array([.30, .22, .13])
    cor = np.ascontiguousarray(np.where((el >= 0)[..., None], cor, np.clip(mar, 0, 1)))
    for (naz, nel, larg, _, _, op, esp), (ncor, ncob) in zip(NUVENS, sprites):
        f = direcao(naz, nel)
        dirt = np.array([np.cos(np.radians(naz)), 0, np.sin(np.radians(naz))])
        cima = np.cross(dirt, f)
        k = D @ f
        frente = k > .3
        if not frente.any():
            continue
        esc = ncob.shape[1] / (2 * np.tan(np.radians(larg / 2)))
        d = D[frente]
        x, y = (d @ dirt) / k[frente], (d @ cima) / k[frente]
        sx, sy = x * esc * (-1 if esp else 1) + ncob.shape[1] / 2, ncob.shape[0] * .55 - y * esc
        dentro = (sx > 1) & (sx < ncob.shape[1] - 2) & (sy > 1) & (sy < ncob.shape[0] - 2)
        if not dentro.any():
            continue
        onde = np.flatnonzero(frente.ravel())[dentro]  # so os pixels desta nuvem
        sx, sy, e = sx[dentro], sy[dentro], el.ravel()[onde]
        a = (amostra(ncob, sx, sy) * op)[:, None]
        # perto do horizonte a nuvem se mistura com o ar
        ar = (suave(20, 2, e) * .55)[:, None]
        co = amostra(ncor, sx, sy) * (1 - ar) + rampa(CEU, e) * ar
        plano = cor.reshape(-1, 3)
        plano[onde] = plano[onde] * (1 - a) + co * a
    if nome not in ("Up", "Dn"):
        rgb, alfa = faixa[:2]
        dentro = (el > EL_BASE + .1) & (el < EL_TOPO - .1)
        x, y = az[dentro] * PPG - .5, y_de(el[dentro]) - .5
        a = amostra(alfa, x, y)[..., None]
        cor[dentro] = cor[dentro] * (1 - a) + amostra(rgb, x, y) * a
    im = Image.fromarray((np.clip(cor, 0, 1) * 255 + .5).astype("uint8"))
    return im.resize((FACE, FACE), Image.LANCZOS)


if __name__ == "__main__":
    import os
    os.makedirs(SAIDA, exist_ok=True)
    nomes = ("Ft", "Lf", "Bk", "Rt", "Up", "Dn")
    with ThreadPoolExecutor(4) as fila:  # 4 por vez: rapido sem lotar a memoria
        horizonte = fila.submit(pintar_horizonte)
        sprites = [(a.astype("f4"), b.astype("f4")) for a, b in fila.map(lambda n: fazer_nuvem(n[3], achatada=n[4]), NUVENS)]
        faixa = tuple(a.astype("f4") for a in (*horizonte.result(), pintar_mar()))
        faces = dict(zip(nomes, fila.map(lambda n: face(n, faixa, sprites), nomes)))
    for nome, im in faces.items():
        im.save(f"{SAIDA}/{nome}.png")
    tira = Image.new("RGB", (4 * 512, 512))
    for i, nome in enumerate(("Ft", "Lf", "Bk", "Rt")):
        tira.paste(faces[nome].resize((512, 512), Image.LANCZOS), (i * 512, 0))
    tira.save(f"{SAIDA}/previa.jpg", quality=90)
