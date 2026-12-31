class_name Combate
extends RefCounted
## Motor de combate. Não conhece a interface.
##
## Toda jogada entra por executar(comando), venha do jogador, da IA ou da rede.
## O que ainda precisa ser resolvido fica em uma pilha de tarefas: ataques, cartas,
## janelas de resposta e escolhas. O topo da pilha é sempre o que está acontecendo agora.

signal mudou
signal registrado(texto: String)
## O que acabou de acontecer, na ordem, para a interface animar: {t = tipo, ...}.
## Não participa das regras; as simulações da IA não têm ouvintes.
signal ocorreu(evento: Dictionary)

const NOMES_TIME := ["Azul", "Vermelho"]
const EMPATE := 2
const ATORDOADO := "Atordoado: não faz mais nada neste turno."

var rng := RandomNumberGenerator.new()
var mapa: Mapa
var personagens: Array[Personagem] = []
var turno := 1
var inicial := 0
## Por que o time inicial deste turno começou, para a interface.
var motivo_inicial := ""
var prioridade := 0
var passes := 0
var pilha: Array[Dictionary] = []
var acabou := false
var vencedor := -1


# --- Preparação da partida ---

## id_mapa: um estilo de MapasDB, que sorteia o campo, ou um mapa fixo.
func iniciar(configs: Array, id_mapa: String, semente := -1) -> void:
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()
	mapa = Mapa.gerar(id_mapa, rng.seed) if MapasDB.ESTILOS.has(id_mapa) else Mapa.carregar(id_mapa)
	var usados := [0, 0]
	for config: Dictionary in configs:
		var p := Personagem.criar(config)
		p.indice = personagens.size()
		p.time = config.time
		p.pos = mapa.entradas[p.time][usados[p.time]]
		usados[p.time] += 1
		personagens.append(p)
		_embaralhar(p.baralho)
		_comprar_ate(p, p.tamanho_mao)
		if p.monstro != "":
			p.mao.append_array(MonstrosDB.FICHAS[p.monstro].get("inatas", []))
	_definir_inicial()


## Começa o turno quem tem mais Destreza na reserva, somando o time. Empate vai para sorteio.
func _definir_inicial() -> void:
	var destreza := [0, 0]
	for p in personagens:
		if p.vivo():
			destreza[p.time] += p.reserva.D + p.agilidade
	if destreza[0] == destreza[1]:
		inicial = rng.randi_range(0, 1)
		motivo_inicial = "sorteio, Destreza empatada em %d" % destreza[0]
	else:
		inicial = 0 if destreza[0] > destreza[1] else 1
		motivo_inicial = "mais Destreza: %d a %d" % [destreza.max(), destreza.min()]
	prioridade = inicial
	_log("Turno %d. A prioridade é do time %s (%s)." % [turno, NOMES_TIME[prioridade], motivo_inicial])


# --- Cópia para simulação ---

## Cópia independente, vista pelo time indicado: a mão do outro time fica vazia
## e a ordem dos baralhos é sorteada de novo, para não revelar informação oculta.
func clonar(visao: int, semente: int) -> Combate:
	var n := Combate.new()
	n.rng.seed = semente
	n.mapa = mapa
	n.turno = turno
	n.inicial = inicial
	n.motivo_inicial = motivo_inicial
	n.prioridade = prioridade
	n.passes = passes
	n.acabou = acabou
	n.vencedor = vencedor
	for p in personagens:
		var copia := p.clonar()
		n._embaralhar(copia.baralho)
		if p.time != visao:
			copia.mao.clear()
		n.personagens.append(copia)
	var feitos: Array = []
	for t in pilha:
		n.pilha.append(_copiar(t, n, feitos))
	return n


## Dano que a jogada causaria se ninguém reagisse: índice do personagem -> dano.
## Resolve a jogada em uma cópia, então segue as mesmas regras do combate.
func prever(comando: Dictionary) -> Dictionary:
	var copia := clonar(quem_decide(), 0)
	var danos := {}
	copia.ocorreu.connect(func(e: Dictionary) -> void:
		if e.t == "dano" and not copia.pilha.any(func(t: Dictionary) -> bool: return t.t == "fim_turno"):
			danos[e.p.indice] = danos.get(e.p.indice, 0) + e.valor)
	if copia.executar(comando) != "":
		return {}
	while not copia.pilha.is_empty() and not copia.acabou:
		if copia.em_escolha():
			copia.executar({"acao": "escolher", "i": 0})
		elif copia.em_descarte():
			copia.executar({"acao": "descartar", "cartas": []})
		else:
			copia.executar({"acao": "passar"})
	return danos


## Copia uma tarefa da pilha preservando as referências entre tarefas.
func _copiar(valor: Variant, n: Combate, feitos: Array) -> Variant:
	if valor is Personagem:
		return n.personagens[valor.indice]
	if valor is Array:
		return valor.map(func(v: Variant) -> Variant: return _copiar(v, n, feitos))
	if valor is Dictionary:
		for par: Array in feitos:
			if is_same(par[0], valor):
				return par[1]
		var novo := {}
		feitos.append([valor, novo])
		for chave: Variant in valor:
			novo[chave] = _copiar(valor[chave], n, feitos)
		return novo
	return valor


# --- Consultas ---

func topo() -> Dictionary:
	return {} if pilha.is_empty() else pilha.back()


## Time que precisa decidir agora.
func quem_decide() -> int:
	var t := topo()
	if t.is_empty():
		return prioridade
	return t.p.time if t.t in ["escolha", "descarte", "engajar", "deslocar"] else t.time


func em_janela() -> bool:
	return topo().get("t", "") == "janela"


func em_escolha() -> bool:
	return topo().get("t", "") == "escolha"


## Após se mover até o alcance da arma corpo a corpo: pode atacar sem passar a prioridade.
func em_engajar() -> bool:
	return topo().get("t", "") == "engajar"


## Explosão de Vigor: este personagem escolhe agora o segundo golpe.
func em_golpe_extra(p: Personagem) -> bool:
	return em_engajar() and topo().get("extra", false) and topo().p == p


## Fim da Investida: este personagem escolhe agora o golpe da arma e paga por ele.
func em_investida(p: Personagem) -> bool:
	return em_engajar() and topo().has("investida") and topo().p == p


## Após uma carta de deslocamento: pode se mover antes de passar a prioridade.
func em_deslocar() -> bool:
	return topo().get("t", "") == "deslocar"


## O personagem teria um inimigo no alcance da arma corpo a corpo se estivesse nesta casa?
func engaja_de(p: Personagem, casa: Vector2i) -> bool:
	var arma := p.dados_arma()
	return arma.get("tipo", "") == "corpo" and not inimigos_em(p, mapa.casas_no_alcance(casa, arma.alcance)).is_empty()


## Fim de turno: o personagem escolhe quais cartas descartar antes de comprar.
func em_descarte() -> bool:
	return topo().get("t", "") == "descarte"


## Todos os personagens do time estão atordoados: a prioridade volta sozinha ao adversário.
func perdeu_a_vez(time: int) -> bool:
	return do_time(time).all(func(p: Personagem) -> bool: return p.com_condicao("atordoado", turno))


func do_time(time: int) -> Array[Personagem]:
	return personagens.filter(func(p: Personagem) -> bool: return p.time == time and p.vivo())


func em(casa: Vector2i) -> Personagem:
	for p in personagens:
		if p.vivo() and p.pos == casa:
			return p
	return null


## Movimento que o personagem tem para gastar agora, já contando o terreno em que está.
func movimento(p: Personagem) -> int:
	var disponivel := p.movimento_disponivel(turno)
	return disponivel - _custo_partida(p, disponivel) if disponivel > 0 else 0


## Casas que o personagem alcança, com o custo em movimento de cada uma.
## limite: usa outra quantidade de movimento no lugar da disponível.
func casas_movimento(p: Personagem, limite := -1) -> Dictionary:
	var rotas := _rotas(p, p.movimento_disponivel(turno) if limite < 0 else limite)
	var custos := {}
	for casa: Vector2i in rotas:
		if casa != p.pos:
			custos[casa] = rotas[casa][0]
	return custos


## Gasto ao começar a se mover: a trilha devolve 1, e o pântano cobra 1 a mais.
## O pântano não prende quem só tem 1 de movimento e ainda não andou.
func _custo_partida(p: Personagem, disponivel: int) -> int:
	match mapa.terreno(p.pos):
		"trilha": return 0 if p.trilha else -1
		"pantano": return 1 if disponivel > 1 or p.mov_gasto > 0 else 0
	return 0


## Melhor rota até cada casa: [custo, se já usou a trilha, saídas do alcance de inimigos, casa anterior].
## Vale primeiro o menor custo, depois guardar a trilha, depois sair menos do alcance de inimigos.
func _rotas(p: Personagem, limite: int, alcances := []) -> Dictionary:
	var rotas := {}
	if limite <= 0:
		return rotas
	var ocupadas := {}
	for outro in personagens:
		if outro.vivo():
			ocupadas[outro.pos] = true
	var direcoes := Mapa.RETAS.duplicate()
	if p.soma("diagonal", turno) > 0:
		direcoes.append_array(Mapa.DIAGONAIS)
	var partida := _custo_partida(p, limite)
	rotas[p.pos] = [partida, int(p.trilha or mapa.terreno(p.pos) == "trilha"), 0, p.pos]
	var filas := {partida: [p.pos]}
	for custo in range(partida, limite + 1):
		# A fila pode crescer durante a volta: entrar na trilha pela primeira vez sai de graça.
		var fila: Array = filas.get(custo, [])
		var i := 0
		while i < fila.size():
			var casa: Vector2i = fila[i]
			i += 1
			var rota: Array = rotas[casa]
			if rota[0] != custo:
				continue
			for direcao: Vector2i in direcoes:
				var nova := casa + direcao
				if ocupadas.has(nova) or not mapa.livre(nova):
					continue
				var gasto := custo + mapa.custo(nova)
				if gasto > limite:
					continue
				var usou: int = rota[1]
				if usou == 0 and mapa.terreno(nova) == "trilha":
					usou = 1
					gasto -= 1
				var saidas: int = rota[2]
				for alcance: Array[Vector2i] in alcances:
					if casa in alcance and not nova in alcance:
						saidas += 1
				if rotas.has(nova):
					var atual: Array = rotas[nova]
					if atual[0] < gasto or atual[0] == gasto and (atual[1] < usou or atual[1] == usou and atual[2] <= saidas):
						continue
				rotas[nova] = [gasto, usou, saidas, casa]
				if not filas.has(gasto):
					filas[gasto] = []
				filas[gasto].append(nova)
	return rotas


func casas_arma(p: Personagem) -> Array[Vector2i]:
	return [] as Array[Vector2i] if p.arma == "" else mapa.casas_no_alcance(p.pos, p.dados_arma().alcance)


func inimigos_em(p: Personagem, casas: Array[Vector2i]) -> Array[Vector2i]:
	return casas.filter(func(casa: Vector2i) -> bool:
		var outro := em(casa)
		return outro != null and outro.time != p.time)


## Casas que podem ser escolhidas como alvo da carta.
func alvos_carta(p: Personagem, id: String) -> Array[Vector2i]:
	var carta := Cartas.obter(id)
	var casas := mapa.casas_no_alcance(p.pos, carta.alcance)
	if carta.get("avanca", false):
		casas = casas.filter(func(casa: Vector2i) -> bool: return mapa.casas_da_linha(p.pos, casa, Mapa.distancia(p.pos, casa)).all(func(c: Vector2i) -> bool: return em(c) == null))
	match carta.alvo:
		"inimigo": return inimigos_em(p, casas)
		"aliado": return casas.filter(func(casa: Vector2i) -> bool: return em(casa) != null and em(casa).time == p.time)
		"casa_livre": return casas.filter(func(casa: Vector2i) -> bool: return em(casa) == null)
	return casas


## Casas atingidas se a carta for usada na casa escolhida.
func area_carta(p: Personagem, id: String, casa: Vector2i) -> Array[Vector2i]:
	var carta := Cartas.obter(id)
	if carta.get("alvo", "") == "direcao":
		return mapa.casas_da_linha(p.pos, casa, carta.alcance.alcance_max)
	if carta.has("areaEfeito"):
		return mapa.casas_da_area(casa, carta.areaEfeito)
	return [casa]


# --- Custos ---

func custo_carta(p: Personagem, id: String, x := 0) -> Dictionary:
	var carta := Cartas.obter(id)
	var custo: Dictionary = carta.custo.duplicate()
	if carta.tipo in ["truque", "habilidade"]:
		for i in p.soma("desconto", turno):
			var total := 0
			var maior := ""
			for tipo: String in custo:
				total += custo[tipo]
				if maior == "" or custo[tipo] > custo[maior]:
					maior = tipo
			if total <= 1:
				break
			custo[maior] -= 1
	_somar_x(custo, carta.get("x", ""), x)
	return custo


func custo_modo(p: Personagem, modo: int, x := 0, golpe_extra := em_golpe_extra(p)) -> Dictionary:
	var dados: Dictionary = p.dados_arma().modos[modo]
	var custo: Dictionary = dados.custo.duplicate()
	if golpe_extra:
		for tipo: String in custo:
			custo[tipo] = maxi(1, custo[tipo] - Balanceamento.DESCONTO_GOLPE_EXTRA)
	if custo.has("F"):
		custo.F = maxi(1, custo.F - _passivo(p, "desconto_arma"))
	_somar_x(custo, dados.get("x", ""), x)
	return custo


func _passivo(p: Personagem, chave: String) -> int:
	var total := 0
	for id in p.melhorias:
		total += Cartas.obter(id).passivo.get(chave, 0)
	if p.furioso and chave == "golpes_a_mais":
		total += 1
	return total


## Vigor que pode ser gasto agora. Depois da Patada de Urso, a Força fica presa por um turno.
func _saldo(p: Personagem) -> Dictionary:
	var saldo := p.reserva.duplicate()
	if p.soma("sem_forca", turno) > 0:
		saldo.F = 0
	return saldo


func _falta_vigor(p: Personagem) -> String:
	return "Patada de Urso: você não pode pagar Força neste turno." if p.soma("sem_forca", turno) > 0 else "Vigor insuficiente."


func _somar_x(custo: Dictionary, tipo: String, x: int) -> void:
	if tipo in ["F", "D", "I", "M"] and x > 0:
		custo[tipo] = custo.get(tipo, 0) + x


## com_mao: considera também o vigor que ainda pode ser gerado com cartas da mão.
func pode_pagar(p: Personagem, custo: Dictionary, com_mao := false) -> bool:
	var saldo := _saldo(p)
	if com_mao:
		for id in p.mao:
			var carta := Cartas.obter(id)
			if carta.tipo == "vigor":
				for tipo: String in carta.gera:
					if tipo != "F" or p.soma("sem_forca", turno) == 0:
						saldo[tipo] += carta.gera[tipo]
	for tipo: String in custo:
		if tipo != "Q":
			saldo[tipo] -= custo[tipo]
			if saldo[tipo] < 0:
				return false
	return saldo.values().reduce(func(a: int, b: int) -> int: return a + b, 0) >= custo.get("Q", 0)


func _pagar(p: Personagem, custo: Dictionary) -> void:
	for tipo: String in custo:
		if tipo != "Q":
			p.reserva[tipo] -= custo[tipo]
	for i in custo.get("Q", 0):
		var saldo := _saldo(p)
		var maior := "F"
		for tipo: String in saldo:
			if saldo[tipo] > saldo[maior]:
				maior = tipo
		p.reserva[maior] -= 1


## Maior X possível. "fonte" é um tipo de vigor, "mao_forca" ou "movimento".
func x_maximo(p: Personagem, fonte: String, custo_fixo: Dictionary) -> int:
	match fonte:
		"mao_forca": return p.mao.count("vigor_forca")
		"movimento": return p.movimento_disponivel(turno)
		"F", "D", "I", "M": return maxi(0, _saldo(p)[fonte] - custo_fixo.get(fonte, 0))
	return 0


func x_maximo_carta(p: Personagem, id: String) -> int:
	var carta := Cartas.obter(id)
	var custo := custo_carta(p, id)
	if carta.get("avanca", false) and carta.has("x"):
		return mini(_forca_livre_na_investida(p, custo), carta.x_max)
	return mini(x_maximo(p, carta.get("x", ""), custo), carta.get("x_max", 999))


## Força que sobra para o X da Investida depois de separar o custo do golpe da arma.
func _forca_livre_na_investida(p: Personagem, custo: Dictionary) -> int:
	var livre := 0
	for modo in p.dados_arma().get("modos", []).size():
		var total := custo.duplicate()
		var golpe := custo_modo(p, modo, 0, false)
		for tipo: String in golpe:
			total[tipo] = total.get(tipo, 0) + golpe[tipo]
		if pode_pagar(p, total):
			livre = maxi(livre, p.reserva.F - total.get("F", 0))
	return livre


## Na Investida o dano extra já foi pago na carta, então o X do golpe não vale.
func x_maximo_modo(p: Personagem, modo: int) -> int:
	var dados: Dictionary = p.dados_arma().modos[modo]
	if em_investida(p):
		return dados.get("x_min", 0)
	return x_maximo(p, dados.get("x", ""), custo_modo(p, modo))


# --- Validação ---

## Motivo que impede jogar a carta agora, ou "" se for possível.
func motivo_carta(p: Personagem, i: int, com_mao := false) -> String:
	if acabou:
		return "A partida terminou."
	if not p.vivo() or p.time != quem_decide():
		return "Não é a vez deste personagem."
	if em_escolha() or em_descarte():
		return "Há uma escolha pendente."
	if i < 0 or i >= p.mao.size():
		return "Carta inválida."
	if p.com_condicao("atordoado", turno):
		return ATORDOADO
	var id := p.mao[i]
	var carta := Cartas.obter(id)
	if carta.tipo == "vigor":
		return ""
	if em_deslocar():
		return "Mova-se ou desista do movimento antes de jogar outra carta."
	if em_golpe_extra(p) or em_investida(p):
		return "Agora só é possível atacar com a arma."
	if em_engajar() and (carta.get("subtipo", "") != "ataque" or topo().p != p):
		return "Ao engajar, só é possível atacar."
	if em_janela():
		var erro := _motivo_janela(p, carta)
		if erro != "":
			return erro
	elif not carta.get("acao", not carta.has("janelas")):
		return "Escolha um ataque primeiro: esta carta o reforça." if carta.subtipo == "reacao" else "Só pode ser jogada como resposta."
	if carta.get("subtipo", "") == "melhoria" and id in p.melhorias:
		return "Esta melhoria já está ativa."
	for efeito: Dictionary in carta.get("efeitos", []):
		if efeito.tipo in ["ataque", "investida", "devolver"] and p.soma("nao_ataca", turno) > 0:
			return "Você não pode atacar neste turno."
	for requisito: String in carta.get("requisitos", []):
		var erro := _motivo_requisito(p, requisito)
		if erro != "":
			return erro
	if not pode_pagar(p, custo_carta(p, id), com_mao):
		return _falta_vigor(p)
	if carta.has("x") and x_maximo_carta(p, id) < carta.get("x_min", 0):
		return "Não há recursos para o X mínimo."
	if carta.has("alvo") and alvos_carta(p, id).is_empty():
		return "Nenhum alvo no alcance."
	return ""


func _motivo_janela(p: Personagem, carta: Dictionary) -> String:
	var janela := topo()
	if not janela.janela in carta.get("janelas", []):
		return "Não serve como resposta agora."
	var ref: Dictionary = janela.ref
	match janela.janela:
		"ataque_declarado", "antes_do_dano":
			if carta.has("protege_aliado"):
				if ref.alvo == p or Mapa.distancia(p.pos, ref.alvo.pos) > carta.protege_aliado:
					return "Só protege um aliado próximo."
			elif ref.alvo != p:
				return "Só o alvo do ataque pode usar."
			if carta.subtipo == "esquiva" and ref.sem_esquiva:
				return "Este ataque não pode ser esquivado."
		"ataque_escolhido":
			if ref.atacante != p:
				return "Só quem está atacando pode usar."
		"ataque_resolvido":
			if ref.atacante != p:
				return "Só quem atacou pode usar."
		"ataque_bem_sucedido":
			if ref.atacante != p or not ref.arma or ref.transpassar > 0:
				return "Não se aplica a este ataque."
		"saiu_do_alcance":
			if not p in ref.de:
				return "O inimigo não saiu do seu alcance."
		"engajado":
			if not p in ref.engajados:
				return "Só quem foi engajado pode usar."
		"condicao":
			if ref.alvo != p:
				return "Só quem receberia a condição pode usar."
	return ""


func _motivo_requisito(p: Personagem, requisito: String) -> String:
	var ref: Dictionary = topo().get("ref", {})
	match requisito:
		"sem_armadura": return "" if p.armadura == "" else "Não pode ser usada com armadura."
		"com_escudo": return "" if p.escudo != "" else "Precisa de um escudo."
		"arma_corpo": return "" if p.dados_arma().get("tipo", "") == "corpo" else "Precisa de arma corpo a corpo."
		"nao_atacou": return "" if not p.atacou else "Você já atacou neste turno."
		"ataque_corpo": return "" if ref.get("forma", "") == "corpo" else "Só vale para ataque corpo a corpo."
		"ataque_arma": return "" if ref.get("arma", false) else "Só vale para ataque com arma."
		"pode_se_mover": return "" if not p.com_condicao("enraizado", turno) else "Enraizado: não pode avançar."
		"ataque_magico": return "" if ref.get("magico", false) and not ref.get("arma", false) else "Só vale para magia de ataque."
		"base_normal":
			if ref.golpes[0].sem_dobro:
				return "O segundo golpe não pode ser dobrado."
			return "" if _multiplicador(ref.golpes[0]) == 1 else "O dano base já está dobrado."
		"pode_golpear": return _motivo_golpe_extra(p)
		"ataque_projetil": return "" if ref.get("forma", "") == "projetil" else "Só contra projétil."
		"alvo_unico": return "" if ref.get("alvo_unico", false) else "O ataque tem mais de um alvo."
		"atacante_no_alcance":
			return "" if ref.has("atacante") and ref.atacante.pos in casas_arma(p) else "O atacante está fora do seu alcance."
		"truque_no_baralho":
			for id in p.baralho:
				if Cartas.obter(id).tipo == "truque":
					return ""
			return "Não há truques no baralho."
	return ""


## A carta só serve se der para pagar também o golpe, contando o vigor que está na mão.
func _motivo_golpe_extra(p: Personagem) -> String:
	if p.soma("nao_ataca", turno) > 0:
		return "Você não pode atacar neste turno."
	if inimigos_em(p, casas_arma(p)).is_empty():
		return "Nenhum inimigo no alcance."
	for modo in p.dados_arma().modos.size():
		var custo := custo_carta(p, "explosao_de_vigor")
		var golpe := custo_modo(p, modo, p.dados_arma().modos[modo].get("x_min", 0), true)
		for tipo: String in golpe:
			custo[tipo] = custo.get(tipo, 0) + golpe[tipo]
		if pode_pagar(p, custo, true):
			return ""
	return "Falta vigor para o segundo golpe."


func motivo_modo(p: Personagem, modo: int, com_mao := false) -> String:
	var momento: bool = topo().p == p if em_engajar() else pilha.is_empty() and p.time == prioridade
	if acabou or not p.vivo() or not momento:
		return "Não é o momento de atacar."
	if p.com_condicao("atordoado", turno):
		return ATORDOADO
	var arma := p.dados_arma()
	if arma.is_empty() or modo < 0 or modo >= arma.modos.size():
		return "Sem arma."
	if p.soma("nao_ataca", turno) > 0:
		return "Você não pode atacar neste turno."
	var dados: Dictionary = arma.modos[modo]
	if dados.get("por_turno", false) and p.modos_usados.get(modo, 0) > _passivo(p, "golpes_a_mais") and not em_golpe_extra(p):
		return "Já usado neste turno."
	if not pode_pagar(p, custo_modo(p, modo, dados.get("x_min", 0)), com_mao):
		return _falta_vigor(p)
	if inimigos_em(p, casas_arma(p)).is_empty():
		return "Nenhum inimigo no alcance."
	return ""


func motivo_escudo(p: Personagem, com_mao := false) -> String:
	if acabou or not em_janela() or topo().janela != "ataque_declarado" or p.time != quem_decide():
		return "O escudo só responde a um ataque."
	var ref: Dictionary = topo().ref
	if p.escudo == "":
		return "Sem escudo."
	if ref.alvo != p:
		return "Só o alvo do ataque pode usar."
	if p.com_condicao("atordoado", turno):
		return ATORDOADO
	if not CorposDB.protege(CorposDB.ESCUDOS[p.escudo], ref.magico):
		return "Seu escudo não reduz dano %s." % ("mágico" if ref.magico else "físico")
	if ref.escudo_ativo:
		return "Escudo já ativado neste golpe."
	if not pode_pagar(p, CorposDB.ESCUDOS[p.escudo].custo, com_mao):
		return _falta_vigor(p)
	return ""


func motivo_mover(p: Personagem) -> String:
	var momento: bool = topo().p == p if em_deslocar() else pilha.is_empty() and p.time == prioridade
	if acabou or not p.vivo() or not momento:
		return "Não é o momento de se mover."
	if p.com_condicao("atordoado", turno):
		return ATORDOADO
	if p.com_condicao("enraizado", turno):
		return "Enraizado: não pode se mover."
	if casas_movimento(p).is_empty():
		return "Sem movimento disponível."
	return ""


# --- Comandos ---

## Executa um comando e devolve "" ou o motivo da recusa. Formatos:
## {acao="carta", p, i, x?, casa?}  {acao="atacar", p, modo, x?, casa}  {acao="mover", p, casa}
## {acao="escudo", p}  {acao="escolher", i}  {acao="passar"}
## {acao="descartar", cartas=[posições na mão]}
func executar(c: Dictionary) -> String:
	if acabou:
		return "A partida terminou."
	var erro := ""
	if c.acao == "passar":
		erro = _cmd_passar()
	elif c.acao == "escolher":
		erro = _cmd_escolher(c.i)
	elif c.acao == "descartar":
		erro = _cmd_descartar(c.cartas)
	else:
		if c.p < 0 or c.p >= personagens.size():
			return "Personagem inválido."
		var p := personagens[c.p]
		match c.acao:
			"carta": erro = _cmd_carta(p, c)
			"atacar": erro = _cmd_atacar(p, c)
			"mover": erro = _cmd_mover(p, c.casa)
			"escudo": erro = _cmd_escudo(p)
			_: erro = "Comando desconhecido."
	if erro == "":
		_avancar()
		mudou.emit()
	return erro


func _cmd_passar() -> String:
	if em_escolha() or em_descarte():
		return "É preciso escolher."
	if em_janela() or em_engajar() or em_deslocar():
		pilha.pop_back()
		return ""
	_log("%s passou." % NOMES_TIME[prioridade])
	_passar_vez()
	return ""


func _passar_vez() -> void:
	passes += 1
	prioridade = 1 - prioridade
	if passes >= 2:
		pilha.append({"t": "fim_turno", "etapa": 0})


func _cmd_mover(p: Personagem, casa: Vector2i) -> String:
	var erro := motivo_mover(p)
	if erro != "":
		return erro
	if not casas_movimento(p).has(casa):
		return "Casa fora do movimento disponível."
	var caminho := caminho_ate(p, casa)
	if em_deslocar():
		pilha.pop_back()
	else:
		_iniciar_acao(p)
	var partida := _custo_partida(p, p.movimento_disponivel(turno))
	p.mov_gasto += partida
	if partida != 0:
		_evento("terreno", {"p": p, "terreno": mapa.terreno(p.pos), "casa": p.pos})
	p.trilha = p.trilha or partida < 0
	pilha.append({"t": "mover", "p": p, "caminho": caminho})
	return ""


## Casas percorridas até o destino, sem a de origem.
func caminho_ate(p: Personagem, destino: Vector2i) -> Array[Vector2i]:
	var alcances := do_time(1 - p.time).map(func(inimigo: Personagem) -> Array[Vector2i]: return casas_arma(inimigo))
	var rotas := _rotas(p, p.movimento_disponivel(turno), alcances)
	var caminho: Array[Vector2i] = [destino]
	while rotas[caminho[0]][3] != p.pos:
		caminho.push_front(rotas[caminho[0]][3])
	return caminho


## Inimigos de cujo alcance o personagem sai ao percorrer o caminho.
func saidas_do_alcance(p: Personagem, caminho: Array[Vector2i]) -> Array[Personagem]:
	return do_time(1 - p.time).filter(func(inimigo: Personagem) -> bool:
		var alcance := casas_arma(inimigo)
		var de := p.pos
		for casa in caminho:
			if de in alcance and not casa in alcance:
				return true
			de = casa
		return false)


## Anda casa a casa. Ao sair do alcance de um inimigo, para e abre a janela de resposta;
## depois dela, segue o caminho com o movimento que restar.
func _passo_mover(t: Dictionary) -> void:
	var p: Personagem = t.p
	var trecho: Array[Vector2i] = []
	var de: Array[Personagem] = []
	var emboscado := false
	var antes := p.pos
	var trilha := Vector2i(-1, -1)
	while p.vivo() and de.is_empty() and not emboscado and not t.caminho.is_empty() and p.movimento_disponivel(turno) > 0:
		var custo := 1 if t.get("recuo", false) else mapa.custo(t.caminho[0])
		if custo > p.movimento_disponivel(turno):
			break
		var casa: Vector2i = t.caminho.pop_front()
		de = saidas_do_alcance(p, [casa] as Array[Vector2i])
		if not t.get("recuo", false) and not p.trilha and mapa.terreno(casa) == "trilha":
			p.trilha = true
			trilha = casa
			custo -= 1
		p.mov_gasto += custo
		antes = p.pos
		p.pos = casa
		emboscado = not _emboscadores(p, antes).is_empty()
		trecho.append(casa)
	if not trecho.is_empty():
		_evento("mover", {"p": p, "caminho": trecho, "trilha": trilha})
		_log("%s se moveu %d." % [p.nome, trecho.size()])
	if emboscado:
		_emboscar(p, antes)
	if not de.is_empty():
		_abrir_janela("saiu_do_alcance", 1 - p.time, {"alvo": p, "de": de})
	if emboscado or not de.is_empty():
		return
	pilha.pop_back()
	if not t.get("recuo", false):
		_chegar(p)


## Quem termina um movimento engajando pode atacar com a arma.
func _chegar(p: Personagem) -> void:
	if p.vivo() and engaja_de(p, p.pos):
		pilha.append({"t": "engajar", "p": p})
		var engajados := inimigos_em(p, casas_arma(p)).map(func(alvo: Vector2i) -> Personagem: return em(alvo))
		_abrir_janela("engajado", 1 - p.time, {"alvo": p, "engajados": engajados})


func _cmd_atacar(p: Personagem, c: Dictionary) -> String:
	var erro := motivo_modo(p, c.modo)
	if erro != "":
		return erro
	if not c.casa in inimigos_em(p, casas_arma(p)):
		return "Alvo inválido."
	var arma := p.dados_arma()
	var modo: Dictionary = arma.modos[c.modo]
	var x: int = c.get("x", 0)
	if x < modo.get("x_min", 0) or x > x_maximo_modo(p, c.modo):
		return "Valor de X inválido."
	var extra := em_golpe_extra(p)
	var investida: int = topo().get("investida", 0) if em_investida(p) else 0
	_pagar(p, custo_modo(p, c.modo, x))
	if em_engajar():
		pilha.pop_back()
	else:
		_iniciar_acao(p)
	if not extra:
		p.modos_usados[c.modo] = p.modos_usados.get(c.modo, 0) + 1
	_declarar_ataque(p, em(c.casa), {"base_de": "arma", "base": modo.get("dano", arma.dano), "bonus": x + investida, "nome": "Investida" if investida > 0 else arma.nome, "extra": extra})
	return ""


func _cmd_escudo(p: Personagem) -> String:
	var erro := motivo_escudo(p)
	if erro != "":
		return erro
	_pagar(p, CorposDB.ESCUDOS[p.escudo].custo)
	topo().ref.escudo_ativo = true
	_evento("escudo", {"p": p})
	_log("%s ergueu %s." % [p.nome, CorposDB.ESCUDOS[p.escudo].nome])
	return ""


func _cmd_carta(p: Personagem, c: Dictionary) -> String:
	var erro := motivo_carta(p, c.i)
	if erro != "":
		return erro
	var id := p.mao[c.i]
	var carta := Cartas.obter(id)
	if carta.tipo == "vigor":
		p.mao.remove_at(c.i)
		p.descarte.append(id)
		for tipo: String in carta.gera:
			p.reserva[tipo] += carta.gera[tipo]
			_evento("vigor", {"p": p, "id": id if tipo == carta.gera.keys()[0] else "", "tipo": tipo, "valor": carta.gera[tipo]})
		_log("%s gerou %s." % [p.nome, Cartas.texto_custo(carta.gera)])
		return ""
	if carta.tipo == "desvantagem":
		p.mao.remove_at(c.i)
		_pagar(p, carta.custo)
		_evento("carta", {"p": p, "id": id, "casa": p.pos})
		_log("%s se livrou de %s." % [p.nome, carta.nome])
		return ""
	var x: int = c.get("x", 0)
	if x < carta.get("x_min", 0) or x > x_maximo_carta(p, id):
		return "Valor de X inválido."
	if carta.has("alvo") and not c.get("casa", Vector2i(-1, -1)) in alvos_carta(p, id):
		return "Alvo inválido."

	var ref: Dictionary = topo().get("ref", {})
	if em_engajar():
		pilha.pop_back()
	elif pilha.is_empty():
		_iniciar_acao(p)
	_pagar(p, custo_carta(p, id, x))
	p.mao.remove_at(c.i)
	match carta.get("x", ""):
		"mao_forca":
			for n in x:
				p.mao.erase("vigor_forca")
				p.descarte.append("vigor_forca")
		"movimento":
			p.mov_gasto += x
	if carta.get("unica", false):
		p.gastas.append(id)
	elif carta.subtipo != "melhoria":
		p.descarte.append(id)
	_log("%s jogou %s%s." % [p.nome, carta.nome, " (X = %d)" % x if carta.has("x") else ""])
	_evento("carta", {"p": p, "id": id, "casa": c.get("casa", p.pos)})
	_ao_jogar(p, carta.subtipo)
	pilha.append({"t": "carta", "etapa": 0, "p": p, "id": id, "x": x, "casa": c.get("casa", p.pos), "ref": ref, "anulado": false})
	return ""


func _cmd_escolher(i: int) -> String:
	if not em_escolha():
		return "Não há escolha pendente."
	var t := topo()
	if i < 0 or i >= t.opcoes.size():
		return "Opção inválida."
	var opcao: String = t.opcoes[i]
	var p: Personagem = t.p
	pilha.pop_back()
	match t.motivo:
		"vigor":
			p.reserva[opcao] += Balanceamento.VIGOR_PASSIVO
			_evento("vigor", {"p": p, "id": "", "tipo": opcao, "valor": Balanceamento.VIGOR_PASSIVO})
			_log("%s recebeu %d%s passivo." % [p.nome, Balanceamento.VIGOR_PASSIVO, opcao])
		"descartar":
			p.mao.erase(opcao)
			p.descarte.append(opcao)
			_log("%s descartou uma carta." % p.nome)
		"compra_paga":
			if i == 0:
				_pagar(p, {"I": Cartas.obter(t.id).passivo.compra_ao_ferir})
				p.acumulos[t.id] = 1
				_comprar(p)
				_log("%s pagou para comprar uma carta." % p.nome)
		"buscar":
			p.baralho.erase(opcao)
			p.mao.append(opcao)
			_embaralhar(p.baralho)
			_log("%s buscou um truque." % p.nome)
	return ""


func _cmd_descartar(posicoes: Array) -> String:
	if not em_descarte():
		return "Não é o momento de descartar."
	var p: Personagem = topo().p
	var ordem: Array[int] = []
	for i: int in posicoes:
		if i < 0 or i >= p.mao.size() or i in ordem:
			return "Carta inválida."
		ordem.append(i)
	pilha.pop_back()
	ordem.sort()
	ordem.reverse()
	for i in ordem:
		p.descarte.append(p.mao[i])
		p.mao.remove_at(i)
	if not ordem.is_empty():
		_log("%s descartou %d antes de comprar." % [p.nome, ordem.size()])
	return ""


## Lista jogadas válidas para quem decide agora. Base para testes e para a IA.
## so_extremos: considera apenas o menor e o maior valor de X.
func comandos_possiveis(so_extremos := false) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if acabou:
		return lista
	if em_escolha():
		for i in topo().opcoes.size():
			lista.append({"acao": "escolher", "i": i})
		return lista
	if em_descarte():
		var todas := range(topo().p.mao.size())
		lista.append({"acao": "descartar", "cartas": []})
		for i: int in todas:
			lista.append({"acao": "descartar", "cartas": [i]})
		lista.append({"acao": "descartar", "cartas": todas})
		return lista
	lista.append({"acao": "passar"})
	for p in do_time(quem_decide()):
		if motivo_escudo(p) == "":
			lista.append({"acao": "escudo", "p": p.indice})
		if motivo_mover(p) == "":
			for casa: Vector2i in casas_movimento(p):
				lista.append({"acao": "mover", "p": p.indice, "casa": casa})
		for modo in p.dados_arma().get("modos", []).size():
			if motivo_modo(p, modo) == "":
				var dados: Dictionary = p.dados_arma().modos[modo]
				for casa in inimigos_em(p, casas_arma(p)):
					for x in _valores_x(dados.get("x_min", 0), x_maximo_modo(p, modo), so_extremos):
						lista.append({"acao": "atacar", "p": p.indice, "modo": modo, "x": x, "casa": casa})
		for i in p.mao.size():
			if motivo_carta(p, i) != "":
				continue
			var id := p.mao[i]
			var carta := Cartas.obter(id)
			var casas: Array[Vector2i] = [p.pos]
			if carta.has("alvo"):
				casas = alvos_carta(p, id)
			for casa in casas:
				for x in _valores_x(carta.get("x_min", 0), x_maximo_carta(p, id), so_extremos):
					lista.append({"acao": "carta", "p": p.indice, "i": i, "x": x, "casa": casa})
	return lista


func _valores_x(minimo: int, maximo: int, so_extremos: bool) -> Array:
	return [minimo, maximo] if so_extremos and maximo > minimo else range(minimo, maximo + 1)


# --- Resolução ---

## Ao terminar tudo o que a ação causar, a prioridade passa ao adversário.
func _iniciar_acao(p: Personagem) -> void:
	passes = 0
	pilha.append({"t": "fim_acao", "time": p.time})


func _abrir_janela(janela: String, time: int, ref: Dictionary) -> void:
	pilha.append({"t": "janela", "janela": janela, "time": time, "ref": ref})


func _avancar() -> void:
	while not acabou:
		if pilha.is_empty():
			if not perdeu_a_vez(prioridade):
				return
			_passar_vez()
		elif _passo(pilha.back()):
			return
	if acabou:
		pilha.clear()


## Avança a tarefa do topo. Devolve true se for preciso esperar uma decisão.
func _passo(t: Dictionary) -> bool:
	match t.t:
		"escolha":
			if not t.opcoes.is_empty() and t.p.vivo():
				return true
			pilha.pop_back()
		"engajar":
			for modo in t.p.dados_arma().get("modos", []).size():
				if motivo_modo(t.p, modo, true) == "":
					return true
			for i in t.p.mao.size():
				if Cartas.obter(t.p.mao[i]).tipo != "vigor" and motivo_carta(t.p, i, true) == "":
					return true
			pilha.pop_back()
			if t.has("investida") and t.p.vivo():
				_log("%s não conseguiu atacar: a Investida se perdeu." % t.p.nome)
		"deslocar":
			if motivo_mover(t.p) == "":
				return true
			pilha.pop_back()
		"descarte":
			if not t.p.mao.is_empty():
				return true
			pilha.pop_back()
		"janela":
			if not t.ref.get("anulado", false) and _tem_resposta(t):
				return true
			pilha.pop_back()
		"emboscada": _passo_emboscada(t)
		"chegada": _passo_chegada(t)
		"fim_acao":
			pilha.pop_back()
			prioridade = 1 - t.time
		"mover": _passo_mover(t)
		"recuo": _passo_recuo(t)
		"carta": _passo_carta(t)
		"ataque": _passo_ataque(t)
		"condicao": _passo_condicao(t)
		"fim_turno": _passo_fim_turno(t)
	return false


## Só interrompe o jogo se alguém do time puder mesmo responder.
func _tem_resposta(t: Dictionary) -> bool:
	if t.ref.has("alvo") and not t.ref.alvo.vivo():
		return false
	return do_time(t.time).any(pode_responder)


## O personagem tem alguma resposta para a janela aberta, contando o vigor da mão?
func pode_responder(p: Personagem) -> bool:
	if motivo_escudo(p, true) == "":
		return true
	for i in p.mao.size():
		if Cartas.obter(p.mao[i]).tipo != "vigor" and motivo_carta(p, i, true) == "":
			return true
	return false


func _ao_jogar(p: Personagem, subtipo: String) -> void:
	for id in p.melhorias:
		var passivo: Dictionary = Cartas.obter(id).passivo
		if subtipo in passivo.get("ao_jogar", []) and p.acumulos.get(id, 0) < passivo.max:
			p.acumulos[id] = p.acumulos.get(id, 0) + 1
			_temp(p, passivo.chave, 1)


func _temp(p: Personagem, chave: String, valor: int, inicio := 0, turnos := 1) -> void:
	p.temps.append({"chave": chave, "valor": valor, "de": turno + inicio, "ate": turno + inicio + turnos - 1})


func _passo_carta(t: Dictionary) -> void:
	var p: Personagem = t.p
	var carta := Cartas.obter(t.id)
	if t.etapa == 0:
		t.etapa = 1
		if carta.get("classe", "") == "mago":
			_abrir_janela("magia_declarada", 1 - p.time, t)
		return
	pilha.pop_back()
	if t.anulado:
		_evento("anulada", {"p": p})
		_log("%s foi anulada." % carta.nome)
		if carta.subtipo == "melhoria":
			p.descarte.append(t.id)
		return
	if not p.vivo():
		return
	if carta.subtipo == "melhoria":
		p.melhorias.append(t.id)
	if carta.get("mover_depois", false):
		pilha.append({"t": "deslocar", "p": p})
	for efeito: Dictionary in carta.get("efeitos", []):
		_aplicar_efeito(t, p, carta, efeito)


func _aplicar_efeito(t: Dictionary, p: Personagem, carta: Dictionary, efeito: Dictionary) -> void:
	var ref: Dictionary = t.ref
	match efeito.tipo:
		"anular":
			ref.anulado = true
		"reduzir":
			ref.reducao += efeito.valor
		"curar":
			var quem := em(t.casa) if efeito.get("no_alvo", false) else p
			if quem != null:
				quem.vida = mini(quem.vida_max, quem.vida + efeito.valor)
				_evento("cura", {"p": quem, "valor": efeito.valor, "vida": quem.vida})
		"invocar":
			_invocar(p, efeito.monstro, efeito.quantos)
		"refazer":
			if em(t.casa) != null:
				em(t.casa).remontou = false
		"perder_vida":
			_ferir(p, efeito.valor)
		"temp":
			var valor: int = efeito.get("valor", 0) + efeito.get("por_x", 0) * t.x
			if efeito.get("valor_de", "") == "dano_arma":
				valor = p.dados_arma().dano
			var afetados: Array[Personagem] = [p]
			if efeito.get("no_alvo", false):
				afetados.assign([em(t.casa)] if em(t.casa) != null else [])
			elif efeito.get("time", false):
				afetados = do_time(p.time)
			elif efeito.has("raio"):
				afetados = do_time(p.time).filter(func(outro: Personagem) -> bool:
					return outro != p and outro.monstro in efeito.monstros and outro.pos.distance_squared_to(p.pos) <= efeito.raio * efeito.raio)
				_evento("reforco", {"p": p, "afetados": afetados, "valor": valor, "raio": efeito.raio})
			for quem in afetados:
				if not efeito.get("acumula", true):
					quem.temps = quem.temps.filter(func(e: Dictionary) -> bool: return e.chave != efeito.chave)
				_temp(quem, efeito.chave, valor, efeito.get("inicio", 0), efeito.get("turnos", 1))
		"compra_ate":
			p.compra_ate = maxi(p.compra_ate, efeito.valor)
		"comprar_e_descartar":
			for i in efeito.valor:
				_comprar(p)
			var opcoes := p.mao.filter(func(id: String) -> bool: return Cartas.obter(id).tipo != "desvantagem")
			_pedir_escolha(p, "descartar", "Descarte uma carta", opcoes)
		"buscar":
			var opcoes: Array[String] = []
			for id in p.baralho:
				if Cartas.obter(id).tipo == efeito.categoria and not id in opcoes:
					opcoes.append(id)
			_pedir_escolha(p, "buscar", "Escolha uma carta do baralho", opcoes)
		"teleporte":
			if em(t.casa) == null:
				var antes := p.pos
				p.pos = t.casa
				_evento("teleporte", {"p": p, "casa": t.casa})
				_emboscar(p, antes)
		"empurrar":
			var alvo := em(t.casa)
			if alvo != null:
				_empurrao(p, alvo, efeito.valor)
		"reforcar":
			for golpe: Dictionary in ref.golpes:
				golpe.bonus += efeito.get("valor", 0) + efeito.get("por_x", 0) * t.x
				if efeito.has("condicao"):
					golpe.condicao = efeito.condicao
				if efeito.has("por_reserva"):
					golpe.bonus += p.reserva[efeito.por_reserva]
				if efeito.has("atordoa_com"):
					golpe.atordoa_com = efeito.atordoa_com
					golpe.depois = efeito.depois
				golpe.multiplicador *= efeito.get("multiplicador", 1)
		"investida":
			var antes := p.pos
			var caminho := mapa.casas_da_linha(p.pos, t.casa, Mapa.distancia(p.pos, t.casa))
			p.pos = t.casa
			_evento("mover", {"p": p, "caminho": caminho})
			pilha.append({"t": "engajar", "p": p, "investida": caminho.size() + t.x})
			_emboscar(p, antes)
		"avancar":
			var antes := p.pos
			var caminho := mapa.casas_da_linha(p.pos, t.casa, Mapa.distancia(p.pos, t.casa))
			p.pos = t.casa
			_evento("mover", {"p": p, "caminho": caminho})
			pilha.append({"t": "chegada", "p": p, "condicao": efeito.condicao})
			_emboscar(p, antes)
		"devolver":
			var dano: int = calcular_dano(ref)[0].bruto
			ref.anulado = true
			_declarar_ataque(p, ref.atacante, {"forma": "corpo", "magico": ref.magico, "base": dano, "nome": carta.nome, "em_resposta": true})
		"drenar":
			var alvo := em(t.casa)
			if alvo != null:
				var tipo := "F"
				for outro: String in alvo.reserva:
					if alvo.reserva[outro] > alvo.reserva[tipo]:
						tipo = outro
				var valor: int = mini(efeito.valor, alvo.reserva[tipo])
				_log("%s perdeu %d%s." % [alvo.nome, valor, tipo])
				if valor > 0:
					alvo.reserva[tipo] -= valor
					p.reserva.I += valor
					_evento("drenado", {"p": alvo, "tipo": tipo, "valor": valor})
					_evento("vigor", {"p": p, "id": "", "tipo": "I", "valor": valor})
		"golpe_extra":
			pilha.append({"t": "engajar", "p": p, "extra": true})
		"transpassar":
			ref.transpassar = efeito.valor
		"condicao":
			var alvo := em(t.casa)
			if alvo != null:
				pilha.append({"t": "condicao", "etapa": 0, "alvo": alvo, "condicao": efeito.condicao, "anulado": false})
		"ataque":
			_efeito_ataque(t, p, carta, efeito)


## Traz monstros novos para as casas livres mais próximas. Eles chegam sem cartas nem energia.
func _invocar(p: Personagem, monstro: String, quantos: int) -> void:
	var custos := mapa.custos_ate(p.pos)
	var casas := custos.keys().filter(func(casa: Vector2i) -> bool: return em(casa) == null)
	casas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return custos[a] < custos[b] if custos[a] != custos[b] else a < b)
	for casa: Vector2i in casas.slice(0, quantos):
		var iguais := personagens.filter(func(outro: Personagem) -> bool: return outro.monstro == monstro).size()
		var novo := Personagem.criar(MonstrosDB.config(monstro, "%s %d" % [MonstrosDB.nome(monstro), iguais + 1]))
		novo.indice = personagens.size()
		novo.time = p.time
		novo.pos = casa
		_embaralhar(novo.baralho)
		personagens.append(novo)
		_evento("invocar", {"p": p, "novo": novo})
		_log("%s atendeu ao chamado de %s." % [novo.nome, p.nome])


func _empurrao(p: Personagem, alvo: Personagem, casas: int) -> void:
	var antes := alvo.pos
	_empurrar(p.pos, alvo, casas)
	_evento("empurrao", {"p": alvo, "de": p, "casa": alvo.pos})
	_emboscar(alvo, antes)


## Covarde: depois de acertar, dá um passo de graça para longe do alvo.
func _passo_recuo(t: Dictionary) -> void:
	pilha.pop_back()
	var p: Personagem = t.p
	if not p.vivo() or p.com_condicao("enraizado", turno) or p.com_condicao("atordoado", turno):
		return
	var melhor := p.pos
	for direcao in Mapa.RETAS:
		var casa := p.pos + direcao
		if mapa.livre(casa) and em(casa) == null and casa.distance_squared_to(t.de) > melhor.distance_squared_to(t.de):
			melhor = casa
	if melhor != p.pos:
		p.mov_gasto -= 1
		pilha.append({"t": "mover", "p": p, "caminho": [melhor] as Array[Vector2i], "recuo": true})


## Afasta o alvo pelo eixo de maior distância, ou na diagonal se forem iguais.
func _empurrar(origem: Vector2i, alvo: Personagem, casas: int) -> void:
	var d := alvo.pos - origem
	var direcao := d.sign()
	if absi(d.x) > absi(d.y):
		direcao.y = 0
	elif absi(d.y) > absi(d.x):
		direcao.x = 0
	for i in casas:
		var nova := alvo.pos + direcao
		if not mapa.livre(nova) or em(nova) != null:
			break
		alvo.pos = nova


func _efeito_ataque(t: Dictionary, p: Personagem, carta: Dictionary, efeito: Dictionary) -> void:
	var spec := efeito.duplicate()
	spec.nome = carta.nome
	spec.bonus = t.x if efeito.get("soma_x", false) else 0
	spec.alcance_1 = efeito.get("alcance_1", false) or carta.get("alcance", {}).get("alcance_max", 0) == 1
	match efeito.get("base_de", ""):
		"arma": spec.base = p.dados_arma().get("dano", 0)
		"escudo": spec.base = CorposDB.ESCUDOS[p.escudo].reducao
	if not t.ref.is_empty():
		spec.em_resposta = true
		var alvo: Personagem = t.ref.atacante if t.ref.has("atacante") else t.ref.alvo
		if t.ref.has("de"):
			t.ref.de.erase(p)
		_declarar_ataque(p, alvo, spec)
		return
	var alvos: Array[Personagem] = []
	var area := area_carta(p, t.id, t.casa)
	for casa in area:
		var alvo := em(casa)
		if alvo != null:
			alvos.append(alvo)
	if efeito.get("forma", "") == "magia":
		_evento("area", {"p": p, "id": t.id, "casa": t.casa, "casas": area, "vazia": alvos.is_empty()})
	_declarar_ataques(p, alvos, spec)


func _declarar_ataque(p: Personagem, alvo: Personagem, spec: Dictionary) -> void:
	_declarar_ataques(p, [alvo] as Array[Personagem], spec)


## Depois de escolhido o ataque, o atacante pode usar reações. Elas valem para todos os alvos.
func _declarar_ataques(p: Personagem, alvos: Array[Personagem], spec: Dictionary) -> void:
	var com_arma: bool = spec.get("base_de", "") == "arma"
	var arma := p.dados_arma()
	var forma: String = spec.get("forma", arma.get("tipo", "corpo") if com_arma else "corpo")
	var magico: bool = spec.get("magico", com_arma and arma.get("magico", false))
	var bonus: int = spec.get("bonus", 0)
	for id in p.melhorias:
		var passivo: Dictionary = Cartas.obter(id).passivo
		bonus += passivo.get("dano", 0) + (passivo.get("dano_magico", 0) if magico else 0)
	if p.furioso:
		bonus += 2
	if p.traco("elite"):
		bonus += 1
	bonus += p.vinganca
	if com_arma and do_time(p.time).any(func(outro: Personagem) -> bool: return outro != p and outro.traco("lider")):
		bonus += 1
	if com_arma:
		bonus += p.consumir("forca_interior", turno)
	# Só as habilidades são magias; o ataque do Cajado não é.
	if magico and not com_arma:
		if not p.usou_magia_ataque:
			for id in p.melhorias:
				bonus += Cartas.obter(id).passivo.get("primeira_magia", 0)
		p.usou_magia_ataque = true
	p.atacou = true
	var golpes: Array[Dictionary] = []
	for i in range(alvos.size() - 1, -1, -1):
		golpes.push_front({"t": "ataque", "etapa": 0, "atacante": p, "alvo": alvos[i], "nome": spec.nome,
			"forma": forma, "magico": magico, "arma": com_arma,
			"alcance_1": arma.alcance.alcance_max == 1 if com_arma else spec.get("alcance_1", false),
			"base": spec.base, "multiplicador": 1, "bonus": bonus + (2 if com_arma and _cercado(p, alvos[i]) else 0), "reducao": 0, "cura": spec.get("cura", 0),
			"alvo_unico": alvos.size() == 1, "escudo_ativo": false, "transpassar": 0, "anulado": false,
			"em_resposta": spec.get("em_resposta", false), "sem_dobro": spec.get("extra", false), "sem_resposta": spec.get("sem_resposta", false), "sem_esquiva": spec.get("sem_esquiva", false),
			"condicao": spec.get("condicao", ""), "destroi_armadura": spec.get("destroi_armadura", false),
			"atordoa_com": spec.get("atordoa_com", 0), "depois": ""})
		pilha.append(golpes[0])
	for golpe in golpes:
		_evento("mira", {"p": p, "alvo": golpe.alvo, "nome": spec.nome})
		_log("%s ataca %s com %s." % [p.nome, golpe.alvo.nome, spec.nome])
	if not golpes.is_empty():
		_abrir_janela("ataque_escolhido", p.time, {"atacante": p, "forma": forma, "magico": magico, "arma": com_arma, "golpes": golpes})


## Matilha: outro aliado de quem ataca está em uma casa vizinha ao alvo.
func _cercado(p: Personagem, alvo: Personagem) -> bool:
	return p.traco("matilha") and do_time(p.time).any(func(outro: Personagem) -> bool:
		var d := (outro.pos - alvo.pos).abs()
		return outro != p and maxi(d.x, d.y) == 1)


func _passo_ataque(t: Dictionary) -> void:
	var atacante: Personagem = t.atacante
	var alvo: Personagem = t.alvo
	if not atacante.vivo() or not alvo.vivo():
		pilha.pop_back()
		return
	if t.anulado:
		pilha.pop_back()
		_evento("golpe", {"p": atacante, "alvo": alvo, "forma": t.forma, "magico": t.magico, "anulado": true})
		_log("O ataque com %s foi anulado." % t.nome)
		_ataque_resolvido(t)
		return
	t.etapa += 1
	match t.etapa:
		1:
			if not t.sem_resposta:
				_abrir_janela("ataque_declarado", alvo.time, t)
		2:
			_abrir_janela("ataque_bem_sucedido", atacante.time, t)
		3:
			if not t.sem_resposta:
				_abrir_janela("antes_do_dano", alvo.time, t)
		4:
			pilha.pop_back()
			_evento("golpe", {"p": atacante, "alvo": alvo, "forma": t.forma, "magico": t.magico, "anulado": false})
			var condicao: String = t.condicao
			var depois := ""
			for golpe in calcular_dano(t):
				_aplicar_golpe(t, golpe)
				if golpe.alvo == alvo and t.atordoa_com > 0 and golpe.dano >= t.atordoa_com:
					condicao = "atordoado"
					depois = t.depois
			_ataque_resolvido(t)
			if condicao != "" and alvo.vivo():
				pilha.append({"t": "condicao", "etapa": 0, "alvo": alvo, "condicao": condicao, "depois": depois, "anulado": false})
			if t.cura > 0 and atacante.vivo():
				atacante.vida = mini(atacante.vida_max, atacante.vida + t.cura)
				_evento("cura", {"p": atacante, "valor": t.cura, "vida": atacante.vida})
			if t.arma and alvo.vivo() and atacante.vivo() and atacante.traco("brutamontes"):
				_empurrao(atacante, alvo, 1)
			if t.arma and not t.em_resposta and atacante.traco("covarde"):
				pilha.append({"t": "recuo", "p": atacante, "de": alvo.pos})
			if alvo.time != atacante.time:
				_oferecer_compra(atacante)


## Ritmo de Batalha: pagar para comprar uma carta, uma vez por turno.
func _oferecer_compra(p: Personagem) -> void:
	if not p.vivo() or p.baralho.size() + p.descarte.size() == 0:
		return
	for id in p.melhorias:
		var preco: int = Cartas.obter(id).passivo.get("compra_ao_ferir", 0)
		if preco > 0 and p.reserva.I >= preco and not p.acumulos.has(id):
			_pedir_escolha(p, "compra_paga", "%s: comprar 1 carta?" % Cartas.nome(id), ["Pagar %dI e comprar" % preco, "Não comprar"])
			topo().id = id


## Quem está de emboscada e acaba de ter este inimigo no engajamento. "antes" é a casa de onde ele veio.
func _emboscadores(alvo: Personagem, antes: Vector2i) -> Array[Personagem]:
	return do_time(1 - alvo.time).filter(func(p: Personagem) -> bool:
		var casas := casas_arma(p)
		return _de_emboscada(p) and alvo.pos in casas and not antes in casas)


func _de_emboscada(p: Personagem) -> bool:
	return p.vivo() and p.soma("emboscada", turno) > 0 and p.soma("nao_ataca", turno) == 0 \
			and not p.com_condicao("atordoado", turno) and p.dados_arma().get("tipo", "") == "corpo"


func _emboscar(alvo: Personagem, antes: Vector2i) -> void:
	for p in _emboscadores(alvo, antes):
		pilha.append({"t": "emboscada", "p": p, "alvo": alvo})


func _passo_emboscada(t: Dictionary) -> void:
	pilha.pop_back()
	var p: Personagem = t.p
	if not _de_emboscada(p) or not t.alvo.vivo() or not t.alvo.pos in casas_arma(p):
		return
	p.consumir("emboscada", turno)
	_log("%s estava de emboscada!" % p.nome)
	_declarar_ataque(p, t.alvo, {"base_de": "arma", "base": p.dados_arma().dano, "nome": "Emboscada",
		"em_resposta": true, "sem_resposta": true, "atordoa_com": Balanceamento.EMBOSCADA_ATORDOA})


## Fim do Salto do Tigre: enraíza o inimigo com menos vida no alcance da arma.
func _passo_chegada(t: Dictionary) -> void:
	pilha.pop_back()
	var p: Personagem = t.p
	if not p.vivo() or p.com_condicao("atordoado", turno):
		return
	_chegar(p)
	var alvos := inimigos_em(p, casas_arma(p)).map(func(casa: Vector2i) -> Personagem: return em(casa))
	if alvos.is_empty():
		return
	alvos.sort_custom(func(a: Personagem, b: Personagem) -> bool: return a.vida < b.vida)
	pilha.append({"t": "condicao", "etapa": 0, "alvo": alvos[0], "condicao": t.condicao, "anulado": false})


## Depois do ataque, acertando ou não, quem atacou com arma corpo a corpo pode emendar outro.
func _ataque_resolvido(t: Dictionary) -> void:
	if t.arma and t.forma == "corpo" and not t.em_resposta and not t.sem_dobro and t.atacante.vivo():
		_abrir_janela("ataque_resolvido", t.atacante.time, {"atacante": t.atacante})


## Multiplicador do dano base. Posição Ofensiva vale para todo ataque com arma no turno.
func _multiplicador(t: Dictionary) -> int:
	return maxi(t.multiplicador, 2 if t.arma and not t.sem_dobro and t.atacante.soma("dobro_arma", turno) > 0 else 1)


## Calcula sem alterar nada, então também serve de previsão para a interface.
func calcular_dano(t: Dictionary) -> Array[Dictionary]:
	var p: Personagem = t.atacante
	var total: int = t.base * _multiplicador(t) + t.bonus + t.transpassar + p.soma("dano_causado", turno) + p.soma("rosnado", turno)
	total = maxi(0, total)
	var alvos: Array[Personagem] = [t.alvo]
	if t.transpassar > 0:
		for casa in inimigos_em(p, casas_arma(p)):
			if em(casa) != t.alvo:
				alvos.append(em(casa))
	var golpes: Array[Dictionary] = []
	for i in alvos.size():
		var alvo := alvos[i]
		@warning_ignore("integer_division")
		var bruto := total / alvos.size() + (1 if i < total % alvos.size() else 0)
		if not t.em_resposta:
			bruto += alvo.soma("exposto", turno)
		var reducao := alvo.soma("reducao", turno)
		var quebra: Array[String] = []
		if alvo == t.alvo:
			reducao += t.reducao
		if not t.magico:
			reducao += alvo.soma("reducao_fisica", turno) + (2 if alvo.traco("ossos") else 0)
		var armadura: Dictionary = CorposDB.ARMADURAS.get(alvo.armadura, {})
		if CorposDB.protege(armadura, t.magico):
			reducao += armadura.reducao
			if bruto >= armadura.limiar:
				quebra.append("armadura")
		if t.destroi_armadura and alvo.armadura != "" and quebra.is_empty():
			quebra.append("armadura")
		if t.escudo_ativo and alvo == t.alvo:
			var escudo: Dictionary = CorposDB.ESCUDOS[alvo.escudo]
			reducao += escudo.reducao
			if bruto >= escudo.limiar:
				quebra.append("escudo")
		if t.forma == "corpo":
			reducao += alvo.soma("aparar", turno)
		if t.alcance_1:
			for id in p.melhorias:
				reducao -= Cartas.obter(id).passivo.get("ignora_reducao", 0)
		golpes.append({"alvo": alvo, "bruto": bruto, "quebra": quebra,
			"dano": maxi(Balanceamento.DANO_MINIMO, bruto - maxi(0, reducao))})
	return golpes


func _aplicar_golpe(t: Dictionary, golpe: Dictionary) -> void:
	var alvo: Personagem = golpe.alvo
	if t.forma == "corpo":
		alvo.consumir("aparar", turno)
	if alvo.time != t.atacante.time:
		t.atacante.causou_dano = true
	_log("%s recebeu %d de dano." % [alvo.nome, golpe.dano])
	var gatilho: int = CorposDB.ARMADURAS.get(alvo.armadura, {}).get("perde_destreza", 0)
	if gatilho > 0 and golpe.dano >= gatilho:
		alvo.reserva.D = maxi(0, alvo.reserva.D - 1)
	for parte: String in golpe.quebra:
		_log("%s de %s quebrou!" % ["A armadura" if parte == "armadura" else "O escudo", alvo.nome])
		alvo.set(parte, "")
		_evento("quebra", {"p": alvo, "parte": parte})
	_ferir(alvo, golpe.dano)


func _ferir(p: Personagem, dano: int) -> void:
	_perder_vida(p, dano)
	if acabou:
		return
	var vivos := [not do_time(0).is_empty(), not do_time(1).is_empty()]
	if vivos[0] and vivos[1]:
		return
	acabou = true
	vencedor = EMPATE if not vivos[0] and not vivos[1] else (0 if vivos[0] else 1)
	_log("Empate!" if vencedor == EMPATE else "Vitória do time %s!" % NOMES_TIME[vencedor])


func _perder_vida(p: Personagem, dano: int) -> void:
	p.vida = maxi(0, p.vida - dano)
	_evento("dano", {"p": p, "valor": dano, "vida": p.vida})
	if not p.vivo() and p.traco("remontar") and not p.remontou:
		p.remontou = true
		p.vida = 5
		p.condicoes.clear()
		_evento("remontar", {"p": p, "vida": p.vida})
		_log("%s se remontou!" % p.nome)
	if p.vivo():
		if p.traco("furia") and not p.furioso and p.vida * 2 <= p.vida_max:
			p.furioso = true
			_evento("furia", {"p": p})
			_log("%s está furioso!" % p.nome)
		return
	_evento("queda", {"p": p})
	_log("%s caiu!" % p.nome)
	for aliado in do_time(p.time):
		if aliado.traco("vinganca"):
			aliado.vinganca += 1
			_evento("vinganca", {"p": aliado})
			_log("%s quer vingança!" % aliado.nome)
	if p.traco("corrompido"):
		_evento("explosao", {"p": p})
		_log("%s explode em %s!" % [p.nome, MonstrosDB.ENERGIA])
		for outro in personagens:
			var d := (outro.pos - p.pos).abs()
			# Uma explosão pode derrubar outro corrompido, que explode em seguida.
			if outro.vivo() and maxi(d.x, d.y) == 1:
				_perder_vida(outro, MonstrosDB.EXPLOSAO)


func _passo_condicao(t: Dictionary) -> void:
	if t.etapa == 0:
		t.etapa = 1
		_abrir_janela("condicao", t.alvo.time, t)
		return
	pilha.pop_back()
	if t.anulado:
		_evento("resistiu", {"p": t.alvo})
		_log("%s resistiu à condição." % t.alvo.nome)
		return
	t.alvo.condicoes[t.condicao] = turno if t.condicao == "atordoado" else turno + 1
	_evento("condicao", {"p": t.alvo, "condicao": t.condicao})
	if t.get("depois", "") != "":
		t.alvo.condicoes[t.depois] = turno + 1
		_evento("condicao", {"p": t.alvo, "condicao": t.depois})
	_log("%s está %s%s." % [t.alvo.nome, t.condicao, " e perde o resto do turno" if t.condicao == "atordoado" else ""])


func _pedir_escolha(p: Personagem, motivo: String, titulo: String, opcoes: Array) -> void:
	pilha.append({"t": "escolha", "p": p, "motivo": motivo, "titulo": titulo, "opcoes": opcoes})


func _passo_fim_turno(t: Dictionary) -> void:
	if t.etapa == 0:
		t.etapa = 1
		_log("Fim do turno %d." % turno)
		for p in personagens:
			if p.vivo():
				_efeitos_fim_turno(p)
		for time: int in [1 - inicial, inicial]:
			for p in do_time(time):
				pilha.append({"t": "descarte", "p": p})
				if p.monstro == "":
					_pedir_escolha(p, "vigor", "%s: escolha o vigor passivo" % p.nome, ["F", "D", "I"])
				else:
					var ganho := Balanceamento.VIGOR_PASSIVO + (1 if p.traco("corrompido") else 0)
					p.reserva.M += ganho
					_evento("vigor", {"p": p, "id": "", "tipo": "M", "valor": ganho})
		return
	pilha.pop_back()
	turno += 1
	for p in personagens:
		if p.vivo():
			p.novo_turno(turno)
			var mao := p.tamanho_mao
			for id in p.melhorias:
				mao += Cartas.obter(id).passivo.get("mao_extra", 0)
			_comprar_ate(p, maxi(mao, p.compra_ate))
			p.compra_ate = 0
	passes = 0
	_definir_inicial()
	_evento("turno", {"turno": turno, "time": prioridade})
	for p in personagens:
		if _de_emboscada(p):
			for casa in inimigos_em(p, casas_arma(p)).slice(0, 1):
				pilha.append({"t": "emboscada", "p": p, "alvo": em(casa)})


func _efeitos_fim_turno(p: Personagem) -> void:
	if p.com_condicao("envenenado", turno):
		_log("%s sofre com o veneno." % p.nome)
		_ferir(p, Balanceamento.VENENO)
		if not p.vivo():
			return
	for id in p.melhorias:
		var passivo: Dictionary = Cartas.obter(id).passivo
		if passivo.has("fim_turno") and (p.causou_dano or not passivo.get("se_causou_dano", false)):
			p.reserva[passivo.fim_turno] += 1
	for i in p.mao.count("fadiga"):
		p.vida = maxi(1, p.vida - DesvantagensDB.CARTAS.fadiga.perda_vida)
		p.mao.erase("fadiga")
		p.descarte.append_array(["fadiga", "fadiga"] as Array[String])
		_evento("dano", {"p": p, "valor": DesvantagensDB.CARTAS.fadiga.perda_vida, "vida": p.vida})
		_log("%s sofre com a Fadiga." % p.nome)


# --- Baralho ---

func _comprar_ate(p: Personagem, quantidade: int) -> void:
	while p.mao_ocupada() < quantidade:
		if not _comprar(p):
			return


func _comprar(p: Personagem) -> bool:
	if p.baralho.is_empty():
		if p.descarte.is_empty():
			return false
		p.baralho = p.descarte
		p.descarte = [] as Array[String]
		p.baralho.append("fadiga")
		_embaralhar(p.baralho)
		_log("%s reembaralhou o descarte e ganhou uma Fadiga." % p.nome)
	p.mao.append(p.baralho.pop_back())
	return true


func _embaralhar(cartas: Array[String]) -> void:
	for i in range(cartas.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var troca := cartas[i]
		cartas[i] = cartas[j]
		cartas[j] = troca


func _evento(tipo: String, dados: Dictionary) -> void:
	if ocorreu.has_connections():
		dados.t = tipo
		ocorreu.emit(dados)


func _log(texto: String) -> void:
	registrado.emit(texto)
