-- CampoSecreto | cenário local da segunda metade. G é o ponto alto G2.
-- AJUSTE AQUI -------------------------------------------------------------
local rgb = Color3.fromRGB
local VERDE,CLARO = rgb(47,133,65),rgb(54,144,70)
local CAL,ACO,NOITE = rgb(240,244,239),rgb(89,105,129),rgb(13,20,36)
local GELO,AZUL,OURO = rgb(205,232,255),rgb(28,114,190),rgb(254,179,58)
local SEMENTE,LOTE,LIMITE = 741,108,4000
local POTENCIA,ONDA = 1,2.8
local SOL,TORRES,RECORTE = 1.8,3.1,0.7 -- luz geral, refletores e contorno dos jogadores: maior = mais claro (acima disso a pele e a camisa estouram)
local PASSO = 1/30
-- FIM DOS AJUSTES ---------------------------------------------------------
local CampoSecreto = {}
CampoSecreto.__index = CampoSecreto
local Lighting = game:GetService("Lighting")
local V,CF,A = Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos,rad = math.pi,math.sin,math.cos,math.rad
local liso,neon,grama = Enum.Material.SmoothPlastic,Enum.Material.Neon,Enum.Material.Grass
local cilindro,bola = Enum.PartType.Cylinder,Enum.PartType.Ball
local function rampa(t,a,b)
	local u = math.clamp((t-a)/math.max(0.0001,b-a),0,1)
	return u*u*(3-2*u)
end

local function grupo(pai, nome)
	local f = Instance.new("Folder")
	f.Name, f.Parent = nome, pai
	return f
end


-- A montagem roda em uma tarefa única. Depois de cada espera, conferir o dono
-- antes de encostar em qualquer instância. Não há conexão de atualização própria.
local function gastar(self,n)
	if self.itens+n>LOTE or os.clock()-self.inicioLote>0.0035 then
		task.wait()
		self.itens,self.inicioLote = 0,os.clock()
	end
	if not self.raiz or not self.raiz.Parent then error("montagem interrompida",0) end
	self.itens = self.itens+n
end

local function seguro(p)
	p.Anchored,p.CastShadow = true,false
	p.CanCollide,p.CanTouch,p.CanQuery = false,false,false
	p.LocalTransparencyModifier = 0
end

local function novo(g,classe,pai,nome)
	gastar(g,1)
	local p = Instance.new(classe)
	p.Name,p.Parent = nome,pai
	return p
end


-- Todas as CFrames de desenho são locais ao centro da primeira linha de gol.
local function parte(g,nome,cf,w,h,d,cor,mat,forma)
	assert(g.total<LIMITE,"Orçamento em "..nome)
	local p = novo(g,"Part",g.pasta,nome)
	seguro(p)
	p.TopSurface,p.BottomSurface = Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Material,p.Color,p.Shape = mat or liso,cor,forma or Enum.PartType.Block
	p.Size,p.CFrame = V(w,h,d),g.base*cf
	g.total = g.total+1
	return p
end

local function secao(g,nome)
	g.pasta = novo(g,"Folder",g.mundo,nome)
	g.etapa = g.total
end

local function contar(g,nome)
	g.pecas[nome] = g.total-g.etapa
end

local function haste(g,nome,base,a,b,esp,cor)
	local cf = CFrame.lookAt((a+b)*0.5,b)*A(0,pi/2,0)
	return parte(g,nome,base*cf,(a-b).Magnitude,esp,esp,cor,liso,cilindro)
end

local function filho(p,n)
	if p then return p:FindFirstChild(n) end
	return nil
end

-- Uma pasta pode conter vários conjuntos bem distantes.
-- Nesse caso usamos um conjunto vizinho da âncora, sem encolher o estádio inteiro.
local function fonte(self,obj,raio,indice)
	if not obj then return nil end
	local partes = {}
	if obj:IsA("BasePart") then table.insert(partes,obj) end
	for _,p in ipairs(obj:GetDescendants()) do
		gastar(self,1)
		if p:IsA("BasePart") then table.insert(partes,p) end
	end
	if #partes==0 then return nil end
	if raio then
		local centro = partes[1+((indice or 0)%#partes)].Position
		local vizinhas = {}
		for _,p in ipairs(partes) do
			local d = p.Position-centro
			if d.X*d.X+d.Z*d.Z<=raio*raio then table.insert(vizinhas,p) end
		end
		partes = vizinhas
	end
	return {partes=partes,nome=obj.Name,frente=0}
end

local function amostra(self,pai,nome,limite)
	local lista = {}
	if pai and filho(pai,nome) then
		local filhos = pai:GetChildren()
		local passo = math.max(1,math.floor(#filhos/limite))
		for i=1,#filhos,passo do
			if filhos[i].Name==nome and #lista<limite then
				local f = fonte(self,filhos[i])
				if f then table.insert(lista,f) end
			end
		end
		if #lista==0 then
			local f = fonte(self,filho(pai,nome))
			if f then table.insert(lista,f) end
		end
	end
	return lista
end

local function escolher(lista,i)
	if #lista>0 then return lista[1+(i-1)%#lista] end
	return nil
end

local function catalogo(self)
	local cinco = filho(filho(workspace,"ChuteDeAuraAreas"),"Campo5")
	local estadio = filho(cinco,"Estadio")
	local a = {}
	a.pessoas = amostra(self,filho(cinco,"Torcida"),"Torcedor",48)
	a.fotos = amostra(self,estadio,"Fotografo",4)
	a.escanteio = fonte(self,filho(estadio,"Escanteio"),4)
	a.banco = fonte(self,filho(estadio,"Bancos") or filho(filho(workspace,"ChuteDeAuraArena"),"Bancos"),16)
	-- Os espectadores de Campo5 já estão girados para o campo. Desfazer o lado
	-- original antes de assentá-los nas novas fileiras. Nenhum X de ilha fixo.
	local xmin,xmax,zmin,zmax = math.huge,-math.huge,math.huge,-math.huge
	for _,f in ipairs(a.pessoas) do
		local p = f.partes[1].Position
		xmin,xmax = math.min(xmin,p.X),math.max(xmax,p.X)
		zmin,zmax = math.min(zmin,p.Z),math.max(zmax,p.Z)
	end
	for _,f in ipairs(a.pessoas) do
		local p = f.partes[1].Position
		if p.Z<zmin+13 and math.abs(p.X-(xmin+xmax)*0.5)<(xmax-xmin)*0.37 then
			f.frente = 0
		else
			f.frente = p.X>(xmin+xmax)*0.5 and -90 or 90
		end
	end
	return a
end

-- Somente geometria, sem copiar a pasta inteira. A cópia fica fora do DataModel
-- até estar limpa. A lista de permissão também exclui luzes, efeitos, vínculos,
-- scripts, sons, prompts, textos e interfaces em qualquer nível.
local function limpar(p)
	seguro(p)
	for _,tag in ipairs(p:GetTags()) do p:RemoveTag(tag) end
	for _,d in ipairs(p:GetChildren()) do
		if d:IsA("DataModelMesh") or d:IsA("SurfaceAppearance") then
			for _,tag in ipairs(d:GetTags()) do d:RemoveTag(tag) end
			d:ClearAllChildren()
		else
			d:Destroy()
		end
	end
end

-- Caixa de encaixe local centrada em X e Z. O Y recebido é a base, não o pivô.
-- Limitar o retângulo já girado protege o caminho mesmo com uma fonte maior.
local function copiar(g,f,x,y,z,w,h,d,yaw)
	local self = g
	gastar(self,1)
	local modelo = Instance.new("Model")
	self.provisorio = modelo
	modelo.Name = f.nome
	local pecas = {}
	for _,original in ipairs(f.partes) do
		local custo = 1+#original:GetDescendants()
		if custo>LOTE then return false end
		gastar(self,custo)
		if not original.Parent then return false end
		local p = original:Clone()
		if not p then return false end
		p.Parent = modelo
		limpar(p)
		table.insert(pecas,p)
	end
	local caixa,tam = modelo:GetBoundingBox()
	if f.nome=="Bancos" and tam.Z>tam.X then yaw=yaw-90 end
	local ang = rad(yaw-f.frente)
	local co,si = math.abs(cos(ang)),math.abs(sin(ang))
	-- Peças avulsas também entram no Model vazio, com caixa orientada pelo mundo.
	local k = math.min(w/(tam.X*co+tam.Z*si),h/tam.Y,d/(tam.Z*co+tam.X*si))
	if k<0.035 or k>80 then return false end
	modelo:ScaleTo(k)
	caixa,tam = modelo:GetBoundingBox()
	if tam.X*co+tam.Z*si>w+0.025 or tam.Z*co+tam.X*si>d+0.025 or tam.Y>h+0.025 then
		return false
	end
	local base = g.base*CF(x,y,z)*A(0,ang,0)
	modelo:PivotTo(base*CF(0,tam.Y/2,0)*caixa:ToObjectSpace(modelo:GetPivot()))
	modelo.Parent = g.pasta
	self.provisorio = nil
	g.total,g.clonadas = g.total+#pecas,g.clonadas+#pecas
	return modelo,tam.Y
end

local function inserir(g,f,x,y,z,w,h,d,yaw,limite)
	if not f or f.indisponivel or g.total+#f.partes>math.min(limite or LIMITE,LIMITE) then return false end
	local ok,feito,altura = pcall(copiar,g,f,x,y,z,w,h,d,yaw)
	local self = g
	if self.provisorio then
		self.provisorio:Destroy()
		self.provisorio = nil
	end
	if not self.raiz or not self.raiz.Parent then error("montagem interrompida",0) end
	if not feito or not ok then
		f.indisponivel = true
		self.falhas = self.falhas+1
		return false
	end
	return feito,altura
end


-- Cal a 0,03 stud da grama. Os arcos são cordas com leve sobreposição.
local function arco(g,base,cx,cz,r,a,b,n)
	local passo = (b-a)/n
	for i=1,n do
		local t = a+(i-0.5)*passo
		local cf = base*CF(cx+r*sin(t),0.027,cz+r*cos(t))*A(0,t,0)
		parte(g,"Cal",cf,2*r*sin(passo/2)+0.045,0.025,0.35,CAL)
	end
end

local function gramado(g)
	secao(g,"Gramado")
	local rng = g.rng
	parte(g,"Subsolo",CF(0,-6.06,175),660,12,780,rgb(25,43,42),grama)
	parte(g,"Escape",CF(0,-0.55,175),270,1.06,396,VERDE,grama)
	for i=0,19 do
		parte(g,"Corte",CF(0,-0.24,(i+0.5)*17.5),226,0.48,17.5,i%2==0 and CLARO or VERDE,grama)
	end
	parte(g,"Meio",CF(0,0.022,175),226,0.025,0.35,CAL)
	arco(g,CF(),0,175,30.5,0,2*pi,64)
	for k=0,1 do
		local b = CF(0,0,k*350)*A(0,k*pi,0)
		parte(g,"Fundo",b*CF(0,0.024,0),226.35,0.026,0.35,CAL)
		parte(g,"Lateral",b*CF(113,0.022,175),0.35,0.025,350,CAL)
		for _,area in ipairs({{134,55},{61,18}}) do
			local w,d = area[1],area[2]
			parte(g,"Area",b*CF(0,0.023,d),w+0.35,0.025,0.35,CAL)
			for s=-1,1,2 do
				parte(g,"Area",b*CF(s*w/2,0.021,d/2),0.35,0.025,d,CAL)
			end
		end
		local ang = math.acos((55-36.7)/30.5)
		arco(g,b,0,36.7,30.5,-ang,ang,24)
		for s=-1,1,2 do
			arco(g,b,113*s,0,3.33,math.min(0,-s*pi/2),math.max(0,-s*pi/2),10)
		end
		parte(g,"Penalti",b*CF(0,0.026,36.7)*A(0,0,pi/2),0.03,0.8,0.8,CAL,liso,cilindro)
		for i=1,30 do
			local x,z = rng:NextNumber(-14,14),rng:NextNumber(0.4,9)
			if i%4==0 then x,z=x*0.25,z*0.55+34 end
			local p = parte(g,"Desgaste",b*CF(x,0.006,z)*A(0,i*2.3,0),rng:NextNumber(0.3,2.4),0.014,0.13+i%5*0.09,rgb(147,134,68),grama)
			p.Transparency = 0.52+i%4*0.08
		end
	end
	parte(g,"Centro",CF(0,0.024,175)*A(0,0,pi/2),0.03,0.8,0.8,CAL,liso,cilindro)
	for _,alvo in ipairs({{0,75},{-4,60},{5,44},{-4,29},{104,14}}) do
		for j=1,10 do
			local b = CF(alvo[1]+rng:NextNumber(-6,6),0,alvo[2]+rng:NextNumber(-5,5))*A(0,j*2.4,0)
			for i=-1,1 do
				parte(g,"Folha",b*CF(i*0.07,0.055,0)*A(0,0,-i*0.45),0.042,rng:NextNumber(0.12,0.23),0.064,i==0 and rgb(95,165,63) or VERDE,grama)
			end
		end
	end
	contar(g,"gramado")
end

-- Rede de caixa. Fios finos sobre uma grade de controle compartilhada:
-- todas as interseções internas usam a mesma interpolação bilinear.
local function fio(g,b,a,c)
	local p = parte(g,"Fio",b*CFrame.lookAt((a+c)*0.5,c),0.041,0.041,(a-c).Magnitude+0.012,GELO)
	p.Transparency = 0.19
	return p
end

local NX,NY = 9,4 -- divisores de 36 e 12 para que os nós coincidam nos cruzamentos
local function fundoRede(g,b,k)
	for j=0,12 do
		local y = j*8.1/12
		local n = k==0 and NX or 1
		for i=1,n do
			local x = 24.4*(i-1)/n-12.2
			local p = fio(g,b,V(x,y,-6),V(x+24.4/n,y,-6))
			if k==0 and j>0 and j<12 then
				table.insert(g.fios,{p=p,x=i-1,y=j*NY/12,dx=1,dy=0})
			end
		end
		for s=-1,1,2 do fio(g,b,V(s*12.2,y,0),V(s*12.2,y,-6)) end
	end
	for i=0,36 do
		local x = i*24.4/36-12.2
		local n = k==0 and NY or 1
		for j=1,n do
			local y = (j-1)*8.1/n
			local p = fio(g,b,V(x,y,-6),V(x,y+8.1/n,-6))
			if k==0 and i>0 and i<36 then
				table.insert(g.fios,{p=p,x=i*NX/36,y=j-1,dx=0,dy=1})
			end
		end
		fio(g,b,V(x,8.1,0),V(x,8.1,-6))
	end
	for i=1,8 do
		local z = -6*i/9
		fio(g,b,V(-12.2,8.1,z),V(12.2,8.1,z))
		for s=-1,1,2 do fio(g,b,V(s*12.2,0,z),V(s*12.2,8.1,z)) end
	end
end

local function gols(g)
	secao(g,"Gols")
	for k=0,1 do
		local b = CF(0,0,350*k)*A(0,pi*k,0)
		local gol = k==0 and g.gol or novo(g,"Model",g.pasta,"GolOposto")
		gol.Parent = g.pasta
		g.pasta = gol
		for s=-1,1,2 do
			local x = s*12.39
			parte(g,"Trave",b*CF(x,4.15,0)*A(0,0,pi/2),8.3,0.38,0.38,CAL,liso,cilindro)
			parte(g,"Tensora",b*CF(x,4.34,-6.17)*A(0,0,pi/2),8.68,0.14,0.14,ACO,liso,cilindro)
			haste(g,"Base",b,V(x,0.09,0),V(x,0.09,-6.17),0.16,CAL)
			haste(g,"Cabo",b,V(x,8.23,0),V(x,8.35,-6.17),0.07,CAL)
		end
		parte(g,"Travessao",b*CF(0,8.29,0),25.16,0.38,0.38,CAL,liso,cilindro)
		haste(g,"Base",b,V(-12.39,0.09,-6.17),V(12.39,0.09,-6.17),0.16,CAL)
		g.pasta = novo(g,"Model",gol,"Rede")
		fundoRede(g,b,k)
		g.pasta = gol.Parent
	end
	contar(g,"gols")
end

local function no(g,x,y)
	local i,j = math.floor(x),math.floor(y)
	local h = 1+i+j*(NX+1)
	local z = g.onda[h]
	if x>i then z=z+(x-i)*(g.onda[h+1]-z) end
	if y>j then z=z+(y-j)*(g.onda[h+NX+1]-z) end
	return V(x*24.4/NX-12.2,y*8.1/NY,-6-z)
end

function CampoSecreto:rede(ponto,forca)
	if not self.raiz then return end
	local d = ponto-self.G
	self.impacto = {x=math.clamp(d.X,-12.2,12.2),y=math.clamp(d.Y,0,8.1),
		t=self.tempo,ganho=math.clamp(forca or 1,0,1.6)}
end

local function ondular(g,T)
	local hit = g.impacto
	if not hit then return end
	local dt = T-hit.t
	local ativo = dt>=0 and dt<1.65
	if not ativo and not g.deformada then return end
	for j=0,NY do
		for i=0,NX do
			local dx,dy = i*24.4/NX-12.2-hit.x,j*8.1/NY-hit.y
			local r = math.sqrt(dx*dx+dy*dy)
			local t = dt-math.max(0,r-1.15)/41
			local z = 0
			if ativo and t>0 and j>0 and j<NY and i>0 and i<NX then
				z = ONDA*hit.ganho*math.exp(-4.7*t-r*0.105)*sin(t*19)*(1-rampa(dt,1.3,1.65))
			end
			g.onda[1+i+j*(NX+1)] = z
		end
	end
	for _,f in ipairs(g.fios) do
		local a,b = no(g,f.x,f.y),no(g,f.x+f.dx,f.y+f.dy)
		f.p.CFrame = g.base*CFrame.lookAt((a+b)*0.5,b)
		f.p.Size = V(0.041,0.041,(a-b).Magnitude+0.012)
	end
	g.deformada = ativo
end

-- O contorno é um retângulo de cantos circulares. Em cada nível os painéis
-- de curva aumentam pela corda do raio externo, fechando também a cobertura.
local function planta()
	local setores = {}
	for s=-1,1,2 do
		for i=1,5 do
			table.insert(setores,{b=CF(s*99,0,12+(i-0.5)*65.2)*A(0,s*pi/2,0),w=65.2,a=s*pi/2,luz=i==1 or i==5,calmo=s==1 and i==1})
		end
		for i=1,3 do
			local a = s==1 and 0 or pi
			table.insert(setores,{b=CF(66*(i-2),0,175+s*163)*A(0,a,0),w=66,a=a,luz=i~=2})
		end
		for z=-1,1,2 do
			for i=1,4 do
				local a = (z==1 and 0 or pi)+s*z*(i-0.5)*pi/8
				table.insert(setores,{b=CF(99*s,0,175+163*z)*A(0,a,0),a=a,calmo=s==1 and z==-1 and i>=3})
			end
		end
	end
	return setores
end

local function largura(s,r)
	return s.w or 2*r*sin(pi/16)
end

local function raio(s,r)
	return s.w and r or r*cos(pi/16)
end

local function anexo(g,p,v)
	local a = novo(g,"Attachment",p,"No")
	a.Position = v
	return a
end

local function fita(g,p,a,b,w,cor,alpha)
	local f = novo(g,"Beam",p,"Faixa")
	f.Attachment0,f.Attachment1 = anexo(g,p,a),anexo(g,p,b)
	f.Width0,f.Width1,f.FaceCamera = w,w,true
	f.Color,f.Transparency = cor,alpha
	f.Segments,f.LightInfluence = 1,1
	return f
end

-- Nas fileiras distantes um par de fitas recortadas forma até nove silhuetas,
-- sem textura. Camisas e cabeças têm recortes diferentes mas o mesmo passo.
local CAMISAS = {rgb(65,107,169),rgb(139,51,56),rgb(181,176,154),rgb(45,63,106),rgb(64,131,139)}
local function arquibancadaDistante(g,p,w,escura)
	local rng = g.rng
	local grupos = math.ceil(w/29)
	local d = w/grupos
	for j=1,grupos do
		local n = math.clamp(math.floor(d/2.65),4,9)
		local tons,cabecas,ombros,pele = {},{},{},{}
		local cores = CAMISAS
		for i=0,n do
			local u = i/n
			table.insert(cabecas,NumberSequenceKeypoint.new(u,1))
			table.insert(ombros,NumberSequenceKeypoint.new(u,0.85))
			if i<n then
				local v = (i+rng:NextNumber(0.39,0.61))/n
				table.insert(cabecas,NumberSequenceKeypoint.new(v,0.03))
				table.insert(ombros,NumberSequenceKeypoint.new(v,0))
			end
			local c = cores[rng:NextInteger(1,#cores)]
			local t = rgb(177,124,97):Lerp(NOITE,rng:NextNumber(0.1,0.74))
			table.insert(tons,ColorSequenceKeypoint.new(u,c:Lerp(NOITE,escura and 0.64 or 0.19)))
			table.insert(pele,ColorSequenceKeypoint.new(u,escura and t:Lerp(NOITE,0.46) or t))
		end
		local x,y = -w/2+(j-1)*d,p.Size.Y/2+rng:NextNumber(1.7,2.16)
		local tronco = fita(g,p,V(x,y,-1),V(x+d,y,-1),3.65,ColorSequence.new(tons),NumberSequence.new(ombros))
		local rosto = fita(g,p,V(x,y+2.23,-1),V(x+d,y+2.23,-1),1.51,ColorSequence.new(pele),NumberSequence.new(cabecas))
		tronco.Segments,rosto.Segments = n*4,n*4
	end
end

local function refletor(g,b,i)
	local cf = b*CF(0,44,0)*A(-0.52,0,0)
	parte(g,"Caixa",cf,17.8,4.35,1.45,NOITE)
	local lente = parte(g,"Difusor",cf*CF(0,0,-0.81),17.18,3.58,0.22,GELO,neon)
	for j=-2,2 do
		parte(g,"Aleta",cf*CF(j*2.97,0,-0.98),0.18,3.66,0.15,ACO)
	end
	local f = fita(g,lente,V(0,0,-0.2),V(0,-10,-66),12,ColorSequence.new(GELO),NumberSequence.new(0.86,1))
	f.LightInfluence,f.LightEmission,f.Width1,f.Enabled = 0,0.74,42,false
	local l = novo(g,"SpotLight",lente,"Refletor")
	l.Color,l.Face,l.Range,l.Angle,l.Enabled = GELO,Enum.NormalId.Front,60,98,false
	table.insert(g.refletores,{l=l,f=f,p=lente,atraso=(i-1)*0.106})
end

local function estadio(g)
	secao(g,"Aneis")
	local setores = planta()
	g.setores = setores
	for id,s in ipairs(setores) do
		local function painel(nome,r,y,h,d,cor,mat)
			return parte(g,nome,s.b*CF(0,y,raio(s,r)),largura(s,r+d/2)+0.22,h,d,cor,mat)
		end
		painel("Fecho",102,21,57,3.4,NOITE)
		painel("Mureta",43.8,1.35,3.2,1.5,rgb(34,46,65))
		painel("Galeria",72.5,10.55,22,5.4,rgb(18,27,44))
		painel("Friso",70,20.8,2.42,2.2,rgb(46,62,90))
		painel("LinhaFria",68.8,21.64,0.21,0.32,s.calmo and ACO or AZUL,neon)
		-- Beirais em três lâminas evitam que uma única placa de canto
		-- atravesse o vão de outro setor no lado de dentro da curva.
		for j=0,2 do
			painel("Marquise",42.5+24*j,49.5+0.38*j+0.04*(id%2),2.3,24.4,rgb(40,52,73))
		end
		painel("Beiral",30.7,48.65,2.8,2.1,ACO)
		painel("Sanca",29.56,48.8,0.38,0.36,rgb(100,148,178),neon)
		parte(g,"Viga",s.b*CF(0,47.45,66),1.15,1.9,72,ACO)
		parte(g,"Pilar",s.b*CF(0,42,raio(s,99)),1.7,13,1.7,ACO)
		haste(g,"Tirante",s.b,V(0,47.2,32),V(0,43.5,60),0.51,ACO)
		haste(g,"Tirante",s.b,V(0,43.5,60),V(0,47.2,96),0.51,ACO)
		painel("Parapeito",70,22.47,0.23,0.3,ACO)
		painel("LuzGaleria",99,42,0.42,0.42,s.calmo and ACO or rgb(131,157,178),neon)
		for j=0,7 do
			local alto = j>=4
			local r = (alto and 74 or 47)+6.5*(j%4)
			local h = (alto and 24 or 3.6)+(j%4)*3.76
			local p = painel("Patamar",r,h-2.15,4.3,6.65,j%2==0 and rgb(34,46,68) or rgb(30,39,56))
			local w = largura(s,r)
			local x = w*0.5-1.82
			if not g.leve then
				parte(g,"Escada",s.b*CF(x,h+0.06,raio(s,r)),3.26,0.18,6.5,ACO)
				parte(g,"Degrau",s.b*CF(x,h+0.86,raio(s,r)+2.1),3.26,1.52,2.31,rgb(76,92,111))
			end
			if j>0 and (not g.leve or j%2==1) then arquibancadaDistante(g,p,w-4,s.calmo) end
			if j%2==1 and not s.calmo and not g.leve then
				local cf = s.b*CF(g.rng:NextNumber(-0.42,0.36)*w,h+4.45,raio(s,r)-2)
				local pino = parte(g,"Celular",cf,0.28,0.41,0.13,GELO,neon)
				pino.Transparency = g.calmo and 0.77 or 0.95
				table.insert(g.celulares,{p=pino,fase=g.rng:NextNumber(0,6.28)})
			end
		end
		-- Placas discretas no setor da comemoração. A onda troca somente a cor.
		painel("Placa",36,1.67,3.46,0.64,NOITE)
		for i=-1,1 do
			local w = largura(s,35.6)/3
			local cf = s.b*CF(i*w,1.7,raio(s,35.6))
			local p = parte(g,"LED",cf,w-0.08,2.96,0.1,AZUL,neon)
			local v = cf.Position
			table.insert(g.leds,{p=p,fase=math.atan2(v.X,v.Z-175)*6+i*0.36,calmo=s.calmo})
		end
		if s.luz then
			refletor(g,s.b*CF(0,0,32),#g.refletores+1)
		end
	end
	contar(g,"aneis")
end

-- Figuração. A frente dos modelos do fundo de Campo5 aponta para +Z.
local function pessoa(g,a,b,i,foto)
	local v = b.Position
	local fontePessoa = (foto and escolher(a.fotos,i)) or escolher(a.pessoas,i)
	local altura = foto and 3.65 or 4.9
	local m,h = inserir(g,fontePessoa,v.X,v.Y,v.Z,2.7,altura,2.7,math.deg(math.atan2(b.ZVector.X,b.ZVector.Z)),g.total+4)
	if m then return h end
	parte(g,"Colete",b*CF(0,altura*0.46,0),1.8,altura*0.45,1.06,foto and OURO or AZUL)
	parte(g,"Cabeca",b*CF(0,altura*0.82,0),1.22,1.22,1.22,rgb(163,108,78))
	for s=-1,1,2 do parte(g,"Perna",b*CF(s*0.46,0.62,0),0.69,1.24,0.76,NOITE) end
	return altura
end

local function camera(g,b,y,tv)
	local cf = b*CF(0,y,0)
	parte(g,"Corpo",cf,1.54,1.04,tv and 2.48 or 0.72,NOITE)
	local lente = cf*CF(0,0,tv and 1.5 or 0.75)*A(0,pi/2,0)
	parte(g,"Teleobjetiva",lente,1.17,0.85,0.85,ACO,liso,cilindro)
	parte(g,"Vidro",lente*CF(-0.6,0,0),0.08,0.68,0.68,rgb(26,53,83),liso,cilindro)
	if tv then
		for j=1,3 do
			local t = j*2*pi/3
			haste(g,"Tripe",b,V(0,y-0.48,0),V(1.6*sin(t),0,1.6*cos(t)),0.13,ACO)
		end
		parte(g,"Monitor",cf*CF(0,0.72,-1),1.62,0.88,0.25,ACO)
		parte(g,"NoAr",cf*CF(0,0.79,0.42),0.34,0.2,0.15,rgb(221,59,31),neon)
	end
end

local function entorno(g,a)
	secao(g,"Entorno")
	for s=-1,1,2 do
		for k=0,1 do
			local x,z = s*113,k*350
			if not inserir(g,a.escanteio,x,0,z,3.1,5.43,3.1,k*180,g.total+12) then
				local b = CF(x,0,z)
				parte(g,"Haste",b*CF(0,2.68,0)*A(0,0,pi/2),5.36,0.1,0.1,CAL,liso,cilindro)
				parte(g,"Bandeirinha",b*CF(s,4.72,0)*A(0,0.21,0),2,1.25,0.067,OURO)
				parte(g,"Ponta",b*CF(0,5.36,0),0.19,0.19,0.19,OURO,liso,bola)
			end
			local b = CF(s*75,0,k*350)*A(0,k*pi,0)
			camera(g,b*CF(0,0,-14)*A(0,-s*0.6,0),4.28,true)
			for j=1,3 do
				local base = CF(s*(17+j*10+k*4),0,k*350)*A(0,k*pi,0)*CF(0,0,-12-j%2*2)*A(0,-s*(1-2*k)*0.64,0)
				local h = pessoa(g,a,base,j+k+2,true)
				camera(g,base*CF(0,0,1),h*0.75,false)
			end
			local posto = CF(122*s,0,56+k*238)*A(0,-s*pi/2,0)
			pessoa(g,a,posto,7+k,false)
			parte(g,"BolaReserva",posto*CF(0.86,0.53,1.3),1.06,1.06,1.06,CAL,liso,bola)
		end
		local z = 175+s*30
		local b = CF(-123,0,z)*A(0,pi/2,0)
		if not inserir(g,a.banco,-123,0,z,7,7.4,36,90,g.total+48) then
			parte(g,"TetoBanco",b*CF(0,6.85,0)*A(0.08,0,0),36,0.39,7.2,ACO)
			parte(g,"Costas",b*CF(0,3.36,-3.2),36,6.72,0.38,NOITE)
			for j=-1,1,2 do parte(g,"Estribo",b*CF(j*17.8,3.37,0),0.33,6.74,6.35,ACO) end
			for j=-5,5 do
				local cf = b*CF(j*3,1.33,-0.8)
				parte(g,"Assento",cf,2.6,0.45,2.52,AZUL)
				parte(g,"Encosto",cf*CF(0,1.42,-1.15),2.6,2.8,0.4,AZUL)
			end
		end
		for j=1,4 do pessoa(g,a,b*CF(-14+j*5,0,2.74),j+10,false) end
	end
	contar(g,"entorno")
end

local function primeiraFila(g,a)
	secao(g,"Torcida")
	-- Distribuir primeiro uma volta completa. Com modelos grandes, manter
	-- espaço para os últimos setores trocando por silhuetas de duas peças.
	local lugares = {}
	for _,s in ipairs(g.setores) do
		local w = largura(s,47)-4
		local n = math.floor(w/(g.leve and 5.6 or 2.82)) -- graficos leves: metade da torcida de perto
		for j=1,n do
			local x = w*((j-0.5)/n-0.5)-1.46
			local b = s.b*CF(x,3.6,raio(s,47)+g.rng:NextNumber(-1.7,0.6))
			table.insert(lugares,{b=b,a=180+math.deg(s.a)+g.rng:NextNumber(-9,9),escura=s.calmo})
		end
	end
	for i,lugar in ipairs(lugares) do
		local b = lugar.b
		local v = b.Position
		local h = g.rng:NextNumber(4.24,5.37)
		local teto = LIMITE-2*(#lugares-i)
		local m = not g.leve and inserir(g,escolher(a.pessoas,i),v.X,v.Y,v.Z,2.85,h,2.85,lugar.a,teto)
		if m then
			if lugar.escura then
				for _,p in ipairs(m:GetChildren()) do p.Color=p.Color:Lerp(NOITE,0.49) end
			end
			if i%4==0 and not g.calmo then
				table.insert(g.publico,{m=m,cf=m:GetPivot(),fase=i*2.43})
			end
		else
			local cor = i%3==0 and rgb(125,59,81) or rgb(61,92,141)
			if lugar.escura then cor=cor:Lerp(NOITE,0.6) end
			parte(g,"Camisa",b*CF(0,(h-1.3)/2,0),2.18,h-1.3,1.3,cor)
			parte(g,"Cabeca",b*CF(0,h-0.67,0),1.43,1.43,1.43,i%2==0 and rgb(143,102,88) or rgb(94,67,54),liso,bola)
		end
	end
	contar(g,"torcida")
end

-- Grama arrancada no pouso. Fendas, torrões e poeira seguem o mesmo relógio.
local function impacto(g)
	secao(g,"Queda")
	for i=1,10 do
		local a = i*pi/5+0.16*sin(i)
		local b = CF(0,0,75)*A(0,a,0)
		local x,z = 0,0.84
		for j=1,4 do
			local u,v = g.rng:NextNumber(-0.85,0.85),z+g.rng:NextNumber(1.1,2.56)
			local cf = b*CF((x+u)/2,0.027,(z+v)/2)*A(0,math.atan2(u-x,v-z),0)
			local d = math.sqrt((x-u)*(x-u)+(z-v)*(z-v))
			for k=1,2 do
				local p = parte(g,"Fenda",cf*CF(0,0.014*k,0),(5-j)*(k==1 and 0.115 or 0.034),0.015,d+0.12,k==1 and rgb(77,48,31) or OURO,k==1 and liso or neon)
				p.Transparency = 1
				table.insert(g.fendas,{p=p,j=j,brasa=k==2})
			end
			local cfTerra = b*CF(u+0.75,0.056,v)*A(0,i+j,0)
			for k=1,2 do
				local p = parte(g,"Leiva",cfTerra*CF(0,(k-1)*0.092,0),0.81,0.11,1.23,k==1 and rgb(110,74,44) or CLARO,k==1 and liso or grama)
				p.Transparency = 1
				table.insert(g.leivas,{p=p,cf=g.base*cfTerra,k=k,j=j,i=i})
			end
			x,z = u,v
		end
		local p = parte(g,"Poeira",b*CF(0,0.22,2.4),0.1,0.1,0.1,NOITE)
		p.Transparency = 1
		local f = fita(g,p,V(0,0,0),V(0,2.2,3.8),1,ColorSequence.new(rgb(173,137,93)),NumberSequence.new(0.48,1))
		f.Texture,f.TextureMode,f.TextureSpeed = "rbxasset://textures/particles/smoke_main.dds",Enum.TextureMode.Stretch,0
		f.Enabled = false
		table.insert(g.poeira,f)
	end
	contar(g,"queda")
	secao(g,"Festa")
	for i=1,84 do
		local z = 14+g.rng:NextNumber(-14,14)
		local cf = CF(g.rng:NextNumber(108,125),0,z)
		local p = parte(g,"Papel",cf,0.17,0.39,0.032,i%3==0 and GELO or (i%2==0 and OURO or AZUL))
		p.Transparency = 1
		table.insert(g.papeis,{p=p,cf=g.base*cf,i=i})
	end
	contar(g,"festa")
end

-- Criar efeitos locais uma única vez. Entrar e sair também funcionam em seek
-- para trás. Nenhum efeito preexistente é destruído ou tirado do serviço.
local function prepararLuz(g)
	secao(g,"Luz")
	g.cor = novo(g,"ColorCorrectionEffect",nil,"CorCampoSecreto")
	g.cor.TintColor,g.cor.Saturation,g.cor.Contrast = rgb(229,240,255),0.06,0.09
	g.dof = novo(g,"DepthOfFieldEffect",nil,"FocoCampoSecreto")
	g.dof.NearIntensity,g.dof.FarIntensity,g.dof.InFocusRadius = 0,0,5.6
	g.arLocal = novo(g,"Atmosphere",nil,"NevoaCampoSecreto")
	for i=1,2 do
		local p = parte(g,"Recorte",CF(0,8,75),0.05,0.05,0.05,GELO)
		p.Transparency = 1
		local l = novo(g,"PointLight",p,"LuzFria")
		l.Color,l.Range,l.Enabled = i==1 and rgb(174,221,255) or rgb(255,242,213),23,false
		table.insert(g.recorte,{p=p,l=l})
	end
	contar(g,"luz")
end

local function guardar(obj,nomes)
	local lista = {}
	for _,nome in ipairs(nomes) do table.insert(lista,{o=obj,k=nome,v=obj[nome]}) end
	return lista
end

local function repor(lista)
	for _,v in ipairs(lista) do v.o[v.k]=v.v end
end

local function entrar(g)
	g.salvo = guardar(Lighting,{"ClockTime","Brightness","Ambient","OutdoorAmbient","ExposureCompensation","ColorShift_Top","ColorShift_Bottom"})
	g.ar = Lighting:FindFirstChildOfClass("Atmosphere") or g.arLocal
	g.nevoa = guardar(g.ar,{"Density","Offset","Color","Decay","Glare","Haze"})
	g.anteriores = {}
	for _,v in ipairs(Lighting:GetChildren()) do
		if v:IsA("DepthOfFieldEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("SunRaysEffect") then
			table.insert(g.anteriores,{o=v,k="Enabled",v=v.Enabled})
		end
	end
	g.visivel = true
	if g.ar==g.arLocal then g.arLocal.Parent=Lighting end
	g.cor.Parent,g.dof.Parent = Lighting,Lighting
	g.mundo.Parent = g.raiz
	g.ultimo,g.estagio,g.pouso,g.festa,g.foco = nil,nil,nil,nil,nil
end

local function sair(g)
	if not g.visivel then return end
	g.visivel = false
	g.dof.Parent,g.cor.Parent,g.arLocal.Parent = nil,nil,nil
	repor(g.salvo)
	repor(g.nevoa)
	repor(g.anteriores)
	-- A pasta pode já ter sido destruída pelo dono (sinais adiados).
	if g.mundo.Parent then g.mundo.Parent=nil end
	g.salvo,g.ar,g.nevoa,g.anteriores = nil,nil,nil,nil
end

local FRIO,AMBIENTE = rgb(31,44,73),rgb(116,136,166)
local function noite(g,u)
	-- O controlador de céu escreve a cada quadro. Só esta guarda roda acima de 30 Hz.
	for _,v in ipairs(g.anteriores) do if v.o.Enabled then v.o.Enabled=false end end
	Lighting.ClockTime,Lighting.Brightness = 22.25,0.4+SOL*u
	Lighting.Ambient = FRIO:Lerp(AMBIENTE,u)
	Lighting.OutdoorAmbient = rgb(39,51,79):Lerp(rgb(128,143,166),u)
	Lighting.ExposureCompensation = -1.63+1.69*u
	Lighting.ColorShift_Top,Lighting.ColorShift_Bottom = rgb(30,42,65),rgb(7,12,18)
	g.ar.Density,g.ar.Offset,g.ar.Haze,g.ar.Glare = 0.235,0.18,1.22,0
	g.ar.Color,g.ar.Decay = rgb(158,183,218),rgb(60,78,108)
end

local function acender(g,u)
	if u==g.estagio then return end
	g.estagio = u
	for _,r in ipairs(g.refletores) do
		local k = rampa(u,r.atraso,r.atraso+0.24)
		r.l.Enabled,r.l.Brightness = k>0.02,k*POTENCIA*TORRES
		r.f.Enabled,r.f.Width0,r.f.Width1 = k>0.02,12*k,42*k
		r.p.Color = NOITE:Lerp(GELO,k)
	end
	for i,l in ipairs(g.recorte) do
		l.l.Enabled,l.l.Brightness = u>0.02,u*POTENCIA*RECORTE*(i==1 and 2.4 or 1.35)
	end
end

local function queda(g,t)
	local v = math.clamp(t,0,1.15)
	if g.pouso==v then return end
	g.pouso = v
	for _,f in ipairs(g.fendas) do
		local a = rampa(v,(f.j-1)*0.04,f.j*0.04)
		if f.brasa then a=a*(1-rampa(v,0.18,0.74))*(g.calmo and 0.25 or 0.87) end
		f.p.Transparency = 1-a*(1-rampa(v,0.75,1.15))
	end
	for _,f in ipairs(g.leivas) do
		local t0 = math.clamp((v-f.j*0.036)/(0.4+0.074*(f.i%4)),0,1)
		local k = 4*t0*(1-t0)
		f.p.Transparency = 1-rampa(t0,0,0.06)*(1-rampa(v,0.75,1.15))
		f.p.CFrame = f.cf*CF(0,k*(0.62+f.j*0.18),t0*0.78)*A(k*1.1,0,0)*CF(0,(f.k-1)*0.092,0)
	end
	for i,f in ipairs(g.poeira) do
		local k = sin(pi*math.clamp((v-i%3*0.05)/0.81,0,1))*(g.calmo and 0.47 or 1)
		f.Enabled,f.Width0,f.Width1 = k>0.01,k*2.9,k*5.6
		f.Attachment1.Position = V(0,1.6+v*1.48,2.2+v*5.3)
	end
end

local function comemorar(g,T,m)
	local v = T-m.beirada
	local foco = rampa(T,m.beirada-0.43,m.beirada)
	if g.foco~=foco then
		g.foco = foco
		g.dof.Enabled,g.dof.FarIntensity = foco>0,0.73*foco
	end
	if foco>0 then
		local cam = workspace.CurrentCamera
		g.dof.FocusDistance = cam and math.clamp((cam.CFrame.Position-g.B).Magnitude,8,16) or 10
	end
	if g.calmo or (v<0 and not g.festa) then return end
	g.festa = v>=0
	for _,f in ipairs(g.papeis) do
		local q = (v*(0.38+0.02*(f.i%7))+f.i*0.618)%1
		local a = rampa(v,0,0.17)*rampa(q,0,0.11)*(1-rampa(q,0.86,1))
		f.p.Transparency = 1-a
		f.p.CFrame = f.cf*CF(0.63*cos(f.i+9*q),13-12.8*q,1.3*sin(f.i+7*q))*A(q*13,f.i*3,q*10+f.i)
	end
end

local function animar(g,T,m,u)
	acender(g,u)
	queda(g,T-m.bate)
	ondular(g,T)
	comemorar(g,T,m)
	local corrida = rampa(T,m.luz,m.gol2)
	local lateral = rampa(T,m.gol2,m.beirada)
	if g.pos1~=corrida or g.pos2~=lateral then
		g.pos1,g.pos2 = corrida,lateral
		local x,z = 104*lateral,75-57*corrida-4*lateral
		g.recorte[1].p.CFrame = g.base*CF(x+6,8,z-5)
		g.recorte[2].p.CFrame = g.base*CF(x-6,6,z+4)
	end
	for _,v in ipairs(g.leds) do
		local cor = v.calmo and rgb(36,57,82) or rgb(55,170,208)
		v.p.Color = NOITE:Lerp(cor,(0.2+u*0.8)*(0.54+0.46*sin(v.fase-2.1*T)))
	end
	if not g.calmo then
		for _,v in ipairs(g.celulares) do
			v.p.Transparency = 0.97-0.89*rampa(sin(T*2.4+v.fase),0.65,1)
		end
		for _,v in ipairs(g.publico) do
			local k = 0.12+0.36*rampa(T,m.gol2-0.1,m.gol2+0.38)
			v.m:PivotTo(v.cf*CF(0,k*(1+sin(T*7.2+v.fase)),0))
		end
	end
end

function CampoSecreto:atualizar(T,m)
	if not self.raiz then return end
	self.tempo = T
	if not self.pronto then self.marcos=m return end
	if T<m.escuro or T>=m.fim then sair(self) return end
	if not self.visivel then entrar(self) end
	local u = rampa(T,m.escuro,m.luz)
	noite(self,u)
	if self.ultimo and math.abs(T-self.ultimo)<PASSO-0.000001 then return end
	self.ultimo = T
	animar(self,T,m,u)
end

local function montar(g)
	g.inicioLote = os.clock()
	local a = catalogo(g)
	gramado(g)
	gols(g)
	estadio(g)
	entorno(g,a)
	impacto(g)
	prepararLuz(g)
	primeiraFila(g,a)
end

local function abrir(g)
	if not g.raiz then return end
	local ok,err = pcall(montar,g)
	if not g.raiz then return end
	if not ok then
		g.erro = tostring(err)
		warn("[CampoSecreto] "..g.erro)
		g:destruir()
		return
	end
	g.pronto = true
	if g.marcos then
		g:atualizar(g.tempo,g.marcos)
		g.marcos = nil
	end
end

function CampoSecreto.nova(ctx)
	local g = setmetatable({
		raiz=grupo(ctx.pasta,"CampoSecreto"),mundo=grupo(nil,"Estadio"),
		G=ctx.G,B=ctx.G+V(104,0,14),base=CF(ctx.G),calmo=ctx.calmo==true,leve=ctx.leve==true,
		tempo=0,pronto=false,visivel=false,rng=Random.new(SEMENTE),
		total=0,clonadas=0,pecas={},falhas=0,itens=3,
		fios={},onda={},publico={},celulares={},leds={},refletores={},recorte={},
		fendas={},leivas={},poeira={},papeis={},
	},CampoSecreto)
	g.gol = Instance.new("Model")
	g.gol.Name,g.gol.Parent = "Gol",g.mundo
	g.conexao = ctx.pasta.Destroying:Connect(function() g:destruir() end)
	task.defer(abrir,g)
	return g
end

function CampoSecreto:destruir()
	if not self.raiz then return end
	self.conexao:Disconnect()
	sair(self)
	if self.provisorio then self.provisorio:Destroy() end
	if self.arLocal then self.arLocal:Destroy() end
	if self.dof then self.dof:Destroy() end
	if self.cor then self.cor:Destroy() end
	self.mundo:Destroy()
	self.raiz:Destroy()
	self.pronto = false
	self.raiz,self.provisorio,self.marcos = nil,nil,nil
end

return CampoSecreto
