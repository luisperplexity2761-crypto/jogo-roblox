--!strict
-- Quem e da equipe. Fica so no servidor.
-- PAINEL: contas que, alem do criador do jogo, usam o Painel do dono. Quem esta aqui muda os proprios numeros,
-- entao nunca aparece em ranking: nem no do mundo, nem no do servidor, nem na Copa do chute.
-- FORA_DO_TOP: contas da equipe SEM painel que tambem nao podem aparecer.
local Donos = {}

Donos.PAINEL = {
	[1641368595] = true, -- nathan2445677
	[689553353] = true, -- roblox_user_689553353 (Red)
	[9782896657] = true, -- Dkzn33
} :: { [number]: boolean }

Donos.FORA_DO_TOP = {
	[8578437500] = true, -- Zknathanboy
} :: { [number]: boolean }

function Donos.temPainel(userId: number): boolean
	return Donos.PAINEL[userId] == true or (game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId)
end

function Donos.foraDoTop(userId: number): boolean
	return Donos.FORA_DO_TOP[userId] == true or Donos.temPainel(userId)
end

return Donos
