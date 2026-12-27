class_name Estatisticas
## Números que ajudam a equilibrar um baralho.


static func calcular(baralho: Array) -> Dictionary:
	var r := {"total": baralho.size(), "vigor": 0, "truque": 0, "habilidade": 0,
		"gera": {"F": 0, "D": 0, "I": 0, "M": 0}, "custa": {"F": 0, "D": 0, "I": 0, "M": 0},
		"custo_medio": 0.0, "vigor_por_mao": 0.0, "pontos_por_mao": 0.0, "mao_sem_vigor": 0.0}
	var custo_total := 0
	for id: String in baralho:
		var carta := Cartas.obter(id)
		r[carta.tipo] += 1
		if carta.tipo == "vigor":
			for tipo: String in carta.gera:
				r.gera[tipo] += carta.gera[tipo]
		for tipo: String in carta.custo:
			r.custa[tipo] += carta.custo[tipo]
			custo_total += carta.custo[tipo]
	var acoes: int = r.truque + r.habilidade
	if acoes > 0:
		r.custo_medio = float(custo_total) / acoes
	if r.total > 0:
		var mao := mini(Balanceamento.MAO, r.total)
		r.vigor_por_mao = float(mao) * r.vigor / r.total
		r.pontos_por_mao = float(mao) * (r.gera.F + r.gera.D + r.gera.I + r.gera.M) / r.total
		# Chance de comprar "mao" cartas seguidas sem nenhum vigor.
		var chance := 1.0
		for i in mao:
			chance *= maxf(0.0, float(acoes - i) / (r.total - i))
		r.mao_sem_vigor = chance
	return r
