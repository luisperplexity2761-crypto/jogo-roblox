-- Forca do goleiro: menos poder que ele = defesa garantida. Execute com o UnitTestRunner.
local Config = require(game.ReplicatedStorage.ChuteDeAura.Config)
local A = require(game.ReplicatedStorage.ChuteDeAuraAreas.ConfigAreas)

-- um chute sorteado no campo; devolve o resultado e a distancia entre o goleiro e a bola
local function chutar(area, poder, rng)
	local forca = rng:NextNumber(Config.ForcaMinima, 1)
	local duracao, mudancas, t = Config.duracaoVoo(forca), {}, 0
	while true do
		t += rng:NextNumber(0.05, 0.7)
		if t >= duracao then break end
		table.insert(mudancas, { t = t, direcao = rng:NextInteger(-1, 1) })
	end
	local defesa = A.pensar(area, {}, rng, poder)
	local x = Config.simularX(mudancas, duracao)
	local g = A.goleiroNoVoo(mudancas, duracao, rng:NextNumber(0, 1000), duracao, area, defesa)
	return A.julgar(forca, x, g, A.alcance(area, poder)), math.abs(x - g)
end

return function(t)
	local e = t.expect
	t.test("A força sobe de campo em campo e fica abaixo da rede", function()
		for i, a in A.Areas do
			e.truthy(i == 1 or a.goleiro > A.Areas[i - 1].goleiro)
			e.truthy(a.goleiro < Config.resistencia(i))
		end
	end)
	t.test("Com menos força o goleiro nunca deixa passar", function()
		local rng = Random.new(7)
		for area, a in A.Areas do
			for _, parte in { 0.01, 0.5, 0.999 } do
				for _ = 1, 300 do
					local r, longe = chutar(area, a.goleiro * parte, rng)
					e.falsy(r == "GOL")
					e.truthy(r == "FORA" or longe < 8) -- da para ver ele chegando na bola
				end
			end
		end
	end)
	t.test("Com a mesma força ou mais dá para fazer gol e para errar", function()
		local rng = Random.new(8)
		for area, a in A.Areas do
			local conta = { GOL = 0, DEFENDEU = 0, FORA = 0, FRACO = 0 }
			for _ = 1, 400 do
				local r = chutar(area, a.goleiro, rng)
				conta[r] += 1
			end
			e.truthy(conta.GOL > 0 and conta.DEFENDEU > 0)
		end
	end)
end
