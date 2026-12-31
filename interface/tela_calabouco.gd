class_name TelaCalabouco
extends Control
## O calabouço em corte: os andares descem, e cada porta se revela ao entrar.

const LADO := 292.0
const SALA := 132.0
const NOMES := {"encontro": "Encontro", "tesouro": "Tesouro", "descanso": "Descanso", "escada": "Escada", "chefe": "Chefe"}

var _tela: TelaCampanha
var _campanha: Campanha
var _portas: Array[TextureButton] = []
var _travado := false


static func criar(tela: TelaCampanha) -> TelaCalabouco:
	var c := TelaCalabouco.new()
	c._tela = tela
	c._campanha = tela.campanha
	return c


func _ready() -> void:
	size = TelaCampanha.PALCO
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_criar_lateral()
	_criar_andares()
	# Um combate já aberto continua esperando, mesmo depois de fechar o jogo.
	if not _campanha.expedicao.combate.is_empty():
		_anunciar_combate.call_deferred()


func _draw() -> void:
	draw_texture_rect(Modelos.textura("pedra"), Rect2(Vector2.ZERO, size), true, Color(0.3, 0.27, 0.27))


func _altura() -> float:
	return minf(205.0, 640.0 / _campanha.expedicao.andares.size())


func _criar_lateral() -> void:
	var e := _campanha.expedicao
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.couro(18))
	add_child(painel)
	painel.position = Vector2(12, 66)
	painel.size = Vector2(LADO, 642)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	painel.add_child(coluna)
	var nome := Estilo.titulo(e.nome, 21, Estilo.DESTAQUE)
	nome.clip_text = true
	coluna.add_child(nome)
	coluna.add_child(Estilo.rotulo("Andar %d de %d" % [e.andar + 1, e.andares.size()], 15, Estilo.APAGADO))
	for id: int in e.grupo:
		var h := _campanha.heroi(id)
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		coluna.add_child(linha)
		linha.add_child(_tela.retrato(h, Vector2(52, 58)))
		var dados := VBoxContainer.new()
		dados.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dados.add_theme_constant_override("separation", 3)
		linha.add_child(dados)
		var topo := HBoxContainer.new()
		dados.add_child(topo)
		var chamado := Estilo.titulo(h.nome, 16, Color("ff9a86") if h.caido else Estilo.TEXTO)
		chamado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(chamado)
		if h.fadigas > 0 and not h.caido:
			topo.add_child(Estilo.selo("Fadiga ×%d" % h.fadigas, Color("9a6a4a")))
		dados.add_child(TelaCampanha.barra_vida(h) if not h.caido else Estilo.rotulo("Fora de combate", 13, Color("ff9a86")))
	coluna.add_child(Estilo.titulo("Mochila: %d de ouro" % Campanha.valor_de(e.mochila), 16, Estilo.DESTAQUE))
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var itens := TelaCampanha.lista_itens(e.mochila, 44)
	itens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(itens)
	var voltar := Estilo.botao("Voltar para a cidade", func() -> void:
		if not _travado:
			_tela.perguntar("Voltar para a cidade?", "O grupo leva a mochila e a viagem dura 1 dia. Da próxima vez, o calabouço começa do primeiro andar." + _aviso_da_mochila(), [
				["Voltar", func() -> void:
					if _tela.fazer(_campanha.voltar(), "passo_1"):
						_tela.atualizar()], ["Continuar aqui", func() -> void: pass]]))
	voltar.custom_minimum_size.y = 44
	coluna.add_child(voltar)


func _aviso_da_mochila() -> String:
	var cobica := _campanha.cobica()
	if cobica == 2:
		return "\n\nA mochila vale uma fortuna: se houver emboscada, os ladrões serão mais fortes."
	if cobica == 1 and _campanha.de_pe().size() > 1:
		return "\n\nA mochila já chama atenção: se houver emboscada, virá um ladrão a mais."
	return ""


func _criar_andares() -> void:
	var e := _campanha.expedicao
	var alto := _altura()
	var x := LADO + 34
	var largo := size.x - x - 20
	for a in e.andares.size():
		var atual: bool = a == e.andar
		var salas: Array = e.andares[a]
		var faixa := Panel.new()
		faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fundo := Color("4b3a2b") if atual else Color("2c2320") if a < e.andar else Color("171210")
		faixa.add_theme_stylebox_override("panel", Estilo.com_sombra(Estilo.caixa(fundo, Estilo.DESTAQUE if atual else Color("5a4a3a"), 3 if atual else 2, 0, 6), 8))
		add_child(faixa)
		faixa.position = Vector2(x, 68 + a * alto)
		faixa.size = Vector2(largo, alto - 8)
		var numero := Estilo.titulo("%dº andar" % (a + 1) if a < e.andares.size() - 1 else "Último andar", 17, Estilo.DESTAQUE if atual else Estilo.APAGADO)
		numero.position = Vector2(18, alto / 2 - 18)
		faixa.add_child(numero)
		var lado := minf(minf(SALA, 580.0 / salas.size()), alto - 40)
		for i in salas.size():
			var sala: Dictionary = salas[i]
			var chefe: bool = sala.tipo == "chefe"
			var porta := TextureButton.new()
			porta.texture_normal = TelaCampanha.arte("sala_" + sala.tipo if sala.aberta or chefe else "sala_fechada")
			porta.ignore_texture_size = true
			porta.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			porta.size = Vector2(lado, lado)
			porta.pivot_offset = porta.size / 2
			var centro := 430.0 + (i - (salas.size() - 1) / 2.0) * minf(170.0, 600.0 / salas.size())
			porta.position = Vector2(centro - lado / 2, (alto - 34 - lado) / 2)
			porta.disabled = not atual or sala.aberta
			if not atual:
				porta.modulate = Color(1, 1, 1, 0.55) if a < e.andar else Color(0.55, 0.5, 0.5, 0.7)
			elif sala.aberta:
				porta.modulate = Color(0.75, 0.72, 0.7)
			else:
				porta.tooltip_text = "Enfrentar o chefe" if chefe else "Entrar na sala"
				porta.mouse_entered.connect(func() -> void: porta.modulate = Color(1.25, 1.2, 1.1))
				porta.mouse_exited.connect(func() -> void: porta.modulate = Color.WHITE)
				porta.pressed.connect(_entrar.bind(i))
			faixa.add_child(porta)
			var nome := Estilo.rotulo(NOMES[sala.tipo] if sala.aberta or chefe else "?", 13, Estilo.TEXTO if atual else Estilo.APAGADO)
			nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nome.size.x = 140
			nome.position = Vector2(centro - 70, alto - 32)
			faixa.add_child(nome)
			if atual:
				_portas.append(porta)
		if atual and a < e.andares.size() - 1:
			var descer := Estilo.colorir(Estilo.botao("Descer", func() -> void:
				if not _travado and _tela.fazer(_campanha.descer(), "passo_2"):
					_tela.atualizar()), Estilo.DESTAQUE)
			descer.icon = TelaCampanha.arte("escada")
			descer.add_theme_constant_override("icon_max_width", 34)
			descer.disabled = not _campanha.pode_descer()
			descer.tooltip_text = "A escada está escondida em uma das salas." if descer.disabled else ""
			faixa.add_child(descer)
			descer.size = Vector2(156, 52)
			descer.position = Vector2(largo - 174, (alto - 8) / 2 - 26)


func _entrar(i: int) -> void:
	if _travado:
		return
	_travado = true
	var r := _campanha.revelar(i)
	if r.erro != "":
		_travado = false
		_tela.avisar(r.erro)
		return
	_campanha.salvar()
	Som.tocar("passo_3")
	# A porta vira de lado e mostra o que há na sala.
	var porta := _portas[i]
	var tween := create_tween()
	tween.tween_property(porta, "scale:x", 0.0, 0.16)
	tween.tween_callback(func() -> void: porta.texture_normal = TelaCampanha.arte("sala_" + r.tipo))
	tween.tween_property(porta, "scale:x", 1.0, 0.16)
	tween.tween_interval(0.35)
	await tween.finished
	match r.tipo:
		"tesouro":
			Som.tocar("vitoria")
			_tela.perguntar("Sala do tesouro", "Vai para a mochila:", [["Pegar", func() -> void: _tela.atualizar()]], r.itens)
		"descanso":
			Som.tocar("cura")
			var linhas: Array = r.curas.keys().map(func(nome: String) -> String: 
				return "%s: +%d de vida%s" % [nome, r.curas[nome][0], ", −%d Fadiga" % r.curas[nome][1] if r.curas[nome][1] > 0 else ""])
			_tela.perguntar("Área de descanso", "O grupo acende uma fogueira e respira.\n" + "\n".join(linhas), [["Continuar", func() -> void: _tela.atualizar()]])
		"escada":
			Som.tocar("melhoria")
			_tela.atualizar()
			_tela.avisar("A escada estava aqui! Desça agora ou explore o resto do andar.")
		_:
			_anunciar_combate()


func _anunciar_combate() -> void:
	_travado = true
	Som.tocar("rugido")
	var combate: Dictionary = _campanha.expedicao.combate
	var nomes := {}
	for m: Dictionary in combate.inimigos:
		var nome: String = m.get("nome", MonstrosDB.nome(Campanha.referencia(m)))
		nomes[nome] = nomes.get(nome, 0) + 1
	var lista: Array = nomes.keys().map(func(n: String) -> String: return n if nomes[n] == 1 else "%d × %s" % [nomes[n], n])
	_tela.perguntar("O chefe do calabouço!" if combate.tipo == "chefe" else "Encontro!", "%s.\nCampo: %s." % [TelaCampanha.juntar(lista), MapasDB.nome(combate.mapa)], [["Lutar", func() -> void: _tela.lutar.emit()]])
