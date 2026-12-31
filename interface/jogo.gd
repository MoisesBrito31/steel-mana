extends Control
## Tela de combate. Mostra o estado do motor, anima o que aconteceu e transforma cliques em comandos.

enum Modo { LIVRE, MOVER, ALVO, CONFIRMAR }

var combate: Combate
var ativo: Personagem
var modo := Modo.LIVRE
var ver_corpo := false
## Comando em preparação. Só vai para o motor depois de confirmado.
var rascunho := {}
## Posições da mão marcadas para descarte no fim do turno.
var marcadas: Array[int] = []

## Adversário automático, ou null quando você controla os dois lados.
var ia: IA
## Pausa antes de cada jogada da IA, para dar tempo de acompanhar.
var pausa_ia := 0.45
var _tarefas_ia: Array[int] = []
## Último personagem de cada time a agir com a prioridade.
var _ultimo: Array[int] = [-1, -1]
## A prioridade já chegou ao time e o personagem da vez foi escolhido.
var _vez_aberta := false
## Quem já passou nesta prioridade.
var _passaram: Array[int] = []

var _tabuleiro: Tabuleiro
var _turno: Label
var _vez: Label
var _dica: Label
var _paineis: Array[VBoxContainer] = []
var _registro: RichTextLabel
var _acoes: VBoxContainer
var _mao: Mao
## Cartas em voo e avisos, acima de tudo menos das perguntas.
var _camada: Control
## Eventos do motor ainda não animados.
var _eventos: Array[Dictionary] = []
var _animando := false
## De onde sai a carta que você acabou de jogar.
var _origem := Vector2.INF
var _preparacao: Preparacao
var _montagem: Montagem
var _tela: Control
## Campanha em curso, ou null nas partidas avulsas, e a tela dela fora dos combates.
var _campanha: Campanha
var _tela_campanha: TelaCampanha
## O resultado deste combate já foi entregue à campanha.
var _relatorio := {}
var _sobreposto: Control
## A pergunta de saída continua aberta enquanto a IA joga.
var _saindo := false


func _ready() -> void:
	theme = Estilo.tema()
	add_child(Som.new())
	_abrir_preparacao()


func _fechar_partida() -> void:
	if _tela != null:
		_tela.queue_free()
		_tela = null
	_fechar_pergunta()
	combate = null
	_animando = false
	_eventos.clear()


func _abrir_preparacao() -> void:
	_fechar_partida()
	_campanha = null
	if _tela_campanha != null:
		_tela_campanha.queue_free()
		_tela_campanha = null
	_preparacao = Preparacao.new()
	_preparacao.pronto.connect(func(configs: Array, mapa: String) -> void: iniciar_partida(configs, -1, mapa))
	_preparacao.editar.connect(_abrir_montagem)
	_preparacao.ajustar_som.connect(_abrir_opcoes)
	_preparacao.campanha.connect(func() -> void:
		var saves := TelaSaves.new()
		saves.fechado.connect(saves.queue_free)
		saves.escolhida.connect(func(c: Campanha) -> void:
			_preparacao.queue_free()
			_preparacao = null
			_campanha = c
			_abrir_campanha())
		_preparacao.add_child(saves))
	add_child(_preparacao)


# --- Campanha ---

## local: lugar da cidade que já abre, como a guilda ao voltar da montagem.
func _abrir_campanha(relatorio := {}, local := "") -> void:
	_fechar_partida()
	_tela_campanha = TelaCampanha.criar(_campanha)
	_tela_campanha.relatorio = relatorio
	_tela_campanha.local_aberto = local
	_tela_campanha.lutar.connect(_lutar_na_campanha)
	_tela_campanha.montar.connect(_montar_na_campanha)
	_tela_campanha.ajustar_som.connect(_abrir_opcoes)
	_tela_campanha.sair.connect(_abrir_preparacao)
	add_child(_tela_campanha)


func _fechar_campanha() -> void:
	# "Recomeçar" troca a campanha dentro da tela.
	_campanha = _tela_campanha.campanha
	_tela_campanha.queue_free()
	_tela_campanha = null


func _lutar_na_campanha() -> void:
	_fechar_campanha()
	_relatorio = {}
	iniciar_partida(_campanha.configs_combate(), -1, _campanha.expedicao.combate.mapa)


func _montar_na_campanha(id: int) -> void:
	_fechar_campanha()
	_montagem = Montagem.criar_na_campanha(_campanha.heroi(id))
	var voltar := func() -> void:
		_montagem.queue_free()
		_montagem = null
		_abrir_campanha({}, "guilda")
	_montagem.cancelado.connect(voltar)
	_montagem.montado.connect(func(cartas: Array) -> void:
		var erro := _campanha.montar(id, cartas)
		if erro != "":
			push_error(erro)
		voltar.call())
	add_child(_montagem)


## Entrega o resultado assim que o combate acaba, para fechar o jogo não desfazer uma derrota.
func _entregar_resultado(venceu: bool) -> void:
	if not _relatorio.is_empty():
		return
	var herois := combate.personagens.filter(func(p: Personagem) -> bool: return p.time == 0)
	_relatorio = _campanha.resolver_combate(venceu, herois.map(func(p: Personagem) -> int: return p.vida), herois.map(func(p: Personagem) -> int: return p.fadigas()))
	_campanha.salvar()


func _abrir_montagem(time: int, config: Dictionary, nome_salvo: String) -> void:
	_preparacao.queue_free()
	_preparacao = null
	_montagem = Montagem.criar(config, nome_salvo)
	_montagem.cancelado.connect(_fechar_montagem)
	_montagem.salvo.connect(func(nome: String) -> void:
		Preparacao.guardar_montado(time, nome_salvo, nome)
		_fechar_montagem())
	add_child(_montagem)


func _fechar_montagem() -> void:
	_montagem.queue_free()
	_montagem = null
	_abrir_preparacao()


func iniciar_partida(configs: Array, semente := -1, mapa := "arena") -> void:
	if _preparacao != null:
		_preparacao.queue_free()
		_preparacao = null
	ativo = null
	_ultimo.assign([-1, -1])
	_vez_aberta = false
	_montar_tela()
	combate = Combate.new()
	combate.registrado.connect(func(texto: String) -> void: _eventos.append({"t": "texto", "texto": texto}))
	combate.ocorreu.connect(func(e: Dictionary) -> void: _eventos.append(e))
	combate.mudou.connect(_ao_mudar)
	combate.iniciar(configs, mapa, semente)
	ia = IA.criar(1) if configs.any(func(c: Dictionary) -> bool: return c.get("ia", false)) else null
	_tabuleiro.preparar(combate.mapa, combate.personagens, configs.map(func(c: Dictionary) -> String: return c.get("classe", "soldado")))
	_eventos.append({"t": "turno", "turno": 1, "time": combate.prioridade})
	_ao_mudar()


func _montar_tela() -> void:
	_paineis.clear()
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tela)
	_tabuleiro = Tabuleiro.new()
	_tabuleiro.casa_clicada.connect(_ao_clicar_casa)
	_tabuleiro.casa_apontada.connect(_ao_apontar_casa)
	_tabuleiro.cancelada.connect(_desfazer)
	_tela.add_child(_tabuleiro)

	var topo := PanelContainer.new()
	topo.add_theme_stylebox_override("panel", Estilo.madeira(7))
	topo.custom_minimum_size.x = 340
	_tela.add_child(topo)
	topo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 6)
	topo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 14)
	topo.add_child(linha)
	_turno = Estilo.titulo("", 18, Estilo.DESTAQUE)
	_vez = Estilo.titulo("", 18)
	linha.add_child(_turno)
	linha.add_child(_vez)

	for lado in 2:
		var painel := PanelContainer.new()
		painel.custom_minimum_size.x = 244
		_tela.add_child(painel)
		painel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if lado == 0 else Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
		painel.grow_horizontal = Control.GROW_DIRECTION_END if lado == 0 else Control.GROW_DIRECTION_BEGIN
		if lado == 1:
			painel.offset_top += 40
			painel.offset_bottom += 40
		var coluna := VBoxContainer.new()
		coluna.add_theme_constant_override("separation", 7)
		painel.add_child(coluna)
		_paineis.append(coluna)
	var menu := HBoxContainer.new()
	menu.add_theme_constant_override("separation", 6)
	for b: Button in [Estilo.botao("Opções", _abrir_opcoes), Estilo.botao("Sair da partida" if _campanha == null else "Desistir", _pedir_saida)]:
		b.add_theme_font_size_override("font_size", 13)
		b.focus_mode = Control.FOCUS_NONE
		for estado: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(estado, Estilo.madeira(6, Color(1.35, 1.25, 1.1) if estado == "hover" else Color(0.92, 0.92, 0.92)))
		menu.add_child(b)
	_tela.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	_mao = Mao.new()
	_tela.add_child(_mao)
	_mao.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_mao.offset_top = -330
	_mao.clicada.connect(_ao_clicar_carta)
	_mao.arraste_iniciado.connect(_ao_iniciar_arraste)
	_mao.arrastada.connect(func(lugar: Vector2) -> void: _tabuleiro.apontar_em(lugar))
	_mao.solta.connect(_ao_soltar_carta)

	var quadro := PanelContainer.new()
	quadro.add_theme_stylebox_override("panel", Estilo.pergaminho(16))
	_tela.add_child(quadro)
	quadro.anchor_top = 1
	quadro.anchor_bottom = 1
	quadro.offset_left = 10
	quadro.offset_right = 204
	quadro.offset_top = -186
	quadro.offset_bottom = -10
	_registro = RichTextLabel.new()
	_registro.scroll_following = true
	_registro.add_theme_font_size_override("normal_font_size", 13)
	_registro.add_theme_color_override("default_color", Estilo.TINTA)
	quadro.add_child(_registro)

	_acoes = VBoxContainer.new()
	_acoes.alignment = BoxContainer.ALIGNMENT_END
	_acoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_acoes.add_theme_constant_override("separation", 7)
	_tela.add_child(_acoes)
	_acoes.anchor_left = 1
	_acoes.anchor_right = 1
	_acoes.anchor_top = 1
	_acoes.anchor_bottom = 1
	_acoes.offset_left = -190
	_acoes.offset_right = -10
	_acoes.offset_top = -230
	_acoes.offset_bottom = -10
	_acoes.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var faixa := CenterContainer.new()
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(faixa)
	faixa.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	faixa.offset_top = -238
	faixa.offset_bottom = -206
	var fundo_dica := PanelContainer.new()
	fundo_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo_dica.add_theme_stylebox_override("panel", Estilo.madeira(7, Color(0.8, 0.8, 0.8)))
	faixa.add_child(fundo_dica)
	_dica = Estilo.rotulo("", 15, Estilo.DESTAQUE)
	_dica.custom_minimum_size.x = 260
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fundo_dica.add_child(_dica)
	_tela.move_child(faixa, _mao.get_index())

	_camada = Control.new()
	_camada.set_anchors_preset(Control.PRESET_FULL_RECT)
	_camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_camada)


# --- Adversário automático ---

func vez_da_ia() -> bool:
	return ia != null and not combate.acabou and combate.quem_decide() == ia.time


func _jogar_ia() -> void:
	var partida := combate
	var jogador := ia
	var pausa := get_tree().create_timer(pausa_ia / Tabuleiro.velocidade)
	# Pensa em segundo plano, para a tela não travar: com times grandes, uma jogada pode levar mais de um segundo.
	# O combate não muda enquanto isso, porque a vez é da IA.
	var resposta := {}
	var tarefa := WorkerThreadPool.add_task(func() -> void: resposta.comando = jogador.decidir(partida))
	_tarefas_ia.append(tarefa)
	while not WorkerThreadPool.is_task_completed(tarefa) or pausa.time_left > 0:
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(tarefa)
	_tarefas_ia.erase(tarefa)
	# A partida pode ter sido encerrada durante a pausa.
	if combate == partida and vez_da_ia():
		var erro := combate.executar(resposta.comando)
		if erro != "":
			push_error("Jogada inválida da IA: " + erro)
			combate.executar({"acao": "passar"})


func _exit_tree() -> void:
	for tarefa in _tarefas_ia:
		WorkerThreadPool.wait_for_task_completion(tarefa)
	_tarefas_ia.clear()


# --- Atualização ---

func _ao_mudar() -> void:
	if _animando:
		return
	_animando = true
	var partida := combate
	modo = Modo.LIVRE
	rascunho = {}
	_mao.travada = true
	_limpar(_acoes)
	_dica.text = "..."
	_atualizar_destaques()
	await _animar_eventos()
	if combate != partida:
		return
	_animando = false
	_mao.travada = false
	_tabuleiro.sincronizar(combate.turno)
	_concluir()


func _animar_eventos() -> void:
	var partida := combate
	while not _eventos.is_empty() and combate == partida:
		var e: Dictionary = _eventos.pop_front()
		match e.t:
			"texto":
				_registro.append_text(e.texto + "\n")
			"turno":
				await _anunciar_turno(e)
			"vigor":
				if e.id != "":
					await _voar_carta(e)
				_atualizar_painel(e.p.time)
				await _tabuleiro.tocar(e)
			"carta":
				await _voar_carta(e)
				_atualizar_painel(e.p.time)
				await _tabuleiro.tocar(e)
			_:
				await _tabuleiro.tocar(e)
				if e.t in ["invocar", "reforco", "dano", "cura", "quebra", "condicao", "remontar", "furia"]:
					_atualizar_painel(e.p.time)


func _process(_delta: float) -> void:
	if _tela != null:
		_dica.get_parent().visible = _dica.text != ""


func _tween() -> Tween:
	return create_tween().set_speed_scale(Tabuleiro.velocidade)


## A carta jogada sai da mão (ou do painel do adversário), aparece grande e vai para o personagem.
func _voar_carta(e: Dictionary) -> void:
	var minha := _origem != Vector2.INF
	Som.tocar("carta")
	var c := CartaVisual.da_mente(e.id, Cartas.obter(e.id).custo)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.pivot_offset = CartaVisual.TAMANHO / 2
	_camada.add_child(c)
	var de := _origem if minha else _paineis[e.p.time].get_global_rect().get_center()
	_origem = Vector2.INF
	c.position = de - c.pivot_offset
	c.scale = Vector2.ONE * (0.8 if minha else 0.2)
	var destino := _tabuleiro.na_tela(_tabuleiro.peca_de(e.p).meio())
	var t := _tween()
	if e.t == "carta":
		var centro := Vector2(_tela.size.x / 2, 250)
		t.tween_property(c, "position", centro - c.pivot_offset, 0.22).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.28 if minha else 0.95)
	elif not minha:
		t.tween_property(c, "scale", Vector2.ONE * 0.5, 0.15)
		t.tween_interval(0.15)
	t.tween_property(c, "position", destino - c.pivot_offset, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "scale", Vector2.ONE * 0.06, 0.2).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "modulate:a", 0.3, 0.2)
	await t.finished
	c.queue_free()


func _anunciar_turno(e: Dictionary) -> void:
	_turno.text = "Turno %d" % e.turno
	Som.tocar("turno", 0.0)
	var faixa := PanelContainer.new()
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.1, 0.06, 0.035, 0.88), Estilo.TIMES[e.time], 0, 12, 0))
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 0)
	faixa.add_child(coluna)
	for par: Array in [["Turno %d" % e.turno, 40, Estilo.DESTAQUE], [_frase_do_turno(e.time), 18, Estilo.TIMES[e.time].lightened(0.3)]]:
		var l := Estilo.titulo(par[0], par[1], par[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		coluna.add_child(l)
	var porque := Estilo.rotulo(combate.motivo_inicial[0].to_upper() + combate.motivo_inicial.substr(1), 14, Estilo.APAGADO)
	porque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(porque)
	_camada.add_child(faixa)
	faixa.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	faixa.offset_top = -142
	faixa.offset_bottom = -30
	faixa.modulate.a = 0
	var t := _tween()
	t.tween_property(faixa, "modulate:a", 1.0, 0.15)
	t.tween_interval(0.9)
	t.tween_property(faixa, "modulate:a", 0.0, 0.2)
	await t.finished
	# Desistir no meio do anúncio já leva a faixa embora.
	if is_instance_valid(faixa):
		faixa.queue_free()


func _frase_do_turno(time: int) -> String:
	if ia == null:
		return "O time %s começa" % Combate.NOMES_TIME[time]
	return "O adversário começa" if time == ia.time else "Você começa"


func _concluir() -> void:
	modo = Modo.LIVRE
	rascunho = {}
	marcadas.clear()
	var time := combate.quem_decide()
	var topo := combate.topo()
	if vez_da_ia():
		time = 1 - ia.time
		if ativo == null or not ativo.vivo() or ativo.time != time:
			ativo = combate.do_time(time)[0]
	elif combate.em_escolha() or combate.em_descarte() or combate.em_engajar() or combate.em_deslocar():
		ativo = topo.p
	elif ativo == null or not ativo.vivo() or ativo.time != time:
		if ia != null:
			time = 1 - ia.time
		var vivos := combate.do_time(time)
		ativo = combate.personagens[0] if vivos.is_empty() else vivos[0]
	if not vez_da_ia() and not combate.acabou:
		_selecionar_da_vez()
	if combate.em_janela() or combate.em_descarte():
		ver_corpo = false
	if combate.em_deslocar() and not vez_da_ia():
		modo = Modo.MOVER
	_atualizar()
	if not _saindo or combate.acabou:
		_fechar_pergunta()
	if vez_da_ia():
		_jogar_ia()
		return
	if combate.acabou:
		var titulo := "Empate!" if combate.vencedor == Combate.EMPATE else "Vitória do time %s!" % Combate.NOMES_TIME[combate.vencedor]
		if ia != null and combate.vencedor != Combate.EMPATE:
			titulo = "Derrota..." if combate.vencedor == ia.time else "Vitória!"
		Som.tocar("derrota" if titulo == "Derrota..." else "vitoria", 0.0)
		if combate.vencedor != Combate.EMPATE:
			for p in combate.do_time(combate.vencedor):
				_tabuleiro.comemorar(p)
		if _campanha != null:
			_entregar_resultado(combate.vencedor == 0)
			_perguntar(titulo, ["Continuar"], func(_i: int) -> void: _abrir_campanha(_relatorio), false)
			return
		_perguntar(titulo, ["Nova partida"], func(_i: int) -> void: _abrir_preparacao(), false)
	elif combate.em_escolha():
		var escolher := func(i: int) -> void: _enviar({"acao": "escolher", "i": i})
		if topo.motivo == "vigor":
			_perguntar(topo.titulo, topo.opcoes.map(func(tipo: String) -> String: return Estilo.NOMES_VIGOR[tipo]), escolher, false, [],
				topo.opcoes.map(func(tipo: String) -> Color: return Estilo.VIGOR[tipo]))
		elif topo.motivo == "compra_paga":
			_perguntar(topo.titulo, topo.opcoes, escolher, false)
		else:
			_perguntar_carta(topo.titulo, topo.opcoes, escolher)


## Escolhe quem fica selecionado quando o time precisa decidir. Em uma resposta, é quem pode responder.
## Quando a prioridade chega, é o personagem seguinte ao último que agiu, para todos terem sua vez.
func _selecionar_da_vez() -> void:
	if combate.em_janela():
		if not combate.pode_responder(ativo):
			for p in combate.do_time(ativo.time):
				if combate.pode_responder(p):
					ativo = p
					return
	elif combate.pilha.is_empty() and not _vez_aberta:
		_vez_aberta = true
		_passaram.clear()
		var p := _proximo(ativo.time, _ultimo[ativo.time])
		if p != null:
			ativo = p


## Próximo do time, em roda, que ainda tem o que fazer e não passou nesta prioridade; ou null.
func _proximo(time: int, depois_de: int) -> Personagem:
	var podem := {}
	for comando in combate.comandos_possiveis(true):
		if comando.has("p"):
			podem[comando.p] = true
	var total := combate.personagens.size()
	for passo in range(1, total + 1):
		var p := combate.personagens[posmod(depois_de + passo, total)]
		if p.time == time and p.vivo() and podem.has(p.indice) and not p.indice in _passaram:
			return p
	return null


## Quem joga se o personagem selecionado passar, ou null se o time inteiro passar.
func _depois_de_passar() -> Personagem:
	var p := _proximo(ativo.time, ativo.indice)
	return null if p == ativo else p


## Passar vale para um personagem. O time só passa quando ninguém mais quiser agir.
func _passar_personagem() -> void:
	var p := _depois_de_passar()
	if p == null:
		_enviar({"acao": "passar"})
		return
	_passaram.append(ativo.indice)
	_selecionar(p)


## Troca o personagem cuja mão está à mostra. Ataques em curso e escolhas pertencem a um só.
func _selecionar(p: Personagem) -> void:
	if _animando or combate.acabou or not p.vivo() or p == ativo or p.time != ativo.time \
			or combate.em_escolha() or combate.em_descarte() or combate.em_engajar() or combate.em_deslocar():
		return
	ativo = p
	_cancelar()


func _atualizar() -> void:
	var time := combate.quem_decide()
	_turno.text = "Turno %d" % combate.turno
	_vez.text = "%s: time %s" % ["Reação" if combate.em_janela() and combate.topo().janela in ["ataque_escolhido", "ataque_bem_sucedido", "ataque_resolvido"] else "Resposta" if combate.em_janela() else "Segundo golpe" if combate.em_golpe_extra(ativo) else "Investida" if combate.em_investida(ativo) else "Engajar" if combate.em_engajar() else "Deslocamento" if combate.em_deslocar() else "Escolha" if combate.em_escolha() and combate.topo().motivo != "vigor" else "Fim do turno" if combate.pilha.size() > 0 else "Prioridade", Combate.NOMES_TIME[time]]
	_vez.add_theme_color_override("font_color", Estilo.TIMES[time].lightened(0.2))
	_tabuleiro.ativo = ativo
	_atualizar_destaques()
	for lado in 2:
		_atualizar_painel(lado)
	_atualizar_acoes()
	_atualizar_mao()


func _atualizar_painel(lado: int) -> void:
	_limpar(_paineis[lado])
	var grupo := combate.personagens.filter(func(p: Personagem) -> bool: return p.time == lado and _tabuleiro.peca_de(p) != null)
	# Com muitos em campo, os caídos somem e as linhas encolhem para não cobrir os botões.
	var cheio := grupo.size() > 4
	for p: Personagem in grupo:
		if cheio and not p.vivo():
			continue
		if grupo.size() > 1:
			_mostrar_resumido(_paineis[lado], p, cheio)
		else:
			_mostrar_personagem(_paineis[lado], p)
	if grupo.size() > 1 and ativo in grupo and ativo.vivo() and ativo.monstro == "":
		_mostrar_itens(_paineis[lado], ativo, Vector2(46, 27))


## Destaca o mesmo personagem no campo e no painel.
func _realcar(p: Personagem) -> void:
	_tabuleiro.realcado = p
	for lado in 2:
		for linha in _paineis[lado].get_children():
			linha.queue_redraw()


## A linha do painel conversa com o boneco: passar o mouse em um destaca o outro.
func _ligar_realce(linha: Control, p: Personagem) -> void:
	linha.mouse_entered.connect(_realcar.bind(p))
	linha.mouse_exited.connect(func() -> void:
		if _tabuleiro.realcado == p:
			_realcar(null))
	linha.draw.connect(func() -> void:
		if _tabuleiro.realcado == p:
			linha.draw_style_box(Estilo.caixa(Color(Estilo.DESTAQUE, 0.18), Estilo.DESTAQUE, 1, 0, 4), Rect2(Vector2.ZERO, linha.size).grow(3)))


## Versão curta do painel, para caber um grupo inteiro.
func _mostrar_resumido(painel: VBoxContainer, p: Personagem, curto := false) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	linha.tooltip_text = _texto_resumido(p)
	_ligar_realce(linha, p)
	linha.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_selecionar(p))
	painel.add_child(linha)
	var moldura := PanelContainer.new()
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aberto := p == ativo and p.monstro == ""
	moldura.add_theme_stylebox_override("panel", Estilo.caixa(Color("c8ab78"), Estilo.DESTAQUE if aberto else Estilo.TIMES[p.time], 3 if aberto else 2, 2, 2))
	moldura.add_child(Estilo.imagem(_tabuleiro.peca_de(p).retrato, Vector2(38, 46) if curto else Vector2(48, 58)))
	linha.add_child(moldura)
	var dados := VBoxContainer.new()
	dados.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dados.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dados.add_theme_constant_override("separation", 0 if curto else 3)
	linha.add_child(dados)
	var nome := Estilo.titulo(p.nome, 14, Estilo.DESTAQUE if aberto else Estilo.TEXTO)
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dados.add_child(nome)
	if not p.vivo():
		dados.add_child(Estilo.rotulo("Derrotado", 13, Estilo.APAGADO))
		linha.modulate = Color(0.6, 0.55, 0.55, 0.75)
		return
	dados.add_child(_barra_vida(p, 14 if curto else 16))
	var numeros := HBoxContainer.new()
	numeros.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numeros.add_theme_constant_override("separation", 8 if p.monstro != "" else 3)
	dados.add_child(numeros)
	for tipo: String in _tipos_vigor(p):
		numeros.add_child(Gema.criar(tipo, str(p.reserva[tipo]), 20 if curto else 24))
	numeros.add_child(Estilo.rotulo(("Mv %d  Mão %d" if curto else "Mover %d   Mão %d") % [combate.movimento(p), p.mao.size()], 12, Estilo.APAGADO))
	var condicoes := p.condicoes.keys().filter(func(c: String) -> bool: return p.com_condicao(c, combate.turno))
	if p.soma("rosnado", combate.turno) > 0:
		condicoes.append("+%d dano" % p.soma("rosnado", combate.turno))
	if not condicoes.is_empty():
		var aviso := Estilo.rotulo(", ".join(condicoes.map(func(c: String) -> String: return c.left(1).to_upper() + c.substr(1))), 12, Color("cbb3ff"))
		if curto:
			aviso.clip_text = true
			aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			numeros.add_child(aviso)
		else:
			dados.add_child(aviso)


func _tipos_vigor(p: Personagem) -> Array:
	return p.reserva.keys() if p.monstro == "" else ["M"]


## Dica do painel curto: arma e traços do monstro, ou nível e cartas do personagem.
func _texto_resumido(p: Personagem) -> String:
	if p.monstro == "":
		return "%s, nível %d\n%d cartas no baralho, %d no descarte" % [p.nome, p.nivel, p.baralho.size(), p.descarte.size()]
	var texto := "%s\n%s" % [CorposDB.ficha("arma", p.arma).nome, CorposDB.ficha("arma", p.arma).texto]
	for id: String in p.tracos:
		texto += "\n%s: %s" % [MonstrosDB.TRACOS[id].nome, MonstrosDB.TRACOS[id].texto]
	return texto


func _mostrar_personagem(painel: VBoxContainer, p: Personagem) -> void:
	var cabeca := HBoxContainer.new()
	cabeca.add_theme_constant_override("separation", 10)
	painel.add_child(cabeca)
	_ligar_realce(cabeca, p)
	var peca := _tabuleiro.peca_de(p)
	var moldura := PanelContainer.new()
	moldura.add_theme_stylebox_override("panel", Estilo.caixa(Color("c8ab78"), Estilo.TIMES[p.time], 3, 2, 2))
	moldura.add_child(Estilo.imagem(peca.retrato, Vector2(58, 70)))
	cabeca.add_child(moldura)
	var dados := VBoxContainer.new()
	dados.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dados.add_theme_constant_override("separation", 3)
	cabeca.add_child(dados)
	var nome := Estilo.titulo(p.nome, 16)
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dados.add_child(nome)
	dados.add_child(Estilo.rotulo("Time %s, nível %d" % [Combate.NOMES_TIME[p.time], p.nivel], 12, Estilo.TIMES[p.time].lightened(0.25)))
	dados.add_child(_barra_vida(p, 20))

	var vigor := HBoxContainer.new()
	vigor.alignment = BoxContainer.ALIGNMENT_CENTER
	vigor.add_theme_constant_override("separation", 20)
	for tipo: String in _tipos_vigor(p):
		var gema := Gema.criar(tipo, str(p.reserva[tipo]), 44)
		gema.tooltip_text = "%s na reserva: %d" % [Estilo.NOMES_VIGOR[tipo], p.reserva[tipo]]
		gema.mouse_filter = Control.MOUSE_FILTER_PASS
		if p.reserva[tipo] == 0:
			gema.modulate = Color(0.5, 0.5, 0.55)
		vigor.add_child(gema)
	painel.add_child(vigor)
	var numeros := HBoxContainer.new()
	painel.add_child(numeros)
	for par: Array in [["Mover", combate.movimento(p)], ["Mão", p.mao.size()], ["Baralho", p.baralho.size()], ["Descarte", p.descarte.size()]]:
		var grupo := VBoxContainer.new()
		grupo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grupo.add_theme_constant_override("separation", -4)
		for l: Label in [Estilo.titulo(str(par[1]), 18), Estilo.rotulo(par[0], 11, Estilo.APAGADO)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			grupo.add_child(l)
		numeros.add_child(grupo)

	_mostrar_itens(painel, p, Vector2(66, 39))


## Equipamento, melhorias, traços e efeitos em curso.
func _mostrar_itens(painel: VBoxContainer, p: Personagem, tamanho: Vector2) -> void:
	var itens := HFlowContainer.new()
	itens.add_theme_constant_override("h_separation", 5)
	itens.add_theme_constant_override("v_separation", 5)
	painel.add_child(itens)
	for item in _equipamentos(p):
		itens.add_child(_miniatura(item.id, "%s\n%s" % [item.nome, item.texto], Estilo.MOLDURAS.soldado, tamanho))
	for id in p.melhorias:
		itens.add_child(_miniatura(id, "%s (melhoria ativa)\n%s" % [Cartas.nome(id), Cartas.obter(id).texto], Estilo.DESTAQUE, tamanho))
	if p.monstro != "":
		for id: String in p.tracos:
			var traco := Estilo.selo(MonstrosDB.TRACOS[id].nome + (" ativa" if id == "furia" and p.furioso else " +%d" % p.vinganca if id == "vinganca" and p.vinganca > 0 else ""), Estilo.MOLDURAS.monstro)
			traco.mouse_filter = Control.MOUSE_FILTER_PASS
			traco.tooltip_text = MonstrosDB.TRACOS[id].texto
			itens.add_child(traco)
	for condicao: String in p.condicoes:
		if not p.com_condicao(condicao, combate.turno):
			continue
		painel.add_child(_aviso_efeito(condicao.capitalize(), p.condicoes[condicao], Color("a184f0")))
	if p.soma("exposto", combate.turno) > 0:
		var ate: int = p.temps.filter(func(t: Dictionary) -> bool: return t.chave == "exposto").back().ate
		painel.add_child(_aviso_efeito("Exposto (+%d)" % p.soma("exposto", combate.turno), ate, Color("e08a3c")))
	for efeito: Dictionary in p.temps:
		if efeito.chave in ["emboscada", "forca_interior", "sem_forca"] and efeito.ate >= combate.turno:
			painel.add_child(_aviso_efeito({"emboscada": "De emboscada", "forca_interior": "Força Interior (+%d)" % efeito.valor, "sem_forca": "Sem pagar Força"}[efeito.chave], efeito.ate, Color("d9574a")))


func _barra_vida(p: Personagem, alto: float) -> ProgressBar:
	var vida := ProgressBar.new()
	vida.max_value = p.vida_max
	vida.value = p.vida
	vida.show_percentage = false
	vida.custom_minimum_size.y = alto
	vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vida.add_theme_stylebox_override("background", Estilo.caixa(Color("120b07"), Color("7a5c30"), 1, 0, 2))
	vida.add_theme_stylebox_override("fill", Estilo.caixa(Estilo.cor_vida(float(p.vida) / p.vida_max).darkened(0.15), Color(1, 1, 1, 0.25), 1, 0, 2))
	var numero := Estilo.rotulo("%d / %d" % [p.vida, p.vida_max], 13)
	numero.add_theme_font_override("font", Estilo.fonte_numero())
	numero.add_theme_constant_override("outline_size", 4)
	numero.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	numero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vida.add_child(numero)
	return vida


func _aviso_efeito(nome: String, ate: int, cor: Color) -> Control:
	var aviso := PanelContainer.new()
	aviso.add_theme_stylebox_override("panel", Estilo.caixa(cor.darkened(0.65), cor, 1, 4, 5))
	aviso.add_child(Estilo.rotulo(nome + (" até o fim deste turno" if ate == combate.turno else " até o fim do próximo"), 12, cor.lightened(0.65)))
	return aviso


func _miniatura(id: String, dica: String, cor: Color, tamanho: Vector2) -> Control:
	var quadro := PanelContainer.new()
	quadro.add_theme_stylebox_override("panel", Estilo.caixa(Color.BLACK, cor, 1, 1, 4))
	quadro.add_child(Estilo.imagem(Estilo.arte(id), tamanho))
	quadro.tooltip_text = dica
	return quadro


## Itens em uso, com a descrição mostrada no Corpo e nos painéis.
func _equipamentos(p: Personagem) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for espaco: String in CorposDB.ESPACOS:
		var id: String = p.get(espaco)
		if id != "":
			lista.append(CorposDB.ficha(espaco, id))
	return lista


func _atualizar_acoes() -> void:
	_montar_acoes()
	for b: Button in _acoes.get_children():
		b.focus_mode = Control.FOCUS_NONE


## Marca a tecla que aciona o botão e a escreve ao lado, fora dele para não cobrir o texto.
func _com_tecla(b: Button, tecla: Key, nome: String) -> Button:
	b.set_meta("tecla", tecla)
	var l := Estilo.rotulo(nome, 12)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	b.add_child(l)
	l.anchor_top = 0.5
	l.anchor_bottom = 0.5
	l.offset_left = -4
	l.offset_right = -4
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	return b


## Cartas de vigor na mão do personagem selecionado que podem ser jogadas agora.
func _vigores_da_mao() -> Array:
	return range(ativo.mao.size()).filter(func(i: int) -> bool: return Cartas.obter(ativo.mao[i]).tipo == "vigor" and combate.motivo_carta(ativo, i) == "")


func _botao_vigores() -> void:
	var quais := _vigores_da_mao()
	if quais.is_empty():
		return
	var soma := {}
	for i: int in quais:
		var gera: Dictionary = Cartas.obter(ativo.mao[i]).gera
		for tipo: String in gera:
			soma[tipo] = soma.get(tipo, 0) + gera[tipo]
	var dica := "Joga todas as cartas de vigor da mão: +%s. Não gasta a vez." % Cartas.texto_custo(soma)
	for id in ativo.mao:
		if Cartas.obter(id).get("x", "") == "mao_forca":
			dica += "\n%s usa cartas de Força da mão: guarde algumas se for jogar essa carta." % Cartas.nome(id)
			break
	_acoes.add_child(_com_tecla(Estilo.colorir(Estilo.botao("Jogar vigor: %d" % quais.size(), _jogar_vigores, dica), Color("5b9a58")), KEY_V, "V"))


func _montar_acoes() -> void:
	_limpar(_acoes)
	_dica.text = ""
	if combate.acabou or combate.em_escolha():
		return
	if vez_da_ia():
		_dica.text = "O adversário está jogando..."
		return
	if combate.em_descarte():
		_dica.text = "%s: marque as cartas que quer descartar antes de comprar." % ativo.nome
		_acoes.add_child(_com_tecla(Estilo.colorir(Estilo.botao("Manter todas" if marcadas.is_empty() else "Descartar %d" % marcadas.size(),
			func() -> void: _enviar({"acao": "descartar", "cartas": marcadas.duplicate()}), "Depois disso, você compra até completar a mão."), Estilo.DESTAQUE), KEY_SPACE, "Espaço"))
		return
	match modo:
		Modo.MOVER:
			_dica.text = _texto_mover()
			if combate.em_deslocar():
				_acoes.add_child(Estilo.botao("Não mover agora", func() -> void: _enviar({"acao": "passar"}), "O movimento continua disponível neste turno, mas a prioridade passa ao adversário."))
			else:
				_acoes.add_child(_com_tecla(Estilo.botao("Cancelar", _cancelar), KEY_ESCAPE, "Esc"))
			return
		Modo.ALVO:
			_dica.text = "Escolha o alvo de %s." % _nome_rascunho()
			_acoes.add_child(_com_tecla(Estilo.botao("Cancelar", _cancelar), KEY_ESCAPE, "Esc"))
			return
		Modo.CONFIRMAR:
			_dica.text = "%s: clique no alvo de novo ou confirme." % _nome_rascunho() if rascunho.has("casa") else "Confirmar %s?" % _nome_rascunho()
			_acoes.add_child(_com_tecla(Estilo.colorir(Estilo.botao("Confirmar", func() -> void: _enviar(rascunho)), Estilo.DESTAQUE), KEY_SPACE, "Espaço"))
			_acoes.add_child(_com_tecla(Estilo.botao("Cancelar", _cancelar), KEY_ESCAPE, "Esc"))
			return
	_acoes.add_child(Estilo.botao("Ver Mente" if ver_corpo else "Ver Corpo", func() -> void:
		ver_corpo = not ver_corpo
		_atualizar()))
	_botao_vigores()
	if combate.em_janela():
		_dica.text = _texto_janela()
		if ativo.escudo != "" and combate.topo().janela == "ataque_declarado":
			var motivo := combate.motivo_escudo(ativo)
			var escudo: Dictionary = CorposDB.ESCUDOS[ativo.escudo]
			var b := Estilo.botao("Erguer escudo (%s)" % Cartas.texto_custo(escudo.custo), func() -> void: _enviar({"acao": "escudo", "p": ativo.indice}), motivo)
			b.disabled = motivo != ""
			_acoes.add_child(b)
		var atacando: bool = combate.topo().janela in ["ataque_escolhido", "ataque_bem_sucedido", "ataque_resolvido"]
		_acoes.add_child(_com_tecla(Estilo.botao("Não atacar de novo" if combate.topo().janela == "ataque_resolvido" else "Atacar sem reação" if atacando else "Não responder", func() -> void: _enviar({"acao": "passar"})), KEY_SPACE, "Espaço"))
		return
	var engajando := combate.em_engajar()
	_dica.text = "Engajado! Ataque com a arma ou com uma carta de ataque." if engajando else "Arraste uma carta ao tabuleiro, clique no seu personagem para mover ou ataque."
	if combate.em_golpe_extra(ativo):
		_dica.text = "Segundo golpe! Escolha o ataque com a arma."
	elif combate.em_investida(ativo):
		_dica.text = "Investida! Escolha o golpe da arma: +%d de dano." % combate.topo().investida
	var adversario_perdeu := combate.perdeu_a_vez(1 - ativo.time)
	if adversario_perdeu and not engajando:
		_dica.text = "Adversário atordoado! Você pode agir em sequência até encerrar o turno."
	var motivo_mover := combate.motivo_mover(ativo)
	var mover := Estilo.botao("Mover (%d)" % combate.movimento(ativo), _entrar_modo_mover, motivo_mover)
	_com_tecla(mover, KEY_M, "M")
	mover.disabled = motivo_mover != ""
	if not engajando:
		_acoes.add_child(mover)
	var atacar := Estilo.botao("Atacar", _escolher_modo_ataque)
	var motivos: Array = range(ativo.dados_arma().get("modos", []).size()).map(func(i: int) -> String: return combate.motivo_modo(ativo, i))
	atacar.disabled = not "" in motivos
	atacar.tooltip_text = "" if motivos.is_empty() or not atacar.disabled else motivos[0]
	Estilo.colorir(atacar, Color("d9574a"))
	_com_tecla(atacar, KEY_A, "A")
	_acoes.add_child(atacar)
	if engajando:
		_acoes.add_child(_com_tecla(Estilo.botao("Não atacar", func() -> void: _enviar({"acao": "passar"}), "A prioridade passa ao adversário."), KEY_SPACE, "Espaço"))
		return
	var passar_time := Estilo.botao("Encerrar turno" if adversario_perdeu else "Passar", func() -> void: _enviar({"acao": "passar"}), "O adversário está atordoado: passar termina o turno." if adversario_perdeu else "O turno termina quando os dois passam em sequência.")
	_acoes.add_child(passar_time)
	var seguinte := _depois_de_passar()
	if seguinte == null:
		_com_tecla(Estilo.colorir(passar_time, Estilo.DESTAQUE), KEY_SPACE, "Espaço")
		return
	if not adversario_perdeu:
		passar_time.text = "Passar o time todo"
		_dica.text = "Vez de %s: jogue uma carta, mova ou ataque." % ativo.nome
	_acoes.add_child(_com_tecla(Estilo.colorir(Estilo.botao("Passar", _passar_personagem, "Passa a vez para %s. O time só passa quando todos passarem." % seguinte.nome), Estilo.DESTAQUE), KEY_SPACE, "Espaço"))


func _texto_janela() -> String:
	var t := combate.topo()
	var ref: Dictionary = t.ref
	match t.janela:
		"ataque_escolhido":
			return "%s: %d de dano previsto. Usar uma reação de ataque?" % [ref.golpes[0].nome, combate.calcular_dano(ref.golpes[0])[0].dano]
		"ataque_declarado", "antes_do_dano", "ataque_bem_sucedido":
			var golpe: Dictionary = combate.calcular_dano(ref)[0]
			var texto := "%s ataca %s com %s: %d de dano previsto." % [ref.atacante.nome, ref.alvo.nome, ref.nome, golpe.dano]
			return texto + (" Reforçar o golpe?" if t.janela == "ataque_bem_sucedido" else " Responder?")
		"ataque_resolvido":
			return "Atacar de novo em seguida?"
		"saiu_do_alcance":
			return "%s saiu do alcance de %s. Aproveitar?" % [ref.alvo.nome, ativo.nome]
		"engajado":
			return "%s engajou %s e pode atacar. Responder antes?" % [ref.alvo.nome, ativo.nome]
		"condicao":
			return "%s ficará %s. Resistir?" % [ref.alvo.nome, ref.condicao]
		"magia_declarada":
			return "%s conjurou %s. Anular?" % [ref.p.nome, Cartas.nome(ref.id)]
	return ""


func _atualizar_mao() -> void:
	var cartas: Array[CartaVisual] = []
	var ids: Array = []
	var fixas: Array[int] = []
	_mao.interativa = not ver_corpo
	if ver_corpo:
		for item in _equipamentos(ativo):
			cartas.append(CartaVisual.do_corpo(item.id, item.nome, item.custo, item.texto))
			ids.append(item.id)
		for id in ativo.melhorias:
			cartas.append(CartaVisual.da_mente(id, Cartas.obter(id).custo))
			ids.append(id)
		_mao.mostrar(cartas, ids)
		return
	for i in ativo.mao.size():
		var id := ativo.mao[i]
		var motivo := "Vez do adversário." if vez_da_ia() else "" if combate.em_descarte() else combate.motivo_carta(ativo, i)
		var selecionada: bool = i in marcadas or (rascunho.get("acao", "") == "carta" and rascunho.i == i)
		if selecionada:
			fixas.append(i)
		cartas.append(CartaVisual.da_mente(id, combate.custo_carta(ativo, id), motivo, selecionada))
		ids.append(id)
	_mao.mostrar(cartas, ids, fixas)


# --- Interação ---

func _ao_clicar_carta(i: int) -> void:
	if modo == Modo.MOVER or _animando or combate.acabou or vez_da_ia():
		return
	if combate.em_descarte():
		if i in marcadas:
			marcadas.erase(i)
		else:
			marcadas.append(i)
		_atualizar()
		return
	var motivo := combate.motivo_carta(ativo, i)
	if motivo != "":
		_dica.text = motivo
		return
	_jogar_carta({"acao": "carta", "p": ativo.indice, "i": i})


## Pede o que faltar (X, alvo, confirmação) e envia. "direto" pula a confirmação.
func _jogar_carta(comando: Dictionary) -> void:
	var id := ativo.mao[comando.i]
	var carta := Cartas.obter(id)
	if carta.tipo == "vigor":
		_enviar(comando)
	elif carta.has("x"):
		var maximo := combate.x_maximo_carta(ativo, id)
		_perguntar_x(carta.nome, carta.get("x_min", 0), maximo, comando)
	else:
		_continuar(comando)


## Ao arrastar, mostra o alcance e a área da carta sob o cursor.
func _ao_iniciar_arraste(i: int) -> void:
	if combate.em_descarte():
		return
	var carta := Cartas.obter(ativo.mao[i])
	rascunho = {"acao": "carta", "p": ativo.indice, "i": i}
	modo = Modo.ALVO if carta.has("alvo") else Modo.LIVRE
	_dica.text = "Solte %s sobre o alvo." % carta.nome if carta.has("alvo") else "Solte %s no tabuleiro para jogar." % carta.nome
	_atualizar_destaques()


func _ao_soltar_carta(i: int, lugar: Vector2) -> void:
	if _animando or vez_da_ia():
		return
	var tem_alvo := modo == Modo.ALVO
	var casa := _tabuleiro.casa_em(lugar)
	var valida := not tem_alvo or casa in _alvos_rascunho()
	modo = Modo.LIVRE
	rascunho = {}
	if combate.em_descarte():
		_ao_clicar_carta(i)
	elif lugar.y > size.y - 200:
		_atualizar()
	elif not valida:
		_atualizar()
		_dica.text = "Solte a carta sobre um alvo destacado."
	else:
		var comando := {"acao": "carta", "p": ativo.indice, "i": i, "direto": true}
		if tem_alvo:
			comando.casa = casa
		_jogar_carta(comando)


## alvo: casa já clicada, que não precisa ser escolhida de novo.
func _escolher_modo_ataque(alvo := Tabuleiro.FORA) -> void:
	var modos: Array = ativo.dados_arma().modos
	var nomes: Array = []
	var motivos: Array = []
	var investida: int = combate.topo().investida if combate.em_investida(ativo) else 0
	for i in modos.size():
		var dano: int = modos[i].get("dano", ativo.dados_arma().dano) + investida
		var com_x: bool = modos[i].has("x") and investida == 0
		nomes.append("%s: %s, dano %d%s" % [modos[i].nome, Cartas.texto_custo(combate.custo_modo(ativo, i), modos[i].x if com_x else ""), dano, " + X" if com_x else ""])
		motivos.append(combate.motivo_modo(ativo, i))
	var escolher := func(i: int) -> void:
		var comando := {"acao": "atacar", "p": ativo.indice, "modo": i, "x": 0}
		if alvo != Tabuleiro.FORA:
			comando.casa = alvo
		if modos[i].has("x"):
			_perguntar_x(modos[i].nome, modos[i].get("x_min", 0), combate.x_maximo_modo(ativo, i), comando)
		else:
			_continuar(comando)
	# Com um só modo possível, não há o que perguntar.
	if motivos.count("") == 1:
		escolher.call(motivos.find(""))
	else:
		_perguntar(ativo.dados_arma().nome, nomes, escolher, true, motivos)


func _perguntar_x(titulo: String, minimo: int, maximo: int, comando: Dictionary) -> void:
	if minimo == maximo:
		comando.x = minimo
		_continuar(comando)
		return
	_perguntar("%s: valor de X" % titulo, range(minimo, maximo + 1).map(func(n: int) -> String: return str(n)), func(i: int) -> void:
		comando.x = minimo + i
		_continuar(comando))


## Depois de X e modo: pede o alvo, se houver, ou a confirmação.
func _continuar(comando: Dictionary) -> void:
	if comando.get("direto", false):
		_enviar(comando)
		return
	rascunho = comando
	var alvos := _alvos_rascunho()
	# Um alvo só já vem escolhido; falta confirmar.
	if alvos.size() == 1:
		rascunho.casa = alvos[0]
	modo = Modo.ALVO if not alvos.is_empty() and not rascunho.get("casa", Tabuleiro.FORA) in alvos else Modo.CONFIRMAR
	_atualizar()


func _alvos_rascunho() -> Array[Vector2i]:
	if rascunho.get("acao", "") == "atacar":
		return combate.inimigos_em(ativo, combate.casas_arma(ativo))
	if rascunho.get("acao", "") == "carta" and Cartas.obter(ativo.mao[rascunho.i]).has("alvo"):
		return combate.alvos_carta(ativo, ativo.mao[rascunho.i])
	return []


func _nome_rascunho() -> String:
	var texto: String = ativo.dados_arma().nome if rascunho.acao == "atacar" else Cartas.nome(ativo.mao[rascunho.i])
	return texto + (" (X = %d)" % rascunho.x if rascunho.get("x", 0) > 0 else "")


func _entrar_modo_mover() -> void:
	modo = Modo.MOVER
	_atualizar()


func _cancelar() -> void:
	modo = Modo.LIVRE
	rascunho = {}
	_atualizar()


func _ao_clicar_casa(casa: Vector2i) -> void:
	if _animando or combate.acabou or vez_da_ia() or combate.em_escolha() or combate.em_descarte():
		return
	match modo:
		Modo.MOVER:
			if combate.casas_movimento(ativo).has(casa):
				_enviar({"acao": "mover", "p": ativo.indice, "casa": casa})
		Modo.ALVO, Modo.CONFIRMAR:
			if modo == Modo.CONFIRMAR and rascunho.get("casa", Tabuleiro.FORA) == casa:
				_enviar(rascunho)
			elif casa in _alvos_rascunho():
				rascunho.casa = casa
				modo = Modo.CONFIRMAR
				_atualizar()
		Modo.LIVRE:
			var p := combate.em(casa)
			if p == null:
				return
			if p.time != combate.quem_decide():
				_atacar_peca(p)
			elif p == ativo and combate.motivo_mover(p) == "":
				_entrar_modo_mover()
			else:
				_selecionar(p)


## Clicar em um inimigo ao alcance é um atalho para atacar.
func _atacar_peca(alvo: Personagem) -> void:
	if alvo.pos in combate.inimigos_em(ativo, combate.casas_arma(ativo)) \
			and range(ativo.dados_arma().modos.size()).any(func(i: int) -> bool: return combate.motivo_modo(ativo, i) == ""):
		_escolher_modo_ataque(alvo.pos)


## Esc e o botão direito desfazem a jogada em preparação.
func _desfazer() -> void:
	if not _animando and _sobreposto == null and modo != Modo.LIVRE and not combate.em_deslocar():
		_cancelar()


func _unhandled_key_input(e: InputEvent) -> void:
	if _tela == null or not e is InputEventKey or not e.pressed or e.echo:
		return
	if _sobreposto != null:
		_acionar(_sobreposto.find_children("*", "Button", true, false), e.keycode)
	elif not _animando and not _acionar(_acoes.get_children(), e.keycode):
		if e.keycode == KEY_ESCAPE:
			_desfazer()
		elif e.keycode >= KEY_1 and e.keycode < KEY_1 + Balanceamento.TIME_MAXIMO:
			var grupo := combate.personagens.filter(func(p: Personagem) -> bool: return p.time == ativo.time)
			if e.keycode - KEY_1 < grupo.size():
				_selecionar(grupo[e.keycode - KEY_1])


## Aperta o botão ligado à tecla, se houver um disponível.
func _acionar(botoes: Array, tecla: Key) -> bool:
	for b: Button in botoes:
		if b.get_meta("tecla", KEY_NONE) == tecla and not b.disabled and not b.is_queued_for_deletion():
			get_viewport().set_input_as_handled()
			b.pressed.emit()
			return true
	return false


func _ao_apontar_casa(casa: Vector2i) -> void:
	_realcar(null if casa == Tabuleiro.FORA else combate.em(casa))
	_atualizar_destaques()
	if modo == Modo.MOVER:
		_dica.text = _texto_mover()


func _texto_mover() -> String:
	var custos := combate.casas_movimento(ativo)
	if custos.has(_tabuleiro.apontada):
		for inimigo in combate.saidas_do_alcance(ativo, combate.caminho_ate(ativo, _tabuleiro.apontada)):
			if _tabuleiro.peca_de(inimigo).classe == "soldado" or inimigo.monstro == "dragao":
				return "Cuidado: este caminho sai do alcance de %s, que pode reagir." % inimigo.nome
		var tipo := combate.mapa.terreno(_tabuleiro.apontada)
		if tipo != "":
			return "%s: %s" % [MapasDB.TERRENOS[tipo].nome, MapasDB.TERRENOS[tipo].texto]
	return "Escolha uma casa para mover %s.%s" % [ativo.nome, " As douradas engajam o inimigo." if not _tabuleiro.area.is_empty() else ""]


func _atualizar_destaques() -> void:
	_tabuleiro.destaques.clear()
	_tabuleiro.area.clear()
	_tabuleiro.cor_destaque = Color("3f7dff")
	if modo == Modo.MOVER:
		_tabuleiro.destaques.assign(combate.casas_movimento(ativo).keys())
		for casa in _tabuleiro.destaques:
			if combate.engaja_de(ativo, casa):
				_tabuleiro.area.append(casa)
	elif modo in [Modo.ALVO, Modo.CONFIRMAR]:
		var alvos := _alvos_rascunho()
		_tabuleiro.cor_destaque = Color("ff4a3a")
		if rascunho.acao == "atacar":
			_tabuleiro.destaques = combate.casas_arma(ativo)
		elif not alvos.is_empty():
			_tabuleiro.destaques = combate.mapa.casas_no_alcance(ativo.pos, Cartas.obter(ativo.mao[rascunho.i]).alcance)
		var foco: Vector2i = rascunho.get("casa", _tabuleiro.apontada)
		if foco in alvos:
			_tabuleiro.area = [foco] as Array[Vector2i] if rascunho.acao == "atacar" else combate.area_carta(ativo, ativo.mao[rascunho.i], foco)
	_tabuleiro.previsoes.clear()
	if modo in [Modo.ALVO, Modo.CONFIRMAR] and not _tabuleiro.area.is_empty():
		var danos := combate.prever(rascunho.merged({"casa": rascunho.get("casa", _tabuleiro.apontada)}))
		for indice: int in danos:
			if indice < combate.personagens.size():
				_tabuleiro.previsoes[combate.personagens[indice]] = danos[indice]
	_tabuleiro.prefere_pecas = modo in [Modo.ALVO, Modo.CONFIRMAR] and (rascunho.acao == "atacar" or Cartas.obter(ativo.mao[rascunho.i]).get("alvo", "") == "inimigo")
	_tabuleiro.atualizar_marcas()


func _enviar(comando: Dictionary) -> void:
	if _animando:
		return
	var vigor := false
	if comando.acao == "carta":
		vigor = Cartas.obter(combate.personagens[comando.p].mao[comando.i]).tipo == "vigor"
		_origem = _mao.tirar(comando.i)
	# Gerar vigor não gasta a vez. O resto encerra a prioridade do time.
	var antes := [_ultimo.duplicate(), _vez_aberta]
	if not vigor:
		if comando.has("p") and combate.pilha.is_empty():
			_ultimo[combate.personagens[comando.p].time] = comando.p
		_vez_aberta = false
	var erro := combate.executar(comando)
	if erro != "":
		_ultimo.assign(antes[0])
		_vez_aberta = antes[1]
		_origem = Vector2.INF
		_cancelar()
		_dica.text = erro


## Joga de uma vez todo o vigor da mão do personagem. As cartas voam juntas.
func _jogar_vigores() -> void:
	if _animando or combate.acabou or vez_da_ia():
		return
	var quais := _vigores_da_mao()
	if quais.is_empty():
		return
	var partida := combate
	var p := ativo
	_animando = true
	_mao.travada = true
	modo = Modo.LIVRE
	rascunho = {}
	_limpar(_acoes)
	_atualizar_destaques()
	var destino := _tabuleiro.na_tela(_tabuleiro.peca_de(p).meio()) - CartaVisual.TAMANHO / 2
	var soma := {}
	# De trás para a frente, para as posições das outras não mudarem.
	quais.reverse()
	Som.tocar("carta")
	var t := _tween().set_parallel()
	for n in quais.size():
		var i: int = quais[n]
		var id := p.mao[i]
		var c := CartaVisual.da_mente(id, Cartas.obter(id).custo)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.pivot_offset = CartaVisual.TAMANHO / 2
		_camada.add_child(c)
		# Vendo o Corpo, a mão não está na tela: as cartas saem de onde ela fica.
		c.position = (Vector2(size.x / 2, size.y - 100) if ver_corpo else _mao.tirar(i)) - c.pivot_offset
		c.scale = Vector2.ONE * 0.8
		combate.executar({"acao": "carta", "p": p.indice, "i": i})
		var espera := 0.05 * n
		t.tween_property(c, "position", destino, 0.24).set_delay(espera).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(c, "scale", Vector2.ONE * 0.06, 0.24).set_delay(espera).set_ease(Tween.EASE_IN)
		t.tween_callback(c.queue_free).set_delay(espera + 0.24)
	for e in _eventos.filter(func(e: Dictionary) -> bool: return e.t == "vigor"):
		soma[e.tipo] = soma.get(e.tipo, 0) + e.valor
	_eventos = _eventos.filter(func(e: Dictionary) -> bool: return e.t != "vigor")
	await t.finished
	if combate != partida:
		return
	_atualizar_painel(p.time)
	for tipo: String in soma:
		await _tabuleiro.tocar({"t": "vigor", "p": p, "id": "", "tipo": tipo, "valor": soma[tipo]})
		if combate != partida:
			return
	_animando = false
	_ao_mudar()


# --- Janela de perguntas ---

func _perguntar(titulo: String, opcoes: Array, ao_escolher: Callable, pode_cancelar := true, motivos: Array = [], cores: Array = []) -> void:
	var coluna := _abrir_janela(titulo)
	var lista := HFlowContainer.new()
	lista.alignment = FlowContainer.ALIGNMENT_CENTER
	lista.custom_minimum_size.x = 480
	lista.add_theme_constant_override("h_separation", 10)
	lista.add_theme_constant_override("v_separation", 10)
	coluna.add_child(lista)
	for i in opcoes.size():
		var motivo: String = motivos[i] if i < motivos.size() else ""
		var b := Estilo.botao(opcoes[i], func() -> void:
			_fechar_pergunta()
			ao_escolher.call(i), motivo)
		b.disabled = motivo != ""
		b.custom_minimum_size = Vector2(56, 44)
		if i < cores.size():
			Estilo.colorir(b, cores[i])
			b.custom_minimum_size = Vector2(146, 60)
			b.add_theme_font_override("font", Estilo.fonte_titulo())
			b.add_theme_font_size_override("font_size", 19)
			b.set_meta("tecla", KEY_1 + i)
			b.tooltip_text = "Tecla %d" % (i + 1)
		lista.add_child(b)
	if pode_cancelar:
		var cancelar := Estilo.botao("Cancelar", _fechar_pergunta)
		cancelar.set_meta("tecla", KEY_ESCAPE)
		coluna.add_child(cancelar)


func _perguntar_carta(titulo: String, ids: Array, ao_escolher: Callable) -> void:
	var coluna := _abrir_janela(titulo)
	var rolagem := ScrollContainer.new()
	rolagem.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.custom_minimum_size = Vector2(minf(size.x - 120, ids.size() * (CartaVisual.TAMANHO.x + 14) + 16), CartaVisual.TAMANHO.y + 26)
	coluna.add_child(rolagem)
	var margem := MarginContainer.new()
	for borda: String in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + borda, 10)
	rolagem.add_child(margem)
	var lista := HBoxContainer.new()
	lista.add_theme_constant_override("separation", 14)
	margem.add_child(lista)
	for i in ids.size():
		var c := CartaVisual.da_mente(ids[i], Cartas.obter(ids[i]).custo)
		c.pressed.connect(func() -> void:
			_fechar_pergunta()
			ao_escolher.call(i))
		lista.add_child(c)


func _abrir_janela(titulo: String) -> VBoxContainer:
	_fechar_pergunta()
	_sobreposto = ColorRect.new()
	_sobreposto.color = Color(0, 0, 0, 0.5)
	_sobreposto.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sobreposto)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sobreposto.add_child(centro)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.couro(30))
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 16)
	painel.add_child(coluna)
	var texto := Estilo.titulo(titulo, 24, Estilo.DESTAQUE)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(texto)
	_sobreposto.modulate.a = 0
	_tween().tween_property(_sobreposto, "modulate:a", 1.0, 0.12)
	return coluna


func _fechar_pergunta() -> void:
	_saindo = false
	if _sobreposto != null:
		_sobreposto.queue_free()
		_sobreposto = null


func _pedir_saida() -> void:
	if _campanha != null:
		if combate.acabou:
			return
		_perguntar("Desistir deste combate? O grupo inteiro cai e perde a mochila.", ["Desistir"], func(_i: int) -> void:
			_entregar_resultado(false)
			_abrir_campanha(_relatorio))
		_saindo = true
		return
	_perguntar("Sair desta partida?", ["Sair"], func(_i: int) -> void: _abrir_preparacao())
	_saindo = true


func _abrir_opcoes() -> void:
	var coluna := _abrir_janela("Opções")
	for par: Array in [["Efeitos", "Efeitos"], ["Musica", "Música e ambiente"]]:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 14)
		var nome := Estilo.rotulo(par[1], 17)
		nome.custom_minimum_size.x = 160
		linha.add_child(nome)
		var barra := HSlider.new()
		barra.max_value = 1.0
		barra.step = 0.05
		barra.value = Som.volumes[par[0]]
		barra.custom_minimum_size = Vector2(240, 28)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra.value_changed.connect(func(v: float) -> void: Som.mudar_volume(par[0], v))
		if par[0] == "Efeitos":
			barra.drag_ended.connect(func(_mudou: bool) -> void: Som.tocar("espada"))
		linha.add_child(barra)
		coluna.add_child(linha)
	var ritmo := HBoxContainer.new()
	ritmo.add_theme_constant_override("separation", 8)
	var rotulo := Estilo.rotulo("Velocidade do combate", 17)
	rotulo.custom_minimum_size.x = 190
	ritmo.add_child(rotulo)
	var grupo := ButtonGroup.new()
	for par: Array in [["Normal", 1.0], ["Rápida", 1.5], ["Muito rápida", 2.2]]:
		var b := Estilo.botao_filtro(par[0], Estilo.DESTAQUE.darkened(0.3))
		b.button_group = grupo
		b.button_pressed = is_equal_approx(Tabuleiro.velocidade, par[1])
		b.pressed.connect(func() -> void: Tabuleiro.velocidade = par[1])
		ritmo.add_child(b)
	coluna.add_child(ritmo)
	var camera := CheckButton.new()
	camera.text = "Aproximar a câmera nos golpes"
	camera.button_pressed = Tabuleiro.aproximar
	camera.toggled.connect(func(ligado: bool) -> void: Tabuleiro.aproximar = ligado)
	coluna.add_child(camera)
	coluna.add_child(Estilo.botao("Fechar", func() -> void:
		Som.guardar()
		_fechar_pergunta()))
	# Continua aberta enquanto a IA joga, como a pergunta de saída.
	_saindo = true


func _limpar(no: Node) -> void:
	for filho in no.get_children():
		no.remove_child(filho)
		filho.queue_free()
