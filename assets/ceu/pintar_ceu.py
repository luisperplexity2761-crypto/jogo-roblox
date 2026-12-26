"""Pinta o ceu de um mundo (quadro pintado, 2D) e recorta nas 6 faces do Sky do Roblox.

Uso: python pintar_ceu.py <mundo> [rascunho] [saida=pasta]
  mundo = campinho, praia, neve, vulcao, galaxia ou reino (cores e desenhos de cada um em temas.py)
  rascunho = pequeno e rapido, para olhar
Arte original, feita por codigo. Direcoes medidas no Studio com um cubo de letras:
  Ft = -Z (gol)   Lf = +X   Bk = +Z   Rt = -X   (sem espelhar)
  Up: direita = -Z, topo = +X, esquerda = +Z, base = -X
  Dn: direita = -Z, topo = -X, esquerda = +Z, base = +X
Azimute: 0 = -Z, 90 = +X, 180 = +Z, 270 = -X.
"""
import os
import sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RASCUNHO = "rascunho" in sys.argv
FACE = 512 if RASCUNHO else 1024
SS = 1 if RASCUNHO else 2  # pinta em dobro e reduz

# ---------------- cores (ajuste aqui) ----------------
def c(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255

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
EL_TOPO, EL_BASE = 32, -3
ALT = int((EL_TOPO - EL_BASE) * PPG)


def y_de(el):
    return (EL_TOPO - el) * PPG


class Faixa:
    """Tela em volta do horizonte (azimute x elevacao) e os pinceis que os temas usam."""

    def __init__(self):
        self.rgb = np.zeros((ALT, LARG, 3), "f4")
        self.alfa = np.zeros((ALT, LARG), "f4")
        self.el = (EL_TOPO - (np.arange(ALT) + 0.5)[:, None] / PPG).astype("f4")
        self.az = (np.arange(LARG) / PPG).astype("f4")

    def por(self, cor, a):
        a = np.broadcast_to(a, self.alfa.shape)
        self.rgb = self.rgb * (1 - a[..., None]) + cor * a[..., None]
        self.alfa = self.alfa + a * (1 - self.alfa)

    def em(self, col, cor, m):
        """Pinta so algumas colunas."""
        a = self.alfa[:, col]
        self.rgb[:, col] = self.rgb[:, col] * (1 - m[..., None]) + cor * m[..., None]
        self.alfa[:, col] = a + m * (1 - a)

    def colunas(self, paz, meia):
        dx = (self.az - paz + 180) % 360 - 180
        col = np.where(np.abs(dx) < meia)[0]
        return col, dx[col]

    # montanhas: um lado claro e um escuro, neve no topo se tiver
    def serra(self, picos, luz, sombra, base, dentes, semente, neve=None, curva=1.0, linha=.70):
        el = self.el
        d = ruido1(LARG, [(180, .55), (420, .3), (900, .15)], semente) * dentes
        for paz, alto, meia in picos:
            col, dx = self.colunas(paz, meia)
            u = 1 - np.abs(dx) / meia
            h = alto * u ** curva + d[col] * np.clip(u, 0, 1) ** .35
            m = suave(0, 1.6 / PPG, h[None, :] - el)
            # a crista desce em ziguezague e separa luz de sombra
            crista = (np.sin((alto - el) * 2.1 + paz) * .55 + np.sin((alto - el) * 4.7) * .22) * np.clip((alto - el) / 4, 0, 1)
            lado = suave(-.12, .12, dx[None, :] - crista)[..., None]
            cor = c(luz) * (1 - lado) + c(sombra) * lado
            if neve:
                borda = alto * linha + np.sin(dx * 3.4 + paz)[None, :] * .55 + np.sin(dx * 8.1)[None, :] * .28
                n = suave(-.06, .06, el - borda)[..., None]
                cor = cor * (1 - n) + (c(neve[0]) * (1 - lado) + c(neve[1]) * lado) * n
            f = suave(alto * .62, 0, el)[..., None] * .8
            self.em(col, cor * (1 - f) + c(base) * f, m)

    # morro de pedra liso e arredondado, com mata no pe (tipo Pao de Acucar)
    def pedra(self, paz, alto, meia, luz, sombra, mata, base, cheio=2.4, torto=0.0):
        el = self.el
        col, dx = self.colunas(paz, meia)
        u = dx / meia
        u = u - torto * (1 - u * u)
        tremor = ruido1(LARG, [(160, .6), (420, .4)], int(paz))[col]
        h = alto * np.clip(1 - np.abs(u) ** cheio, 0, 1) ** .62 + tremor * .12
        m = suave(0, 1.6 / PPG, h[None, :] - el)
        veio = np.sin(dx * 7 + paz)[None, :] * .10 + np.sin(dx * 2.6 + el * .5) * .14
        lado = suave(-.25, .55, u[None, :] + veio)[..., None]
        cor = c(luz) * (1 - lado) + c(sombra) * lado
        borda = alto * .30 + .55 * np.sin(dx * 1.1 + paz)[None, :] + .38 * np.abs(np.sin(dx * 3.1 + paz))[None, :] + .16 * np.abs(np.sin(dx * 7.3))[None, :]
        g = suave(.08, -.08, el - borda)[..., None]
        cor = cor * (1 - g) + c(mata) * (1 - .14 * lado) * g
        f = suave(alto * .4, 0, el)[..., None] * .6
        self.em(col, cor * (1 - f) + c(base) * f, m)

    # morros redondos com copas de arvore; pinheiro = copas em triangulo
    def morros(self, alto, varia, topo, base, semente, arvores, tam, pinheiro=False, copa=None, brilho="#f2ffd0"):
        el = self.el
        topo, base = c(topo), c(base)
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
                hy = h[int(ax * PPG) % LARG] + (0 if pinheiro else s * .45)
                if pinheiro:
                    for j in range(3):
                        y0, w = hy + s * (.15 + j * .62), s * (.62 - j * .16)
                        X, Y = ax * PPG, y_de(y0)
                        d.polygon([(X - w * PPG, Y), (X + w * PPG, Y), (X, Y - s * 1.0 * PPG)], fill=255)
                        dc.polygon([(X - w * PPG, Y), (X - w * .1 * PPG, Y), (X, Y - s * 1.0 * PPG)], fill=255)
                    continue
                for ox, oy, q in ((0, .25, 1), (-.55, -.1, .75), (.55, -.1, .78)):
                    px, py, pr = (ax + ox * s) * PPG, y_de(hy + oy * s), q * s * .62 * PPG
                    d.ellipse((px - pr, py - pr, px + pr, py + pr), fill=255)
                    dc.ellipse((px - pr * .9, py - pr * .95, px + pr * .35, py + pr * .3), fill=255)
        cop = np.asarray(im, "f4") / 255
        luz = np.asarray(clar.filter(ImageFilter.GaussianBlur(tam * PPG * .16)), "f4") / 255
        t = np.clip(el / np.maximum(h[None, :], 0.1), 0, 1)[..., None]
        cor = base * (1 - t) + topo * t
        # manchas de campo, como pinceladas
        faixa = np.sin(el * 5.5 + ruido1(LARG, [(30, 3.0)], semente + 9)[None, :]) * .5 + .5
        cor = cor * (1 + .035 * (suave(.55, .7, faixa) - .5))[..., None]
        self.por(cor, suave(0, 1.6 / PPG, h[None, :] - el))
        v = c(copa) if copa else topo
        esc, cl = v * .86, v * .55 + c(brilho) * .45
        self.por(esc * (1 - luz[..., None]) + cl * luz[..., None], cop)

    # desenho livre: funcao(d, X, Y) recebe conversores de grau para pixel
    def desenho(self, funcao, ar=None, quanto=.22, macio=1.6):
        im = Image.new("RGBA", (LARG, ALT), (0, 0, 0, 0))
        funcao(ImageDraw.Draw(im), lambda a: a * PPG, y_de)
        # sem isto a borda macia puxa preto
        q = np.asarray(im, "f4") / 255
        f = lambda z: np.asarray(Image.fromarray((z * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(macio * LARG / 12288)), "f4") / 255
        al = f(q[..., 3])
        cor = f(q[..., :3] * q[..., 3:]) / np.maximum(al, .004)[..., None]
        cor = np.clip(cor, 0, 1)
        if ar:
            cor = cor * (1 - quanto) + c(ar) * quanto
        self.por(cor, al)

    def areia(self, cor, alto=.32):
        self.por(np.broadcast_to(c(cor), self.rgb.shape), suave(alto + .04, alto - .04, self.el) * suave(-.04, .04, self.el))

    def bruma(self, cor, ate=5.5, quanto=.42):
        b = (suave(ate, 0, self.el) * quanto)[..., None]
        self.rgb = self.rgb * (1 - b) + c(cor) * b

    def fechar(self, corta=True):
        if corta:  # nada abaixo da linha do horizonte
            self.alfa = np.where(self.el > 0, self.alfa, 0)
        return self.rgb.astype("f4"), self.alfa.astype("f4")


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
    return np.asarray(im.filter(ImageFilter.GaussianBlur(PPG * .03)), "f4") / 255


# ---------------- nuvens ----------------
def fazer_nuvem(semente, achatada=1.0, cores=("#ffffff", "#e3ecfd", "#adbcec"), luz_baixo=False, larg=1000, alto=520, gomos=26):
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
    L = np.array([-.25, .80, .43] if luz_baixo else [-.42, -.80, .43])
    L /= np.linalg.norm(L)
    for cx, cy, rad, z in bolas:  # so o quadrado em volta de cada bola
        q = np.s_[max(0, int(cy - rad - 9)):max(0, int(cy + rad + 10)), max(0, int(cx - rad - 9)):max(0, int(cx + rad + 10))]
        dx, dy = (px[q] - cx) / rad, (py[q] - cy) / rad
        d2 = dx * dx + dy * dy
        nz = np.sqrt(np.clip(1 - d2, 0, 1))
        pr = np.where(d2 < 1, z + nz * rad, -1e9)
        m = pr > prof[q]
        prof[q] = np.where(m, pr, prof[q])
        luz[q] = np.where(m, dx * L[0] + dy * L[1] + nz * L[2], luz[q])
        cob[q] = np.maximum(cob[q], np.clip((1 - np.sqrt(d2)) * rad / 1.6, 0, 1))
    # base reta e macia
    cob *= suave(base + 16 + onda(.03, 4, semente + 5), base - 6, yy)
    img = Image.fromarray((np.clip(luz * .5 + .5, 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(3.2))
    luz = np.asarray(img, float) / 255 * 2 - 1
    baixo = suave(base - alto * .06, base - alto * .34, yy) if luz_baixo else suave(base - alto * .30, base + 6, yy)
    t = luz - baixo * .62
    a, b = suave(-.28, -.02, t)[..., None], suave(.06, .34, t)[..., None]
    clara, meio, sombra = (c(q) for q in cores)
    cor = sombra * (1 - a) + meio * a
    cor = cor * (1 - b) + clara * b
    return cor.astype("f4"), cob.astype("f4")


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


def ruido3(p, semente, oitavas=5):
    """Ruido 3D em cima da esfera (sem costura entre as faces), valores 0..1."""
    tab = np.random.default_rng(semente).random((32, 32, 32)).astype("f4")
    soma, peso, tot = 0, 1.0, 0
    for o in range(oitavas):
        q = p * 2 ** o + 50 + o * 7.3
        i = np.floor(q).astype(int)
        f = q - i
        f = f * f * (3 - 2 * f)
        v = 0
        for a in (0, 1):
            for b in (0, 1):
                for g in (0, 1):
                    w = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if g else 1 - f[..., 2])
                    v = v + w * tab[(i[..., 0] + a) % 32, (i[..., 1] + b) % 32, (i[..., 2] + g) % 32]
        soma, tot, peso = soma + v * peso, tot + peso, peso * .5
    return soma / tot


def direcoes(nome, n):
    # encosta exatamente na borda (sem costura entre as faces)
    s = np.linspace(-1, 1, n, dtype="f4")
    u, v = np.meshgrid(s, -s)  # u direita, v cima
    um = np.ones_like(u)
    D = {"Ft": (u, v, -um), "Lf": (um, v, u), "Bk": (-u, v, um), "Rt": (-um, v, -u),
         "Up": (v, um, -u), "Dn": (-v, -um, -u)}[nome]
    D = np.stack(D, -1)
    return D / np.linalg.norm(D, axis=-1, keepdims=True)


def devagar(nome, n, funcao):
    """Calcula funcao(D) em tamanho menor e amplia: para manchas macias e caras de calcular."""
    m = 385
    p = funcao(direcoes(nome, m))
    g = np.linspace(0, m - 1, n)
    x, y = np.meshgrid(g, g)
    return amostra(p, x, y)


def colar(cor, D, el, sp, ceu):
    """Cola um desenho (nuvem, planeta) no ceu, sem deformar."""
    ncor, ncob = sp["img"]
    f = direcao(sp["az"], sp["el"])
    dirt = np.array([np.cos(np.radians(sp["az"])), 0, np.sin(np.radians(sp["az"]))])
    cima = np.cross(dirt, f)
    k = D @ f
    frente = k > .3
    if not frente.any():
        return
    H, W = ncob.shape
    esc = W / (2 * np.tan(np.radians(sp["larg"] / 2)))
    d = D[frente]
    x, y = (d @ dirt) / k[frente], (d @ cima) / k[frente]
    sx, sy = x * esc * (-1 if sp.get("esp") else 1) + W / 2, H * sp.get("meio", .55) - y * esc
    dentro = (sx > 1) & (sx < W - 2) & (sy > 1) & (sy < H - 2)
    if not dentro.any():
        return
    onde = np.flatnonzero(frente.ravel())[dentro]  # so os pixels deste desenho
    sx, sy, e = sx[dentro], sy[dentro], el.ravel()[onde]
    a = (amostra(ncob, sx, sy) * sp.get("op", 1))[:, None]
    # perto do horizonte a nuvem se mistura com o ar
    ar = (suave(20, 2, e) * sp.get("ar", .55))[:, None]
    co = amostra(ncor, sx, sy) * (1 - ar) + rampa(ceu, e) * ar
    plano = cor.reshape(-1, 3)
    plano[onde] = plano[onde] * (1 - a) + co * a


def pontos(cor, nome, estrelas):
    """Estrelas: (direcao, raio em graus, brilho, cor, com_raios)."""
    n = cor.shape[0]
    eixos = {"Ft": ((1, 0, 0), (0, 1, 0), (0, 0, -1)), "Lf": ((0, 0, 1), (0, 1, 0), (1, 0, 0)), "Bk": ((-1, 0, 0), (0, 1, 0), (0, 0, 1)),
             "Rt": ((0, 0, -1), (0, 1, 0), (-1, 0, 0)), "Up": ((0, 0, -1), (1, 0, 0), (0, 1, 0)), "Dn": ((0, 0, -1), (-1, 0, 0), (0, -1, 0))}[nome]
    U, V, F = (np.array(e, float) for e in eixos)
    im = Image.new("RGB", (n, n))
    d = ImageDraw.Draw(im)
    for dire, raio, brilho, tom, raios in estrelas:
        k = dire @ F
        if k < .5:
            continue
        x, y = ((dire @ U) / k + 1) / 2 * n, (1 - (dire @ V) / k) / 2 * n
        r = raio * n / 114 / k
        if not (-9 * r < x < n + 9 * r and -9 * r < y < n + 9 * r):
            continue
        q = tuple(int(v * 255 * brilho) for v in c(tom))
        if raios:
            for w, h in ((r * 7, r * .55), (r * .55, r * 7)):
                d.polygon([(x - w, y), (x, y - h), (x + w, y), (x, y + h)], fill=q)
        d.ellipse((x - r, y - r, x + r, y + r), fill=q)
    b = np.asarray(im.filter(ImageFilter.GaussianBlur(n / 2048 * .9)), "f4") / 255
    np.copyto(cor, 1 - (1 - cor) * (1 - b))


def face(nome, tema, faixa, mar, sprites):
    n = FACE * SS
    D = direcoes(nome, n)
    el = np.degrees(np.arcsin(np.clip(D[..., 1], -1, 1)))
    az = np.degrees(np.arctan2(D[..., 0], -D[..., 2])) % 360
    lado = nome not in ("Up", "Dn")
    cor = rampa(tema.CEU, el).astype("f4")
    baixo = rampa(tema.BAIXO, el).astype("f4")
    if lado and mar is not None:  # brilhos pintados na agua, so perto do horizonte
        agua = (el < -.05) & (el > -MAR_FUNDO + .1)
        k = np.zeros(el.shape, "f4")
        k[agua] = amostra(mar, az[agua] * PPG - .5, -el[agua] * PPG - .5)
        baixo = baixo + k[..., None] * np.array(tema.BRILHO_MAR, "f4")
    cor = np.ascontiguousarray(np.where((el >= 0)[..., None], cor, np.clip(baixo, 0, 1)))
    cor = np.ascontiguousarray(tema.atras(cor, nome, D, el, az)).astype("f4")
    for sp in sprites:
        if not sp.get("frente"):
            colar(cor, D, el, sp, tema.CEU)
    if lado and faixa is not None:
        rgb, alfa = faixa
        dentro = (el > EL_BASE + .1) & (el < EL_TOPO - .1)
        x, y = az[dentro] * PPG - .5, y_de(el[dentro]) - .5
        a = amostra(alfa, x, y)[..., None]
        cor[dentro] = cor[dentro] * (1 - a) + amostra(rgb, x, y) * a
    for sp in sprites:
        if sp.get("frente"):
            colar(cor, D, el, sp, tema.CEU)
    im = Image.fromarray((np.clip(cor, 0, 1) * 255 + .5).astype("uint8"))
    return im.resize((FACE, FACE), Image.LANCZOS)


def pintar(tema, saida):
    os.makedirs(saida, exist_ok=True)
    nomes = ("Ft", "Lf", "Bk", "Rt", "Up", "Dn")
    with ThreadPoolExecutor(4 if RASCUNHO else 2) as fila:  # poucas por vez, para nao lotar a memoria
        horizonte = fila.submit(tema.horizonte)
        sprites = list(fila.map(lambda f: f(), tema.sprites()))
        mar = pintar_mar() if tema.BRILHO_MAR else None
        faixa = horizonte.result()
        faces = dict(zip(nomes, fila.map(lambda n: face(n, tema, faixa, mar, sprites), nomes)))
    for nome, im in faces.items():
        im.save(f"{saida}/{nome}.png")
    tira = Image.new("RGB", (4 * 512, 512))
    for i, nome in enumerate(("Ft", "Lf", "Bk", "Rt")):
        tira.paste(faces[nome].resize((512, 512), Image.LANCZOS), (i * 512, 0))
    tira.save(f"{saida}/previa.jpg", quality=90)


if __name__ == "__main__":
    import temas
    mundo = sys.argv[1]
    pasta = next((a[6:] for a in sys.argv if a.startswith("saida=")), mundo)
    pintar(temas.TEMAS[mundo], pasta)
