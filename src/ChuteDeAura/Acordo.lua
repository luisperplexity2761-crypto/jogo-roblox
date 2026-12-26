-- As chaves dos jogadores são independentes. Antes de concluir, cada perfil
-- guarda a oferta pendente, nunca a carta recebida. Uma terceira chave imutável
-- decide os dois lados. Na reabertura, recuperação e remoção ocorrem na mesma escrita.
local M = require(game.ReplicatedStorage.ChuteDeAura.Clube)
local A = {}
function A.decidir(loja,id,confirmar)
	local ok,valor = pcall(function()
		return loja:UpdateAsync("Troca_"..id,function(anterior)
			return anterior or (if confirmar then "ok" else "cancelada")
		end)
	end)
	return if ok then valor else nil
end
function A.recuperar(dados,oferta,decisao)
	assert(decisao=="ok" or decisao=="cancelada")
	if decisao=="ok" then M.aplicarTroca(dados,oferta) end
end
return A
