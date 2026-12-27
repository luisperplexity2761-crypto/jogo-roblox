# Desenha as 16 badges do Index (512 x 512), no mesmo estilo dos passes. Desenhos proprios.
# Uso: python desenhar_badges.py <pasta de saida> <LuckiestGuy-Regular.ttf> <chrome.exe>
# O Roblox corta em circulo: o que importa fica longe dos cantos.
import math, pathlib, subprocess, sys, tempfile
from PIL import Image, ImageDraw
saida, fonte, chrome = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2]).resolve(), sys.argv[3]
T = '#0c0c1e'
S = f'stroke="{T}" stroke-width="13" stroke-linejoin="round" stroke-linecap="round"'
def p(r, a, cx=256, cy=210): return cx+r*math.cos(math.radians(a)), cy+r*math.sin(math.radians(a))
def pol(cx, cy, r, n, giro=-90): return ' '.join('%.1f,%.1f' % p(r, giro+360*i/n, cx, cy) for i in range(n))
def estrela(cx, cy, r, k=.48, n=5): return ' '.join('%.1f,%.1f' % p(r if i % 2 == 0 else r*k, -90+180*i/n, cx, cy) for i in range(2*n))
def grad(i, a, b): return f'<linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'

def bola(cx=256, cy=210, r=104):
    g = ''
    for a in range(-90, 270, 72):
        x, y = p(r*1.04, a, cx, cy); x1, y1 = p(r*.34, a, cx, cy); x2, y2 = p(r*.76, a, cx, cy)
        g += f'<polygon points="{pol(x,y,r*.39,5,a+180)}" fill="{T}"/><line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{T}" stroke-width="7"/>'
    return f'<clipPath id="b"><circle cx="{cx}" cy="{cy}" r="{r}"/></clipPath><circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#branco)"/><g clip-path="url(#b)"><polygon points="{pol(cx,cy,r*.37,5)}" fill="{T}"/>{g}</g><circle cx="{cx}" cy="{cy}" r="{r}" fill="none" {S}/>'
def praia():
    raios = ''.join('<line x1="%.0f" y1="%.0f" x2="%.0f" y2="%.0f" stroke="#ffe45c" stroke-width="20" stroke-linecap="round"/>' % (*p(76, a, 340, 130), *p(100, a, 340, 130)) for a in range(0, 360, 45))
    return f'{raios}<circle cx="340" cy="130" r="60" fill="url(#ouro)" {S}/><path d="M222 316 L262 150" stroke="{T}" stroke-width="30" stroke-linecap="round"/><path d="M222 316 L262 150" stroke="#fff" stroke-width="10" stroke-linecap="round"/><path d="M120 208 C140 110 270 60 380 220 Q340 196 312 224 Q280 184 244 210 Q206 172 176 200 Q146 182 120 208Z" fill="url(#verm)" {S}/><path d="M244 210 Q240 130 262 112 Q300 150 312 224 Q280 184 244 210Z" fill="#fff" {S}/><ellipse cx="256" cy="322" rx="140" ry="24" fill="#ffd98a" {S}/>'
def neve():
    b = ''
    for w, c in ((44, T), (18, '#fff')):
        for a in range(0, 360, 60):
            b += f'<g transform="rotate({a} 256 206)" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" fill="none"><path d="M256 206 V84 M222 104 L256 136 L290 104 M230 146 L256 168 L282 146"/></g>'
    return b
def vulcao():
    return f'<circle cx="176" cy="104" r="20" fill="url(#lava)" {S}/><circle cx="352" cy="92" r="24" fill="url(#lava)" {S}/><path d="M214 160 C196 104 244 110 236 58 C286 84 268 112 288 104 C322 120 308 150 300 160Z" fill="url(#lava)" {S}/><path d="M104 326 L206 152 H306 L408 326Z" fill="url(#rocha)" {S}/><path d="M206 152 H306 L324 184 Q306 230 292 192 Q276 280 252 204 Q226 256 220 196 L190 180Z" fill="url(#lava)" {S}/>'
def planeta():
    return f'<circle cx="256" cy="206" r="100" fill="url(#roxo)" {S}/><path d="M166 178 Q256 204 344 158 M160 230 Q250 262 352 214" stroke="#e7c8ff" stroke-width="14" fill="none" stroke-linecap="round" opacity=".7"/><g transform="rotate(-18 256 206)"><path d="M160 186 C40 196 60 262 256 262 C452 262 472 196 352 186" fill="none" stroke="{T}" stroke-width="46" stroke-linecap="round"/><path d="M160 186 C40 196 60 262 256 262 C452 262 472 196 352 186" fill="none" stroke="#ffd35c" stroke-width="20" stroke-linecap="round"/></g>'
def doce():
    # pirulito em espiral
    esp = ' '.join('%.1f,%.1f' % p(6+92*i/90, i*10, 256, 172) for i in range(91))
    return f'<path d="M256 270 V340" stroke="{T}" stroke-width="38" stroke-linecap="round"/><path d="M256 270 V340" stroke="#fff" stroke-width="14" stroke-linecap="round"/><circle cx="256" cy="172" r="112" fill="#fff" {S}/><polyline points="{esp}" fill="none" stroke="#ff4fa3" stroke-width="25" stroke-linecap="round" stroke-linejoin="round"/><circle cx="256" cy="172" r="112" fill="none" {S}/>'
def coroa(g='ouro', joia='#ff4d6d'):
    return f'<path d="M116 290 L94 122 L180 190 L256 74 L332 190 L418 122 L396 290Z" fill="url(#{g})" {S}/><rect x="112" y="280" width="288" height="48" rx="14" fill="url(#{g})" {S}/><circle cx="256" cy="304" r="14" fill="{joia}" stroke="{T}" stroke-width="7"/><circle cx="180" cy="304" r="11" fill="#5ad1ff" stroke="{T}" stroke-width="7"/><circle cx="332" cy="304" r="11" fill="#5ad1ff" stroke="{T}" stroke-width="7"/><circle cx="94" cy="118" r="20" fill="url(#{g})" {S}/><circle cx="418" cy="118" r="20" fill="url(#{g})" {S}/><circle cx="256" cy="72" r="22" fill="{joia}" {S}/>'
def cartas(g, n):
    # leque de figurinhas: quanto mais raro, mais estrelas
    fundo = ''.join(f'<rect x="176" y="86" width="160" height="220" rx="20" fill="url(#{g})" {S} transform="rotate({a} 256 330)"/>' for a in (-20, 20))
    pos = {1: [(256, 196, 58)], 2: [(256, 146, 40), (256, 236, 40)], 3: [(256, 134, 36), (222, 222, 36), (290, 222, 36)], 4: [(222, 150, 34), (290, 150, 34), (222, 236, 34), (290, 236, 34)], 5: [(216, 140, 30), (296, 140, 30), (256, 194, 34), (216, 250, 30), (296, 250, 30)]}[n]
    es = ''.join(f'<polygon points="{estrela(x,y,r)}" fill="url(#ouro)" stroke="{T}" stroke-width="9" stroke-linejoin="round"/>' for x, y, r in pos)
    return fundo + f'<rect x="170" y="78" width="172" height="236" rx="22" fill="url(#{g})" {S}/><rect x="186" y="94" width="140" height="204" rx="12" fill="#fff" opacity=".28"/>{es}'
def secreto():
    return f'<rect x="150" y="70" width="212" height="252" rx="28" fill="url(#preto)" {S}/><rect x="168" y="88" width="176" height="216" rx="16" fill="none" stroke="#3cffc8" stroke-width="7"/><text x="256" y="272" font-size="210" text-anchor="middle" fill="#3cffc8" stroke="{T}" stroke-width="22" paint-order="stroke" stroke-linejoin="round">?</text>'
def trofeu():
    return f'<path d="M168 104 H112 Q104 208 196 214 M344 104 H400 Q408 208 316 214" fill="none" stroke="{T}" stroke-width="44" stroke-linecap="round"/><path d="M168 104 H112 Q104 208 196 214 M344 104 H400 Q408 208 316 214" fill="none" stroke="#ffc22e" stroke-width="19" stroke-linecap="round"/><path d="M158 72 H354 Q354 232 256 248 Q158 232 158 72Z" fill="url(#ouro)" {S}/><rect x="236" y="244" width="40" height="42" fill="url(#ouro)" {S}/><rect x="182" y="284" width="148" height="44" rx="12" fill="url(#ouro)" {S}/><polygon points="{estrela(256,146,48)}" fill="#fff6c8" stroke="{T}" stroke-width="9" stroke-linejoin="round"/>'
def diamante():
    return f'<path d="M162 96 H350 L422 178 L256 336 L90 178Z" fill="url(#gelo)" {S}/><path d="M90 178 H422 M162 96 L196 178 L256 336 L316 178 L350 96 M196 178 L256 96 L316 178" fill="none" stroke="{T}" stroke-width="9" stroke-linejoin="round"/><path d="M130 160 L166 118" stroke="#fff" stroke-width="13" stroke-linecap="round"/>'
def impossivel():
    asa = f'<path d="M190 214 C110 90 30 120 40 160 C20 176 40 210 62 214 C52 240 82 264 104 258 C116 284 160 282 190 262Z" fill="url(#branco)" {S}/>'
    return asa + f'<g transform="translate(512 0) scale(-1 1)">{asa}</g><g transform="translate(51 26) scale(.8)">{coroa("arco","#ff3fb4")}</g>'

ITENS = [ # arquivo, letreiro, desenho, claro, escuro, destaque (0 comum, 1 dourado, 2 arco-iris)
 ('campo1','FIELD',bola,'#a6f58a','#17803c',0), ('campo2','BEACH',praia,'#7fe3ff','#1477c9',0), ('campo3','SNOW',neve,'#a9ecff','#2a6fd0',0),
 ('campo4','VOLCANO',vulcao,'#ff9d5c','#8a1420',0), ('campo5','GALAXY',planeta,'#a184ff','#2a1070',0), ('campo6','KINGDOM',coroa,'#ffd77a','#a3480f',0), ('campo7','CANDY',doce,'#ffc4e4','#d8327f',0),
 ('comum','COMMON',lambda: cartas('cinza',1),'#dfe6f3','#66738f',0), ('raro','RARE',lambda: cartas('azul',2),'#7cc4ff','#134aa8',0), ('epico','EPIC',lambda: cartas('roxo',3),'#d29bff','#5a1aa8',0),
 ('lendario','LEGENDARY',lambda: cartas('laranja',4),'#ffe08a','#c76a08',0), ('mitico','MYTHIC',lambda: cartas('verm',5),'#ff8f9f','#94103a',0),
 ('secreto','SECRET',secreto,'#4fffd0','#06463f',1), ('gold','GOLD',trofeu,'#fff0a0','#c47a06',1), ('diamond','DIAMOND',diamante,'#b8f6ff','#1573c4',1), ('impossivel','IMPOSSIBLE',impossivel,'#7b3cff','#120622',2)]
DEFS = ''.join(grad(*g) for g in [('branco','#ffffff','#cfd6ea'),('ouro','#ffe46b','#ff9d0a'),('verm','#ff7a7a','#d01f3c'),('lava','#ffe45c','#ff3d1f'),('rocha','#8a5a52','#4a2630'),('roxo','#c98bff','#6420c8'),('cinza','#f4f7ff','#9aa6c0'),('azul','#6cc0ff','#1f62d8'),('laranja','#ffd25c','#f07a12'),('preto','#3a4152','#151824'),('gelo','#e8fdff','#3fc4ff'),('letra','#ffffff','#ffe9a8')])
DEFS += '<linearGradient id="arco">' + ''.join(f'<stop offset="{i/5}" stop-color="{c}"/>' for i, c in enumerate(['#ff4d6d','#ffb02e','#f8f25c','#4be07a','#43b8ff','#c36bff'])) + '</linearGradient>'
def svg(nome, letreiro, f, claro, escuro, destaque):
    raios = ''.join('<path d="M256 220 L%.0f %.0f L%.0f %.0fZ" fill="#fff" opacity="%.2f"/>' % (*p(520, a-6, 256, 220), *p(520, a+6, 256, 220), .13+.05*destaque) for a in range(0, 360, 24))
    brilhos = ''.join(f'<polygon points="{estrela(x,y,r,.3,4)}" fill="#fff" stroke="{T}" stroke-width="5" stroke-linejoin="round"/>' for x, y, r in [(82,300,20),(430,300,20),(136,70,16),(376,66,16)])
    cor = ('#fff', 'url(#ouro)', 'url(#arco)')[destaque]
    aro = f'<circle cx="256" cy="256" r="240" fill="none" stroke="{cor}" stroke-width="{22 if destaque else 12}"/>' + (f'<circle cx="256" cy="256" r="226" fill="none" stroke="{T}" stroke-width="6"/>' if destaque else '')
    n = len(letreiro); tam = 104 if n <= 5 else 86 if n <= 7 else 70 if n <= 9 else 62
    txt = f'<text x="256" y="{400+tam*.36:.0f}" font-size="{tam}" text-anchor="middle" fill="{"url(#arco)" if destaque == 2 else "url(#letra)"}" stroke="{T}" stroke-width="{tam*.24:.0f}" paint-order="stroke" stroke-linejoin="round">{letreiro}</text>'
    return f'<svg width="512" height="512" viewBox="0 0 512 512" font-family="LG"><defs>{DEFS}<radialGradient id="f"><stop offset="0" stop-color="{claro}"/><stop offset="1" stop-color="{escuro}"/></radialGradient></defs><rect width="512" height="512" fill="url(#f)"/>{raios}{aro}<g transform="translate(20 22) scale(.92)">{f()}</g>{brilhos}{txt}</svg>'
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
    tmp = pathlib.Path(tmp)
    estilo = f'<style>@font-face{{font-family:LG;src:url("{fonte.as_uri()}")}}*{{margin:0}}svg{{display:block}}</style>'
    for i, it in enumerate(ITENS): (tmp/f'{i}.html').write_text(estilo+svg(*it), encoding='utf8')
    (tmp/'todos.html').write_text('<style>*{margin:0;border:0}body{width:2560px;font-size:0}iframe{width:512px;height:512px}</style>'+''.join(f'<iframe src="{i}.html"></iframe>' for i in range(len(ITENS))), encoding='utf8')
    subprocess.run([chrome,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files',f'--user-data-dir={tmp/"perfil"}','--force-device-scale-factor=1','--window-size=2560,2212','--virtual-time-budget=4000',f'--screenshot={tmp/"todos.png"}',(tmp/'todos.html').as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=45)
    im = Image.open(tmp/'todos.png').convert('RGB'); im.load()
saida.mkdir(parents=True, exist_ok=True)
folha, mascara = Image.new('RGB', (1280, 1024), '#20222c'), Image.new('L', (512, 512), 0)
ImageDraw.Draw(mascara).ellipse((0, 0, 511, 511), fill=255)
for i, it in enumerate(ITENS):
    x, y = i % 5*512, i//5*512
    q = im.crop((x, y, x+512, y+512)); q.save(saida/f'{it[0]}.png', optimize=True)
    folha.paste(q.resize((250, 250)), (i % 5*256+3, i//5*256+3), mascara.resize((250, 250)))
if len(sys.argv) > 4: folha.save(sys.argv[4])
print(len(ITENS), 'badges em', saida)
