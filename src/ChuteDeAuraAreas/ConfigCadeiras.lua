--!strict
-- Cadeira extensora: todos os numeros do treino de perna. Servidor e cliente usam os mesmos.
local C = {}

C.Etiqueta = "CadeiraExtensora" -- toda cadeira do mapa tem esta tag
C.Campos = { [1] = true } -- campos em que a cadeira substitui o treino antigo

-- poder: quanto precisa para liberar no campo 1 (nos outros, multiplica pelo ganho do campo)
-- vezes: multiplica o ganho de poder de cada repeticao
export type Carga = { nome: string, poder: number, vezes: number, faixa: Color3, grossura: number, faixas: number, corrente: boolean, brilha: boolean, discos: number, raio: number, peso: Color3 }
C.Cargas = {
	{ nome = "FAIXA LEVE", poder = 0, vezes = 1, faixa = Color3.fromRGB(255, 220, 70), grossura = 0.12, faixas = 1, corrente = false, brilha = false, discos = 0, raio = 0, peso = Color3.new(1, 1, 1) },
	{ nome = "FAIXA MÉDIA + 5 KG", poder = 100, vezes = 1.05, faixa = Color3.fromRGB(80, 215, 110), grossura = 0.2, faixas = 1, corrente = false, brilha = false, discos = 1, raio = 0.6, peso = Color3.fromRGB(80, 215, 110) },
	{ nome = "FAIXA GROSSA + 10 KG", poder = 300, vezes = 1.25, faixa = Color3.fromRGB(60, 145, 255), grossura = 0.3, faixas = 1, corrente = false, brilha = false, discos = 2, raio = 0.7, peso = Color3.fromRGB(60, 145, 255) },
	{ nome = "FAIXA DUPLA + 20 KG", poder = 500, vezes = 1.5, faixa = Color3.fromRGB(235, 65, 75), grossura = 0.24, faixas = 2, corrente = false, brilha = false, discos = 3, raio = 0.85, peso = Color3.fromRGB(235, 65, 75) },
	{ nome = "CORRENTE + 50 KG", poder = 800, vezes = 1.75, faixa = Color3.fromRGB(150, 155, 170), grossura = 0.24, faixas = 2, corrente = true, brilha = false, discos = 3, raio = 1.05, peso = Color3.fromRGB(45, 48, 60) },
	{ nome = "CORRENTE DE AURA + 100 KG", poder = 1200, vezes = 2, faixa = Color3.fromRGB(200, 90, 255), grossura = 0.26, faixas = 2, corrente = true, brilha = true, discos = 4, raio = 1.2, peso = Color3.fromRGB(110, 45, 190) },
} :: { Carga }

-- tempos de uma repeticao, em segundos
C.Sobe = 0.42
C.Segura = 0.32
C.Desce = 0.41
C.Duracao = C.Sobe + C.Segura + C.Desce
C.PerfeitoDe = 0.4 -- tocar de novo com a perna em cima vale outra repeticao inteira
C.PerfeitoAte = 0.76
C.Sozinho = 2.6 -- quem so fica sentado faz uma repeticao a cada tanto tempo

function C.cargaDe(poder: number, ganhoCampo: number): number
	local n = 1
	for i, c in C.Cargas do
		if poder >= c.poder * ganhoCampo then
			n = i
		end
	end
	return n
end

-- Quanto a perna esta esticada (0 a 1) no instante t da repeticao.
function C.esticada(t: number): number
	if t <= 0 or t >= C.Duracao then
		return 0
	elseif t < C.Sobe then
		return math.sin(t / C.Sobe * math.pi / 2)
	elseif t < C.Sobe + C.Segura then
		return 1
	end
	local k = (t - C.Sobe - C.Segura) / C.Desce
	return 1 - k * k
end

-- 1.05 vira "1,05"
function C.numero(n: number): string
	local s = string.format("%.2f", n)
	s = s:gsub("0+$", ""):gsub("%.$", "")
	return (s:gsub("%.", ","))
end

return C
