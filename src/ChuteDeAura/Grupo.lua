-- GRUPO DO ROBLOX (LJN Studio): bau de entrada, bonus de membro e craque exclusivo. Servidor e cliente usam os mesmos numeros.
-- O numero do grupo e fixo: funciona igual com o jogo no perfil do Luis ou no grupo.
local Grupo = {}
Grupo.ID = 283808458
-- >>> AJUSTE AQUI <<<
Grupo.Bau = { moedas = 500, cristais = 50, craque = "eljay" } -- uma vez por jogador; moedas sao multiplicadas pelo premio da melhor area
Grupo.BonusMoedas = 10 -- % a mais em todo gol, enquanto estiver no grupo
Grupo.Distancia = 22 -- ate onde o jogador pode estar do bau

-- o atributo NoGrupo e escrito so pelo servidor (modulo GrupoServidor)
function Grupo.vezes(p): number
	return if p:GetAttribute("NoGrupo") == true then 1 + Grupo.BonusMoedas / 100 else 1
end

return Grupo
