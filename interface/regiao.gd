class_name Regiao
extends Control
## Mapa em volta da cidade: escolha do calabouço, do grupo e a viagem.

const VIAGEM := 2.2
const PAINEL := 372

var _tela: TelaCampanha
var _campanha: Campanha
var _escolhido := -1
var _grupo: Array = []
var _painel: PanelContainer
var _bandeira: TextureRect


static func criar(tela: TelaCampanha) -> Regiao:
	var r := Regiao.new()
	r._tela = tela
	r._campanha = tela.campanha
	return r


func _ready() -> void:
	size = TelaCampanha.PALCO
	add_child(Estilo.imagem(TelaCampanha.arte("regiao"), TelaCampanha.PALCO))
	var viajando := not _campanha.expedicao.is_empty()
	for c: Dictionary in _campanha.calaboucos:
		var ficha: Dictionary = CampanhaDB.CALABOUCOS[c.tipo]
		var no := TelaCampanha.marco(c.tipo, CampanhaDB.LUGARES[c.lugar] + Vector2(0, 20), Vector2(55, 92), "%s (nv. %d)" % [c.nome, ficha.nivel], _escolher.bind(c.id))
		no.get_meta("botao").disabled = viajando
		no.modulate.a = 0.55 if viajando and c.id != _campanha.expedicao.calabouco else 1.0
		add_child(no)
	if viajando:
		_viajar()
		return
	var volta := Estilo.botao("Voltar à cidade", func() -> void: _tela.atualizar())
	add_child(volta)
	volta.position = Vector2(CampanhaDB.CIDADE.x - 74, CampanhaDB.CIDADE.y + 52)
	var dica := PanelContainer.new()
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dica.add_theme_stylebox_override("panel", Estilo.madeira(9))
	dica.add_child(Estilo.titulo("Escolha um calabouço", 16))
	add_child(dica)
	dica.position = Vector2(540, 664)


func _escolher(id: int) -> void:
	_escolhido = id
	if _grupo.is_empty():
		for h: Dictionary in _campanha.herois:
			if _campanha.pronto(h) and _grupo.size() < Balanceamento.TIME_MAXIMO:
				_grupo.append(h.id)
	_mostrar_painel()


func _mostrar_painel() -> void:
	if _painel != null:
		_painel.queue_free()
	var c := _campanha.calabouco(_escolhido)
	var ficha: Dictionary = CampanhaDB.CALABOUCOS[c.tipo]
	_painel = PanelContainer.new()
	_painel.add_theme_stylebox_override("panel", Estilo.couro(20))
	add_child(_painel)
	_painel.size = Vector2(PAINEL, 630)
	# Fica do lado oposto ao calabouço, para não cobri-lo.
	_painel.position = Vector2(20 if CampanhaDB.LUGARES[c.lugar].x > 640 else 1260 - PAINEL, 72)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	_painel.add_child(coluna)
	coluna.add_child(Estilo.titulo(c.nome, 24, Estilo.DESTAQUE))
	var monstros: Array = []
	for andar: Array in ficha.grupos:
		for grupo: Array in andar:
			for id: String in grupo:
				if not MonstrosDB.nome(id) in monstros:
					monstros.append(MonstrosDB.nome(id))
	var texto := Estilo.rotulo("Nível %d, %d andares.\nMonstros: %s.\nChefe: %s. Quem o derrota sela o calabouço e recebe %d de ouro." % [ficha.nivel, ficha.andares,
		TelaCampanha.juntar(monstros), ficha.chefe[0].nome, ficha.recompensa], 15)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(texto)
	coluna.add_child(Estilo.titulo("Grupo (%d de %d)" % [_grupo.size(), Balanceamento.TIME_MAXIMO], 17))
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	rolagem.add_child(lista)
	for h: Dictionary in _campanha.herois:
		var linha := _tela.ficha_heroi(h, _campanha.situacao(h))
		var dentro: bool = h.id in _grupo
		if dentro:
			linha.add_theme_stylebox_override("panel", Estilo.caixa(Color("4a3018"), Estilo.DESTAQUE, 2, 8, 5))
		var b := Estilo.botao("Tirar do grupo" if dentro else "Levar", func() -> void:
			if dentro:
				_grupo.erase(h.id)
			else:
				_grupo.append(h.id)
			_mostrar_painel())
		b.disabled = not dentro and (not _campanha.pronto(h) or _grupo.size() >= Balanceamento.TIME_MAXIMO)
		linha.get_meta("botoes").add_child(b)
		lista.add_child(linha)
	if _campanha.herois.is_empty():
		lista.add_child(Estilo.rotulo("Você ainda não tem aventureiros.\nContrate alguém na Guilda.", 15, Estilo.APAGADO))
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 8)
	coluna.add_child(botoes)
	var partir := Estilo.colorir(Estilo.botao("Partir (1 dia)", func() -> void:
		if _tela.fazer(_campanha.partir(_escolhido, _grupo), "passo_1"):
			_tela.atualizar()), Estilo.DESTAQUE)
	partir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	partir.custom_minimum_size.y = 46
	partir.disabled = _grupo.is_empty()
	botoes.add_child(partir)
	botoes.add_child(Estilo.botao("Fechar", func() -> void:
		_painel.queue_free()
		_painel = null))


# --- Viagem ---

## Mesma curva das trilhas desenhadas no mapa.
static func _na_trilha(lugar: Vector2, t: float) -> Vector2:
	var cidade := Vector2(640, 380)
	var fim := lugar + Vector2(0, 24)
	var meio := Vector2((640 + lugar.x) / 2 + (lugar.y - 372) * 0.12, (372 + lugar.y) / 2 - (lugar.x - 640) * 0.12)
	return cidade.lerp(meio, t).lerp(meio.lerp(fim, t), t)


func _viajar() -> void:
	var e := _campanha.expedicao
	var lugar := CampanhaDB.LUGARES[e.lugar]
	var ida: bool = e.fase == "ida"
	_bandeira = Estilo.imagem(TelaCampanha.arte("grupo"), Vector2(64, 84))
	add_child(_bandeira)
	var assalto: bool = not e.combate.is_empty()
	var de := 0.5 if e.passou else 0.0
	var ate := 0.5 if assalto else 1.0
	var mover := func(t: float) -> void:
		_bandeira.position = _na_trilha(lugar, t if ida else 1.0 - t) - Vector2(32, 76 + absf(sin(t * 40)) * 5)
	mover.call(de)
	if _tela.esperando():
		return
	var tween := create_tween()
	tween.tween_method(mover, de, ate, VIAGEM * (ate - de))
	tween.tween_callback(_assaltar if assalto else func() -> void:
		_campanha.chegar()
		_tela.atualizar())


func _assaltar() -> void:
	Som.tocar("rugido")
	var e := _campanha.expedicao
	var ida: bool = e.fase == "ida"
	var quantos: int = e.combate.inimigos.size()
	var texto := "%s o caminho. " % ("Um ladrão barra" if quantos == 1 else "%d ladrões barram" % quantos)
	var cobica := _campanha.cobica()
	if cobica == 2:
		texto += "A fortuna na mochila atraiu gente perigosa. "
	elif e.combate.nivel == 0:
		texto += "Está mal armado. " if quantos == 1 else "Estão mal armados. "
	elif cobica == 1 and quantos > 1:
		texto += "O peso da mochila atraiu mais gente. "
	texto += "Lute para seguir viagem, ou volte para a cidade." if ida else "Lute para defender a mochila, ou entregue tudo e siga em paz." if not e.mochila.is_empty() else "Lute ou renda-se: não há nada para levarem."
	_tela.perguntar("Emboscada!", texto, [["Lutar", func() -> void: _tela.lutar.emit()], ["Voltar à cidade" if ida else "Entregar a mochila", func() -> void:
		_campanha.ceder()
		_tela.atualizar()]], e.mochila)
