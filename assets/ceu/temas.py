"""Um tema por mundo: cores, nuvens e desenhos do fundo. E aqui que se ajusta o visual.

CEU e BAIXO = cores por elevacao em graus (0 = horizonte, 90 = topo, -90 = chao).
Azimute: 0 = lado do gol (-Z), 90 = +X, 180 = +Z, 270 = -X.
"""
from functools import lru_cache
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import pintar_ceu as P
from pintar_ceu import c, suave, ruido1

# (azimute, elevacao, largura em graus, semente, achatada, opacidade, espelhar)
PAREDAO = [(12, 15, 44, 101, 1, 1, 0), (58, 13, 36, 102, 1, 1, 1), (103, 17, 46, 103, 1, 1, 0), (150, 14, 40, 104, 1, 1, 0),
           (200, 15, 42, 105, 1, 1, 1), (240, 18, 48, 106, 1, 1, 0), (291, 14, 38, 107, 1, 1, 1), (334, 17, 44, 108, 1, 1, 0)]
SOLTAS = [(36, 31, 26, 201, .7, 1, 0), (80, 36, 20, 202, .6, 1, 1), (128, 33, 30, 203, .8, 1, 0), (176, 37, 24, 204, .7, 1, 1),
          (218, 40, 18, 205, .6, 1, 0), (264, 34, 28, 206, .75, 1, 0), (312, 39, 22, 207, .65, 1, 1), (350, 42, 26, 208, .8, 1, 0)]
TOPO = [(60, 58, 22, 301, .6, .95, 0), (185, 61, 26, 302, .65, .95, 1), (290, 57, 20, 303, .55, .95, 0)]


molde = lru_cache(None)(P.fazer_nuvem)  # nuvens repetidas usam o mesmo desenho


def nuvens(lista, cores, luz_baixo=False, **extra):
    def uma(n):
        az, el, larg, sem, ach, op, esp = n
        return lambda: dict(az=az, el=el, larg=larg, op=op, esp=esp, img=molde(sem, ach, cores, luz_baixo), **extra)
    return [uma(n) for n in lista]


class Tema:
    BRILHO_MAR = None

    def atras(self, cor, nome, D, el, az):
        return cor

    def horizonte(self):
        return None

    def sprites(self):
        return []


# 1) ================= CAMPINHO =================
class Campinho(Tema):
    CEU = [(0, "#d9f2fb"), (4, "#bfe8fb"), (12, "#86cff7"), (28, "#44a6f0"), (55, "#1f7fe0"), (90, "#1767c9")]
    BAIXO = [(-90, "#2a93cf"), (-25, "#35a5da"), (-8, "#58c0e6"), (-2, "#8cd8ef"), (0, "#c4eef8")]
    BRILHO_MAR = (.30, .22, .13)

    def sprites(self):
        return nuvens(PAREDAO + SOLTAS + TOPO, ("#ffffff", "#e3ecfd", "#adbcec"))

    def horizonte(self):
        f = P.Faixa()
        longe = [(18, 13.5, 21), (352, 9.5, 17), (47, 9.8, 18), (96, 11.5, 20), (118, 15.5, 24), (142, 10, 17), (196, 10.5, 19),
                 (222, 16.5, 25), (248, 11, 19), (286, 12, 21), (308, 15, 23), (331, 10.5, 16), (72, 7, 14), (168, 7.5, 15), (268, 8, 14)]
        f.serra(sorted(longe, key=lambda p: -p[1]), "#a9c6f2", "#8aabe4", "#c6e4f8", .5, 3, neve=("#ffffff", "#c9d8f7"))
        f.serra([(5, 6.8, 15), (33, 7.4, 17), (62, 6.6, 15), (84, 8, 16), (107, 7, 15), (133, 7.8, 17), (156, 6.2, 14), (182, 7.6, 17),
                 (207, 7.2, 15), (236, 8.2, 18), (259, 6.6, 15), (278, 7.4, 16), (300, 7.2, 16), (322, 8, 17), (345, 6.4, 14)],
                "#8fbfe6", "#74a8d8", "#b4dcee", .35, 5)
        f.morros(3.9, 1.5, "#86cfb4", "#b6e4d8", 11, 120, .55)

        def cidade(d, X, Y):
            r = np.random.default_rng(21)
            paredes = ["#f3a9b8", "#a9dfd0", "#c3b1ef", "#f6d59a", "#a5cdf3", "#f3bd9c", "#fdf0dc"]
            telhado = ["#e58a86", "#d98b6b", "#8fa6dc", "#a98fd8"]
            g = X(1)
            for ini, fim in ((22, 58), (112, 146), (205, 243), (296, 330)):
                a = ini
                while a < fim:
                    w = r.uniform(.9, 2.0)
                    meio = 1 - abs((a - (ini + fim) / 2) / ((fim - ini) / 2))
                    h = 3.3 + meio * 2.6 + r.uniform(-.6, 1.3)
                    x0, x1, y0, y1 = X(a), X(a + w), Y(h), Y(0)
                    d.rectangle((x0, y0, x1, y1), fill=paredes[r.integers(len(paredes))])
                    if r.random() < .6:
                        d.polygon([(x0 - 3, y0), (x1 + 3, y0), ((x0 + x1) / 2, y0 - .75 * g)], fill=telhado[r.integers(len(telhado))])
                    jy = y0 + .32 * g
                    while jy < y1:
                        for q in np.arange(x0 + .16 * g, x1 - .22 * g, .36 * g):
                            d.rectangle((q, jy, q + .15 * g, jy + .24 * g), fill="#78aae1")
                        jy += .52 * g
                    a += w + r.uniform(-.1, .35)
            for m in (76, 262):  # estadio com refletores
                d.ellipse((X(m - 6), Y(6.2), X(m + 6), Y(3.6)), fill="#dfe9fb")
                d.rectangle((X(m - 6), Y(4.9), X(m + 6), Y(0)), fill="#eef4ff")
                for i in range(12):
                    d.rectangle((X(m - 5.7 + i), Y(4.3), X(m - 5.2 + i), Y(2.6)), fill="#8db8ee")
                d.rectangle((X(m - 6), Y(5.0), X(m + 6), Y(4.65)), fill="#f6c95e")
                for k in (-5.4, -2.2, 2.2, 5.4):
                    d.rectangle((X(m + k) - 3, Y(8.3), X(m + k) + 3, Y(5)), fill="#a9b8dc")
                    d.rectangle((X(m + k - .55), Y(8.9), X(m + k + .55), Y(8.1)), fill="#ffffff")
        f.desenho(cidade, "#c4e6f6")
        f.morros(2.5, 1.0, "#6fcb86", "#a4e0b0", 31, 170, .75)
        f.morros(1.25, .5, "#57bd6b", "#8fd998", 41, 120, .6)
        f.areia("#f6e8c0")
        f.bruma("#d6f1fb")
        return f.fechar()


# 2) ================= PRAIA =================
class Praia(Tema):
    CEU = [(0, "#f2fdff"), (4, "#d2f5ff"), (11, "#94e2fb"), (24, "#45bdf6"), (46, "#1d8eea"), (90, "#1470d2")]
    BAIXO = [(-90, "#1fb4e6"), (-20, "#2cc3ee"), (-6, "#5ed6f2"), (-1.5, "#a5ecf8"), (0, "#e2fbff")]
    BRILHO_MAR = (.40, .26, .14)

    def sprites(self):
        baixas = [(a, e - 3, w * .85, s + 40, .8, 1, x) for a, e, w, s, _, _, x in PAREDAO[::2]]
        return nuvens(baixas + SOLTAS[::2] + SOLTAS[1::4] + TOPO[:2], ("#ffffff", "#eef2ff", "#b4c6f0"))

    def horizonte(self):
        f = P.Faixa()
        # serra bem longe, quase da cor do ar
        f.serra([(30, 5.5, 26), (75, 6.5, 24), (150, 6, 28), (205, 6.8, 26), (255, 5.4, 24), (318, 6.4, 26)], "#9fdcf0", "#88cbe8", "#d8f4fb", .3, 60)
        # morros de pedra do tipo Pao de Acucar, em grupos, com mar aberto entre eles
        P1 = ("#cdb09c", "#8f86a8", "#5fc480", "#d2f2ea")
        for paz, alto, meia, cheio, torto in ((52, 9.5, 8, 2.2, .1), (28, 11.0, 10, 2.0, -.1), (41, 17.0, 7.5, 3.0, .12),
                                               (118, 10, 10, 2.1, .1), (107, 14.5, 6.5, 2.9, -.12), (131, 7.5, 9, 2.0, 0),
                                               (196, 12, 11, 2.0, .12), (212, 18.5, 8, 3.1, -.1), (226, 9.5, 10, 2.1, 0),
                                               (292, 15.5, 7, 3.0, .1), (305, 10.5, 11, 2.0, -.1), (279, 7.5, 8, 2.1, 0)):
            f.pedra(paz, alto, meia, *P1, cheio=cheio, torto=torto)

        # ilhas com palmeiras, areia e veleiros
        def ilhas(d, X, Y):
            r = np.random.default_rng(5)
            g = X(1)

            def palmeira(x, y, s, tomba):
                pts = [(x + tomba * s * t * t, y + s * t) for t in np.linspace(0, 1, 9)]
                for i in range(8):
                    w = (.11 - .006 * i) * g
                    d.line([(X(pts[i][0]), Y(pts[i][1])), (X(pts[i + 1][0]), Y(pts[i + 1][1]))], fill="#a9744f", width=max(2, int(w * 1.5)))
                tx, ty = pts[-1]
                for ang, tom in ((200, "#2f9d5f"), (165, "#3fb56c"), (125, "#4cc678"), (60, "#4cc678"), (20, "#3fb56c"), (-20, "#2f9d5f"), (95, "#5fd487")):
                    a, comp = np.radians(ang), s * .56
                    cima, baixo = [], []
                    for t in np.linspace(0, 1, 8):
                        px, py = tx + np.cos(a) * comp * t, ty + np.sin(a) * comp * t - .55 * comp * t * t
                        w = .13 * s * np.sin(np.pi * min(t * .9 + .08, 1))
                        cima.append((X(px), Y(py + w * .4)))
                        baixo.append((X(px), Y(py - w)))
                    d.polygon(cima + baixo[::-1], fill=tom)

            for m, larg, alto in ((8, 13, 1.7), (72, 16, 2.2), (92, 8, 1.2), (150, 14, 1.9), (172, 9, 1.3), (246, 17, 2.3), (264, 8, 1.2), (330, 15, 2.0), (350, 7, 1.0)):
                xs = np.linspace(-1, 1, 40)
                d.polygon([(X(m + t * larg / 2), Y(.75 * (1 - abs(t) ** 2.4))) for t in xs] + [(X(m), Y(-.2))], fill="#fbe6b4")
                d.polygon([(X(m + t * larg * .36), Y(.35 + alto * max(0, 1 - abs(t) ** 2.2) ** .7 + .12 * np.sin(t * 17 + m))) for t in xs] + [(X(m + larg * .36), Y(.3)), (X(m - larg * .36), Y(.3))], fill="#5cc27c")
                d.polygon([(X(m - larg * .05 + t * larg * .26), Y(.4 + alto * .72 * max(0, 1 - abs(t) ** 2.2) ** .7 + .1 * np.sin(t * 15))) for t in xs] + [(X(m + larg * .2), Y(.35)), (X(m - larg * .3), Y(.35))], fill="#83d892")
                for _ in range(int(larg / 2.6)):
                    t = r.uniform(-.8, .8)
                    palmeira(m + t * larg / 2, .35 + alto * .55 * (1 - abs(t)), r.uniform(2.4, 4.4), r.uniform(-.35, .35))
            for m, s, tom in ((61, 2.3, "#ff8a7a"), (136, 1.7, "#ffffff"), (160, 2.6, "#ffd36b"), (236, 1.8, "#ffffff"), (318, 2.4, "#7fd8e8"), (20, 1.5, "#ffffff")):
                d.polygon([(X(m + .06 * s), Y(.32 * s)), (X(m + .06 * s), Y(1.5 * s)), (X(m + .62 * s), Y(.36 * s))], fill=tom)
                d.polygon([(X(m - .02 * s), Y(.32 * s)), (X(m - .02 * s), Y(1.25 * s)), (X(m - .42 * s), Y(.36 * s))], fill="#fff6e6")
                d.polygon([(X(m - .55 * s), Y(.26 * s)), (X(m + .7 * s), Y(.26 * s)), (X(m + .45 * s), Y(.02)), (X(m - .4 * s), Y(.02))], fill="#d9775a")
        f.bruma("#e6fbff", 5, .4)
        f.desenho(ilhas, "#e6fbff", .10)

        def gaivotas(d, X, Y):
            for m, e, s in ((66, 12, .9), (69, 13.4, .7), (72, 11.6, .6), (160, 15, .9), (164, 16.2, .65), (256, 13, .9), (260, 14.4, .7), (340, 14, .8), (343, 15.2, .6)):
                for q in (-1, 1):
                    d.line([(X(m + q * s * t), Y(e + s * (.55 * np.sin(np.pi * t ** .8) - .1 * t))) for t in np.linspace(0, 1, 9)], fill="#ffffff", width=max(2, int(X(.10))))
        f.desenho(gaivotas)
        return f.fechar()


# 3) ================= NEVE =================
class Neve(Tema):
    CEU = [(0, "#eaf6ff"), (6, "#d3eafc"), (16, "#a0cdf4"), (32, "#5f9fe2"), (56, "#3569c2"), (90, "#274f9f")]
    BAIXO = [(-90, "#9cc4ec"), (-25, "#b4d5f3"), (-8, "#d3e8fa"), (0, "#eef8ff")]

    def atras(self, cor, nome, D, el, az):
        # aurora: cortinas que nascem numa linha ondulada e somem para cima
        N = 4096
        i = (az / 360 * N).astype(int) % N
        for k, (base, alto, tons, forca) in enumerate(((31, 15, ("#a6ffe0", "#7ee3ff"), .80), (45, 14, ("#9af7ff", "#c3a4ff"), .62))):
            linha = base + ruido1(N, [(5, 6), (11, 2.4), (23, .8)], 400 + k)
            raio = .62 + .38 * ruido1(N, [(90, .6), (220, .4)], 420 + k)
            trecho = suave(-.45, .25, ruido1(N, [(4, .8), (7, .4)], 440 + k))
            t = (el - linha[i]) / alto
            a = suave(-.10, .06, t) * np.exp(-np.maximum(t, 0) * 2.3) * suave(1.7, .9, t) * raio[i] * trecho[i] * forca
            m = suave(0, .8, t)[..., None]
            cor = cor * (1 - a[..., None]) + (c(tons[0]) * (1 - m) + c(tons[1]) * m) * a[..., None]
        return cor

    def sprites(self):
        baixas = [(a + 14, e + 3, w * .95, s + 80, .75, .96, x) for a, e, w, s, _, _, x in PAREDAO]
        return nuvens(baixas + TOPO[1:2], ("#ffffff", "#e4f0ff", "#a9c3ee"))

    def horizonte(self):
        f = P.Faixa()
        longe = [(10, 19, 22), (38, 24, 24), (66, 17, 20), (92, 21, 22), (121, 25, 25), (149, 18, 21), (176, 22, 23), (203, 17, 20),
                 (228, 24, 24), (257, 19, 21), (283, 22, 23), (311, 26, 25), (338, 18, 21)]
        f.serra(sorted(longe, key=lambda p: -p[1]), "#a5c6f0", "#7fa6e0", "#dcedfc", .7, 303, neve=("#ffffff", "#cfe0fa"), linha=.50)
        f.serra([(a + 13, h * .52, w * .85) for a, h, w in longe], "#bcd6f5", "#96b9ea", "#e6f3fe", .5, 305, neve=("#ffffff", "#d8e6fb"), linha=.45)
        f.morros(5.2, 1.6, "#d3e6fa", "#eaf5fe", 311, 230, 1.15, pinheiro=True, copa="#6fa6bd", brilho="#e8f8ff")
        f.morros(3.0, 1.1, "#e8f3fe", "#f5fbff", 331, 200, 1.5, pinheiro=True, copa="#4c8fa6", brilho="#ddf4ff")

        def cabanas(d, X, Y):
            for m in (24, 82, 134, 190, 243, 297, 350):
                d.rectangle((X(m - 1), Y(4.3), X(m + 1), Y(2.6)), fill="#b98468")
                d.rectangle((X(m - .3), Y(3.8), X(m + .3), Y(3.2)), fill="#ffe08a")
                d.polygon([(X(m - 1.5), Y(4.2)), (X(m + 1.5), Y(4.2)), (X(m), Y(5.6))], fill="#ffffff")
                d.rectangle((X(m + .55), Y(5.7), X(m + .85), Y(4.8)), fill="#a3745c")
        f.desenho(cabanas, "#e6f3fe", .15)
        f.morros(1.7, .6, "#f3f9ff", "#ffffff", 341, 60, 1.1, pinheiro=True, copa="#3f7f98", brilho="#ddf4ff")
        f.bruma("#eef8ff", 6, .5)
        return f.fechar()


# 4) ================= VULCAO =================
VULCOES = [(24, 23, 27), (100, 26, 30), (168, 20, 25), (232, 27, 31), (306, 23, 27)]


class Vulcao(Tema):
    CEU = [(0, "#ffb65a"), (5, "#ff9048"), (13, "#ee5f3f"), (26, "#b83a4a"), (45, "#6f2549"), (68, "#3d183d"), (90, "#2a1232")]
    BAIXO = [(-90, "#4a1624"), (-30, "#6b1f26"), (-10, "#a8341f"), (-3, "#e8641f"), (0, "#ffb347")]
    BRILHO_MAR = (.55, .42, .12)

    def atras(self, cor, nome, D, el, az):
        # clarao em cima de cada cratera
        for a, h, _ in VULCOES:
            ang = np.degrees(np.arccos(np.clip(D @ P.direcao(a, h).astype("f4"), -1, 1)))
            g = (np.exp(-(ang / 9) ** 2) * .75)[..., None]
            cor = 1 - (1 - cor) * (1 - g * c("#ff8a2c"))
        return cor

    def sprites(self):
        # coluna de fumaca saindo de cada cratera: laranja embaixo, roxa em cima
        fumo = []
        tons = [("#7c3a55", "#663050", "#4d2648"), ("#863d55", "#6b3150", "#4f2648"), ("#984656", "#74344f", "#532747"),
                ("#b05455", "#80384e", "#572846"), ("#cd6851", "#8f3e4c", "#5c2945"), ("#ea8250", "#a5474a", "#642b44"), ("#ff9e55", "#c05a48", "#743043")]
        for i, (a, h, _) in enumerate(VULCOES):
            for j, (dx, up, larg) in enumerate(((17, 27, 46), (12, 20, 36), (8, 14.5, 28), (5, 10, 21), (2.6, 6.4, 15.5), (1, 3.6, 11), (.2, 1.6, 7.5))):
                fumo += nuvens([(a + dx, h + up, larg, 700 + (i * 3 + j) % 9, 1.45, 1, (i + j) % 2)], tons[j], True, ar=.1)
        teto = [(a + 20, e + 12, w * 1.15, s + 300, .6, .92, x) for a, e, w, s, _, _, x in SOLTAS]
        return nuvens(teto, ("#9c4450", "#74304c", "#4f2446"), True, ar=.2) + fumo

    def horizonte(self):
        f = P.Faixa()
        f.serra([(0, 11, 18), (45, 13, 20), (68, 10, 17), (128, 13, 20), (148, 10, 17), (196, 12, 19), (262, 11, 18), (282, 13, 19), (336, 12, 19)],
                "#a34048", "#7c3047", "#ff9a50", .9, 403)
        el = f.el
        for a, h, meia in VULCOES:  # cone aberto em cima, com rios de lava
            col, dx = f.colunas(a, meia)
            u = 1 - np.abs(dx) / meia
            tre = ruido1(P.LARG, [(180, .6), (420, .4)], int(a) + 7)[col]
            alt = np.minimum(h * 1.13 * u ** 1.55, h + tre * .35) + tre * .3 * u
            m = suave(0, 1.6 / P.PPG, alt[None, :] - el)
            crista = np.sin((h - el) * 1.5 + a) * .7 * np.clip((h - el) / 5, 0, 1) + np.sin((h - el) * 4) * .2
            lado = suave(-.2, .2, dx[None, :] - crista)[..., None]
            cor = c("#74344a") * (1 - lado) + c("#4a2340") * lado
            pe = suave(h * .5, 0, el)[..., None] * .75
            cor = cor * (1 - pe) + c("#f07a3c") * pe
            for off, abre, fino, ate in ((0, .10, .62, 0), (-.9, -.42, .40, .22), (1.0, .46, .42, .35)):
                desce = h - el
                eixo = off + abre * desce + np.sin(desce * .9 + a + off) * .55 * np.clip(desce / 4, 0, 1)
                w = fino * (.75 + .5 * desce / h + .2 * np.sin(desce * 2.2 + off * 3))
                v = suave(w + .10, w - .10, np.abs(dx[None, :] - eixo)) * suave(h * ate, h * (ate + .12), el)
                mi = suave(w * .55 + .08, w * .55 - .08, np.abs(dx[None, :] - eixo)) * suave(h * (ate + .04), h * (ate + .2), el)
                cor = cor * (1 - v[..., None]) + c("#ff7a26") * v[..., None]
                cor = cor * (1 - mi[..., None]) + c("#ffe07a") * mi[..., None]
            boca = suave(h - .8, h - .2, el)[..., None]
            cor = cor * (1 - boca) + c("#ffd25e") * boca
            f.em(col, cor, m)

        def faiscas(d, X, Y):  # pedras acesas voando da cratera
            r = np.random.default_rng(44)
            for a, h, _ in VULCOES:
                for _ in range(26):
                    an, q = r.uniform(.5, 2.64), r.uniform(1, 4.6)
                    x, y, s = a + np.cos(an) * q, h + np.sin(an) * q, r.uniform(.06, .19)
                    d.ellipse((X(x - s), Y(y + s), X(x + s), Y(y - s)), fill="#ffd968" if r.random() < .5 else "#ff8a35")
        f.desenho(faiscas)
        f.serra([(a, h, 13) for a, h in zip(range(6, 366, 17), [5, 7, 4.4, 6.4, 5.2, 7.6, 4.8, 6, 7.2, 4.6, 6.6, 5.4, 7.4, 4.8, 6.2, 5, 7, 4.6, 6.8, 5.6, 7.2, 5])],
                "#5e2a42", "#40203a", "#d9552f", .8, 409)
        f.bruma("#ff9a48", 5, .5)
        return f.fechar()


# 5) ================= GALAXIA =================
class Galaxia(Tema):
    CEU = [(-90, "#150b3a"), (-40, "#1c1050"), (0, "#321a7c"), (40, "#1c1050"), (90, "#120a34")]
    BAIXO = CEU

    def __init__(self):
        r = np.random.default_rng(9)
        self.eixo = np.array([.42, .80, -.43]) / np.linalg.norm([.42, .80, -.43])  # a faixa de estrelas passa inclinada
        self.lista = []
        while len(self.lista) < 2300:
            d = r.normal(size=3)
            d /= np.linalg.norm(d)
            if r.random() > .32 + .9 * np.exp(-((d @ self.eixo) / .22) ** 2):
                continue
            g = r.random()
            tom = ("#ffffff", "#cfe4ff", "#ffd9f3", "#fff0c4")[r.integers(4)]
            if g > .985:
                self.lista.append((d, r.uniform(.15, .24), 1, tom, True))
            else:
                self.lista.append((d, .045 + .10 * g ** 6, r.uniform(.45, 1), tom, False))

    def atras(self, cor, nome, D, el, az):
        n = D.shape[0]

        def mancha(d):
            w = np.stack([P.ruido3(d * 1.6, 500 + k, 3) for k in range(3)], -1) - .5
            q = d + w * .9
            return np.stack([P.ruido3(q * 2.1, 510), P.ruido3(q * 1.5, 520), P.ruido3(q * 3.2, 530), P.ruido3(d * 1.2, 540, 3)], -1)
        p = P.devagar(nome, n, mancha)
        banda = np.exp(-(((D @ self.eixo.astype("f4")) + (p[..., 3] - .5) * .5) / .30) ** 2)
        def por(cor, tom, a):
            return cor * (1 - a[..., None]) + c(tom) * a[..., None]
        # manchas em degraus macios, como tinta
        cor = por(cor, "#4a2bb0", suave(.44, .60, p[..., 1]) * .75)
        cor = por(cor, "#8b3fd6", (suave(.34, .46, p[..., 0]) * .5 + suave(.50, .56, p[..., 0]) * .35) * banda)
        cor = por(cor, "#e460d0", suave(.52, .60, p[..., 0]) * banda * .75)
        cor = por(cor, "#ffa9dc", suave(.60, .67, p[..., 0]) * banda * .75)
        cor = por(cor, "#3fb9ee", suave(.54, .64, p[..., 2]) * suave(.42, .62, p[..., 1]) * .55)
        cor = por(cor, "#aef0ff", suave(.63, .70, p[..., 2]) * suave(.46, .62, p[..., 1]) * .5)
        cor = por(cor, "#1a0c48", suave(.46, .36, p[..., 2]) * banda * .55)
        cor = np.ascontiguousarray(cor).astype("f4")
        P.pontos(cor, nome, self.lista)
        return cor

    @staticmethod
    def planeta(luz, meio, sombra, faixas=None, anel=None, crateras=0, semente=0):
        N = 720
        y, x = (np.mgrid[0:N, 0:N] - N / 2 + .5) / (N / 2)
        R = .50
        q = np.sqrt(x * x + y * y) / R
        nz = np.sqrt(np.clip(1 - q * q, 0, 1))
        t = (-.55 * x / R - .60 * y / R + .58 * nz)
        a, b = suave(-.12, .10, t)[..., None], suave(.45, .66, t)[..., None]
        cor = c(sombra) * (1 - a) + c(meio) * a
        cor = cor * (1 - b) + c(luz) * b
        if faixas:
            v = (y * .94 + x * .34) / R
            v = v + .05 * np.sin(x * 9 + semente) * nz
            for pos, larg, tom in faixas:
                k = (suave(larg + .02, larg - .02, np.abs(v - pos * (.6 + .4 * nz))) * .6)[..., None]
                cor = cor * (1 - k) + c(tom) * (.55 + .45 * a) * k
        r = np.random.default_rng(semente)
        for _ in range(crateras):
            cx, cy, s = r.uniform(-.7, .7) * R, r.uniform(-.7, .7) * R, r.uniform(.05, .15) * R
            for dx, tom, z in ((0, sombra, 1), (.22 * s, meio, .8)):
                k = (suave(s * z + .006, s * z - .006, np.hypot(x - cx - dx, y - cy - dx)) * .6)[..., None]
                cor = cor * (1 - k) + c(tom) * k
        cob = suave(1.008, .992, q)
        # aro de luz do lado claro
        aro = (suave(.93, .99, q) * suave(0, .5, t) * .6)[..., None]
        cor = cor * (1 - aro) + aro
        if anel:
            ca, sa = np.cos(-.32), np.sin(-.32)
            u, w = x * ca + y * sa, (-x * sa + y * ca) / .26
            g = np.hypot(u, w)
            an = suave(.60, .615, g) * suave(.95, .935, g) * (1 - .75 * suave(.02, .008, np.abs(g - .80)))
            an = an * np.where((q < 1) & (w < 0), 0, 1)
            k = an[..., None] * .92
            tom = c(anel[0]) * (g < .80)[..., None] + c(anel[1]) * (g >= .80)[..., None]
            cor = cor * (1 - k) + tom * k
            cob = np.maximum(cob, an * .92)
        return cor.astype("f4"), cob.astype("f4")

    def sprites(self):
        J = lambda az, el, larg, **k: (lambda: dict(az=az, el=el, larg=larg, meio=.5, ar=0, img=self.planeta(**k)))
        return [
            J(58, 27, 34, luz="#ffd0a8", meio="#f79a86", sombra="#a2478f", faixas=((-.5, .10, "#ffe2b8"), (-.12, .07, "#d9688a"), (.25, .13, "#ffc79a"), (.62, .08, "#c9578c")), anel=("#ffe9c4", "#f3a9d8"), semente=2),
            J(142, 40, 20, luz="#b9fff0", meio="#5fd6e0", sombra="#3a5cb8", faixas=((-.3, .12, "#d8fff4"), (.35, .10, "#3fa9d0")), semente=3),
            J(212, 24, 25, luz="#e9d2ff", meio="#a884f0", sombra="#5a3ab0", crateras=11, semente=4),
            J(286, 36, 28, luz="#fff0b0", meio="#ffc45e", sombra="#c55a7a", faixas=((-.35, .12, "#fff6cf"), (.1, .06, "#e88a5a"), (.45, .12, "#ffdd8a")), anel=("#c9f2ff", "#a99cff"), semente=5),
            J(344, 52, 13, luz="#ffd3ea", meio="#f07fc0", sombra="#8a3aa8", crateras=6, semente=6),
            J(105, 12, 11, luz="#d2f7c8", meio="#6fd39a", sombra="#2f7a9a", crateras=5, semente=7),
            J(20, -22, 22, luz="#c4e4ff", meio="#6f9ff2", sombra="#4338a8", faixas=((-.2, .1, "#e2f3ff"), (.3, .12, "#4f78dc")), semente=8),
            J(170, -28, 30, luz="#ffc4d8", meio="#e2699f", sombra="#6f2f96", crateras=9, semente=9),
        ]


# 6) ================= REINO =================
class Reino(Tema):
    CEU = [(0, "#fff2b4"), (5, "#ffdca6"), (13, "#ffb4cb"), (26, "#c9a8fb"), (45, "#789ffa"), (90, "#4474ea")]
    BAIXO = [(-90, "#b7b4ee"), (-40, "#cfc3f3"), (-18, "#ecd3ee"), (-6, "#ffe0d2"), (0, "#fff2b4")]

    def atras(self, cor, nome, D, el, az):
        # arco-iris grande atras do castelo do gol
        ang = np.degrees(np.arccos(np.clip(D @ P.direcao(0, -6).astype("f4"), -1, 1)))
        for i, tom in enumerate(("#ff8f9c", "#ffbd7e", "#fff08c", "#a4eeb0", "#8fd8ff", "#c3a6ff")):
            r = 47 - i * 1.35
            a = suave(1.0, .55, np.abs(ang - r)) * suave(0, 14, el) * .62
            cor = cor * (1 - a[..., None]) + c(tom) * a[..., None]
        # raios de luz suaves saindo do horizonte
        g = suave(.35, 1, np.sin(np.radians(az) * 16 + np.sin(np.radians(az) * 5) * 1.5)) * suave(48, 6, el) * suave(0, 5, el) * .16
        return cor * (1 - g[..., None]) + c("#fffbe6") * g[..., None]

    def sprites(self):
        clara = ("#ffffff", "#ffeff4", "#d3b2f2")
        baixo = [(a, -1.5 - 1.6 * (k % 2), 27, 900 + k % 7, .85, 1, k % 2) for k, a in enumerate(range(0, 360, 18))]
        fundo = [(a + 9, -9, 34, 930 + k % 5, .8, 1, k % 2) for k, a in enumerate(range(0, 360, 24))]
        chao = [(a, -21, 44, 960 + k % 4, .75, 1, k % 2) for k, a in enumerate(range(0, 360, 36))]
        longe = [(a, e - 2, w * .8, s + 500, .9, .9, x) for a, e, w, s, _, _, x in PAREDAO]
        return (nuvens(longe + SOLTAS[::2] + TOPO, clara)
                + nuvens(baixo, clara, frente=True, ar=.18) + nuvens(fundo, clara, frente=True, ar=0) + nuvens(chao, clara, frente=True, ar=0))

    def horizonte(self):
        f = P.Faixa()

        def castelo(d, X, Y, m, s, ouro):
            roxo, roxo2 = ("#a472e6", "#8a57d0")
            pedra, sombra = "#fdf6ff", "#dccbf2"

            def torre(x, larg, alto, teto):
                x0, x1 = X(m + (x - larg / 2) * s), X(m + (x + larg / 2) * s)
                topo = Y(alto * s)
                d.rectangle((x0, topo, x1, Y(-3)), fill=pedra)
                d.rectangle((x0 + (x1 - x0) * .62, topo, x1, Y(-3)), fill=sombra)
                aba = (x1 - x0) * .16
                d.rectangle((x0 - aba, topo - X(.12 * s), x1 + aba, topo + X(.16 * s)), fill=ouro)
                bico = Y((alto + teto) * s)
                meio = (x0 + x1) / 2
                d.polygon([(x0 - aba, topo - X(.12 * s)), (x1 + aba, topo - X(.12 * s)), (meio, bico)], fill=roxo)
                d.polygon([(meio + (x1 - x0) * .08, topo - X(.12 * s)), (x1 + aba, topo - X(.12 * s)), (meio, bico)], fill=roxo2)
                d.line([(meio, bico), (meio, bico - X(.8 * s))], fill=ouro, width=max(2, int(X(.07 * s))))
                d.polygon([(meio, bico - X(.8 * s)), (meio + X(.8 * s), bico - X(.58 * s)), (meio, bico - X(.36 * s))], fill="#ffd76a")
                for k in (.25, .55):
                    w, y = (x1 - x0) * .13, topo + (Y(0) - topo) * k
                    d.rectangle((meio - w * 1.4, y, meio + w * .6, y + X(.55 * s)), fill="#9a7ad8")
                    d.ellipse((meio - w * 1.4, y - w, meio + w * .6, y + w), fill="#9a7ad8")
            torre(0, 1.9, 11.5, 4.0)
            torre(-2.6, 1.4, 8.6, 3.0)
            torre(2.6, 1.4, 9.2, 3.0)
            for x0, x1, h in ((-5, -1, 4.6), (1, 5, 4.6), (-2.2, 2.2, 6)):  # muralhas com ameias
                d.rectangle((X(m + x0 * s), Y(h * s), X(m + x1 * s), Y(-3)), fill="#f3e8fb")
                d.rectangle((X(m + x0 * s), Y(h * s), X(m + x1 * s), Y((h - .3) * s)), fill=ouro)
                for q in np.arange(x0, x1 - .2, .55):
                    d.rectangle((X(m + q * s), Y((h + .32) * s), X(m + (q + .3) * s), Y(h * s)), fill="#f3e8fb")
            d.rectangle((X(m - .7 * s), Y(2.6 * s), X(m + .7 * s), Y(-3)), fill="#b98a5e")
            d.ellipse((X(m - .7 * s), Y(3.3 * s), X(m + .7 * s), Y(1.9 * s)), fill="#b98a5e")
            torre(-5, 1.5, 6.4, 2.6)
            torre(5, 1.5, 6.0, 2.6)

        def longe(d, X, Y):
            for m, s in ((25, .62), (68, .7), (122, .6), (160, .72), (205, .62), (250, .7), (296, .6), (338, .68)):
                castelo(d, X, Y, m, s, "#ffe6a8")
        f.desenho(longe, "#ffdfe0", .55)

        def perto(d, X, Y):
            for m, s in ((46, 1.12), (142, 1.2), (228, 1.08), (316, 1.2)):
                castelo(d, X, Y, m, s, "#ffcf5c")
        f.desenho(perto, "#ffeede", .16)
        f.bruma("#fff1da", 5, .4)
        return f.fechar(corta=False)


TEMAS = dict(campinho=Campinho(), praia=Praia(), neve=Neve(), vulcao=Vulcao(), galaxia=Galaxia(), reino=Reino())
