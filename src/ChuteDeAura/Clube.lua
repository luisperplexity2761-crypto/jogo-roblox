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
M.Eventos={
	{"Chuva de meteoros","Pegue os fragmentos na avenida. Cada um vale 25 de aura."},
	{"Sorte em dobro","Todos os chutes recebem o dobro de sorte."},
	{"Ovo gigante","Chute o ovo em equipe perto do primeiro campo. Prêmio de 100 moedas e 20 de aura."},
	{"Eclipse","Cada gol tem 1 chance em 20 de revelar o craque secreto do campo."},
	{"Copa do chute","O gol com maior impacto vence 1.000 moedas e 100 de aura."},
	{"Invasão dos goleiros","O alcance dos goleiros aumenta. Marque um gol para ganhar mais 150 moedas."},
	{"Chuva de moedas","Recolha as moedas na avenida. Cada uma vale 75 moedas."},
}
M.Intervalo=600 -- entre inícios, em segundos
M.Duracao=120
M.Primeiro=60
M.Copias=5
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
	if not M.valido(id,k) or k>=#M.Edicoes or M.qtd(d,id,k)<M.Copias then return false end
	M.mudar(d,id,k,-M.Copias)
	M.mudar(d,id,k+1,1)
	return true
end
function M.organizar(d)
	local usados, banco={},{}
	if d.equipado and not d.colecao[d.equipado] then d.equipado=nil end
	if d.equipado then usados[d.equipado]=true end
	for _,id in d.banco or {} do
		if not usados[id] and d.colecao[id] and C.craque(id) then
			usados[id]=true
			if not d.equipado then d.equipado=id elseif #banco<2 then table.insert(banco,id) end
		end
	end
	d.banco=banco
end
function M.aplicarTroca(d,oferta)
	local a,b=oferta.da,oferta.recebe
	assert(M.qtd(d,a.id,a.k)>0)
	M.mudar(d,a.id,a.k,-1)
	M.mudar(d,b.id,b.k,1)
	M.organizar(d)
end
function M.bonus(d)
	local sorte,moedas=0,0
	for i,id in {d.equipado,d.banco[1],d.banco[2]} do
		local c=C.craque(id)
		if c then
			local grau=M.melhor(d,id)-1
			sorte+=grau*0.10+(if i>1 then 0.05 else 0)
			moedas+=C.bonusCraque(c)*(if i==1 then 1 else 0.35)*(1+grau*0.4)
		end
	end
	return sorte,moedas
end
return M
