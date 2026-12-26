# Desenha as 25 imagens dos passes de boost (512 x 512). Desenhos proprios, sem usar os icones do kit.
# Uso: python desenhar_passes.py <pasta de saida> <LuckiestGuy-Regular.ttf> <chrome.exe> [loja]
# Com "loja" no fim, desenha as 17 imagens dos passes de compra unica (lista LOJA) em vez dos boosts.
# O Roblox corta em circulo: o que importa fica longe dos cantos.
import math, pathlib, subprocess, sys, tempfile
from PIL import Image
saida, fonte, chrome = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2]).resolve(), sys.argv[3]
T = '#0c0c1e'  # contorno
def pol(cx, cy, r, n, giro=-90): return ' '.join(f'{cx+r*math.cos(math.radians(giro+360*i/n)):.1f},{cy+r*math.sin(math.radians(giro+360*i/n)):.1f}' for i in range(n))
def estrela(cx, cy, r, k=.48, n=5): return ' '.join(f'{cx+(r if i%2==0 else r*k)*math.cos(math.radians(-90+180*i/n)):.1f},{cy+(r if i%2==0 else r*k)*math.sin(math.radians(-90+180*i/n)):.1f}' for i in range(2*n))

def chute():
    gomos = ''.join(f'<polygon points="{pol(256+92*math.cos(math.radians(a)),232+92*math.sin(math.radians(a)),34,5,a+180)}" fill="{T}"/><line x1="{256+30*math.cos(math.radians(a))}" y1="{232+30*math.sin(math.radians(a))}" x2="{256+66*math.cos(math.radians(a))}" y2="{232+66*math.sin(math.radians(a))}" stroke="{T}" stroke-width="7"/>' for a in range(-90, 270, 72))
    return f'''<g stroke-linejoin="round"><path d="M138 238 C104 164 160 138 164 76 C206 96 220 124 224 150 C240 116 234 66 284 26 C284 84 350 112 368 180 C376 152 372 134 366 112 C412 160 416 250 378 298 C340 352 162 352 138 238Z" fill="url(#fogo)" stroke="{T}" stroke-width="14"/>
    <path d="M176 246 C158 200 186 178 192 142 C216 158 226 178 228 198 C246 172 246 132 276 108 C278 150 322 168 334 220 C340 206 340 196 338 184 C364 220 362 270 340 292 Z" fill="#ffe45c"/>
    <clipPath id="b"><circle cx="256" cy="232" r="88"/></clipPath><circle cx="256" cy="232" r="88" fill="url(#bola)"/><g clip-path="url(#b)"><polygon points="{pol(256,232,32,5)}" fill="{T}"/>{gomos}</g>
    <circle cx="256" cy="232" r="88" fill="none" stroke="{T}" stroke-width="13"/><path d="M200 196 A68 68 0 0 1 232 170" stroke="#fff" stroke-width="11" fill="none" stroke-linecap="round"/></g>'''
def treino():
    def disco(x, w, h, c): return f'<rect x="{x}" y="{200-h/2}" width="{w}" height="{h}" rx="16" fill="{c}" stroke="{T}" stroke-width="13"/><rect x="{x+11}" y="{200-h/2+16}" width="9" height="{h-52}" rx="5" fill="#fff" opacity=".55"/>'
    return f'<g transform="rotate(-18 256 200)"><rect x="86" y="180" width="340" height="40" rx="14" fill="url(#aco)" stroke="{T}" stroke-width="13"/>' + disco(96,42,118,'url(#disco2)') + disco(136,54,190,'url(#disco)') + disco(322,54,190,'url(#disco)') + disco(374,42,118,'url(#disco2)') + '<rect x="214" y="190" width="84" height="8" rx="4" fill="#fff" opacity=".7"/></g>'
def moedas():
    def pilha(x, y, n): return ''.join(f'<rect x="{x}" y="{y-i*30}" width="124" height="34" rx="15" fill="url(#ouro)" stroke="{T}" stroke-width="11"/><path d="M{x+30} {y-i*30+9}v16M{x+62} {y-i*30+9}v16M{x+94} {y-i*30+9}v16" stroke="#b96a00" stroke-width="7" stroke-linecap="round"/>' for i in range(n))
    return pilha(96,286,4) + pilha(296,286,6) + f'''<circle cx="244" cy="194" r="106" fill="url(#ouro)" stroke="{T}" stroke-width="14"/><circle cx="244" cy="194" r="78" fill="#ffb81f" stroke="#c97800" stroke-width="9"/>
    <text x="244" y="243" font-size="136" text-anchor="middle" fill="#fff3b0" stroke="#a85c00" stroke-width="12" paint-order="stroke" stroke-linejoin="round">$</text><path d="M166 150 A92 92 0 0 1 206 112" stroke="#fff" stroke-width="13" fill="none" stroke-linecap="round"/>'''
def sorte():
    c = 'M0 0 C-84 -34 -112 -92 -78 -128 C-50 -156 -10 -142 0 -110 C10 -142 50 -156 78 -128 C112 -92 84 -34 0 0Z'
    folhas = ''.join(f'<g transform="translate(256 196) rotate({a}) scale(1.04)"><path d="{c}" fill="url(#folha)" stroke="{T}" stroke-width="13"/><path d="M0 -24 V-86" stroke="#17913a" stroke-width="9" stroke-linecap="round"/><path d="M-62 -92 Q-60 -116 -38 -118" stroke="#eaffd6" stroke-width="10" fill="none" stroke-linecap="round"/></g>' for a in (45,135,225,315))
    return f'<path d="M258 200 Q276 290 338 326" stroke="{T}" stroke-width="42" fill="none" stroke-linecap="round"/><path d="M258 200 Q276 290 338 326" stroke="#2bb44c" stroke-width="18" fill="none" stroke-linecap="round"/>' + folhas
def tudo():
    mini = [(116,132,'#ff5a4d'),(396,132,'#ff9a3d'),(104,250,'#3ddc6b'),(408,250,'#c6f04a')]
    return ''.join(f'<circle cx="{x}" cy="{y}" r="27" fill="{c}" stroke="{T}" stroke-width="10"/><circle cx="{x-8}" cy="{y-9}" r="6" fill="#fff" opacity=".8"/>' for x,y,c in mini) + f'''<polygon points="{estrela(256,206,158)}" fill="url(#estrela)" stroke="{T}" stroke-width="42" stroke-linejoin="round"/><polygon points="{estrela(256,206,158)}" fill="url(#estrela)" stroke="url(#estrela)" stroke-width="16" stroke-linejoin="round"/>
    <path d="M196 176 L236 168 L250 122" stroke="#fff" stroke-width="13" fill="none" stroke-linecap="round" stroke-linejoin="round" opacity=".9"/>'''
# --- desenhos dos passes da loja ---
def camisa(x, y, k, cor, n): return f'<g transform="translate({x} {y}) scale({k})"><path d="M-46 -84 L-104 -52 L-82 6 L-58 -6 V92 H58 V-6 L82 6 L104 -52 L46 -84 Q0 -46 -46 -84Z" fill="{cor}" stroke="{T}" stroke-width="15" stroke-linejoin="round"/><path d="M-58 62 H58" stroke="#fff" stroke-width="12" opacity=".6"/><text x="0" y="46" font-size="84" text-anchor="middle" fill="#fff" stroke="{T}" stroke-width="12" paint-order="stroke">{n}</text></g>'
def time7(): return camisa(132,190,.95,'url(#disco2)','7') + camisa(380,190,.95,'url(#folha)','9') + camisa(256,190,1.35,'url(#disco)','10')
def mochila(): return f"""<path d="M196 92 Q196 34 256 34 Q316 34 316 92" fill="none" stroke="{T}" stroke-width="40"/><path d="M196 92 Q196 34 256 34 Q316 34 316 92" fill="none" stroke="#ffb14a" stroke-width="14"/><rect x="112" y="184" width="60" height="122" rx="24" fill="#c94a12" stroke="{T}" stroke-width="13"/><rect x="340" y="184" width="60" height="122" rx="24" fill="#c94a12" stroke="{T}" stroke-width="13"/>
    <path d="M146 330 V170 Q146 74 256 74 Q366 74 366 170 V330Z" fill="url(#fogo)" stroke="{T}" stroke-width="15" stroke-linejoin="round"/><path d="M146 184 Q256 236 366 184" fill="none" stroke="{T}" stroke-width="13"/><polygon points="{estrela(256,218,62)}" fill="url(#estrela)" stroke="{T}" stroke-width="13" stroke-linejoin="round"/><path d="M176 160 Q182 114 226 104" stroke="#fff" stroke-width="13" fill="none" stroke-linecap="round" opacity=".85"/>"""
def aura():
    ondas = ''.join(f'<circle cx="256" cy="196" r="{r}" fill="none" stroke="{c}" stroke-width="16" opacity="{o}"/>' for r,c,o in ((176,'#fff',.35),(148,'#ffe46b',.75)))
    return ondas + f"""<path d="M126 286 L104 122 L186 184 L256 72 L326 184 L408 122 L386 286Z" fill="url(#ouro)" stroke="{T}" stroke-width="16" stroke-linejoin="round"/><circle cx="104" cy="116" r="20" fill="#ff5fb0" stroke="{T}" stroke-width="11"/><circle cx="256" cy="66" r="24" fill="#5ad8ff" stroke="{T}" stroke-width="11"/><circle cx="408" cy="116" r="20" fill="#ff5fb0" stroke="{T}" stroke-width="11"/><path d="M130 246 H382" stroke="#c97800" stroke-width="10"/><polygon points="{pol(256,206,30,4)}" fill="#ff3f8f" stroke="{T}" stroke-width="10" stroke-linejoin="round"/>"""
def presente(c1='url(#disco2)', c2='url(#ouro)'): return f"""<path d="M256 128 C196 28 118 60 154 116 Q176 138 256 128 C336 138 358 116 358 116 C394 60 316 28 256 128Z" fill="{c2}" stroke="{T}" stroke-width="14" stroke-linejoin="round"/><rect x="130" y="184" width="252" height="146" rx="12" fill="{c1}" stroke="{T}" stroke-width="15"/><rect x="108" y="124" width="296" height="70" rx="14" fill="{c1}" stroke="{T}" stroke-width="15"/><rect x="228" y="131" width="56" height="192" fill="{c2}"/><path d="M228 131 V323 M284 131 V323" stroke="{T}" stroke-width="10"/><path d="M130 146 H206" stroke="#fff" stroke-width="11" stroke-linecap="round" opacity=".7"/>"""
def premios(): return presente('url(#gema)', 'url(#ouro)')
def triplo():
    def e(x,y,r,g): return f'<polygon points="{estrela(x,y,r)}" fill="url(#{g})" stroke="{T}" stroke-width="36" stroke-linejoin="round"/><polygon points="{estrela(x,y,r)}" fill="url(#{g})" stroke="url(#{g})" stroke-width="12" stroke-linejoin="round"/>'
    return e(134,226,82,'disco') + e(378,226,82,'disco2') + e(256,164,116,'estrela')
def alvo():
    aneis = ''.join(f'<circle cx="256" cy="190" r="{r}" fill="{c}" stroke="{T}" stroke-width="12"/>' for r,c in ((150,'url(#disco2)'),(106,'#fff'),(62,'url(#disco2)')))
    return aneis + f'<g transform="translate(256 190) scale(.62) translate(-256 -232)"><circle cx="256" cy="232" r="88" fill="url(#bola)" stroke="{T}" stroke-width="20"/><polygon points="{pol(256,232,36,5)}" fill="{T}"/></g><path d="M150 128 Q176 88 214 72" stroke="#fff" stroke-width="13" fill="none" stroke-linecap="round" opacity=".85"/>'
def treinoperfeito(): return treino() + f'<circle cx="372" cy="104" r="62" fill="url(#folha)" stroke="{T}" stroke-width="14"/><path d="M342 106 L364 130 L404 80" stroke="{T}" stroke-width="32" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M342 106 L364 130 L404 80" stroke="#fff" stroke-width="15" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
def auto():
    seta = lambda g: f'<g transform="rotate({g} 256 196)"><path d="M122 176 A136 136 0 0 1 340 90" fill="none" stroke="{T}" stroke-width="50" stroke-linecap="round"/><path d="M322 40 L392 122 L292 146Z" fill="#ffe45c" stroke="{T}" stroke-width="14" stroke-linejoin="round"/><path d="M122 176 A136 136 0 0 1 332 85" fill="none" stroke="#ffe45c" stroke-width="24" stroke-linecap="round"/></g>'
    gomos = ''.join(f'<polygon points="{pol(256+88*math.cos(math.radians(a)),196+88*math.sin(math.radians(a)),32,5,a+180)}" fill="{T}"/>' for a in range(-90,270,72))
    return seta(0) + seta(180) + f'<clipPath id="ba"><circle cx="256" cy="196" r="84"/></clipPath><circle cx="256" cy="196" r="84" fill="url(#bola)"/><g clip-path="url(#ba)"><polygon points="{pol(256,196,31,5)}" fill="{T}"/>{gomos}</g><circle cx="256" cy="196" r="84" fill="none" stroke="{T}" stroke-width="13"/>'
def cristais():
    def g(x,y,k,a): return f'<g transform="translate({x} {y}) rotate({a}) scale({k})" stroke-linejoin="round"><path d="M0 -140 L64 -70 L48 100 L0 140 L-48 100 L-64 -70Z" fill="url(#gema)" stroke="{T}" stroke-width="16"/><path d="M0 -140 L-20 -56 L0 140 L-48 100 L-64 -70Z" fill="#fff" opacity=".35"/><path d="M-64 -70 L-20 -56 L64 -70 M-20 -56 L0 140" fill="none" stroke="{T}" stroke-width="8"/></g>'
    return g(150,226,.72,-24) + g(362,226,.72,24) + g(256,186,1.1,0)
def raio(): return ''.join(f'<path d="M{x} {y} H{x+w}" stroke="{T}" stroke-width="34" stroke-linecap="round"/><path d="M{x} {y} H{x+w}" stroke="#fff" stroke-width="14" stroke-linecap="round"/>' for x,y,w in ((92,136,90),(70,204,100),(100,272,70))) + f'<path d="M286 34 L172 214 H250 L214 344 L380 146 H290 L342 34Z" fill="url(#estrela)" stroke="{T}" stroke-width="17" stroke-linejoin="round"/><path d="M292 62 L212 190" stroke="#fff" stroke-width="13" stroke-linecap="round" opacity=".9"/>'
def escudo(): return f'<path d="M256 40 Q320 84 400 80 Q404 262 256 344 Q108 262 112 80 Q192 84 256 40Z" fill="url(#disco)" stroke="{T}" stroke-width="17" stroke-linejoin="round"/><path d="M256 72 Q312 106 372 106 Q370 244 256 310Z" fill="#fff" opacity=".22"/><g transform="translate(256 196) scale(.56) translate(-256 -190)">{chute()}</g>'
def emote(): return f'<circle cx="256" cy="194" r="142" fill="url(#ouro)" stroke="{T}" stroke-width="16"/><path d="M176 212 Q256 236 336 212 Q326 296 256 296 Q186 296 176 212Z" fill="#7a1230" stroke="{T}" stroke-width="13" stroke-linejoin="round"/><path d="M212 270 Q256 244 300 270 Q284 290 256 290 Q228 290 212 270Z" fill="#ff5f7a"/><path d="M128 142 H384 L372 176 Q352 208 318 196 Q286 184 274 158 H238 Q226 184 194 196 Q160 208 140 176Z" fill="{T}" stroke="{T}" stroke-width="10" stroke-linejoin="round"/><path d="M164 158 L188 176 M300 158 L324 176" stroke="#fff" stroke-width="11" stroke-linecap="round"/><path d="M160 112 Q184 78 224 68" stroke="#fff" stroke-width="13" fill="none" stroke-linecap="round"/>'
# nome do arquivo: (desenho, cor clara, cor escura, texto embaixo)
LOJA = {'equip-3':(time7,'#ffe27a','#d9820a','+3'), 'more-space':(mochila,'#8fd4ff','#1757b8','750'), 'supreme-aura':(aura,'#ff9ad8','#7d1280','AURA'), 'full-bundle':(presente,'#ffe98a','#d07800','BUNDLE'),
    'double-luck':(sorte,'#fff27a','#6fa312','x2'), 'triple-stars':(triplo,'#ff9fd0','#a3176a','x3'), 'double-power':(chute,'#ffb35c','#8e0f3c','x2'), 'perfect-kick':(alvo,'#c79bff','#4b1a9e','PERFECT'),
    'perfect-training':(treinoperfeito,'#8ff0b0','#0f7a52','PERFECT'), 'auto-kick':(auto,'#7cc4ff','#1a3fae','AUTO'), 'double-coins':(moedas,'#a5f59a','#0b6b4c','x2'), 'double-training':(treino,'#ffd27a','#b83a10','x2'),
    'double-crystals':(cristais,'#d9a8ff','#4a1599','x2'), 'double-speed':(raio,'#ffb06a','#c23a0a','x2'), 'double-rewards':(premios,'#9af2a4','#127a3a','x2'), 'streak-shield':(escudo,'#ffa0c0','#9c1650','SAFE'), 'emotes-vip':(emote,'#b6a0ff','#38189a','VIP')}
TIPOS = {'kick':(chute,'#ff8a5c','#a80f2a'), 'training':(treino,'#ffc65c','#c94a12'), 'cash':(moedas,'#7df08a','#0d7a45'), 'luck':(sorte,'#eaff70','#4f9a12'), 'all':(tudo,'#b98bff','#3a1690')}
def grad(i, a, b): return f'<linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
DEFS = grad('fogo','#ff9a2e','#ee2a3a')+grad('bola','#ffffff','#cfd6ea')+grad('aco','#f0f4ff','#8f9ab8')+grad('disco','#5aa8ff','#1c49c4')+grad('disco2','#ff7a7a','#c4202f')+grad('ouro','#ffe46b','#ff9d0a')+grad('folha','#8df25c','#1fa845')+grad('estrela','#fff08a','#ff9a12')+grad('letra','#ffffff','#ffe9a8')+grad('fita','#ff5470','#c4123a')+grad('gema','#8ff0ff','#7a3cf0')
def svg(tipo, vezes, direto, loja=False):
    f, claro, escuro = LOJA[tipo][:3] if loja else TIPOS[tipo]
    escrito = LOJA[tipo][3] if loja else f'x{vezes}'
    corpo_letra = {2:184, 3:160, 4:122, 6:90, 7:82}[len(escrito)]
    raios = ''.join(f'<path d="M256 220 L{256+520*math.cos(math.radians(a-6)):.0f} {220+520*math.sin(math.radians(a-6)):.0f} L{256+520*math.cos(math.radians(a+6)):.0f} {220+520*math.sin(math.radians(a+6)):.0f}Z" fill="#fff" opacity="{.10+.05*(vezes-2):.2f}"/>' for a in range(0,360,24))
    brilhos = ''.join(f'<polygon points="{estrela(x,y,r,.3,4)}" fill="#fff" stroke="{T}" stroke-width="5" stroke-linejoin="round"/>' for x,y,r in [(76,316,22),(436,316,22),(150,66,18),(368,62,18)][:max(0,vezes-1)])
    aro = f'<circle cx="256" cy="256" r="240" fill="none" stroke="{"url(#ouro)" if direto or loja else "#fff"}" stroke-width="{22 if direto or loja else 12}" opacity="{1 if direto or loja else .85}"/>'
    if direto or loja: aro += f'<circle cx="256" cy="256" r="227" fill="none" stroke="{T}" stroke-width="6"/>'
    txt = f'<text x="256" y="{446 if corpo_letra > 170 else 436 if corpo_letra > 150 else 420}" font-size="{corpo_letra}" text-anchor="middle" fill="url(#letra)" stroke="{T}" stroke-width="34" paint-order="stroke" stroke-linejoin="round">{escrito}</text>'
    fita = f'<g transform="rotate(-4 256 74)"><path d="M150 46 L128 78 L150 110 H362 L384 78 L362 46Z" fill="url(#fita)" stroke="{T}" stroke-width="11" stroke-linejoin="round"/><text x="256" y="100" font-size="58" text-anchor="middle" fill="#fff" stroke="{T}" stroke-width="10" paint-order="stroke" stroke-linejoin="round" letter-spacing="3">MAX</text></g>' if direto else ''
    corpo = f'<g transform="translate({256*.1:.1f} {52 if direto else 26}) scale(.9)">{f()}</g>'
    return f'<svg width="512" height="512" viewBox="0 0 512 512" font-family="LG"><defs>{DEFS}<radialGradient id="f"><stop offset="0" stop-color="{claro}"/><stop offset="1" stop-color="{escuro}"/></radialGradient></defs><rect width="512" height="512" fill="url(#f)"/>{raios}{aro}{corpo}{brilhos}{txt}{fita}</svg>'
so_loja = sys.argv[4:5] == ['loja']
itens = [(t,3,0,True) for t in LOJA] if so_loja else [(t,v,d,False) for t in TIPOS for v,d in ((2,0),(3,0),(4,0),(5,0),(5,1))]
with tempfile.TemporaryDirectory() as tmp:
    tmp = pathlib.Path(tmp)
    # cada desenho num iframe proprio, para os ids dos degrades nao se misturarem
    estilo = f'<style>@font-face{{font-family:LG;src:url("{fonte.as_uri()}")}}*{{margin:0}}svg{{display:block}}</style>'
    for i, it in enumerate(itens): (tmp/f'{i}.html').write_text(estilo+svg(*it), encoding='utf8')
    (tmp/'todos.html').write_text('<style>*{margin:0;border:0}body{width:2560px;font-size:0}iframe{width:512px;height:512px}</style>'+''.join(f'<iframe src="{i}.html"></iframe>' for i in range(len(itens))), encoding='utf8')
    subprocess.run([chrome,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files',f'--user-data-dir={tmp/"perfil"}','--force-device-scale-factor=1','--window-size=2560,2700','--virtual-time-budget=4000',f'--screenshot={tmp/"todos.png"}',(tmp/'todos.html').as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
    im = Image.open(tmp/'todos.png').convert('RGB'); im.load()
saida.mkdir(parents=True, exist_ok=True)
for i,(t,v,d,loja) in enumerate(itens):
    x, y = i%5*512, i//5*512
    im.crop((x,y,x+512,y+512)).save(saida/(f'{t}.png' if loja else f'{t}-x{v}{"-max" if d else ""}.png'), optimize=True)
print(len(itens), 'imagens em', saida)
