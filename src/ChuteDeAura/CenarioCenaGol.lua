-- Apenas a fuga. Eixo da bola em GOL.X + 16, além da estrutura de fundo.
-- AJUSTE AQUI
local RECUO = 80
local rgb = Color3.fromRGB
local CORES = {
	pista=rgb(64,77,108), calcada=rgb(196,207,227), sol=rgb(255,222,104),
	casco=rgb(35,36,98), azul=rgb(39,83,201), campo=rgb(62,194,113),
	branco=rgb(246,252,255), sombra=rgb(185,222,255), menta=rgb(99,224,174),
	pinha=rgb(48,164,114), folha=rgb(138,219,75), madeira=rgb(140,87,58),
	vidro=rgb(41,88,153), coral=rgb(255,106,99), amora=rgb(143,104,220), rosa=rgb(255,92,163),
}
local BRILHO = 1          -- ganho das fitas de LED entre 0 e 1
local LIMITE = 1300        -- por janela, contando também os suportes invisíveis
local LOTE = 92            -- inclui filhos copiados e peças simples
local SEMENTE = 304
-- FIM DOS AJUSTES ----------------------------------------------------------

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local liso, neon = Enum.Material.SmoothPlastic, Enum.Material.Neon
local preto = Color3.new(0, 0, 0)
local Cenario = {}
Cenario.__index = Cenario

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

local function peca(pai, nome, tamanho, cf, cor, material, forma)
	local p = Instance.new("Part")
	p.Name = nome
	seguro(p)
	p.Shape = forma or Enum.PartType.Block
	p.Size, p.CFrame, p.Material, p.Color = tamanho, cf, material, cor
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Transparency = 1
	p.Parent = pai
	return p
end


local function fracao(t,a,b)
	return math.clamp((t-a)/math.max(b-a,0.0001),0,1)
end

-- Cada trecho tem uma base local. A geometria nasce invisível, já no lugar final.
local function trecho(self,nome,base)
	gastar(self,1)
	return {dono=self,pasta=grupo(self.raiz,nome),base=base,total=0,clonadas=0,
		fixas={},animadas={}}
end

local function criar(g,nome,cf,tam,cor,led,forma,efeito,ordem,alpha)
	gastar(g.dono,1)
	assert(g.total<LIMITE,"limite do cenário: "..nome)
	g.total = g.total+1
	local tom = CORES[cor]
	if led then tom = preto:Lerp(tom,math.clamp(BRILHO,0,1)) end
	local p = peca(g.pasta,nome,tam,g.base*cf,tom,led and neon or liso,forma)
	local v = {p=p, cf=p.CFrame, i=ordem or 0, a=alpha or 1}
	table.insert(efeito and g.animadas or g.fixas,v)
	return p
end

-- Os dois giros dos blocos são em graus, primeiro no desenho e depois em torno de Y.
local function bloco(g,nome,x,y,z,w,h,d,giro,yaw,cor,led,efeito,i,a)
	return criar(g,nome,CF(x,y,z)*A(0,rad(yaw),rad(giro)),V(w,h,d),cor,led,nil,efeito,i,a)
end

local function disco(g,nome,x,y,z,r,d,cor,led,chao,efeito,i,a)
	local girar = chao and A(0,0,pi/2) or A(0,pi/2,0)
	return criar(g,nome,CF(x,y,z)*girar,V(d,2*r,2*r),cor,led,Enum.PartType.Cylinder,efeito,i,a)
end

local function bola(g,nome,x,y,z,d,cor,tipo,i)
	return criar(g,nome,CF(x,y,z),V(d,d,d),cor,false,Enum.PartType.Ball,tipo,i)
end

-- Catálogo local. As referências ao mapa só vivem durante a abertura.
local function filho(p,n)
	if p then return p:FindFirstChild(n) end
	return nil
end

-- Os varais podem estar espalhados pelo estádio.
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

local function escolher(lista,i)
	if #lista>0 then return lista[1+(i-1)%#lista] end
	return nil
end

local function catalogo(self)
	local cidade = filho(workspace,"CidadeArredores")
	local arena = filho(workspace,"ChuteDeAuraArena")
	local arvores,colinas = filho(cidade,"Arvores"),filho(cidade,"Colinas")
	local a = {predios={},baloes={},varais={}}
	a.dirigivel = fonte(self,filho(arena,"Dirigivel"))
	a.arvore = fonte(self,filho(arvores,"Arvore"))
	a.arbusto = fonte(self,filho(arvores,"Arbusto"))
	a.copa = fonte(self,filho(colinas,"ArvoreColina"))
	a.moita = fonte(self,filho(colinas,"MoitaColina"))
	a.cerca = fonte(self,filho(filho(cidade,"CercaViva"),"Topo"))
	for i=1,3 do
		a.baloes[i] = fonte(self,filho(filho(arena,"Baloes"),"Balao"..i))
		a.varais[i] = fonte(self,filho(arena,"Varais"),18,i*9)
	end
	-- Intercalar tipos baratos e caros para não gastar a avenida inteira de um lado.
	for i=1,32 do
		local n = 1+(i*13+SEMENTE)%32
		local f = fonte(self,filho(cidade,"Predio"..n))
		if f then table.insert(a.predios,f) end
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
	local self = g.dono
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
	if f.nome=="Varais" and tam.Z>tam.X then yaw=yaw-90 end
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
	local registros = {}
	for _,p in ipairs(pecas) do
		table.insert(registros,{p=p,a=1-p.Transparency})
		p.Transparency = 1
	end
	modelo.Parent = g.pasta
	self.provisorio = nil
	for _,v in ipairs(registros) do table.insert(g.fixas,v) end
	g.total,g.clonadas = g.total+#pecas,g.clonadas+#pecas
	return true,tam.Y
end

local function inserir(g,f,x,y,z,w,h,d,yaw,limite)
	if not f or f.indisponivel or g.total+#f.partes>math.min(limite or LIMITE,LIMITE) then return false end
	local ok,feito,altura = pcall(copiar,g,f,x,y,z,w,h,d,yaw)
	local self = g.dono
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


-- AVENIDA. O piso ocupa a parte inferior da tomada. As copas enquadram a
-- bola de perto, as fachadas passam depois e o relevo fecha o horizonte.
local function fuga(g,a)
	local rng = Random.new(SEMENTE)
	bloco(g,"Parque",0,-10,-132,340,12,264,0,0,"campo")
	bloco(g,"Asfalto",0,-3.91,-131,26,0.2,262,0,0,"pista")
	disco(g,"Rotatoria",0,-3.92,-239,24,0.28,"pista",false,true)
	disco(g,"Ilha",0,-3.75,-239,13.2,0.24,"calcada",false,true)
	disco(g,"Jardim",0,-3.6,-239,12.4,0.15,"folha",false,true)
	for i=0,22 do
		bloco(g,"Eixo",0,-3.785,-6-i*10,0.28,0.035,4.8,0,0,"sol")
	end
	for i=0,2 do
		for j=-5,5 do
			bloco(g,"Travessia",j*2.16,-3.75,-42-i*79,1.22,0.045,5.6,0,0,"branco")
		end
	end
	for s=-1,1,2 do
		bloco(g,"Calcada",s*20,-3.62,-130,14,0.76,260,0,0,"calcada")
		bloco(g,"Borda",s*12.94,-3.48,-130,0.6,0.8,260,0,0,"branco")
		bloco(g,"Ciclovia",s*10.88,-3.79,-114,3.15,0.03,228,0,0,"coral")
		bloco(g,"Faixa",s*9.23,-3.76,-114,0.17,0.03,228,0,0,"branco")
		for i=0,5 do
			local z = -18-40*i+s*6+rng:NextNumber(-3,3)
			local h = 9+rng:NextNumber(0,2)
			bloco(g,"Pe",s*15.1,-2.4,z,1.16,1.68,1.16,0,0,"casco")
			bloco(g,"Poste",s*15.1,h/2-3.2,z,0.32,h,0.32,0,0,"vidro")
			bloco(g,"Braco",s*14.2,h-3.2,z,2.1,0.35,0.39,0,0,"casco")
			bloco(g,"Lanterna",s*13.55,h-3.48,z,1.65,0.24,0.8,0,0,"sol",true)
			bloco(g,"Flamula",s*16.14,h-5.25,z,1.75,3.33,0.09,0,s*14,i%2==0 and "rosa" or "azul")
		end
		for i=0,3 do
			local x = s*(105+17*(i%2))
			local z = -60-54*i+s*6
			local diam = rng:NextNumber(72,104)
			bola(g,"Colina",x,-diam*0.25,z,diam,i%2==0 and "pinha" or "menta")
		end
		-- Nuvens de esferas nativas, com um vão contínuo sobre a avenida.
		for i=0,6 do
			local x = s*(36+rng:NextNumber(0,7))
			local y = 58+i*31+s*6
			local z = -14-i*5+s*3
			if i==0 then z=-164+s*10 end
			if i==1 then z=-87+s*7 end
			for j=-2,2 do
				local r = 17-3*math.abs(j)+rng:NextNumber(-1,1)
				bola(g,"Nuvem",x+j*7.6,y-1.93*math.abs(j),z+sin(j)*3,r,j%2==0 and "branco" or "sombra","nuvem",i)
			end
		end
	end
	-- Primeiro garantir as silhuetas secundárias. Depois preencher aos pares,
	-- sem deixar um lado sem prédios se o orçamento ficar apertado no fim.
	inserir(g,a.dirigivel,61,103,-232,62,32,35,22,300)
	for i=1,3 do
		local s = i%2==0 and -1 or 1
		inserir(g,a.baloes[i],s*(47+6*i),28+18*i,-28-43*i,24,35,24,i*27,335)
	end
	for s=-1,1,2 do
		for i=0,10 do
			local z = -10-i*22+rng:NextNumber(-2.8,2.8)
			local h = rng:NextNumber(8.1,13.4)
			local x = s*(18.6+2.6*(i%2))
			if not inserir(g,a.arvore,x,-3.24,z,9.1,h,9,rng:NextNumber(-18,18),380) then
				bloco(g,"Tronco",x,-0.7,z,1,5.1,1,0,0,"madeira")
				bola(g,"Copa",x,2.45,z,6.4,"folha")
			end
			inserir(g,a.arbusto,s*23.5,-3.24,z+4.5,4.85,3.6,5.2,i*39,406)
			inserir(g,a.cerca,s*24,-3.24,z-5.7,4.6,4,10,90,428)
		end
		for i=0,4 do
			local z = -16-i*49
			inserir(g,a.copa,s*(72+i%2*10),-4,z,26,29+rng:NextNumber(-4,4),26,i*17,456)
			inserir(g,a.moita,s*65,-4,z-16,17,14,17,i*15,466)
		end
		inserir(g,a.varais[s+2],s*21,7,-72+s*23,13,5,34,90,512)
	end
	for i=0,4 do
		for lado=0,1 do
			local s = (lado+i)%2==0 and -1 or 1
			local x = s*(44+rng:NextNumber(-0.5,6))
			local z = -25-i*49+s*4+rng:NextNumber(-2,2)
			local h = 32+16*((i+lado*2)%3)+rng:NextNumber(-3,4)
			local ang = s*90+rng:NextNumber(-4,4)
			local ok = false
			for j=1,#a.predios do
				local f = escolher(a.predios,i*2+lado+j)
				local teto = LIMITE-(9-i*2-lado)*9
				if inserir(g,f,x,-4,z,32,h,39,ang,teto) then
					ok=true
					break
				end
			end
			if not ok then
				local cor = (i+lado)%2==0 and "menta" or "amora"
				bloco(g,"Fachada",x,h/2-4,z,29,h,33,0,0,cor)
				bloco(g,"Cornija",x,h-3.6,z,30,1.2,34,0,0,"branco")
				bloco(g,"Cobertura",x+3,h-2,z,17,2.8,19,0,0,"vidro")
				for j=1,3 do
					bloco(g,"Sacada",x-s*14.62,h*j/4-4,z,0.35,2.25,28,0,0,"vidro")
					bloco(g,"Janela",x,h*j/4-4,z+16.56,24,2.25,0.25,0,0,"vidro")
				end
			end
		end
	end
end



function Cenario:atualizar(T,m)
	if not self.raiz then return end
	if not self.pronto then
		self.tempo,self.marcos = T,m
		return
	end
	local ativo = T>=m.rasga and T<m.espaco
	local g = self.fuga
	if ativo~=self.ativo then
		for _,f in ipairs(g.fixas) do f.p.Transparency = ativo and (1-f.a) or 1 end
		for _,f in ipairs(g.animadas) do f.p.Transparency = ativo and 0 or 1 end
		self.ativo,self.tick = ativo,nil
	end
	if not ativo or self.calmo or self.tick==math.floor(T*30) then return end
	self.tick = math.floor(T*30)
	local vento = 1.3*fracao(T,m.rasga,m.espaco)+2.7*fracao(T,m.sobe,m.espaco)
	for _,f in ipairs(g.animadas) do
		f.p.CFrame = f.cf*CF(vento*cos(f.i*3),0,vento*0.53)
	end
end

local function montar(self,ctx)
	self.inicioLote = os.clock()
	local a = catalogo(self)
	self.fuga = trecho(self,"Fuga",CF(ctx.GOL)*CF(16,0,-RECUO))
	fuga(self.fuga,a)
	self.pecas.Fuga,self.clones.Fuga = self.fuga.total,self.fuga.clonadas
end

local function abrir(self,ctx)
	if not self.raiz then return end
	local ok,erro = pcall(montar,self,ctx)
	if not self.raiz then return end
	if not ok then
		self.erro = tostring(erro)
		warn("[CenarioCenaGol] "..self.erro)
		self:destruir()
		return
	end
	self.pronto = true
	if self.marcos then
		self:atualizar(self.tempo,self.marcos)
		self.marcos = nil
	end
end

function Cenario.nova(ctx)
	local self = setmetatable({
		raiz=grupo(ctx.pasta,"CenarioCenaGol"),calmo=ctx.calmo==true,
		pronto=false,pecas={},clones={},itens=1,falhas=0,
	},Cenario)
	task.defer(abrir,self,ctx)
	return self
end

function Cenario:destruir()
	if not self.raiz then return end
	if self.provisorio then self.provisorio:Destroy() end
	self.raiz:Destroy()
	self.pronto = false
	self.raiz,self.ativo,self.marcos,self.provisorio = nil,nil,nil,nil
	self.fuga = nil
end

return Cenario

