-- Tradução no cliente. O texto em português do Brasil (como está no código) é a chave.
-- As frases ficam em TextosJogo e as falas dos craques em TextosCraques.
-- REGRA: todo texto novo que o jogador vê precisa de uma linha em TextosJogo. Sem ela, aparece em português para todo mundo.
-- Para achar o que falta: jogue no Studio em inglês e procure "[Tradutor] falta" no Output.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Textos = require(script.Parent:WaitForChild("TextosJogo"))
local Craques = require(script.Parent:WaitForChild("TextosCraques"))

local M = {}
-- >>> AJUSTE AQUI <<< língua de quem ainda não escolheu nenhuma em Ajustes
M.PADRAO = "en"
M.ORDEM = { "en", "pt-br", "pt-pt", "es", "fr" }
M.NOMES = { en = "English (US)", ["pt-br"] = "Português (BR)", ["pt-pt"] = "Português (PT)", es = "Español", fr = "Français" }
local ANTIGOS = { pt = "pt-br" } -- código salvo antes de separar Brasil e Portugal
local ORIGINAL = "pt-br"
local IGNORAR = { PainelDono = true, Freecam = true, TelaCarregamento = true } -- telas só da equipe, ficam como estão; a de carregamento se traduz sozinha
local avisados = {} -- só no Studio: textos sem tradução já avisados no Output
local NO_STUDIO = RunService:IsStudio()

local D, PADROES, PORTUGAL = Textos.frases, Textos.padroes, Textos.portugal
local MAIUSCULAS = { ["á"]="Á", ["à"]="À", ["â"]="Â", ["ã"]="Ã", ["é"]="É", ["ê"]="Ê", ["í"]="Í", ["ó"]="Ó", ["ô"]="Ô", ["õ"]="Õ", ["ú"]="Ú", ["ç"]="Ç" }
local function subir(s: string): string
	return (s:upper():gsub("[\195][\128-\191]", MAIUSCULAS))
end

-- "2,86 mi" -> "2.86M" e "1.339" -> "1,339" no inglês; espanhol e francês já usam a vírgula decimal
local SUFIXOS = { mi = "M", bi = "B", tri = "T", quatri = "Qa", quinti = "Qi" }
local function numeros(s: string, lingua: string): string
	if lingua == "pt-pt" then
		return s
	end
	s = s:gsub("(%d) (%l+)%f[%L]", function(n, q)
		return if SUFIXOS[q] then n .. SUFIXOS[q] else nil
	end)
	if lingua == "en" then
		s = s:gsub("%d[%d%.,]*%d", function(n)
			if n:find(",") then
				return (n:gsub("[%.,]", { ["."] = ",", [","] = "." }))
			elseif (n .. "."):gsub("%d%d%d%.", "") :match("^%d?%d?%.?$") and n:find("%.%d%d%d$") then
				return (n:gsub("%.", ","))
			end
			return nil
		end)
	end
	return s
end

local function portugues(s: string): string
	return (s:gsub("[%a\128-\255]+", function(palavra)
		return PORTUGAL[palavra]
	end))
end

local traduzir
local function partes(s: string, separador: string, lingua: string, nivel: number): string
	local r = s:split(separador)
	for i, parte in r do
		r[i] = traduzir(parte, lingua, nivel)
	end
	return table.concat(r, separador)
end

function traduzir(s: string, lingua: string, nivel: number): string
	if s == "" or nivel > 7 then
		return s
	end
	if not s:find("[%a\128-\255]") then
		return numeros(s, lingua)
	end
	nivel += 1
	local antes, meio, depois = s:match("^(%s*)(.-)(%s*)$")
	if antes ~= "" or depois ~= "" then
		return antes .. traduzir(meio, lingua, nivel) .. depois
	end
	-- string.upper não sobe letra com acento: "VULCãO" vira "VULCÃO"
	local chave = if s:find("%u") and not s:find("%l") then subir(s) else s
	local frase = D[chave] or Craques[chave]
	if frase then
		return frase[lingua] or portugues(chave)
	end
	if s:find("\n") then
		return partes(s, "\n", lingua, nivel)
	end
	for _, p in PADROES do
		local modelo = p[2][lingua]
		if modelo then
			local c = { chave:match(p[1]) }
			if #c > 0 then
				return (modelo:gsub("([%%&])(%d)", function(tipo, i)
					local trecho = c[tonumber(i) :: number] or ""
					return if tipo == "&" then trecho else traduzir(trecho, lingua, nivel)
				end))
			end
		end
	end
	-- texto com cor: traduz só o que está fora das marcas <font ...>
	if s:find("<[^>]+>") then
		local r, pos = {}, 1
		while true do
			local a, b = s:find("<[^>]+>", pos)
			table.insert(r, traduzir(s:sub(pos, (a or #s + 1) - 1), lingua, nivel))
			if not a then
				break
			end
			table.insert(r, s:sub(a, b))
			pos = (b :: number) + 1
		end
		return table.concat(r)
	end
	if s:find("•", 1, true) then
		return partes(s, "•", lingua, nivel)
	end
	if s:find("  ", 1, true) then
		return partes(s, "  ", lingua, nivel)
	end
	-- ícone na frente do nome
	local icone, resto = s:match("^([\194-\244][\128-\191]+[^%w%s]* )(.+)$")
	if icone and not MAIUSCULAS[icone:sub(1, 2)] then
		return icone .. traduzir(resto, lingua, nivel)
	end
	if lingua == "pt-pt" then
		return portugues(chave)
	end
	if NO_STUDIO and lingua == "en" and s:find("%a%a%a") and not avisados[s] then
		avisados[s] = true
		warn("[Tradutor] falta: " .. s)
	end
	return numeros(s, lingua)
end

-- os textos do jogo se repetem muito; guardar os prontos evita refazer a conta
local prontos, quantos = {}, 0
local inversos = {} -- texto pronto -> original
function M.traduzir(s: string, lingua: string?): string
	local l = lingua or M.idioma()
	if l == ORIGINAL then
		return s
	end
	local chave = l .. s
	local r = prontos[chave]
	if not r then
		if quantos >= 3000 then
			prontos, quantos, inversos = {}, 0, {}
		end
		r = traduzir(s, l, 0)
		prontos[chave] = r
		if r ~= s then
			inversos[r] = s
		end
		quantos += 1
	end
	return r
end

-- os botões do Kit copiam para o Rotulo o texto já traduzido: volta ao original para não traduzir duas vezes
local function fonte(s: string): string
	return if D[s] then s else inversos[s] or s
end

local originais, escritos = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local atual = M.PADRAO

local function aplicar(obj, prop)
	local o = originais[obj] and originais[obj][prop]
	if o == nil then return end
	local novo = M.traduzir(o, atual)
	escritos[obj][prop] = novo
	if obj[prop] ~= novo then obj[prop] = novo end
end

local function daEquipe(obj): boolean
	local tela = obj:FindFirstAncestorOfClass("ScreenGui")
	return tela ~= nil and IGNORAR[tela.Name] == true
end

local function observar(obj)
	local props
	if obj:IsA("TextLabel") or obj:IsA("TextButton") then
		props = { "Text" }
	elseif obj:IsA("TextBox") then
		props = { "PlaceholderText" }
	elseif obj:IsA("ProximityPrompt") then
		props = { "ActionText", "ObjectText" }
	else
		return
	end
	if originais[obj] or daEquipe(obj) then return end
	originais[obj], escritos[obj] = {}, {}
	obj.AutoLocalize = false
	for _, prop in props do
		originais[obj][prop] = fonte(obj[prop])
		obj:GetPropertyChangedSignal(prop):Connect(function()
			if obj[prop] ~= escritos[obj][prop] then
				originais[obj][prop] = fonte(obj[prop])
				aplicar(obj, prop)
			end
		end)
		aplicar(obj, prop)
	end
end

function M.idioma() return atual end

function M.definir(lingua)
	lingua = ANTIGOS[lingua] or lingua
	if not M.NOMES[lingua] then return end
	atual = lingua
	for obj, props in originais do
		for prop in props do aplicar(obj, prop) end
	end
end

local iniciado = false
function M.iniciar()
	if iniciado then return end
	iniciado = true
	for _, raiz in { workspace, Players.LocalPlayer:WaitForChild("PlayerGui") } do
		raiz.DescendantAdded:Connect(observar)
		for _, obj in raiz:GetDescendants() do observar(obj) end
	end
end

return M
