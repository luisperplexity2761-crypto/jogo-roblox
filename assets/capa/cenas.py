# Uso: blender -b --factory-startup --python cenas.py -- <cena> <saida.png> [escala %] [salvar.blend]
# cenas: icone, chute, espaco, secreto, mundos, logo
import sys, pathlib, math, random
sys.path.insert(0, str(pathlib.Path(__file__).parent)); sys.dont_write_bytecode = True
from base import *
arg = sys.argv[sys.argv.index('--')+1:]

def icone():
    camera((.2, -7.0, 2.5), (.2, 0, 3.72), 40, 1024, 1024, 6)
    plano_tela(60, mat_raios((.42, .66), rgb(90, 170, 255), rgb(70, 50, 225), rgb(34, 8, 105), 18, raio=.85, contraste=.32))
    b = boneco({'tronco': (-6, 0, -12), 'cabeca': (12, -8, 8), 'bracoE': (20, 66, 0), 'bracoD': (-30, -80, 0), 'pernaE': (14, 6, 0), 'pernaD': (-74, 0, 8)}, olhar=(.5, -.5))
    b.location = (-.55, .3, .15)
    contorno(b, .05, rgb(14, 8, 40))
    P = (.98, -2.6, 2.42)
    o = ovo(); o.location = P; o.scale = [.74]*3; o.rotation_euler = (math.radians(-10), math.radians(24), math.radians(24))
    contorno(o, .05, rgb(60, 14, 10))
    em = fogo(P, .84, 28, 3.4, 5, .5)
    faiscas(em, .7, 30, 4)
    luz('AREA', (-4, -7, 8), (0, 0, 3), 800, (1, .95, .9), 4); luz('AREA', (5, 4, 6), (0, 0, 3), 1400, rgb(110, 190, 255), 3); luz('AREA', (-6, 3, 5), (0, 0, 3), 900, rgb(220, 90, 255), 3)
    luz('AREA', (2.5, -7, 3.2), P, 170, (1, .97, .88), 2.5, False); luz('POINT', (1.8, -1.2, 2.0), (0, 0, 0), 90, rgb(255, 140, 30), .6, False); mundo(rgb(170, 160, 255), .55)

MESSY = dict(pele=rgb(240, 190, 152), camisa=rgb(110, 190, 250), detalhe=BRANCO, calcao=rgb(28, 32, 58), meia=BRANCO, listras=BRANCO, cabelo=rgb(104, 64, 38), estilo='messy', cara='messy',
             corpelo=rgb(150, 84, 46), chuteira=rgb(255, 205, 50), tatuagens=('E2',), capitao=True)

def messy_icone():
    camera((.2, -7.0, 2.7), (.2, 0, 3.80), 44, 1024, 1024, 4)
    plano_tela(60, mat_raios((.42, .66), rgb(120, 200, 255), rgb(60, 80, 230), rgb(24, 12, 105), 18, raio=.85, contraste=.32))
    b = boneco({'tronco': (-6, 0, -8), 'cabeca': (9, -4, 4), 'bracoE': (20, 60, 0), 'bracoD': (-30, -80, 0), 'pernaE': (14, 6, 0), 'pernaD': (-74, 0, 8)}, olhar=(.2, -.2), numero=('10', FONTE, rgb(28, 32, 58)), **MESSY)
    b.location = (-.5, .3, .15); contorno(b, .05, rgb(14, 8, 40))
    P = (1.0, -2.6, 2.62); o = ovo(); o.location = P; o.scale = [.60]*3; o.rotation_euler = (math.radians(-10), math.radians(24), math.radians(24)); contorno(o, .05, rgb(60, 14, 10))
    em = fogo(P, .68, 24, 3.4, 5, .3); faiscas(em, .7, 26, 4)
    luz('AREA', (-4, -8, 7), (0, 0, 4), 620, (1, .97, .93), 5); luz('AREA', (5, 4, 6), (0, 0, 3), 1300, rgb(110, 190, 255), 3); luz('AREA', (-6, 3, 5), (0, 0, 3), 900, rgb(255, 200, 110), 3)
    luz('AREA', (2.5, -7, 3.2), P, 170, (1, .97, .88), 2.5, False); mundo(rgb(190, 185, 255), .6)

# ---------------------------------------------------------------- pecas de cenario
def gramado(x0, x1, y0, y1, faixa=3, a=rgb(48, 170, 70), b=rgb(36, 145, 58), z=0):
    n = 0; x = x0
    while x < x1:
        obj('g', malha([(x, y0, z), (x+faixa, y0, z), (x+faixa, y1, z), (x, y1, z)], [(0, 1, 2, 3)]), mat(a if n % 2 else b, .9), None, False); x += faixa; n += 1

def arquibancada(cx, cy, compr, giro, cores, degraus=9, semente=0):
    R = random.Random(semente); g = vazio((cx, cy, 0)); g.rotation_euler = (0, 0, math.radians(giro))
    bloco((compr, .3, 1.5), (0, -.3, .75), mat(rgb(36, 28, 110), .6), g, 0)
    bloco((compr, .1, .12), (0, -.5, 1.5), mat_luz(rgb(90, 220, 255), 2.2), g, 0)
    malhas = [mat(c, .8) for c in cores]; peles = [mat(rgb(*c), .8) for c in ((240, 190, 150), (180, 120, 80), (110, 70, 48))]
    vs, fs, mi = [], [], []
    def cubo(x, y, z, a, b, c, m):
        k = len(vs); vs.extend([(x+i*a/2, y+j*b/2, z+l*c/2) for i in (-1, 1) for j in (-1, 1) for l in (-1, 1)])
        fs.extend([tuple(k+q for q in f) for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]); mi.extend([m]*6)
    for d in range(degraus):
        bloco((compr, 1.3, 1.0), (0, .8+d*1.3, 1.1+d*.95), mat(rgb(52, 42, 140) if d % 2 else rgb(44, 34, 122), .8), g, 0)
        x = -compr/2+.6
        while x < compr/2-.5:
            if R.random() < .88:
                h = R.uniform(0, .25); m = R.randrange(len(cores)); y, z = .7+d*1.3, 1.6+d*.95
                cubo(x, y, z+.45+h, .62, .4, .8, m); cubo(x, y, z+1.1+h, .42, .42, .42, len(cores)+R.randrange(3))
                if R.random() < .45:
                    for s in (-1, 1): cubo(x+s*.4, y, z+1.05+h, .16, .2, .75, m)
            x += .98
    me = malha(vs, fs)
    for m in malhas+peles: me.materials.append(m)
    me.polygons.foreach_set('material_index', mi); obj('torcida', me, None, g, False)
    return g

def refletor(x, y, d, raio=1.0):
    """holofote com halo, colado na tela"""
    p = tela(x, y, d); c = bpy.context.scene.camera
    o = obj('halo', malha([(-1, -1, 0), (1, -1, 0), (1, 1, 0), (-1, 1, 0)], [(0, 1, 2, 3)]), mat_halo(rgb(150, 210, 255), .85), None, False)
    o.location, o.rotation_euler, o.scale, o.visible_shadow = p, c.rotation_euler, [raio*5]*3, False
    q = vazio(p); q.rotation_euler = c.rotation_euler
    for i in range(4):
        for j in range(3): bloco((raio*.42, raio*.42, .1), ((i-1.5)*raio*.5, (j-1)*raio*.5, .3), mat_luz(rgb(240, 250, 255), 3), q, 0)

def feixe(a, b, l0, l1, cor, alpha=.12):
    """facho de luz reto entre dois pontos da tela (x, y, dist)"""
    A, B = tela(*a), tela(*b); c = bpy.context.scene.camera.matrix_world.col[2].to_3d(); n = (B-A).cross(c).normalized()
    o = obj('f', malha([A-n*l0, A+n*l0, B+n*l1, B-n*l1], [(0, 1, 2, 3)]), mat_luz(cor, 1, alpha), None, False); o.visible_shadow = False

def estrelas(n, d, semente=0, y0=-1):
    R = random.Random(semente); c = bpy.context.scene.camera
    for i in range(n):
        p = tela(R.uniform(-1.1, 1.1), R.uniform(y0, 1.1), d); r = largura(d)*R.choice((.0012, .0016, .0022, .004))
        if r > largura(d)*.003:                         # brilho de quatro pontas
            vs = [(math.cos(math.pi*k/4)*(r*2.6 if k % 2 == 0 else r*.55), math.sin(math.pi*k/4)*(r*2.6 if k % 2 == 0 else r*.55), 0) for k in range(8)]
            o = obj('s', malha(vs, [tuple(range(8))]), mat_luz(rgb(255, 255, 255), 1.6), None, False); o.location = p; o.rotation_euler = c.rotation_euler
        else: esfera(r, p, mat_luz(rgb(210, 225, 255), 1.4), sub=1)

def planeta(p, r, cor, faixa, anel=None, crateras=0, giro=(20, 25, 0), semente=0):
    g = vazio(p); g.rotation_euler = [math.radians(a) for a in giro]
    esfera(r, (0, 0, 0), mat(cor, .6, .22), g, sub=5)
    R = random.Random(semente)
    if faixa:
        for z, h in ((.45, .09), (.05, .13), (-.4, .08)):
            q = math.sqrt(1-z*z); toro(r*q, r*h, (0, 0, r*z), mat(faixa, .6, .22), g, esc=(1, 1, .8))
    for _ in range(crateras):
        d = V((R.uniform(-.62, .62), -1, R.uniform(-.62, .62))).normalized(); q = r*R.uniform(.12, .26)
        o = cone(q, q, r*.03, d*r*.995, mat(faixa or tuple(c*.55 for c in cor[:3])+(1,), .8), g, 32); o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
        t = toro(q, r*.03, d*r*.99, mat(cor, .6), g, n=32, k=8); t.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    if anel:
        toro(r*1.75, r*.07, (0, 0, 0), mat_luz(anel, 1.7), g); toro(r*1.5, r*.03, (0, 0, 0), mat_luz(rgb(255, 255, 255), 1.4), g)
    return g

def gol(p, giro, L=10, H=5, F=3.2, furo=None):
    """gol com rede; furo = (x, z) onde a rede estoura para tras"""
    g = vazio(p); g.rotation_euler = (0, 0, math.radians(giro)); b = mat(rgb(255, 255, 255), .35, .25); q = .17
    tubo([(-L/2, 0, 0), (-L/2, 0, H), (L/2, 0, H), (L/2, 0, 0)], [q]*4, b, g)
    for s in (-1, 1): tubo([(s*L/2, 0, H), (s*L/2, F*.6, H), (s*L/2, F, 0)], [.08]*3, b, g)
    red = mat(rgb(235, 245, 255), .6, .35)
    def f(x, z):
        y = F-(F*.4)*(z/H)
        if furo: y += 2.6*math.exp(-((x-furo[0])**2+(z-furo[1])**2)/2.4)
        return (x, y, z)
    P = .5; nx, nz = int(L/P), int(H/P)
    for i in range(nx+1): tubo([f(-L/2+i*P, z*H/24) for z in range(25)], [.03]*25, red, g, 4)
    for j in range(nz+1): tubo([f(-L/2+x*L/40, j*P) for x in range(41)], [.03]*41, red, g, 4)
    for s in (-1, 1):
        for j in range(nz+1): tubo([(s*L/2, 0, j*P), (s*L/2, F-(F*.4)*(j*P/H), j*P)], [.03]*2, red, g, 4)
    return g

def confete(n, d0, d1, cores, semente=0, y0=-.7):
    R = random.Random(semente)
    for _ in range(n):
        d = R.uniform(d0, d1); s = .0065*largura(d0)*R.uniform(.7, 1.3)
        bloco((s, s*1.7, s*.12), tela(R.uniform(-1, 1), R.uniform(y0, 1), d), mat(R.choice(cores), .5, .7), None, 0, [R.random()*6 for _ in range(3)]).visible_shadow = False

LUZ_FUNDO = [rgb(120, 60, 230), rgb(60, 110, 255), rgb(255, 90, 170), rgb(255, 200, 60), rgb(240, 240, 255)]

# ---------------------------------------------------------------- capa 1: o chute
def messy_chute(): chute(True)

def chute(messy=False):
    camera((.3, -16.2, 2.2), (.3, 0, 3.0), 32, 1920, 1080, -2)
    plano_tela(120, mat_raios((.5, .52), rgb(120, 90, 255), rgb(50, 30, 170), rgb(16, 8, 70), 20, 1.78, raio=1.0, contraste=.3))
    gramado(-60, 60, -14, 26)
    toro(5, .09, (-4, 1.5, 0), mat(rgb(255, 255, 255), .8), esc=(1, 1, .15)); bloco((90, .2, .02), (0, 11, .01), mat(rgb(255, 255, 255), .8), None, 0)
    arquibancada(0, 25, 90, 0, LUZ_FUNDO, 11, 1)
    for x in (-.72, -.12, .42): refletor(x, .86, 60, 1.7)
    b = boneco({'tronco': (-14, 0, -10), 'cabeca': (10, 0, -26), 'bracoE': (30, 62, 0), 'bracoD': (-20, -88, 0), 'pernaE': (18, 8, 0), 'pernaD': (-78, 0, 0)}, **(dict(MESSY, olhar=(.6, 0), numero=('10', FONTE, rgb(28, 32, 58))) if messy else dict(cara='bravo', olhar=(.7, 0))))
    b.location = (-4.6, -2.4, .3); b.rotation_euler = (0, 0, math.radians(48)); contorno(b, .045, rgb(255, 226, 120), 1.5)
    P = V((.5, -4.6, 3.75)); o = ovo(); o.location = P; o.scale = [.98]*3; o.rotation_euler = (math.radians(-8), math.radians(38), math.radians(30)); contorno(o, .055, rgb(70, 14, 10))
    em = fogo(P, 1.12, 196, 3.0, 7, -.35, abre=.7); faiscas(em, .8, 24, 12)
    k = boneco({'tronco': (0, 0, 0), 'cabeca': (0, 24, 0), 'bracoE': (-14, 158, 0), 'bracoD': (-14, -140, 0), 'pernaE': (8, 20, 0), 'pernaD': (-14, -26, 0)},
               camisa=rgb(20, 200, 120), detalhe=rgb(255, 255, 255), calcao=rgb(14, 70, 60), pele=rgb(150, 98, 64), cabelo=rgb(250, 200, 70), estilo='cachos', cara='susto', olhar=(-1, 0), luvas=rgb(255, 120, 40), chuteira=rgb(40, 40, 60))
    k.location = (7.7, -1.0, 2.2); k.rotation_euler = (math.radians(8), math.radians(-58), 0); contorno(k, .05, rgb(14, 8, 40))
    gol((7.6, 5.5, 0), -30, 12, 7, 3)
    luz('AREA', (-3, -13, 9), (0, 0, 2), 2200, (1, .96, .9), 6); luz('AREA', (-9, 5, 8), (-4, -2, 3), 1500, rgb(255, 170, 60), 4); luz('AREA', (10, 5, 8), (4, 0, 3), 1700, rgb(120, 170, 255), 4)
    luz('POINT', (-.6, -3.4, 2.6), P, 260, rgb(255, 140, 30), 1, False); luz('AREA', (1.5, -10, 5), P, 260, (1, .97, .9), 3, False); luz('AREA', (0, 14, 16), (0, 26, 5), 6000, rgb(150, 130, 255), 14, False); mundo(rgb(130, 130, 255), .5)

# ---------------------------------------------------------------- capa 2: o espaco
def espaco():
    camera((0, 0, 0), (0, 10, 0), 28, 1920, 1080)
    plano_tela(900, mat_raios((.60, .60), rgb(120, 70, 235), rgb(48, 20, 130), rgb(10, 4, 44), 14, 1.78, raio=.95, contraste=.25))
    estrelas(170, 600, 3)
    A, B = tela(.30, .30, 60), tela(.10, .02, 9); dirc = (A-B).normalized(); q = dirc.to_track_quat('Z', 'Y').to_euler()
    for i, (t, c) in enumerate(((.10, 1), (.30, 0), (.60, 1), (1.05, 0))):
        cor = (rgb(40, 225, 255), rgb(200, 70, 255))[c]; p = B.lerp(A, t)
        toro(4.1, .17, p, mat_luz(cor, 1.5), rot=q); toro(4.1, .07, p-dirc*.13, mat_luz(rgb(255, 255, 255), 1.6), rot=q)
    planeta(tela(-.66, .62, 60), 6.0, rgb(255, 130, 60), rgb(255, 190, 90), rgb(60, 240, 255), giro=(-18, 24, 0))
    planeta(tela(.80, -.34, 55), 6.2, rgb(90, 200, 255), None, None, 9, semente=4)
    planeta(tela(.90, .74, 60), 3.4, rgb(255, 110, 190), None, None, 7, semente=8)
    P = tela(.20, .14, 8.2); o = ovo(); o.location = P; o.scale = [1.0]*3; o.rotation_euler = (math.radians(-14), math.radians(26), math.radians(25)); contorno(o, .05, rgb(70, 14, 10))
    em = fogo(P, 1.14, 218, 5.2, 11, .45, 13); faiscas(em, 1.3, 50, 2)
    C = tela(-.70, -1.62, 8.6); g = vazio(C)            # planetinha-campo com o jogador em cima
    esfera(2.6, (0, 0, 0), mat(rgb(70, 200, 80), .8), g, sub=6)
    for z, q in ((2.38, .035), (1.55, .04)): toro(math.sqrt(2.62**2-z*z), q, (0, 0, z), mat(BRANCO, .7, .3), g)
    toro(2.62, .035, (0, 0, 0), mat(BRANCO, .7, .3), g, (0, math.pi/2, 0)); g.rotation_euler = (math.radians(20), 0, 0)
    b = boneco({'tronco': (8, 0, -10), 'cabeca': (14, 10, -6), 'bracoE': (-8, 128, 0), 'bracoD': (-14, -150, 0), 'pernaE': (0, 9, 0), 'pernaD': (0, -9, 0)}, cara='espanto', olhar=(.9, .7))
    b.scale = [.52]*3; b.location = C+V((0, -.35, 2.52)); b.rotation_euler = (0, 0, math.radians(14)); contorno(b, .045, rgb(14, 8, 40), recuo=.05)
    luz('AREA', tuple(P+V((.6, -5, 1.5))), P, 260, (1, .97, .88), 3, False); luz('AREA', (-5, -4, 7), P, 700, (1, .96, .92), 5); luz('AREA', (7, 14, 6), P, 1300, rgb(90, 200, 255), 4); luz('AREA', (-9, 14, 2), (-4, 8, -1), 1200, rgb(230, 90, 255), 4)
    luz('SUN', (-10, -8, 12), (0, 40, 0), 2.6, (1, .95, .9), 3, False); mundo(rgb(140, 120, 255), .45)

# ---------------------------------------------------------------- capa 3: quem e o craque?
def mat_letra(alto, baixo):
    m = mat(alto, .33, .16, .4).copy(); t = m.node_tree; N, L = t.nodes, t.links.new; b = N['Principled BSDF']
    g, s, c = N.new('ShaderNodeTexCoord'), N.new('ShaderNodeSeparateXYZ'), N.new('ShaderNodeValToRGB'); rampa(c, [(.15, baixo), (.75, alto)])
    L(g.outputs['Generated'], s.inputs[0]); L(s.outputs[1], c.inputs[0]); L(c.outputs[0], b.inputs['Base Color']); L(c.outputs[0], b.inputs['Emission Color']); return m

def letreiro(txt, p, tam, alto, baixo, borda, fonte, c, giro=0, esp=.085):
    """letras grossas com degrade e contorno; o contorno fica logo atras, sem deslocar"""
    f = bpy.data.fonts.load(str(fonte)); g = vazio(p); g.rotation_euler = (c.rotation_euler.to_matrix() @ Matrix.Rotation(math.radians(giro), 3, 'Z')).to_euler()
    for k in range(2):
        cu = bpy.data.curves.new('t', 'FONT'); cu.body, cu.font, cu.size = txt, f, tam; cu.align_x, cu.align_y = 'CENTER', 'CENTER'; cu.space_character = 1.12
        cu.extrude = .05*tam if not k else .01*tam
        if not k: cu.bevel_depth, cu.bevel_resolution = .016*tam, 3
        cu.materials.append(mat_luz(borda, 1) if k else mat_letra(alto, baixo))
        for i in range(80 if k else 1):                 # contorno: copias em circulo, sem pontas estranhas
            a = 2*math.pi*i/80; o = bpy.data.objects.new('t', cu); bpy.context.scene.collection.objects.link(o); o.parent = g; o.visible_shadow = False
            o.location = (math.cos(a)*esp*tam, (math.sin(a)*esp-.03)*tam, -i*.0001*tam) if k else (0, 0, .09*tam)
    return g

FONTE = pathlib.Path(sys.argv[sys.argv.index('--fonte')+1]) if '--fonte' in sys.argv else next(iter(sorted((pathlib.Path.home()/'AppData/Local/Bloxstrap/Versions').glob('*/content/fonts/LuckiestGuy-Regular.ttf'))), None)

def casca(P, raio, rota):
    """ovo quebrado: metade de baixo em ziguezague e cacos voando"""
    R = random.Random(6); o = ovo(filtro=lambda c: c.z < .42, brilho=.10); t = ovo(filtro=lambda c: c.z >= .42, brilho=.10); t.location = V(P)+V((1.35, -.3, 1.0))*raio; t.scale = [raio]*3; t.rotation_euler = (math.radians(-8), math.radians(40), .4); o.location = P; o.scale = [raio]*3; o.rotation_euler = rota
    esfera(raio*.90, V(P), mat_luz(rgb(255, 244, 170), 1.7), None, (1, 1, .62))
    for i, (x, z) in enumerate(((-1.6, .95), (-2.05, 1.7), (-1.45, 2.2), (1.5, 2.5), (-2.4, .5), (2.5, 2.9))):
        caco = pedaco(i*2+1, i % 3 == 1); caco.location = V(P)+V((x, -.3, z))*raio; caco.scale = [raio*.8]*3; caco.rotation_euler = [R.random()*6 for _ in range(3)]
    return o

def pedaco(k, escuro):
    pent, hexa = faces_bola(); pol = (pent[k % 12] if escuro else hexa[k % 20]); c = sum(pol, V())/len(pol); n = c.normalized()
    vs = [p-c for p in pol]+[p-c-n*.07 for p in pol]; q = len(pol)
    fs = [tuple(range(q)), tuple(range(2*q-1, q-1, -1))]+[(i, i+q, (i+1) % q+q, (i+1) % q) for i in range(q)]
    o = obj('caco', malha(vs, fs), mat(rgb(110, 55, 24) if escuro else rgb(255, 214, 40), .35, .05, .4), None, False); return o

def secreto():
    c = camera((0, -15.5, 3.0), (0, 0, 4.0), 32, 1920, 1080)
    plano_tela(90, mat_raios((.56, .46), rgb(90, 255, 225), rgb(10, 120, 140), rgb(6, 14, 48), 22, 1.78, raio=.72, contraste=.5))
    gramado(-70, 70, -14, 74, 3, rgb(14, 84, 84), rgb(10, 68, 76))
    for r, cor in ((6.0, rgb(60, 255, 205)), (6.9, rgb(255, 205, 60))): toro(r, .13, (1.25, 7, 3.0), mat_luz(cor, 1.8), rot=(math.pi/2, 0, 0))
    for x, cor in ((-1.0, rgb(60, 255, 205)), (-.55, rgb(255, 210, 80)), (.75, rgb(255, 210, 80)), (1.05, rgb(60, 255, 205))): feixe((x, 1.15, 30), (.13+x*.25, -.6, 30), .2, 3.0, cor, .16)
    s = boneco({'tronco': (0, 0, 0), 'cabeca': (-4, 0, 0), 'bracoE': (-70, 0, 62, .25, -.35, -.35), 'bracoD': (-70, 0, -62, -.25, -.7, -.1), 'pernaE': (0, 7, 0), 'pernaD': (0, -7, 0)}, estilo='cachos', so_mat=mat_luz(rgb(3, 5, 14), 1))
    s.location = (1.2, 2.2, 1.0); s.scale = [1.1]*3; contorno(s, .075, rgb(60, 255, 215), 2.0)
    P = V((1.25, -1.6, 1.55)); casca(P, 1.22, (math.radians(-6), 0, math.radians(20)))
    for x, w, cor in ((-1.7, .5, rgb(90, 255, 220)), (-.75, .4, rgb(255, 236, 120)), (.75, .4, rgb(255, 236, 120)), (1.7, .5, rgb(90, 255, 220))):
        A, B = P+V((x*.4, 5.5, -.4)), P+V((x*6.4, 5.5, 18)); n = V((B-A)).cross(V((0, 1, 0))).normalized()
        obj('f', malha([A-n*.12, A+n*.12, B+n*w*3.6, B-n*w*3.6], [(0, 1, 2, 3)]), mat_luz(cor, 1, .22), None, False).visible_shadow = False
    b = boneco({'tronco': (8, 0, 0), 'cabeca': (10, 0, 0), 'bracoE': (-12, 153, 0, -.1, 0, .1), 'bracoD': (-12, -153, 0, .1, 0, .1), 'pernaE': (0, 8, 0), 'pernaD': (0, -8, 0)}, cara='espanto', olhar=(1, .3))
    b.location = (-4.5, -1.6, .15); b.rotation_euler = (0, 0, math.radians(26)); contorno(b, .05, rgb(6, 10, 34))
    letreiro('SECRET', tela(.12, .73, 9.2), 1.35, rgb(70, 250, 210), rgb(0, 190, 160), rgb(8, 16, 60), FONTE, c, 2)
    confete(90, 15.5, 24, [rgb(60, 255, 205), rgb(255, 214, 60), rgb(255, 255, 255), rgb(190, 90, 255)], 4)
    luz('AREA', (-6, -12, 9), (-3, 0, 3), 1700, (1, .96, .9), 5); luz('AREA', (-9, 4, 7), (-5, -2, 3), 1300, rgb(255, 180, 70), 4); luz('AREA', (1.5, -9, 5), P, 420, (1, .97, .88), 3, False); luz('POINT', (.6, -1.8, 3.6), P, 220, rgb(90, 255, 220), 1, False); mundo(rgb(90, 170, 220), .5)

# ---------------------------------------------------------------- capa 4: os mundos
def mundos():
    c = camera((0, -13.4, 2.0), (0, 0, 3.05), 32, 1920, 1080)
    ceus = [((0, rgb(255, 245, 190)), (.45, rgb(120, 225, 255)), (1, rgb(20, 140, 245))), ((0, rgb(235, 250, 255)), (.5, rgb(170, 215, 255)), (1, rgb(90, 140, 240))),
            ((0, rgb(255, 180, 40)), (.45, rgb(235, 60, 30)), (1, rgb(70, 8, 30))), ((0, rgb(255, 110, 230)), (.4, rgb(110, 40, 210)), (1, rgb(22, 8, 80)))]
    chao = [(rgb(255, 215, 120), rgb(255, 226, 150)), (rgb(235, 246, 255), rgb(210, 230, 250)), (rgb(70, 30, 34), rgb(92, 38, 36)), (rgb(66, 34, 160), rgb(82, 44, 190))]
    D = 60; inc = .07; lim = [-1.12, -.5, 0, .5, 1.12]
    X = lambda i, y: lim[i]+inc*y*(1 if 0 < i < 4 else 0)
    for i in range(4):
        vs = [tela(X(i, y) if a == 0 else X(i+1, y), y, D) for y in (-1.1, 1.1) for a in (0, 1)]
        me = malha([vs[0], vs[1], vs[3], vs[2]], [(0, 1, 2, 3)]); u = me.uv_layers.new()
        for l, q in zip(u.data, ((0, 0), (1, 0), (1, 1), (0, 1))): l.uv = q
        obj('ceu', me, mat_grad([(.32+p*.68, q) for p, q in ceus[i]]), None, False).visible_shadow = False
        h = -.12
        for j in range(5):                              # campo em faixas, ate o horizonte
            y0, y1 = h-(1.1+h)*(j/5)**1.6, h-(1.1+h)*((j+1)/5)**1.6
            q = [tela(X(i, y0), y0, D-1-j*.1), tela(X(i+1, y0), y0, D-1-j*.1), tela(X(i+1, y1), y1, D-1-j*.1), tela(X(i, y1), y1, D-1-j*.1)]
            obj('chao', malha(q, [(3, 2, 1, 0)]), mat_luz(chao[i][j % 2], .95), None, False).visible_shadow = False
    for i in (1, 2, 3):
        q = [tela(X(i, y)+s*.008, y, 24) for y, s in ((-1.1, -1), (-1.1, 1), (1.1, 1), (1.1, -1))]; obj('div', malha(q, [(0, 1, 2, 3)]), mat_luz(rgb(255, 255, 255), 1.3), None, False).visible_shadow = False
    W = largura(D)/2; T = lambda x, y, d=D-6: tela(x, y, d)
    # praia
    esfera(3.0, T(-.86, .62), mat_luz(rgb(255, 236, 110), 1.3)); 
    pb = T(-.80, -.17); tr = mat(rgb(150, 92, 48), .8); fo = mat(rgb(40, 180, 80), .6)
    tubo([pb+V((0, 0, 0)), pb+V((.6, 0, 4)), pb+V((1.8, 0, 8)), pb+V((3.6, 0, 11.4))], [.95, .8, .7, .6], tr); topo = pb+V((3.6, 0, 11.4))
    for k in range(8):
        a = 2*math.pi*k/8+.2; pts = [topo+V((math.cos(a)*r, -abs(math.sin(a))*r*.4, math.sin(a)*r*.45+1.5*math.sin(r*.55)-r*r*.10)) for r in [x*.62 for x in range(9)]]
        tubo(pts, [.35, .7, .85, .85, .8, .7, .5, .3, .05], fo)
    for dx in (-.6, .5): esfera(.75, topo+V((dx, -1, -.8)), tr)
    # neve
    for x, r, h in ((-.345, 4.0, 12.5), (-.2, 4.0, 8.5)):
        p = T(x, -.13, D-3); cone(r, 0, h, p+V((0, 0, h/2)), mat(rgb(120, 160, 225), .8), None, 6, liso=False); cone(r*.42, 0, h*.42, p+V((0, -.2, h*.80)), mat(rgb(255, 255, 255), .8, .3), None, 6, liso=False)
    for x in (-.415, -.25):
        p = T(x, -.22)
        for k in range(3): cone(2.5-k*.6, .1, 3.2, p+V((0, 0, 1.6+k*1.9)), mat(rgb(40, 140, 120), .8), None, 9, liso=False); cone(1.35-k*.32, 0, 1.6, p+V((0, -.15, 2.6+k*1.9)), mat(rgb(255, 255, 255), .8, .3), None, 9, liso=False)
    # vulcao
    p = T(.31, -.16); cone(6.4, 2.1, 11.5, p+V((0, 0, 5.7)), mat(rgb(88, 40, 46), .9), None, 10, liso=False); lava = mat_luz(rgb(255, 130, 10), 1.6); cone(2.2, 2.0, .8, p+V((0, -.1, 11.6)), lava, None, 10)
    for th, l in ((-.55, 6), (.15, 8.5), (.8, 4.5)): tubo([p+V((math.sin(th)*(2.1+l*t*.374), -math.cos(th)*(2.1+l*t*.374), 11.6-l*t)) for t in (0, .3, .6, 1)], [.6, .55, .65, .8], lava)
    for x, z, r in ((-2.6, 15, .7), (2.8, 16, .9), (.2, 17.4, .8), (-1.0, 13.6, 1.1), (1.0, 13.8, 1.0)): esfera(r, p+V((x, 0, z)), lava, sub=2)
    # galaxia
    planeta(T(.79, .45, D-16), 3.0, rgb(255, 150, 60), rgb(255, 200, 100), rgb(60, 240, 255), giro=(-18, 24, 0))
    R = random.Random(5)
    for _ in range(22): esfera(R.choice((.12, .18, .28)), T(R.uniform(.6, .98), R.uniform(-.1, .95), D-2), mat_luz(rgb(255, 255, 255), 1.6), sub=1)
    # jogador correndo
    b = boneco({'tronco': (-10, 0, 8), 'cabeca': (8, 0, -6), 'bracoE': (-62, 22, 0), 'bracoD': (52, -24, 0), 'pernaE': (46, 4, 0), 'pernaD': (-52, -2, 0)}, olhar=(.1, -.2))
    b.location = (-.25, -1.6, .72); b.scale = [.98]*3; contorno(b, .085, rgb(255, 255, 255), 1.2)
    P = V((1.55, -3.4, 1.42)); o = ovo(); o.location = P; o.scale = [.74]*3; o.rotation_euler = (math.radians(-8), math.radians(26), math.radians(20)); contorno(o, .05, rgb(70, 14, 10))
    em = fogo(P, .84, 14, 2.6, 5, .5); faiscas(em, .9, 26, 2)
    luz('AREA', (-4, -11, 9), (0, 0, 3), 1150, (1, .97, .92), 5); luz('AREA', (6, 4, 7), (0, -1, 3), 1000, rgb(150, 190, 255), 4); luz('AREA', (-7, 3, 6), (0, -1, 3), 800, rgb(255, 160, 220), 4)
    luz('SUN', (-10, -30, 25), (0, 40, 0), 1.3, (1, .97, .92), 3, False); mundo(rgb(190, 190, 255), .5)

# ---------------------------------------------------------------- logo
def logo():
    c = camera((0, -40, 0), (0, 0, 0), 100, 2000, 1125); N = rgb(12, 14, 50)
    P = tela(-.02, .22, 44); o = ovo(); o.location = P; o.scale = [1.85]*3; o.rotation_euler = (math.radians(-8), math.radians(24), math.radians(20)); contorno(o, .11, N)
    c.data.shift_y = .035; fogo(P, 2.05, 6, 2.5, 5, .35, abre=.5)
    letreiro('KICK AN EGG', tela(0, -.17, 36), 2.12, rgb(255, 232, 60), rgb(255, 140, 0), N, FONTE, c, 3)
    letreiro('FOR SOCCER PLAYERS', tela(.02, -.62, 34), 1.06, rgb(255, 255, 255), rgb(190, 225, 255), N, FONTE, c, 3, .11)
    luz('SUN', (-6, -20, 14), (0, 0, 0), 2.0, (1, 1, 1), 3, False); mundo(rgb(255, 235, 215), .55)
    return {'transp': True}

# ---------------------------------------------------------------- trio: craques de parodia do jogo (receitas em Elenco.lua)
def _trio(largo):
    N = rgb(14, 8, 40); br = BRANCO
    def craque(x, y, z, giro, pose, **k):
        b = boneco(pose, **k); b.location = (x, y, z); b.rotation_euler = (0, 0, math.radians(giro)); contorno(b, .05, N); return b
    d = 3.3 if largo else 2.3; alto = 0 if largo else .45
    # Cristiano Superaldo
    craque(-d, .9, alto, 14, {'tronco': (0, 0, 0), 'cabeca': (4, -5, 0), 'bracoE': (-14, 158 if not largo else 128, 0), 'bracoD': (10, -14, 0), 'pernaE': (0, 10, 0), 'pernaD': (0, -8, 0)},
           pele=rgb(222, 170, 126), camisa=rgb(215, 25, 45), detalhe=rgb(20, 145, 80), calcao=rgb(20, 135, 75), meia=rgb(205, 25, 45), cabelo=rgb(24, 20, 22), estilo='lado', cara='bravo', olhar=(.2, -.1), olho=.86, palpebra=True, capitao=True, brincos=True, numero=('7', FONTE, br), chuteira=rgb(255, 205, 50))
    # Neymarvelous Jr
    craque(d, .9, alto, -14, {'tronco': (0, 0, 0), 'cabeca': (4, 6, 0), 'bracoE': (10, 14, 0), 'bracoD': (-14, -158 if not largo else -128, 0), 'pernaE': (0, 8, 0), 'pernaD': (0, -10, 0)},
           pele=rgb(190, 134, 92), camisa=rgb(255, 220, 45), detalhe=rgb(20, 155, 85), calcao=rgb(35, 85, 205), meia=br, cabelo=rgb(240, 200, 110), estilo='moicano', cara='sorriso', olhar=(-.2, -.1), barba='contorno', corpelo=rgb(62, 38, 30), olho=.9, palpebra=True, tatuagens='ED', brincos=True, numero=('10', FONTE, rgb(20, 140, 80)), chuteira=rgb(255, 120, 30))
    # Lionel Messy
    craque(0, -.7, 0, 0, {'cabeca': (4, 0, 0), 'bracoE': (6, 9, 0), 'bracoD': (6, -9, 0), 'pernaE': (0, 8, 0), 'pernaD': (0, -8, 0)},
           pele=rgb(243, 196, 158), camisa=rgb(110, 190, 250), detalhe=br, calcao=rgb(30, 35, 60), meia=br, listras=br, cabelo=rgb(92, 56, 34), estilo='franja', cara='sorriso', barba='cheia', corpelo=rgb(146, 84, 48), olho=.86, palpebra=True, tatuagens='D', capitao=True, numero=('10', FONTE, rgb(30, 35, 60)), chuteira=rgb(60, 130, 255))
    k = .58 if largo else .5; P = V((0, -2.9, 1.05 if largo else 1.72)); o = ovo(); o.location = P; o.scale = [k]*3; o.rotation_euler = (math.radians(-8), math.radians(12), math.radians(22)); contorno(o, .05, rgb(60, 14, 10))
    em = fogo(P, k*1.14, 90, .8, 5, 0, 11, 1.9); faiscas(em, 1.0, 10, 9)
    luz('AREA', (-4, -9, 8), (0, 0, 3), 1100, (1, .96, .92), 5); luz('AREA', (4, -9, 5), (0, 0, 3), 420, (1, .96, .92), 5, False)
    luz('AREA', (7, 5, 7), (0, 0, 3), 1500, rgb(110, 190, 255), 4); luz('AREA', (-7, 5, 7), (0, 0, 3), 1500, rgb(255, 150, 70), 4); mundo(rgb(170, 160, 255), .5)

def trio_icone():
    camera((0, -8.7, 3.1), (0, 0, 3.72), 41, 1024, 1024)
    plano_tela(60, mat_raios((.5, .55), rgb(110, 180, 255), rgb(70, 50, 225), rgb(34, 8, 105), 20, raio=.85, contraste=.35)); _trio(False)

def trio():
    camera((0, -13.2, 2.4), (0, 0, 3.0), 36, 1920, 1080)
    plano_tela(120, mat_raios((.5, .52), rgb(120, 90, 255), rgb(50, 30, 170), rgb(16, 8, 70), 20, 1.78, raio=1.0, contraste=.3)); gramado(-60, 60, -14, 26); arquibancada(0, 24, 90, 0, LUZ_FUNDO, 11, 1)
    for x in (-.8, -.33, .33, .8): refletor(x, .86, 60, 1.5)
    _trio(True)

globals_cenas = {f.__name__: f for f in (icone, chute, espaco, secreto, mundos, logo, trio, trio_icone, messy_icone, messy_chute)}
if __name__ == '__main__':
    limpar(); random.seed(1)
    op = globals_cenas[arg[0]]() or {}
    if len(arg) > 3: bpy.ops.wm.save_as_mainfile(filepath=arg[3])
    finalizar(arg[1], int(arg[2]) if len(arg) > 2 else 100, **op)
