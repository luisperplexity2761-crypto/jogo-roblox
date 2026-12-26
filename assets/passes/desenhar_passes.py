# Desenha as 25 imagens dos passes de boost (512 x 512). Desenhos proprios, sem usar os icones do kit.
# Uso: python desenhar_passes.py <pasta de saida> <LuckiestGuy-Regular.ttf> <chrome.exe>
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
TIPOS = {'kick':(chute,'#ff8a5c','#a80f2a'), 'training':(treino,'#ffc65c','#c94a12'), 'cash':(moedas,'#7df08a','#0d7a45'), 'luck':(sorte,'#eaff70','#4f9a12'), 'all':(tudo,'#b98bff','#3a1690')}
def grad(i, a, b): return f'<linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
DEFS = grad('fogo','#ff9a2e','#ee2a3a')+grad('bola','#ffffff','#cfd6ea')+grad('aco','#f0f4ff','#8f9ab8')+grad('disco','#5aa8ff','#1c49c4')+grad('disco2','#ff7a7a','#c4202f')+grad('ouro','#ffe46b','#ff9d0a')+grad('folha','#8df25c','#1fa845')+grad('estrela','#fff08a','#ff9a12')+grad('letra','#ffffff','#ffe9a8')+grad('fita','#ff5470','#c4123a')
def svg(tipo, vezes, direto):
    f, claro, escuro = TIPOS[tipo]
    raios = ''.join(f'<path d="M256 220 L{256+520*math.cos(math.radians(a-6)):.0f} {220+520*math.sin(math.radians(a-6)):.0f} L{256+520*math.cos(math.radians(a+6)):.0f} {220+520*math.sin(math.radians(a+6)):.0f}Z" fill="#fff" opacity="{.10+.05*(vezes-2):.2f}"/>' for a in range(0,360,24))
    brilhos = ''.join(f'<polygon points="{estrela(x,y,r,.3,4)}" fill="#fff" stroke="{T}" stroke-width="5" stroke-linejoin="round"/>' for x,y,r in [(76,316,22),(436,316,22),(150,66,18),(368,62,18)][:max(0,vezes-1)])
    aro = f'<circle cx="256" cy="256" r="240" fill="none" stroke="{"url(#ouro)" if direto else "#fff"}" stroke-width="{22 if direto else 12}" opacity="{1 if direto else .85}"/>'
    if direto: aro += f'<circle cx="256" cy="256" r="227" fill="none" stroke="{T}" stroke-width="6"/>'
    txt = f'<text x="256" y="446" font-size="184" text-anchor="middle" fill="url(#letra)" stroke="{T}" stroke-width="34" paint-order="stroke" stroke-linejoin="round">x{vezes}</text>'
    fita = f'<g transform="rotate(-4 256 74)"><path d="M150 46 L128 78 L150 110 H362 L384 78 L362 46Z" fill="url(#fita)" stroke="{T}" stroke-width="11" stroke-linejoin="round"/><text x="256" y="100" font-size="58" text-anchor="middle" fill="#fff" stroke="{T}" stroke-width="10" paint-order="stroke" stroke-linejoin="round" letter-spacing="3">MAX</text></g>' if direto else ''
    corpo = f'<g transform="translate({256*.1:.1f} {52 if direto else 26}) scale(.9)">{f()}</g>'
    return f'<svg width="512" height="512" viewBox="0 0 512 512" font-family="LG"><defs>{DEFS}<radialGradient id="f"><stop offset="0" stop-color="{claro}"/><stop offset="1" stop-color="{escuro}"/></radialGradient></defs><rect width="512" height="512" fill="url(#f)"/>{raios}{aro}{corpo}{brilhos}{txt}{fita}</svg>'
itens = [(t,v,d) for t in TIPOS for v,d in ((2,0),(3,0),(4,0),(5,0),(5,1))]
with tempfile.TemporaryDirectory() as tmp:
    tmp = pathlib.Path(tmp)
    # cada desenho num iframe proprio, para os ids dos degrades nao se misturarem
    estilo = f'<style>@font-face{{font-family:LG;src:url("{fonte.as_uri()}")}}*{{margin:0}}svg{{display:block}}</style>'
    for i, it in enumerate(itens): (tmp/f'{i}.html').write_text(estilo+svg(*it), encoding='utf8')
    (tmp/'todos.html').write_text('<style>*{margin:0;border:0}body{width:2560px;font-size:0}iframe{width:512px;height:512px}</style>'+''.join(f'<iframe src="{i}.html"></iframe>' for i in range(len(itens))), encoding='utf8')
    subprocess.run([chrome,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files',f'--user-data-dir={tmp/"perfil"}','--force-device-scale-factor=1','--window-size=2560,2700','--virtual-time-budget=4000',f'--screenshot={tmp/"todos.png"}',(tmp/'todos.html').as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
    im = Image.open(tmp/'todos.png').convert('RGB'); im.load()
saida.mkdir(parents=True, exist_ok=True)
for i,(t,v,d) in enumerate(itens):
    x, y = i%5*512, i//5*512
    im.crop((x,y,x+512,y+512)).save(saida/f'{t}-x{v}{"-max" if d else ""}.png', optimize=True)
print(len(itens), 'imagens em', saida)
