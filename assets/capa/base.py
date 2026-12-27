# Pecas das capas: boneco, bola-ovo, fogo, luz e render. Tudo em Blender 5.3, sem imagem de IA.
# O boneco usa as medidas de src/ChuteDeAura/Boneco.lua. Frente = -Y, cima = Z.
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler, noise

V = Vector
def rgb(r, g, b):
    f = lambda c: (c/255/12.92) if c/255 <= .04045 else ((c/255+.055)/1.055)**2.4
    return (f(r), f(g), f(b), 1)

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.world = bpy.data.worlds.new('W')
    sc.world.use_nodes = True
    return sc

# ---------------------------------------------------------------- materiais
_m = {}
def mat(cor, rough=.5, emit=0, coat=0):
    k = (tuple(cor), rough, emit, coat)
    if k in _m: return _m[k]
    m = bpy.data.materials.new('m%d' % len(_m)); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = cor
    b.inputs['Roughness'].default_value = rough
    b.inputs['Coat Weight'].default_value = coat
    b.inputs['Coat Roughness'].default_value = .12
    if emit:
        b.inputs['Emission Color'].default_value = cor
        b.inputs['Emission Strength'].default_value = emit
    _m[k] = m
    return m

def mat_luz(cor, forca=1, alpha=1):
    k = ('luz', tuple(cor), forca, alpha)
    if k in _m: return _m[k]
    m = bpy.data.materials.new('l%d' % len(_m)); m.use_nodes = True
    t = m.node_tree; t.nodes.clear()
    o, e = t.nodes.new('ShaderNodeOutputMaterial'), t.nodes.new('ShaderNodeEmission')
    e.inputs[0].default_value, e.inputs[1].default_value = cor, forca
    if alpha < 1:
        tr, mx = t.nodes.new('ShaderNodeBsdfTransparent'), t.nodes.new('ShaderNodeMixShader')
        mx.inputs[0].default_value = alpha
        t.links.new(tr.outputs[0], mx.inputs[1]); t.links.new(e.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], o.inputs[0])
        m.surface_render_method = 'BLENDED'
    else: t.links.new(e.outputs[0], o.inputs[0])
    _m[k] = m
    return m

def mat_halo(cor, forca=.5):
    """brilho redondo que some na borda; o objeto tem raio 1"""
    m = bpy.data.materials.new('halo'); m.use_nodes = True; t = m.node_tree; N, L = t.nodes, t.links.new; N.clear(); m.surface_render_method = 'BLENDED'
    c, v, mr = N.new('ShaderNodeTexCoord'), N.new('ShaderNodeVectorMath'), N.new('ShaderNodeMapRange'); v.operation = 'LENGTH'; L(c.outputs['Object'], v.inputs[0]); L(v.outputs['Value'], mr.inputs[0])
    mr.interpolation_type = 'SMOOTHERSTEP'; mr.inputs[1].default_value, mr.inputs[2].default_value, mr.inputs[3].default_value, mr.inputs[4].default_value = 0, 1, forca, 0
    e, tr, mx, o = N.new('ShaderNodeEmission'), N.new('ShaderNodeBsdfTransparent'), N.new('ShaderNodeMixShader'), N.new('ShaderNodeOutputMaterial'); e.inputs[0].default_value = cor
    L(mr.outputs[0], mx.inputs[0]); L(tr.outputs[0], mx.inputs[1]); L(e.outputs[0], mx.inputs[2]); L(mx.outputs[0], o.inputs[0]); return m

def rampa(node, pontos):
    e = node.color_ramp.elements
    while len(e) > 1: e.remove(e[-1])
    e[0].position, e[0].color = pontos[0]
    for p, c in pontos[1:]:
        x = e.new(p); x.color = c

# ---------------------------------------------------------------- malhas
def obj(nome, me, m=None, pai=None, liso=True):
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    if m: me.materials.append(m)
    if liso and hasattr(me, 'polygons'):
        me.polygons.foreach_set('use_smooth', [True]*len(me.polygons))
    if pai: o.parent = pai
    return o

def vazio(loc=(0, 0, 0), pai=None):
    o = bpy.data.objects.new('v', None); bpy.context.scene.collection.objects.link(o)
    o.location = loc
    if pai: o.parent = pai
    return o

def malha(verts, faces, nome='x'):
    me = bpy.data.meshes.new(nome); me.from_pydata(verts, [], faces); me.update(); return me

def bloco(tam, loc, m, pai=None, r=.1, rot=(0, 0, 0), seg=5):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=tam, verts=bm.verts)
    if r:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(r, min(tam)*.48), segments=seg, profile=.5, affect='EDGES')
    me = bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free()
    o = obj('bloco', me, m, pai); o.location, o.rotation_euler = loc, rot
    w = o.modifiers.new('n', 'WEIGHTED_NORMAL'); w.keep_sharp = False
    return o

def esfera(raio, loc, m, pai=None, esc=(1, 1, 1), rot=(0, 0, 0), sub=4):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=raio)
    me = bpy.data.meshes.new('e'); bm.to_mesh(me); bm.free()
    o = obj('esfera', me, m, pai); o.location, o.scale, o.rotation_euler = loc, esc, rot
    return o

def cone(r1, r2, h, loc, m, pai=None, n=32, rot=(0, 0, 0), liso=True):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=h)
    me = bpy.data.meshes.new('c'); bm.to_mesh(me); bm.free()
    o = obj('cone', me, m, pai, liso); o.location, o.rotation_euler = loc, rot
    if liso: o.modifiers.new('n', 'WEIGHTED_NORMAL')
    return o

def toro(R, r, loc, m, pai=None, rot=(0, 0, 0), n=96, k=16, esc=(1, 1, 1)):
    vs, fs = [], []
    for i in range(n):
        a = 2*math.pi*i/n
        for j in range(k):
            b = 2*math.pi*j/k; q = R+r*math.cos(b)
            vs.append((q*math.cos(a), q*math.sin(a), r*math.sin(b)))
            fs.append((i*k+j, (i+1) % n*k+j, (i+1) % n*k+(j+1) % k, i*k+(j+1) % k))
    o = obj('toro', malha(vs, fs), m, pai); o.location, o.rotation_euler, o.scale = loc, rot, esc
    return o

def tubo(pontos, raios, m, pai=None, k=10):
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = 1; c.bevel_resolution = k//2; c.use_fill_caps = True
    s = c.splines.new('POLY'); s.points.add(len(pontos)-1)
    for p, q, r in zip(s.points, pontos, raios): p.co, p.radius = (*q, 1), r
    c.materials.append(m)
    o = bpy.data.objects.new('t', c); bpy.context.scene.collection.objects.link(o)
    if pai: o.parent = pai
    return o

# ---------------------------------------------------------------- boneco
RC, HC = .775, .8       # raio e meia altura da cabeca
def no_rosto(pts, m, pai, folga=.006, cortes=4):
    """Desenho plano (x, z) colado na curva da cabeca."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, 0, z)) for x, z in pts])
    bmesh.ops.triangulate(bm, faces=[f])
    for _ in range(cortes):
        lon = [e for e in bm.edges if e.calc_length() > .05]
        if not lon: break
        bmesh.ops.subdivide_edges(bm, edges=lon, cuts=1); bmesh.ops.triangulate(bm, faces=bm.faces[:])
    for v in bm.verts:
        a = v.co.x/RC; q = max(0, abs(v.co.z)-(HC-.24)); R = RC-.24+math.sqrt(max(.24**2-q*q, 0))+folga
        v.co = V((R*math.sin(a), -R*math.cos(a), v.co.z))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(g.normal.y for g in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new('r'); bm.to_mesh(me); bm.free()
    return obj('rosto', me, m, pai)

def elipse(cx, cz, a, b, n=36, giro=0, p=2):
    r = []
    for i in range(n):
        t = 2*math.pi*i/n; c, s = math.cos(t), math.sin(t)
        x, z = a*math.copysign(abs(c)**(2/p), c), b*math.copysign(abs(s)**(2/p), s)
        r.append((cx+x*math.cos(giro)-z*math.sin(giro), cz+x*math.sin(giro)+z*math.cos(giro)))
    return r

PRETO, BRANCO = rgb(24, 18, 28), rgb(255, 255, 255)
def rosto(cab, tipo='sorriso', olhar=(0, 0), barba=None, corpelo=PRETO, olho=1, palpebra=None):
    if barba == 'cheia':                                # costeleta, queixo e bigode
        n = 24; fora = [(-1.02+2.04*i/n, -.10-.64*(1-abs(-1+2*i/n)**3.2)) for i in range(n+1)]
        dentro = [(.88-1.76*i/n, -.08-.135*(1-abs(1-2*i/n)**5)) for i in range(n+1)]
        no_rosto(fora+dentro, mat(corpelo, .8), cab, .003)
    elif barba == 'contorno':                           # barba rala na linha do queixo, com bigode fino
        n = 24; f = lambda i, k, z: (k*(-1+2*i/n), z-.62*(1-abs(-1+2*i/n)**3.6))
        no_rosto([f(i, 1.02, -.12) for i in range(n+1)]+[f(i, .93, .0) for i in range(n, -1, -1)], mat(corpelo, .8), cab, .003)
        for s in (-1, 1): no_rosto(elipse(s*.17, -.225, .19, .03, giro=-s*.14), mat(corpelo, .8), cab, .003)
        no_rosto(elipse(0, -.60, .10, .06), mat(corpelo, .8), cab, .004)
    elif barba == 'fino':                               # cavanhaque fininho
        no_rosto(elipse(0, -.67, .16, .07), mat(corpelo, .8), cab, .003)
        for s in (-1, 1): no_rosto(elipse(s*.14, -.262, .15, .028, giro=-s*.12), mat(corpelo, .8), cab, .003)
    p, b = mat(PRETO, .4), mat(BRANCO, .35, .25)
    susto = tipo in ('susto', 'espanto')
    for s in (-1, 1):
        a, h = (.185, .235) if susto else (.155*olho, .205*olho)
        no_rosto(elipse(s*.29, .13, a+.03, h+.03), p, cab, .004)
        no_rosto(elipse(s*.29, .13, a, h), b, cab, .010)
        a, h = a, h*1
        k = .55 if susto else .72
        ix, iz = s*.29+olhar[0]*.06, .11+olhar[1]*.07
        no_rosto(elipse(ix, iz, a*k, h*k), mat(rgb(95, 45, 20), .3), cab, .016)
        no_rosto(elipse(ix, iz, a*k*.66, h*k*.68), p, cab, .021)
        no_rosto(elipse(ix+.035, iz+.055, .04, .048), b, cab, .027)
        if palpebra:                                    # palpebra: olhar mais adulto
            e = [q for q in elipse(s*.29, .13, a+.012, h+.012, 60) if q[1] >= .13+h*.42]; no_rosto(e, mat(palpebra), cab, .031)
            x0 = max(q[0] for q in e)-s*0; x1 = min(q[0] for q in e); no_rosto([(x1-.02, .13+h*.36), (x0+.02, .13+h*.36), (x0+.02, .13+h*.52), (x1-.02, .13+h*.52)], p, cab, .034)
        dz = {'sorriso': .30, 'bravo': .27, 'susto': .43, 'espanto': .45}[tipo]
        inc = {'sorriso': .20, 'bravo': .38, 'susto': -.22, 'espanto': -.2}[tipo]*s
        no_rosto(elipse(s*.30, .13+dz, .19, .052, giro=inc, p=2.8), p, cab, .03)
    if susto:
        w, h = (.2, .2) if tipo == 'espanto' else (.24, .16)
        no_rosto(elipse(0, -.37, w+.03, h+.03, p=2.4), p, cab, .006)
        no_rosto(elipse(0, -.37, w, h, p=2.4), mat(rgb(110, 20, 35)), cab, .012)
        no_rosto(elipse(0, -.37-h*.45, w*.7, h*.42), mat(rgb(245, 95, 110)), cab, .018)
    else:                                               # sorrisao aberto
        def boca(w, topo, fundo):
            n = 22; c = [(-w+2*w*i/n, topo+.09*(abs(-1+2*i/n)**2)) for i in range(n+1)]
            return [(w*math.cos(math.pi*i/n), topo+.09*math.cos(math.pi*i/n)**2-(fundo*math.sin(math.pi*i/n))) for i in range(1, n)][::-1] + c[::-1]
        no_rosto(boca(.39, -.275, .30)[::-1], p, cab, .006)
        no_rosto(boca(.35, -.30, .24)[::-1], mat(rgb(120, 20, 38)), cab, .012)
        no_rosto(elipse(0, -.475, .15, .05), mat(rgb(245, 95, 110)), cab, .016)
        n = 20
        no_rosto([(-.325+.65*i/n, -.30+.075*(abs(-1+2*i/n)**2)) for i in range(n+1)] + [(.325-.65*i/n, -.395+.115*(abs(1-2*i/n)**2)) for i in range(n+1)], b, cab, .02)

def cabelo_baguncado(cab, cor, semente=3):
    m, R = mat(cor, .55), random.Random(semente)
    esfera(1, (0, .1, .5), m, cab, (.86, .78, .46))
    bloco((1.62, .7, .8), (0, .44, .22), m, cab, .33)
    def tufo(base, dirc, comp, raio):
        d = V(dirc).normalized(); vs, fs, N, K = [], [], 9, 10
        ax = d.orthogonal().normalized(); ay = d.cross(ax); ld = V((R.uniform(-.4, .4), R.uniform(-.3, .1), -.55))
        for i in range(N):
            t = i/(N-1); c = V(base)+d*comp*t+ld*comp*.55*t*t; r = raio*(1-t)**.75*(1 if i else .8)+.004
            for j in range(K):
                a = 2*math.pi*j/K; vs.append(c+(ax*math.cos(a)+ay*math.sin(a)*.75)*r)
        for i in range(N-1):
            for j in range(K): fs.append((i*K+j, i*K+(j+1) % K, (i+1)*K+(j+1) % K, (i+1)*K+j))
        obj('tufo', malha(vs, fs), m, cab)
    for i in range(9):                                 # franja
        x = -.72+1.44*i/8
        tufo((x*.85, -.42+abs(x)*.3, .74), (x*.6+R.uniform(-.25, .25), -.8, .22), R.uniform(.52, .7), .25)
    for i in range(40):                                # topo, lados e nuca
        a = R.uniform(0, 2*math.pi); e = R.uniform(.05, 1.35)
        d = V((math.cos(a)*math.cos(e), math.sin(a)*math.cos(e), math.sin(e)))
        if d.y < -.35 and e < .6: continue
        tufo((d.x*.74, .05+d.y*.72, .42+d.z*.42), d+V((0, 0, .25)), R.uniform(.5, .74), R.uniform(.25, .34))

def rosto_messy(cab, pele, pelo, olhar=(0, 0)):
    """rosto do Lionel Messy: olhos pequenos, nariz comprido, sorriso fechado, barba curta ruiva"""
    p, b = mat(PRETO, .4), mat(BRANCO, .35, .22); mix = lambda a, c, k: tuple(a[i]*(1-k)+c[i]*k for i in range(3))+(1,)
    escuro = mix(pele, rgb(150, 80, 50), .45); n = 40
    def barba(borda, topo, meio, m, folga):             # costeleta, bochecha, bigode e queixo
        def z(u):
            u = abs(u); q = min(1, u/.70); base = meio+(topo-meio)*q*q*(3-2*q)
            return base+max(0, (u-.74)/.26)**1.5*.34
        C, L, vs, fs = 90, 16, [], []
        for i in range(C+1):
            u = -1+2*i/C; baixo = -.77+.62*max(0, (abs(u)-.55)/.45)**3
            for j in range(L+1):
                h = z(u)+(min(baixo, z(u)-.05)-z(u))*j/L; a = u*1.08*borda/RC; q = max(0, abs(h)-(HC-.24)); rr = RC-.24+math.sqrt(max(.24**2-q*q, 0))+folga
                vs.append((rr*math.sin(a), -rr*math.cos(a), h))
        for i in range(C):
            for j in range(L): k = i*(L+1)+j; fs.append((k, k+1, k+L+2, k+L+1))
        obj('rosto', malha(vs, fs), m, cab)
    barba(1.0, -.27, -.185, mat(mix(pele, pelo, .55), .8), .003)
    barba(.985, -.325, -.222, mat(pelo, .8), .006)
    R = random.Random(4); fio = mat(mix(pelo, rgb(60, 30, 18), .45), .8); claro = mat(mix(pelo, rgb(225, 150, 90), .45), .8)
    for i in range(120):                                # fios
        x = R.uniform(-.85, .85); z = R.uniform(-.68, -.38)
        if abs(x) < .33 and z > -.52: continue
        if z < -.70+.5*(abs(x)/1.0)**4: continue
        no_rosto(elipse(x, z, .008, .034, 8, giro=x*.5), fio if i % 2 else claro, cab, .010, 0)
    no_rosto(elipse(0, -.475, .085, .022), mat(mix(pele, pelo, .35), .8), cab, .011)
    # sorriso: so os dentes de cima, cantos subindo
    c = lambda u: -.385+.085*u*u
    no_rosto([(-.30+.6*i/n, c(-1+2*i/n)+.028) for i in range(n+1)]+[(.30-.6*i/n, c(1-2*i/n)-.105*(1-(1-2*i/n)**2)-.012) for i in range(n+1)], mat(rgb(110, 40, 38)), cab, .014)
    no_rosto([(-.262+.524*i/n, c(-.87+1.74*i/n)+.008) for i in range(n+1)]+[(.262-.524*i/n, c(.87-1.74*i/n)-.070*(1-(1-2*i/n)**2)) for i in range(n+1)], b, cab, .019)
    no_rosto([(-.17+.34*i/n, -.500+.03*(-1+2*i/n)**2) for i in range(n+1)]+[(.17-.34*i/n, -.528+.058*(1-2*i/n)**2) for i in range(n+1)], mat(rgb(205, 115, 100), .5), cab, .016)
    for s in (-1, 1):
        # olho amendoado
        o = lambda a, h, dz=0: [(s*.265+a*math.cos(t), .135+dz+h*math.copysign(abs(math.sin(t))**1.15, math.sin(t))-s*0+.018*s*math.cos(t)*-1) for t in [2*math.pi*i/40 for i in range(40)]]
        no_rosto(o(.168, .128), p, cab, .010); no_rosto(o(.150, .106), b, cab, .016)
        ix, iz = s*.265+olhar[0]*.04, .135+olhar[1]*.03
        no_rosto(elipse(ix, iz, .088, .100), mat(rgb(84, 50, 26), .3), cab, .022); no_rosto(elipse(ix, iz, .048, .057), p, cab, .027); no_rosto(elipse(ix+.026, iz+.034, .022, .025), b, cab, .032)
        # palpebra e olheira
        no_rosto([(s*.265-.17+.34*i/20, .135+.050+.075*(1-(-1+i/10)**2)) for i in range(21)]+[(s*.265+.17-.34*i/20, .135+.040+.030*(1-(1-i/10)**2)) for i in range(21)], mat(mix(pele, escuro, .55)), cab, .036)
        no_rosto([(s*.265-.165+.33*i/20, .135+.050+.030*(1-(-1+i/10)**2)) for i in range(21)]+[(s*.265+.165-.33*i/20, .135+.022+.030*(1-(1-i/10)**2)) for i in range(21)], p, cab, .040)
        no_rosto([(s*.265-.12+.24*i/20, .012-.03*(1-(-1+i/10)**2)) for i in range(21)]+[(s*.265+.12-.24*i/20, .012-.045*(1-(1-i/10)**2)) for i in range(21)], mat(mix(pele, escuro, .6)), cab, .008)
        # sobrancelha reta, caindo por fora
        t = [i/16 for i in range(17)]; cima = [(s*(.095+.36*u), .330+.055*math.sin(u*2.3)-.055*u*u) for u in t]; baixo = [(x, z-.066*(1-u*.72)) for (x, z), u in zip(cima, t)]
        no_rosto(cima+baixo[::-1], mat(rgb(70, 42, 28), .7), cab, .034)
        # vinco do sorriso
        no_rosto([(s*(.155+.20*u), -.10-.20*u-.05*math.sin(u*3)) for u in t]+[(s*(.170+.20*u), -.10-.20*u-.05*math.sin(u*3)) for u in t[::-1]], mat(escuro), cab, .012)
    # nariz
    m = mat(pele, .5); bloco((.13, .15, .36), (0, -RC-.035, .045), m, cab, .06, (math.radians(-9), 0, 0)); bloco((.235, .17, .125), (0, -RC-.065, -.115), m, cab, .06)
    for s in (-1, 1): esfera(.024, (s*.055, -RC-.115, -.170), mat(escuro), cab, (1, .6, .6), sub=2)

def cabelo_messy(cab, cor):                             # lados curtos, volume penteado para o lado
    esc = tuple(c*.72 for c in cor[:3])+(1,); _base_cabelo(cab, mat(esc, .7), .36); m, m2 = mat(cor, .45), mat(tuple(min(c*1.35, 1) for c in cor[:3])+(1,), .45); R = random.Random(8)
    esfera(1, (0, .06, .66), m, cab, (.80, .76, .40))
    for s in (-1, 1): bloco((.05, .20, .34), (s*.775, -.24, .16), mat(esc, .8), cab, .02)
    for y, n, alt in ((-.60, 10, .50), (-.44, 10, .66), (-.22, 9, .66), (.04, 8, .60), (.30, 8, .52), (.55, 7, .44)):
        for i in range(n):                              # repartido do lado, onda para cima e para o outro lado
            x = -.62+1.24*i/(n-1); f = y < -.5
            _tufo(cab, m2 if (i*2+int(y*10)) % 5 == 0 else m, (x, y+abs(x)*.34, .66-abs(x)*.12 if f else .80-abs(x)*.16), (-.50+x*.25+R.uniform(-.1, .1), -.50 if f else R.uniform(-.15, .1), .80), alt*R.uniform(.9, 1.1), .20, -.60, -.30)

def _tufo(cab, m, base, dirc, comp, raio, queda=-.4, lado=0):
    d = V(dirc).normalized(); vs, fs, N, K = [], [], 10, 12; ax = d.orthogonal().normalized(); ay = d.cross(ax)
    for i in range(N):
        t = i/(N-1); c = V(base)+d*comp*t+V((lado, 0, queda))*comp*.55*t*t; r = raio*(1-t)**.6*(1 if i else .8)+.004
        for j in range(K):
            a = 2*math.pi*j/K; vs.append(c+(ax*math.cos(a)+ay*math.sin(a)*.8)*r)
    for i in range(N-1):
        for j in range(K): fs.append((i*K+j, i*K+(j+1) % K, (i+1)*K+(j+1) % K, (i+1)*K+j))
    obj('tufo', malha(vs, fs), m, cab)

def _base_cabelo(cab, m, alto=.46):
    esfera(1, (0, .1, .5), m, cab, (.85, .78, alto)); bloco((1.62, .8, .8), (0, .40, .24), m, cab, .33)

def cabelo_lado(cab, cor):                              # degrade dos lados, topete com gel para cima e para o lado
    _base_cabelo(cab, mat(rgb(58, 46, 44), .8), .34); m = mat(cor, .3)
    esfera(1, (.03, .06, .62), m, cab, (.70, .68, .30))
    for y, n, alt in ((-.50, 7, .62), (-.28, 7, .60), (0, 6, .52), (.28, 6, .42), (.5, 5, .34)):
        for i in range(n):
            x = -.50+1.0*i/(n-1); _tufo(cab, m, (x, y+abs(x)*.12, .74), (.42+x*.3, -.34 if y < -.4 else -.05, .95), alt, .2, -.15, .15)

def cabelo_franja(cab, cor):                            # medio, franja caida de lado
    m = mat(cor, .5); _base_cabelo(cab, m); R = random.Random(2)
    for i in range(8):
        x = -.6+1.2*i/7; _tufo(cab, m, (x, -.42+abs(x)*.25, .76), (.35, -.8, .12), R.uniform(.5, .64), .23, -.55, .25)
    for i in range(26):
        a = R.uniform(-.5, math.pi+.5); e = R.uniform(.35, 1.35); d = V((math.cos(a)*math.cos(e), math.sin(a)*math.cos(e), math.sin(e)))
        _tufo(cab, m, (d.x*.72, .05+d.y*.7, .44+d.z*.42), d+V((.3, .1, .1)), R.uniform(.36, .5), .25, -.6)

def cabelo_moicano(cab, cor, lados=rgb(40, 28, 26)):    # lados raspados, crista loira
    _base_cabelo(cab, mat(lados, .8), .36); m = mat(cor, .5)
    esfera(1, (0, .05, .62), m, cab, (.42, .72, .30))
    for j in range(8):
        y = -.56+1.12*j/7
        for x in (-.3, -.1, .1, .3): _tufo(cab, m, (x, y, .70), (x*.9+.12, -.42+j*.14, 1), .58-abs(x)*.5-j*.025, .2, -.15)

def cachos(cab, cor):
    m = mat(cor, .6)
    bloco((1.62, 1.6, .5), (0, .04, .56), m, cab, .24)
    for x, y, z, r in [(-.55, -.42, .78, .33), (0, -.52, .9, .36), (.55, -.42, .78, .33), (-.65, .12, .8, .34), (0, .02, 1.05, .4), (.65, .12, .8, .34), (-.45, .6, .72, .34), (.45, .6, .72, .34), (0, .65, .8, .36)]:
        esfera(r, (x, y, z), m, cab)

def boneco(pose={}, pele=rgb(236, 176, 128), camisa=rgb(120, 45, 230), detalhe=rgb(255, 205, 50), calcao=rgb(38, 26, 92), meia=None,
           cabelo=rgb(46, 28, 24), estilo='baguncado', cara='sorriso', olhar=(0, 0), luvas=None, chuteira=rgb(255, 120, 30), so_mat=None, barba=None, corpelo=None, listras=None, olho=1, palpebra=False, tatuagens='', capitao=False, brincos=False, numero=None):
    """pose: raiz/tronco/cabeca/bracoE/bracoD/pernaE/pernaD -> (x, y, z) em graus. x + = para tras; E = lado -X da tela."""
    raiz = vazio(); g = lambda k, loc, pai: _junta(k, loc, pai, pose)
    M = lambda c, r=.5: so_mat or mat(c, r)
    meia = meia or camisa
    tr = g('tronco', (0, 0, 2), raiz)
    bloco((2, 1, 2), (0, 0, 1), M(camisa), tr, .15)
    if listras:
        for x in (-.62, 0, .62): bloco((.33, 1.03, 1.9), (x, 0, 1.0), M(listras), tr, .06)
    if not so_mat:
        bloco((1.0, 1.05, .16), (0, 0, 1.95), M(detalhe), tr, .05)
        bloco((2.03, 1.03, .14), (0, 0, .1), M(detalhe), tr, .05)
    for k, s in (('E', -1), ('D', 1)):
        b = g('braco'+k, (s*1.5, 0, 1.7), tr)
        bloco((1, 1, 1.02), (0, 0, -.2), M(camisa), b, .15)
        bloco((.95, .95, 1.4), (0, 0, -.98), M(pele), b, .15)
        bloco((1.05, 1.05, .15), (0, 0, -.68), M(detalhe), b, .05)
        if luvas: bloco((1.14, 1.14, .72), (0, 0, -1.4), M(luvas), b, .2); bloco((1.18, 1.18, .14), (0, 0, -1.02), M(detalhe), b, .05)
        if k in tatuagens:                              # desenhos abstratos no antebraco
            t = mat(tuple(c*.45+.012 for c in pele[:3])+(1,), .7); R = random.Random(7+s)
            for z in (-.90, -1.42): bloco((.965, .965, .06), (0, 0, z), t, b, 0)
            for i in range(9):
                q = bloco((.17, .03, .17), (R.uniform(-.32, .32), -.468, -1.0-.32*R.random()), t, b, .01); q.rotation_euler = (0, R.uniform(0, 1.5), 0)
        if k+'2' in tatuagens:                          # braco fechado: rosa, aneis e folhas nas 4 faces
            t = mat(tuple(pele[i]*.30+rgb(40, 60, 80)[i]*.7 for i in range(3))+(1,), .7); R = random.Random(3)
            for z in (-.82, -1.18, -1.56): bloco((.962, .962, .035), (0, 0, z), t, b, 0)
            for f in range(4):
                face = vazio((0, 0, 0), b); face.rotation_euler = (0, 0, f*math.pi/2)
                for x, z, q in ((-.17, -1.0, .13), (.20, -1.02, .10), (.10, -1.38, .15), (-.24, -1.36, .10)):
                    for e in (1, .62, .28): toro(q*e, .014, (x, -.478, z), t, face, (math.pi/2, 0, 0), 24, 6)
                    for a in range(5): o = cone(.05, 0, .10, (x+math.cos(a*1.257)*q*1.25, -.478, z+math.sin(a*1.257)*q*1.25), t, face, 3, (0, math.pi/2-a*1.257, 0)); o.scale = (.6, .06, 1)
        if capitao and k == 'D': bloco((1.04, 1.04, .3), (0, 0, -.25), M(rgb(255, 205, 50)), b, .06)
        p = g('perna'+k, (s*.5, 0, 2), raiz)
        bloco((1.0, 1.04, 1.0), (0, 0, -.47), M(calcao), p, .12)
        bloco((.92, .92, .7), (0, 0, -1.08), M(pele), p, .1)
        bloco((.96, .96, .62), (0, 0, -1.46), M(meia), p, .1)
        bloco((.98, .98, .1), (0, 0, -1.2), M(detalhe), p, .04)
        bloco((1.0, 1.26, .36), (0, -.12, -1.83), M(chuteira), p, .13)
        bloco((1.02, 1.28, .09), (0, -.12, -1.96), M(BRANCO), p, .04)
    c = g('cabeca', (0, 0, 2), tr); cab = vazio((0, 0, HC-.02), c)
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=96, radius1=RC, radius2=RC, depth=HC*2)
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z) < .01], offset=.24, segments=8, profile=.5, affect='EDGES')
    me = bpy.data.meshes.new('cab'); bm.to_mesh(me); bm.free()
    obj('cabeca', me, M(pele), cab).modifiers.new('n', 'WEIGHTED_NORMAL')
    for s in (-1, 1): bloco((.16, .3, .34), (s*.79, 0, 0), M(pele), cab, .07)
    if brincos:
        for s in (-1, 1): esfera(.07, (s*.84, -.12, -.17), mat(rgb(235, 245, 255), .1, .6), cab, sub=2)
    if numero:
        f = bpy.data.fonts.load(str(numero[1])); cu = bpy.data.curves.new('n', 'FONT'); cu.body, cu.font, cu.size, cu.extrude = numero[0], f, .95, .012; cu.align_x, cu.align_y = 'CENTER', 'CENTER'
        cu.materials.append(M(numero[2])); o = bpy.data.objects.new('n', cu); bpy.context.scene.collection.objects.link(o); o.parent = tr; o.location, o.rotation_euler = (0, -.535, 1.2), (math.pi/2, 0, 0)
    if not so_mat and cara == 'messy': rosto_messy(cab, pele, corpelo or cabelo, olhar)
    elif not so_mat: rosto(cab, cara, olhar, barba, corpelo or cabelo, olho, tuple(c*.88 for c in pele[:3])+(1,) if palpebra else None)
    if estilo == 'baguncado': cabelo_baguncado(cab, cabelo)
    elif estilo == 'cachos': cachos(cab, cabelo)
    elif estilo in ('lado', 'franja', 'moicano', 'messy'): globals()['cabelo_'+estilo](cab, cabelo)
    if so_mat:
        for o in cab.children:
            if o.data: o.data.materials.clear(); o.data.materials.append(so_mat)
    raiz['ok'] = 1
    return raiz

def _junta(k, loc, pai, pose):
    v = vazio(loc, pai); v.name = k; v.rotation_mode = 'XYZ'
    v.rotation_euler = [math.radians(a) for a in pose.get(k, (0, 0, 0))[:3]]
    if len(pose.get(k, ())) > 3: v.location = V(loc)+V(pose[k][3:6])
    return v

# ---------------------------------------------------------------- bola-ovo
def ovo_forma(p):
    """esfera -> ovo: mais alto que largo e mais fino em cima"""
    z = p.z; w = 1-.21*z-.05*z*z
    return V((p.x*w, p.y*w, z*(1.46 if z > 0 else 1.16)))

def faces_bola():
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
    bm.verts.ensure_lookup_table(); pent, hexa = [], []
    for v in bm.verts:
        viz = [e.other_vert(v).co for e in v.link_edges]; n = v.co.normalized(); ax = n.orthogonal().normalized(); ay = n.cross(ax)
        viz.sort(key=lambda q: math.atan2((q-v.co).dot(ay), (q-v.co).dot(ax)))
        pent.append([v.co.lerp(q, 1/3).copy() for q in viz])
    for f in bm.faces:
        a, b, c = [v.co.copy() for v in f.verts]
        hexa.append([a.lerp(b, 1/3), a.lerp(b, 2/3), b.lerp(c, 1/3), b.lerp(c, 2/3), c.lerp(a, 1/3), c.lerp(a, 2/3)])
    bm.free(); return pent, hexa

def ovo(clara=rgb(255, 214, 40), escura=rgb(92, 44, 18), costura=rgb(255, 236, 150), brilho=0, filtro=None, pai=None):
    raiz = vazio(pai=pai); N = 14
    for grupo, cor in zip(faces_bola(), (escura, clara)):
        vs, fs, mi = [], [], []
        for pol in grupo:
            c = sum(pol, V())/len(pol)
            if filtro and not filtro(ovo_forma(c.normalized())): continue
            for i in range(len(pol)):
                a, b = pol[i], pol[(i+1) % len(pol)]; base = len(vs); idx = {}
                for u in range(N+1):
                    for w in range(u+1):
                        t = u/N; p = c+(a-c)*(t-w/N)+(b-c)*(w/N)
                        d = (1-t)*.36
                        rr = 1-.05*math.exp(-(d/.022)**2)
                        idx[u, w] = base+len(idx); vs.append(ovo_forma(p.normalized())*rr)
                for u in range(N):
                    for w in range(u+1):
                        fs.append((idx[u, w], idx[u+1, w], idx[u+1, w+1])); mi.append(1 if u == N-1 else 0)
                        if w < u: fs.append((idx[u, w], idx[u+1, w+1], idx[u, w+1])); mi.append(1 if u == N-1 else 0)
        bm = bmesh.new(); me = malha(vs, fs); me.materials.append(mat(cor, .32, brilho, .5)); me.materials.append(mat(costura, .5, .15))
        me.polygons.foreach_set('material_index', mi)
        bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        o = obj('ovo', me, None, raiz)
    return raiz

# ---------------------------------------------------------------- fogo
def _mat_vcor(forca):
    k = ('vcor', forca)
    if k not in _m:
        m = bpy.data.materials.new('vcor'); m.use_nodes = True; t = m.node_tree; t.nodes.clear()
        c, e, o = t.nodes.new('ShaderNodeVertexColor'), t.nodes.new('ShaderNodeEmission'), t.nodes.new('ShaderNodeOutputMaterial')
        c.layer_name = 'C'; t.links.new(c.outputs[0], e.inputs[0]); e.inputs[1].default_value = forca; t.links.new(e.outputs[0], o.inputs[0]); _m[k] = m
    return _m[k]

FOGO = [(1.0, 1.0, rgb(255, 70, 10), rgb(215, 15, 30), 1.0), (.84, .80, rgb(255, 150, 0), rgb(255, 90, 0), 1.05), (.70, .58, rgb(255, 225, 60), rgb(255, 180, 10), 1.1), (.60, .36, rgb(255, 250, 205), rgb(255, 235, 110), 1.15)]
def fogo(P, raio, ang, comp, semente=0, curva=.25, linguas=11, abre=.85, cores=FOGO, fundo=.95, coroa=True):
    """Fogo de desenho, de frente para a camera. ang: para onde a cauda aponta na tela, em graus. comp: em raios da bola."""
    cam = bpy.context.scene.camera; M = cam.matrix_world.to_3x3(); ax, ay, az = M.col[0].normalized(), M.col[1].normalized(), M.col[2].normalized()
    a = math.radians(ang); d = ax*math.cos(a)+ay*math.sin(a); l = ax*-math.sin(a)+ay*math.cos(a); P = V(P)
    esc = lambda dep: 1+dep/max((P-cam.location).length, .1)
    R = random.Random(semente); lingua = []
    for i in range(linguas):                            # cauda
        u = -1+2*i/(linguas-1); lingua.append((u*.95, 0, 0, comp*(1-abs(u)**1.5*.62)*R.uniform(.72, 1.05), R.uniform(.42, .60), R.uniform(0, 6.28), -u*abre*.45, R.uniform(.1, .22)))
    if coroa:
        for i in range(12):                             # labaredas que saem dos lados da bola
            t = math.radians(-108+216*i/11); lingua.append((math.sin(t)*.82, -math.cos(t)*-.82 if abs(t) < 1.57 else math.cos(t)*.82, t, R.uniform(.9, 1.5), R.uniform(.34, .46), R.uniform(0, 6.28), 0, .1))
    def eixo(t): return d*(t*raio)+l*(curva*raio*t*t/max(comp, 1))
    for k, (larg, cp, c0, c1, f) in enumerate(cores):
        vs, fs, cs = [], [], []; dep = fundo*raio+(len(cores)-k)*.05*raio
        def ponto(q, c): vs.append(P+(q-az*0)*esc(dep)-az*dep); cs.append(c)
        base = len(vs); ponto(V(), c0)                  # disco atras da bola
        for i in range(48):
            t = 2*math.pi*i/48; ponto((d*math.cos(t)+l*math.sin(t))*raio*(.62+.72*larg), c0)
        for i in range(48): fs.append((base, base+1+i, base+1+(i+1) % 48))
        for u, s0, giro, cm, lw, fase, conv, osc in lingua:
            if giro and k > 1: continue
            N = 26; b0 = len(vs); cm = cm*cp*(1 if giro == 0 else larg)
            for i in range(N+1):
                t = i/N
                if giro == 0:
                    c = eixo(cm*t)+l*raio*(u*(.68 if k > 1 else .9)*(.55+.55*larg)*(1-t*.55)+osc*math.sin(fase+t*5.5)*t)
                    n = l
                else:
                    out = (d*math.cos(giro)+l*math.sin(giro)); c = out*raio*(.45+.75*larg)+(out*(t*.55)+d*(t*t*1.0+t*.25))*raio*cm*.8; n = (l*math.cos(giro)-d*math.sin(giro))
                    n = (n-d*n.dot(d)*t*.8).normalized()
                w = raio*lw*(.5+.5*larg)*((1-t)**.8)*(1+.45*math.sin(math.pi*min(t*1.6, 1)))
                cor = tuple(c0[j]+(c1[j]-c0[j])*min(t*1.2, 1) for j in range(4))
                ponto(c-n*w, cor); ponto(c+n*w, cor)
            for i in range(N): fs.append((b0+2*i, b0+2*i+1, b0+2*i+3, b0+2*i+2))
        me = malha(vs, fs); at = me.color_attributes.new('C', 'FLOAT_COLOR', 'POINT')
        for q, c in zip(at.data, cs): q.color = c
        obj('fogo%d' % k, me, _mat_vcor(f), None, False).visible_shadow = False
    return lambda t: P+eixo(comp*t*1.15)-az*fundo*raio

def faiscas(em, raio, n, semente=1, cor=rgb(255, 190, 40), espalha=1.6, tam=.05):
    R = random.Random(semente)
    for _ in range(n):
        t = R.random()**.8; p = em(t)+V((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1)))*raio*espalha*(.5+t*.5)
        s = tam*R.uniform(.4, 1.6)
        bloco((s, s, s), p, mat_luz(cor, 3), None, 0, (R.random()*3, R.random()*3, 0)).visible_shadow = False

# ---------------------------------------------------------------- camera, luz e render
def camera(de, para, lente, W, H, giro=0):
    sc = bpy.context.scene; c = bpy.data.cameras.new('cam'); o = bpy.data.objects.new('cam', c); sc.collection.objects.link(o)
    o.location = de; q = (V(para)-V(de)).to_track_quat('-Z', 'Y'); o.rotation_euler = (q.to_matrix() @ Matrix.Rotation(math.radians(giro), 3, 'Z')).to_euler()
    c.lens = lente; c.clip_end = 5000; sc.camera = o; sc.render.resolution_x, sc.render.resolution_y = W, H
    bpy.context.view_layer.update(); return o

def tela(x, y, d):
    """ponto do mundo a partir da imagem: x e y de -1 a 1, d = distancia"""
    sc = bpy.context.scene; c = sc.camera; W, H = sc.render.resolution_x, sc.render.resolution_y
    h = d*c.data.sensor_width/2/c.data.lens; k = 1 if W >= H else W/H
    return c.matrix_world @ V((x*h*k, y*h*k*H/W, -d))
def largura(d):
    c = bpy.context.scene.camera; return d*c.data.sensor_width/c.data.lens

def luz(tipo, loc, para, forca, cor=(1, 1, 1), tam=4, sombra=True):
    l = bpy.data.lights.new('l', tipo); l.energy, l.color, l.use_shadow = forca, cor[:3], sombra
    if tipo == 'AREA': l.size = tam
    elif tipo == 'SUN': l.angle = math.radians(tam)
    else: l.shadow_soft_size = tam
    o = bpy.data.objects.new('l', l); bpy.context.scene.collection.objects.link(o)
    o.location = loc; o.rotation_euler = (V(para)-V(loc)).to_track_quat('-Z', 'Y').to_euler(); return o

def mundo(cor, forca=1):
    b = bpy.context.scene.world.node_tree.nodes.get('Background'); 
    b.inputs[0].default_value, b.inputs[1].default_value = cor, forca

def plano_tela(d, m, margem=1.15, x=0, y=0):
    """painel de frente para a camera, com UV de 0 a 1"""
    sc = bpy.context.scene; k = margem
    vs = [tela(x+a*k, y+b*k, d) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    me = malha(vs, [(0, 1, 2, 3)]); u = me.uv_layers.new()
    for l, c in zip(u.data, ((0, 0), (1, 0), (1, 1), (0, 1))): l.uv = c
    o = obj('fundo', me, m, None, False); o.visible_shadow = False; return o

def mat_raios(centro, claro, meio, escuro, n=14, asp=1, forca=1, raio=.75, contraste=.35):
    """fundo de raios de luz saindo de um ponto (UV)"""
    m = bpy.data.materials.new('raios'); m.use_nodes = True; t = m.node_tree; N, L = t.nodes, t.links.new; N.clear()
    uv = N.new('ShaderNodeUVMap'); s = N.new('ShaderNodeSeparateXYZ'); L(uv.outputs[0], s.inputs[0])
    def mth(op, a, b=0):
        q = N.new('ShaderNodeMath'); q.operation = op
        for i, w in enumerate((a, b)):
            if isinstance(w, (int, float)): q.inputs[i].default_value = w
            else: L(w, q.inputs[i])
        return q.outputs[0]
    x = mth('MULTIPLY', mth('SUBTRACT', s.outputs[0], centro[0]), asp); y = mth('SUBTRACT', s.outputs[1], centro[1])
    a = mth('ARCTAN2', y, x); d = mth('SQRT', mth('ADD', mth('MULTIPLY', x, x), mth('MULTIPLY', y, y)))
    onda = mth('MULTIPLY', mth('ADD', mth('SINE', mth('MULTIPLY', a, n)), mth('SINE', mth('ADD', mth('MULTIPLY', a, n//2+1), 1.3))), contraste*.25)
    v = mth('ADD', mth('SUBTRACT', 1, mth('DIVIDE', d, raio)), mth('MULTIPLY', onda, mth('MINIMUM', mth('MULTIPLY', d, 4), 1)))
    cr = N.new('ShaderNodeValToRGB'); rampa(cr, [(0, escuro), (.45, meio), (1, claro)]); L(v, cr.inputs[0])
    e, o = N.new('ShaderNodeEmission'), N.new('ShaderNodeOutputMaterial'); L(cr.outputs[0], e.inputs[0]); e.inputs[1].default_value = forca; L(e.outputs[0], o.inputs[0])
    return m

def mat_grad(pontos, forca=1):
    m = bpy.data.materials.new('grad'); m.use_nodes = True; t = m.node_tree; N, L = t.nodes, t.links.new; N.clear()
    uv = N.new('ShaderNodeUVMap'); s = N.new('ShaderNodeSeparateXYZ'); L(uv.outputs[0], s.inputs[0])
    cr = N.new('ShaderNodeValToRGB'); rampa(cr, pontos); L(s.outputs[1], cr.inputs[0])
    e, o = N.new('ShaderNodeEmission'), N.new('ShaderNodeOutputMaterial'); L(cr.outputs[0], e.inputs[0]); e.inputs[1].default_value = forca; L(e.outputs[0], o.inputs[0])
    return m

def contorno(raiz, esp, cor, forca=1.0, recuo=.14):
    """casca invertida em volta das pecas, um pouco para tras: contorno que separa do fundo. Chamar com a pose pronta."""
    k = ('cont', tuple(cor), forca); cam = bpy.context.scene.camera.location; bpy.context.view_layer.update()
    if k not in _m:
        m = bpy.data.materials.new('cont'); m.use_nodes = True; t = m.node_tree; N, L = t.nodes, t.links.new; N.clear()
        e, o = N.new('ShaderNodeEmission'), N.new('ShaderNodeOutputMaterial'); e.inputs[0].default_value, e.inputs[1].default_value = cor, forca; L(e.outputs[0], o.inputs[0])
        m.use_backface_culling = True; _m[k] = m
    filhos = [o for o in raiz.children_recursive if o.type == 'MESH']
    pecas = [(o.data, o.matrix_world) for o in filhos if o.name.split('.')[0] in ('bloco', 'cabeca', 'esfera', 'tufo')]
    if any(o.name.startswith('ovo') for o in filhos):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1)
        for v in bm.verts: v.co = ovo_forma(v.co)
        me = bpy.data.meshes.new('o'); bm.to_mesh(me); bm.free(); pecas.append((me, raiz.matrix_world))
    for me, mw in pecas:
        bm = bmesh.new(); bm.from_mesh(me); bm.transform(mw); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.normal_update()
        novo = [v.co+v.normal*esp for v in bm.verts]
        for v, q in zip(bm.verts, novo): v.co = cam+(q-cam)*(1+recuo/(q-cam).length)
        bmesh.ops.reverse_faces(bm, faces=bm.faces); c = bpy.data.meshes.new('casca'); bm.to_mesh(c); bm.free()
        c.materials.clear(); obj('casca', c, _m[k]).visible_shadow = False
        c.polygons.foreach_set('material_index', [0]*len(c.polygons))

def finalizar(saida, escala=100, bloom=.35, limiar=1.0, tam=.45, transp=False, amostras=48, sat=1.08):
    sc = bpy.context.scene; r = sc.render
    r.engine = 'BLENDER_EEVEE'; ev = sc.eevee
    ev.taa_render_samples = amostras; ev.use_raytracing = False; ev.use_shadows = True
    ev.shadow_ray_count, ev.shadow_step_count = 2, 6
    sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
    r.film_transparent = transp; r.resolution_percentage = escala
    r.image_settings.file_format = 'PNG'; r.image_settings.color_mode = 'RGBA' if transp else 'RGB'; r.image_settings.compression = 90
    ng = bpy.data.node_groups.new('Post', 'CompositorNodeTree'); ng.interface.new_socket('Image', in_out='OUTPUT', socket_type='NodeSocketColor')
    N, L = ng.nodes, ng.links.new; rl = N.new('CompositorNodeRLayers'); rl.scene = sc; go = N.new('NodeGroupOutput'); im = rl.outputs['Image']
    if bloom and not transp:
        g = N.new('CompositorNodeGlare'); g.inputs['Type'].default_value = 'Bloom'; g.inputs['Quality'].default_value = 'High'
        for a, b in (('Threshold', limiar), ('Strength', bloom), ('Size', tam)): g.inputs[a].default_value = b
        L(im, g.inputs['Image']); im = g.outputs['Image']
        h = N.new('CompositorNodeHueSat'); h.inputs['Saturation'].default_value = sat; L(im, h.inputs['Image']); im = h.outputs['Image']
    L(im, go.inputs[0]); sc.compositing_node_group = ng; r.use_compositing = True
    r.filepath = saida; bpy.ops.render.render(write_still=True)
