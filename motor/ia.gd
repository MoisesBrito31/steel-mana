class_name IA
extends RefCounted
## Adversário controlado pelo computador.
##
## Simula suas jogadas em cópias do combate e escolhe a sequência de melhor resultado.
## A cópia não contém a mão do adversário nem a ordem dos baralhos: a IA não trapaceia.

const PROFUNDIDADE := 3
const LARGURA := 5
const GANHO_MINIMO := 0.15
## Cartas de ação que a IA guarda de um turno para o outro.
const MANTER := 2

var time := 1
var rng := RandomNumberGenerator.new()
## O adversário acabou de passar: se a IA também passar, o turno termina.
var _turno_acabando := false


static func criar(time_da_ia: int, semente := -1) -> IA:
	var ia := IA.new()
	ia.time = time_da_ia
	if semente >= 0:
		ia.rng.seed = semente
	return ia


## Devolve um comando válido para o momento atual do combate.
func decidir(c: Combate) -> Dictionary:
	_turno_acabando = c.pilha.is_empty() and c.passes > 0
	if c.em_escolha():
		return _escolher(c)
	if c.em_descarte():
		return _descartar(c)
	for p in c.do_time(time):
		for i in p.mao.size():
			if Cartas.obter(p.mao[i]).tipo == "vigor" and not _guarda_vigor(p, p.mao[i]) and c.motivo_carta(p, i) == "":
				return {"acao": "carta", "p": p.indice, "i": i}
	return _responder(c) if c.em_janela() else _agir(c)


# --- Busca ---

## reagir: ao simular um ataque próprio, considera a melhor reação de ataque da mão.
func _simular(c: Combate, comando: Dictionary, reagir := true) -> Combate:
	var copia := c.clonar(time, rng.randi())
	if not comando.is_empty():
		copia.executar(comando)
	# Conclui a jogada sem novas respostas.
	while not copia.pilha.is_empty() and not copia.acabou:
		if copia.em_escolha():
			copia.executar({"acao": "escolher", "i": 0})
		elif copia.em_descarte():
			copia.executar({"acao": "descartar", "cartas": []})
		elif reagir and copia.em_janela() and copia.topo().janela == "ataque_escolhido" and copia.quem_decide() == time:
			reagir = false
			copia.executar(_melhor_resposta(copia, false))
		elif copia.em_engajar() and (copia.topo().has("extra") or copia.topo().has("investida")) and copia.quem_decide() == time:
			copia.executar(_melhor_resposta(copia, false))
		else:
			copia.executar({"acao": "passar"})
	return copia


func _candidatos(c: Combate) -> Array[Dictionary]:
	return c.comandos_possiveis(true).filter(func(k: Dictionary) -> bool:
		if k.acao == "passar":
			return false
		if k.acao != "carta":
			return true
		var p := c.personagens[k.p]
		var id := p.mao[k.i]
		var carta := Cartas.obter(id)
		if carta.tipo == "vigor":
			return false
		if carta.get("alvo", "") in ["casa", "direcao"]:
			return c.area_carta(p, id, k.casa).any(func(casa: Vector2i) -> bool:
				var alvo := c.em(casa)
				return alvo != null and alvo.time != time)
		return true)


## Força que rende mais descartada por Usar o Peso do Corpo do que gerando vigor.
func _guarda_vigor(p: Personagem, id: String) -> bool:
	if id != "vigor_forca" or not "peso_do_corpo" in p.mao or p.dados_arma().get("tipo", "") != "corpo":
		return false
	return p.dados_arma().modos.any(func(modo: Dictionary) -> bool:
		return p.reserva.F >= modo.custo.get("F", 0) + 1 and p.reserva.D >= modo.custo.get("D", 0))


func _responder(c: Combate) -> Dictionary:
	return _melhor_resposta(c, true)


func _melhor_resposta(c: Combate, reagir: bool) -> Dictionary:
	var melhor := {"acao": "passar"}
	var valor := avaliar(_simular(c, melhor, reagir)) + GANHO_MINIMO
	for comando in _candidatos(c):
		var v := avaliar(_simular(c, comando, reagir))
		if v > valor:
			valor = v
			melhor = comando
	return melhor


func _agir(c: Combate) -> Dictionary:
	var melhor := {"acao": "passar"}
	var melhor_valor := avaliar(c) + GANHO_MINIMO
	var nos: Array[Dictionary] = [{"estado": c, "primeiro": {}}]
	for nivel in PROFUNDIDADE:
		var novos: Array[Dictionary] = []
		for no in nos:
			for comando in _candidatos(no.estado):
				var estado := _simular(no.estado, comando)
				var valor := avaliar(estado) - 0.1 * nivel
				var primeiro: Dictionary = comando if nivel == 0 else no.primeiro
				if valor > melhor_valor:
					melhor_valor = valor
					melhor = primeiro
				if not estado.acabou:
					# Continua o plano como se o adversário passasse.
					estado.prioridade = time
					estado.passes = 0
					novos.append({"estado": estado, "primeiro": primeiro, "valor": valor, "preparo": _prepara(no.estado, comando)})
		novos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.valor > b.valor)
		var preparos := novos.filter(func(n: Dictionary) -> bool: return n.preparo)
		nos = novos.slice(0, LARGURA)
		for no: Dictionary in preparos.slice(0, 3):
			if not no in nos:
				nos.append(no)
	return melhor


## Cartas que só valem pelo que vem depois (bônus temporários) ficam no plano.
func _prepara(c: Combate, comando: Dictionary) -> bool:
	if comando.acao != "carta":
		return false
	return Cartas.obter(c.personagens[comando.p].mao[comando.i]).get("efeitos", []).any(
		func(e: Dictionary) -> bool: return e.tipo == "temp")


# --- Avaliação ---

func avaliar(c: Combate) -> float:
	if c.acabou:
		return -200.0 if c.vencedor == Combate.EMPATE else (1000.0 if c.vencedor == time else -1000.0)
	var total := 0.0
	for p in c.personagens:
		if p.vivo():
			total += _valor(c, p) * (1.0 if p.time == time else -1.0)
	for p in c.do_time(time):
		total += _posicao(c, p) + _cartas(p)
	return total


func _valor(c: Combate, p: Personagem) -> float:
	var v := 10.0 + p.vida - 0.3 * maxi(0, 10 - p.vida)
	if p.traco("remontar") and not p.remontou:
		v += 7.0
	for id in p.melhorias:
		v += 2.5 + 1.5 * maxi(0, Cartas.obter(id).nivel - 3)
	for tipo: String in p.reserva:
		v += 0.3 * mini(p.reserva[tipo], 10) + 0.03 * maxi(0, p.reserva[tipo] - 10)
	v += CorposDB.ARMADURAS.get(p.armadura, {}).get("reducao", 0)
	v += 0.6 * CorposDB.ESCUDOS.get(p.escudo, {}).get("reducao", 0)
	# Perde o resto do turno: pesa mais quanto mais ainda poderia fazer.
	if p.com_condicao("atordoado", c.turno):
		v -= 2.0 + 0.3 * mini(p.reserva.F + p.reserva.D + p.reserva.I + p.reserva.get("M", 0), 10)
	if p.soma("exposto", c.turno + 1) > 0:
		v -= 1.0
	v += 0.45 * p.soma("forca_interior", c.turno + 1)
	# Patada de Urso: um turno inteiro sem poder gastar Força.
	if p.soma("sem_forca", c.turno + 1) > 0:
		v -= 2.0 + 0.3 * mini(p.reserva.F, 10)
	v += 0.6 * p.soma("rosnado", c.turno + 1)
	if p.soma("emboscada", c.turno + 1) > 0:
		v += 1.5 if c.inimigos_em(p, c.casas_arma(p)).is_empty() else 0.6 * p.dados_arma().get("dano", 0)
	if p.com_condicao("lento", c.turno):
		v -= 1.0
	if p.com_condicao("envenenado", c.turno):
		v -= 2.0 * Balanceamento.VENENO - 1.0
	if p.com_condicao("enraizado", c.turno):
		v -= 2.0 if p.dados_arma().get("tipo", "") == "corpo" and c.inimigos_em(p, c.casas_arma(p)).is_empty() else 0.7
	return v


func _posicao(c: Combate, p: Personagem) -> float:
	var arma := p.dados_arma()
	var de_longe := ataca_de_longe(p)
	var ideal := _alcance_ideal(p) if de_longe else int(arma.get("alcance", {}).get("alcance_max", 1))
	var perto := 99
	var v := 0.0
	for inimigo in c.do_time(1 - time):
		# Quem precisa chegar perto conta o caminho de verdade, para não encalhar atrás de pedras e lagos.
		perto = mini(perto, Mapa.distancia(p.pos, inimigo.pos) if de_longe else c.mapa.custos_ate(inimigo.pos).get(p.pos, 98))
		if de_longe and inimigo.dados_arma().get("tipo", "") == "corpo":
			v -= _perigo(c, p, inimigo)
	if perto < 99:
		v -= 0.4 * maxi(0, perto - ideal)
	if not de_longe and c.engaja_de(p, p.pos):
		v += 0.5
	# Mana guardada para repelir quem engajar.
	var ha_corpo := c.do_time(1 - time).any(func(i: Personagem) -> bool: return i.dados_arma().get("tipo", "") == "corpo")
	if de_longe and ha_corpo and "repulsao" in p.mao and c.pode_pagar(p, c.custo_carta(p, "repulsao")):
		v += 3.0
	# Do pântano se sai mais devagar.
	if c.mapa.terreno(p.pos) == "pantano":
		v -= 0.3
	if de_longe:
		# Bordas e cantos deixam menos rotas de fuga.
		for eixo in 2:
			if p.pos[eixo] == 0 or p.pos[eixo] == c.mapa.tamanho[eixo] - 1:
				v -= 0.3
	return v


## Foco em ataques à distância: arma de projétil ou pelo menos duas cartas de ataque de longe.
func ataca_de_longe(p: Personagem) -> bool:
	if p.dados_arma().get("tipo", "") == "projetil":
		return true
	var cartas := 0
	for id: String in p.mao + p.baralho + p.descarte:
		if _alcance_ataque(id) > 1:
			cartas += 1
	return cartas >= 2


func _alcance_ataque(id: String) -> int:
	var carta := Cartas.obter(id)
	for efeito: Dictionary in carta.get("efeitos", []):
		if efeito.tipo == "ataque":
			return carta.get("alcance", {}).get("alcance_max", 0)
	return 0


func _alcance_ideal(p: Personagem) -> int:
	var arma := p.dados_arma()
	var alcance: int = arma.alcance.alcance_max if arma.get("tipo", "") == "projetil" else 0
	for id in p.mao:
		alcance = maxi(alcance, _alcance_ataque(id))
	return alcance if alcance > 0 else 5


## Quanto custa ficar onde um inimigo corpo a corpo alcança: agora, neste turno ou no próximo.
func _perigo(c: Combate, p: Personagem, inimigo: Personagem) -> float:
	var disponivel := inimigo.movimento_disponivel(c.turno)
	var proximo := 0 if inimigo.com_condicao("enraizado", c.turno + 1) else inimigo.movimento_maximo(c.turno + 1)
	var custos := c.casas_movimento(inimigo, maxi(disponivel, proximo))
	var ao_alcance := c.mapa.casas_no_alcance(p.pos, inimigo.dados_arma().alcance)
	var menor := 99
	for casa in ao_alcance:
		menor = mini(menor, custos.get(casa, 99))
	var perigo := 0.0
	if inimigo.pos in ao_alcance:
		perigo = 7.0
	elif menor <= disponivel:
		perigo = 5.0 + 0.3 * (disponivel - menor)
	elif menor <= proximo:
		perigo = 2.0 + 0.3 * (proximo - menor)
	# Enquanto o inimigo ainda pode avançar, vale guardar movimento para fugir depois dele.
	if disponivel > 0 and not _turno_acabando:
		perigo -= 0.8 * p.movimento_disponivel(c.turno)
	return perigo


func _cartas(p: Personagem) -> float:
	var v := 0.0
	for id in p.mao:
		match Cartas.obter(id).tipo:
			"vigor": v += 0.8
			"desvantagem": v -= 4.0
			_: v += 0.3
	if p.compra_ate > 0:
		v += 2.0
	return v - p.baralho.count("fadiga") - p.descarte.count("fadiga")


# --- Escolhas ---

func _escolher(c: Combate) -> Dictionary:
	var t := c.topo()
	var p: Personagem = t.p
	var melhor := 0
	var melhor_valor := -INF
	for i in t.opcoes.size():
		var v := 0.0
		match t.motivo:
			"vigor": v = _falta(p, t.opcoes[i]) + (0.5 if t.opcoes[i] == "D" and _disputa_prioridade(c) else 0.0)
			"descartar": v = -_utilidade(c, p, t.opcoes[i])
			"compra_paga": v = 1.0 - i
			"buscar": v = _utilidade(c, p, t.opcoes[i])
		if v > melhor_valor:
			melhor_valor = v
			melhor = i
	return {"acao": "escolher", "i": melhor}


## Mais 1 de Destreza empata ou desempata quem começa o próximo turno.
func _disputa_prioridade(c: Combate) -> bool:
	var diferenca := 0
	for p in c.personagens:
		if p.vivo():
			diferenca += p.reserva.D * (1 if p.time == time else -1)
	return diferenca in [-1, 0]


## Quanto o personagem precisa deste tipo de vigor.
func _falta(p: Personagem, tipo: String) -> float:
	var custo := 0.0
	for id in p.mao:
		custo += Cartas.obter(id).custo.get(tipo, 0)
	for id in p.melhorias:
		if tipo == "I":
			custo += Cartas.obter(id).passivo.get("compra_ao_ferir", 0)
	var arma := 0.0
	for modo: Dictionary in p.dados_arma().get("modos", []):
		arma = maxf(arma, modo.custo.get(tipo, 0) + (0.5 if modo.get("x", "") == tipo else 0.0))
	return custo + arma - 0.7 * p.reserva[tipo]


func _utilidade(c: Combate, p: Personagem, id: String) -> float:
	var carta := Cartas.obter(id)
	if carta.tipo == "vigor":
		return 5.0
	var requisitos: Array = carta.get("requisitos", [])
	if id in p.melhorias or (carta.has("protege_aliado") and c.do_time(p.time).size() < 2) \
			or ("sem_armadura" in requisitos and p.armadura != "") \
			or ("com_escudo" in requisitos and p.escudo == "") \
			or ("arma_corpo" in requisitos and p.dados_arma().get("tipo", "") != "corpo"):
		return -5.0
	var v := 3.0
	for tipo: String in carta.custo:
		if tipo != "Q":
			v -= maxi(0, carta.custo[tipo] - p.reserva[tipo])
	return v


## Guarda só as melhores cartas de ação e troca o resto, para a mão não travar sem vigor.
func _descartar(c: Combate) -> Dictionary:
	var p: Personagem = c.topo().p
	var inimigo_corpo := c.do_time(1 - time).any(
		func(i: Personagem) -> bool: return i.dados_arma().get("tipo", "") == "corpo")
	var notas: Array = []
	for i in p.mao.size():
		var carta := Cartas.obter(p.mao[i])
		var nota := _utilidade(c, p, p.mao[i])
		if carta.tipo != "vigor":
			if carta.has("janelas") or _alcance_ataque(p.mao[i]) > 0:
				nota += 1.0
			# Segurar quem ataca de longe adianta pouco.
			for efeito: Dictionary in carta.get("efeitos", []):
				if efeito.tipo in ["empurrar", "condicao"] and not inimigo_corpo:
					nota -= 3.0
		notas.append([nota, i])
	notas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var cartas: Array = []
	var mantidas := 0
	for par: Array in notas:
		if Cartas.obter(p.mao[par[1]]).tipo == "vigor" or Cartas.obter(p.mao[par[1]]).get("unica", false):
			continue
		if par[0] >= 1.0 and mantidas < MANTER:
			mantidas += 1
		else:
			cartas.append(par[1])
	return {"acao": "descartar", "cartas": cartas}
