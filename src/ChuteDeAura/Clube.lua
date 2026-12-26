-- Regras compartilhadas. A coleção antiga contém o total de cada atleta.
-- Só as edições especiais precisam de contadores extras. O resto é Normal.
local C = require(script.Parent.Config)
local M = {}
local rgb=Color3.fromRGB
M.Edicoes={"Normal","Dourado","Diamante","Rainbow","Shiny","Galáctico","Secreto"}
M.Cores={rgb(213,229,255),rgb(255,192,27),rgb(66,233,255),rgb(236,102,217),rgb(255,252,153),rgb(167,104,255),rgb(65,255,173)}
M.Titulos={"Estreante","Fênix","Camisa 10","Astro","Fenômeno","Lenda","Imortal"}
M.Mundos={
	{nome="Arquipélago Solar",nivel=1,bonus=1.5,cor=rgb(255,171,43),pos=Vector3.new(400,340,400)},
	{nome="Jardim das Estrelas",nivel=3,bonus=2,cor=rgb(139,110,255),pos=Vector3.new(400,620,400)}
}
-- desligado=true tira do sorteio e da tela. Nao apague a linha: o numero de cada evento e fixo no codigo.
M.Eventos={
	{"Chuva de meteoros","Pegue os fragmentos na avenida. Cada um vale 25 cristais."},
	{"Sorte em dobro","Todos os chutes recebem o dobro de sorte."},
	{"Ovo gigante","Chute o ovo em equipe perto do primeiro campo. Prêmio de 85 moedas e 20 cristais.",desligado=true},
	{"Eclipse",`Cada gol tem 1 chance em {C.ChanceEclipse} de revelar o craque secreto do campo.`},
	{"Copa do chute","O gol com maior impacto vence 1.000 moedas e 100 cristais."},
	{"Invasão dos goleiros","O alcance dos goleiros aumenta. Marque um gol para ganhar mais 150 moedas."},
	{"Chuva de moedas","Recolha as moedas na avenida. Cada uma vale 75 moedas."},
}
M.Intervalo=600 -- entre inícios, em segundos
M.Duracao=120
M.Primeiro=60
M.Copias=5
M.Custos={[2]=3} -- 3 dourados fazem 1 diamante; as outras edicoes pedem M.Copias
function M.custo(k) return M.Custos[k] or M.Copias end
function M.meta(n) return math.floor(500*1.65^n+0.5) end
function M.treino(n) return 1+n*0.5 end
function M.titulo(n) return M.Titulos[math.min(n+1,#M.Titulos)] end
function M.golpe(n) return if n>=3 then "Supernova" elseif n>=1 then "Chute solar" else "Comum" end
function M.chave(id,k) return id.."_"..k end
function M.valido(id,k)
	return type(id)=="string" and #id<=64 and C.craque(id)~=nil and type(k)=="number" and k%1==0 and k>=1 and k<=#M.Edicoes
end
function M.qtd(d,id,k)
	if k>1 then return d.edicoes[M.chave(id,k)] or 0 end
	local q=d.colecao[id] or 0
	for j=2,#M.Edicoes do q-=d.edicoes[M.chave(id,j)] or 0 end
	return q
end
function M.melhor(d,id)
	if not id or not d.colecao[id] then return 0 end
	for j=#M.Edicoes,2,-1 do if M.qtd(d,id,j)>0 then return j end end
	return 1
end
function M.mudar(d,id,k,n)
	local q=(d.colecao[id] or 0)+n
	d.colecao[id]=if q>0 then q else nil
	if k>1 then
		local chave=M.chave(id,k)
		local v=(d.edicoes[chave] or 0)+n
		d.edicoes[chave]=if v>0 then v else nil
	end
end
function M.fundir(d,id,k)
	if not M.valido(id,k) or k>=#M.Edicoes or M.qtd(d,id,k)<M.custo(k) then return false end
	M.mudar(d,id,k,-M.custo(k))
	M.mudar(d,id,k+1,1)
	return true
end
-- Cada cópia ocupa uma vaga, inclusive quando está escalada.
M.TimeBase=4
M.TimeMax=7
M.MochilaBase=10
M.MochilaPasse=750
M.Expansoes={
	[10]={vagas=25,preco=100}, [25]={vagas=50,preco=500},
	[50]={vagas=100,preco=2000}, [100]={vagas=150,preco=5000},
	[150]={vagas=200,preco=10000}, [200]={vagas=250,preco=20000},
}
function M.limiteTime(d)
	return if d.maxTime==M.TimeMax then M.TimeMax else M.TimeBase
end
function M.usados(colecao)
	local n=0
	for _,q in colecao do n+=q end
	return n
end
function M.mochilaSalva(valor,colecao)
	-- Na primeira carga, preserve toda a coleção antiga e encaixe na primeira faixa disponível.
	if valor==nil then
		local n,v=M.usados(colecao),M.MochilaBase
		while n>v and M.Expansoes[v] do v=M.Expansoes[v].vagas end
		return v
	end
	return if valor==250 or M.Expansoes[valor] then valor else M.MochilaBase
end
function M.capacidade(d)
	return if d.mochilaPasse then M.MochilaPasse else d.mochila or M.MochilaBase
end
function M.sorteios(d,triplo)
	return math.clamp(M.capacidade(d)-M.usados(d.colecao),0,if triplo then 3 else 1)
end
function M.ampliar(d,alvo)
	local oferta=M.Expansoes[M.capacidade(d)]
	if not oferta or alvo~=oferta.vagas then return false,"Confira o tamanho da mochila." end
	if d.moedas<oferta.preco then return false,"Faltam "..(oferta.preco-d.moedas).." moedas" end
	d.moedas-=oferta.preco
	d.mochila=oferta.vagas
	return true,"Mochila ampliada para "..alvo.." vagas!"
end
function M.organizar(d,preservar)
	local limite=if preservar then M.TimeMax else M.limiteTime(d)
	local usados, banco={},{}
	if d.equipado and not d.colecao[d.equipado] then d.equipado=nil end
	if d.equipado then usados[d.equipado]=true end
	for _,id in d.banco or {} do
		if not usados[id] and d.colecao[id] and C.craque(id) then
			usados[id]=true
			if not d.equipado then d.equipado=id elseif #banco<limite-1 then table.insert(banco,id) end
		end
	end
	d.banco=banco
end
function M.aplicarTroca(d,oferta)
	local a,b=oferta.da,oferta.recebe
	assert(M.qtd(d,a.id,a.k)>0)
	M.mudar(d,a.id,a.k,-1)
	M.mudar(d,b.id,b.k,1)
	M.organizar(d,true)
end
-- ENTROSAMENTO: com os três escalados combinando, o time ganha um extra. Os três tipos somam.
-- >>> AJUSTE AQUI <<< sorte soma direto no multiplicador; moedas 0.2 = +20%
M.Entrosamentos={
	{id="campo",nome="MESMO CAMPO",sorte=0.10,moedas=0.20},
	{id="raridade",nome="MESMA RARIDADE",sorte=0.05,moedas=0.15},
	{id="especial",nome="EDIÇÕES ESPECIAIS",sorte=0.10,moedas=0.25}, -- os três do Dourado para cima
}
function M.lista(d)
	local r={}
	for i=1,M.limiteTime(d) do
		local id=if i==1 then d.equipado else d.banco[i-1]
		if id and C.craque(id) then table.insert(r,id) end
	end
	return r
end
-- quantos dos escalados combinam em cada entrosamento (3 = ativo)
function M.combinam(d)
	local r,campos,raridades={campo=0,raridade=0,especial=0},{},{}
	for _,id in M.lista(d) do
		local c=C.craque(id)
		campos[c.campo]=(campos[c.campo] or 0)+1
		raridades[c.raridade]=(raridades[c.raridade] or 0)+1
		r.campo=math.max(r.campo,campos[c.campo])
		r.raridade=math.max(r.raridade,raridades[c.raridade])
		if M.melhor(d,id)>1 then r.especial+=1 end
	end
	return r
end
-- o que um craque rende sozinho, sem entrosamento
function M.rende(d,id,capitao)
	local c=C.craque(id)
	if not c then return 0,0 end
	local grau=math.max(M.melhor(d,id)-1,0)
	return grau*0.10+(if capitao then 0 else 0.05),C.bonusCraque(c)*(if capitao then 1 else 0.35)*(1+grau*0.4)
end
function M.bonus(d)
	local sorte,moedas=0,0
	local combinam=M.combinam(d)
	for _,e in M.Entrosamentos do
		if combinam[e.id]>=3 then sorte+=e.sorte moedas+=e.moedas end
	end
	for i,id in M.lista(d) do
		local s,m=M.rende(d,id,i==1)
		sorte+=s
		moedas+=m
	end
	return sorte,moedas
end

-- escalar = lista de até 7 ids, o primeiro e o capitão. Só vale quem está na coleção.
function M.escalar(d,ids)
	local bons={}
	for _,id in if type(ids)=="table" then ids else {} do
		if #bons<M.limiteTime(d) and type(id)=="string" and d.colecao[id] and C.craque(id) and not table.find(bons,id) then table.insert(bons,id) end
	end
	if #bons==0 then return false end
	d.equipado=bons[1]
	d.banco={table.unpack(bons,2)}
	return true,#bons
end
-- põe `entra` no lugar de `sai`; se os dois já jogam, trocam de lugar
function M.substituir(d,sai,entra)
	local time=M.lista(d)
	local i,j=table.find(time,sai),table.find(time,entra)
	if not i or i==j or not d.colecao[entra] or not C.craque(entra) then return false end
	time[i]=entra
	if j then time[j]=sai end
	return M.escalar(d,time)
end

-- MELHOR TIME: testa cada capitão com os melhores parceiros, no geral e dentro de cada entrosamento
M.Focos={"moedas","sorte","treino"}
local function nota(d,ids,foco)
	local s,m=M.bonus({equipado=ids[1],banco={table.unpack(ids,2)},maxTime=d.maxTime,colecao=d.colecao,edicoes=d.edicoes})
	local c=C.craque(ids[1])
	if foco=="sorte" then return (s+C.multSorte(0,0,c))*1e4+m end
	if foco=="treino" then return C.treinoCraque(c)*1e4+m end
	return m*1e4+s
end
function M.melhorTime(d,foco)
	if not table.find(M.Focos,foco) then return nil end
	local grupos={todos={}}
	for id in d.colecao do
		local c=C.craque(id)
		if c then
			local grau=M.melhor(d,id)
			local _,m=M.rende(d,id,false)
			local v={id=id,v=if foco=="sorte" then grau*1e4+m else m}
			for _,g in {"todos","campo"..c.campo,"raridade"..c.raridade,if grau>1 then "especial" else "todos"} do
				grupos[g]=grupos[g] or {}
				if not table.find(grupos[g],v) then table.insert(grupos[g],v) end
			end
		end
	end
	local melhor,maior=nil,-math.huge
	local limite=M.limiteTime(d)
	local function ordenar(a,b) return if a.v==b.v then a.id<b.id else a.v>b.v end
	table.sort(grupos.todos,ordenar)
	for nome,g in grupos do
		if nome~="todos" and #g<3 then continue end
		if nome~="todos" then table.sort(g,ordenar) end
		for _,cap in g do
			local ids={cap.id}
			for _,v in g do
				if #ids==3 then break end
				if v~=cap then table.insert(ids,v.id) end
			end
			if #ids<limite then
				for _,v in grupos.todos do
					if not table.find(ids,v.id) then table.insert(ids,v.id) end
					if #ids==limite then break end
				end
			end
			local n=nota(d,ids,foco)
			if n>maior or n==maior and melhor and ids[1]<melhor[1] then melhor,maior=ids,n end
		end
	end
	return melhor
end

-- EVOLUIR TUDO: faz todas as fusões possíveis, do Normal para cima. Devolve quantas e quem mudou.
function M.fundirTudo(d)
	local total,mudou=0,{}
	for id in table.clone(d.colecao) do
		if C.craque(id) then
			for k=1,#M.Edicoes-1 do
				local n=math.floor(M.qtd(d,id,k)/M.custo(k))
				if n>0 then
					M.mudar(d,id,k,-n*M.custo(k))
					M.mudar(d,id,k+1,n)
					total+=n
					mudou[id]=true
				end
			end
		end
	end
	return total,mudou
end

-- times salvos: { ["1"] = {capitão, reserva, reserva}, ... }
M.Vagas=3
function M.limparTimes(bruto)
	local r={}
	for n=1,M.Vagas do
		local ids={}
		local t=if type(bruto)=="table" then bruto[tostring(n)] else nil
		for _,id in if type(t)=="table" then t else {} do
			if #ids<M.TimeMax and type(id)=="string" and C.craque(id) and not table.find(ids,id) then table.insert(ids,id) end
		end
		if #ids>0 then r[tostring(n)]=ids end
	end
	return if next(r) then r else nil
end
return M
