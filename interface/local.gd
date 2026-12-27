class_name Local
extends Control
## Janela de um lugar da cidade: guilda, mercado, centro de treinamento ou enfermaria.

signal fechado

const TITULOS := {"guilda": "Guilda dos Aventureiros", "mercado": "Mercado", "treino": "Centro de Treinamento", "enfermaria": "Enfermaria"}
const ESPACOS := {"arma": "Arma", "armadura": "Armadura", "escudo": "Escudo"}
const ESCALA := 0.72

var id := ""
var _tela: TelaCampanha
var _campanha: Campanha
var _corpo := VBoxContainer.new()
## Aventureiro aberto no treino ou no equipamento.
var _heroi := -1
var _equipando := false
var _aba := "vender"
var _aba_treino := "habilidade"
## Cartas de vigor escolhidas no treino, id -> quantidade. Vazio enquanto nada foi mexido.
var _plano := {}


static func criar(tela: TelaCampanha, lugar: String) -> Local:
	var l := Local.new()
	l._tela = tela
	l._campanha = tela.campanha
	l.id = lugar
	return l


func _ready() -> void:
	size = TelaCampanha.PALCO
	mouse_filter = Control.MOUSE_FILTER_STOP
	var veu := ColorRect.new()
	veu.color = Color(0.04, 0.02, 0.01, 0.6)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veu)
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.couro(24))
	add_child(painel)
	painel.position = Vector2(60, 62)
	painel.size = Vector2(1160, 644)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	var topo := HBoxContainer.new()
	coluna.add_child(topo)
	var titulo := Estilo.titulo(TITULOS[id], 28, Estilo.DESTAQUE)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	topo.add_child(Estilo.botao("Voltar à cidade", func() -> void: fechado.emit()))
	_corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo.add_theme_constant_override("separation", 10)
	coluna.add_child(_corpo)
	_mostrar()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechado.emit()


func _mostrar() -> void:
	for filho in _corpo.get_children():
		_corpo.remove_child(filho)
		filho.queue_free()
	if _equipando:
		_mostrar_equipamento()
		return
	match id:
		"guilda": _mostrar_guilda()
		"mercado": _mostrar_mercado()
		"treino": _mostrar_treino()
		"enfermaria": _mostrar_enfermaria()


func _fazer(erro: String, som := "carta") -> void:
	if _tela.fazer(erro, som):
		_mostrar()


func _lista(pai: Control) -> VBoxContainer:
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pai.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	rolagem.add_child(lista)
	return lista


func _coluna(pai: Control, titulo: String) -> VBoxContainer:
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	pai.add_child(coluna)
	coluna.add_child(Estilo.titulo(titulo, 18))
	return _lista(coluna)


func _vazio(pai: Control, texto: String) -> void:
	var l := Estilo.rotulo(texto, 16, Estilo.APAGADO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(l)


static func _equipamento(h: Dictionary) -> String:
	return ", ".join(ESPACOS.keys().filter(func(e: String) -> bool: return h[e] != "").map(func(e: String) -> String: return CampanhaDB.nome(h[e])))


# --- Guilda ---

func _mostrar_guilda() -> void:
	var lados := HBoxContainer.new()
	lados.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lados.add_theme_constant_override("separation", 20)
	_corpo.add_child(lados)
	var faltam := CampanhaDB.DIAS_GUILDA - (_campanha.dia - 1) % CampanhaDB.DIAS_GUILDA
	var procura := _coluna(lados, "Procurando trabalho (novos em %d %s)" % [faltam, "dia" if faltam == 1 else "dias"])
	for c: Dictionary in _campanha.candidatos:
		var ficha := _tela.ficha_heroi(c, _equipamento(c))
		ficha.get_meta("botoes").add_child(_tela.botao_ouro("Contratar", c.preco, func() -> void: _fazer(_campanha.contratar(c.id), "vitoria")))
		ficha.get_meta("botoes").add_child(Estilo.botao("Ver baralho", _ver_baralho.bind(c)))
		ficha.get_meta("botoes").add_child(Estilo.rotulo("Salário: %d por semana" % Campanha.salario_de(c), 14))
		procura.add_child(ficha)
	if _campanha.candidatos.is_empty():
		_vazio(procura, "Ninguém no momento.")
	var equipe := _coluna(lados, "Sua equipe (%d de %d)" % [_campanha.herois.size(), CampanhaDB.HEROIS_MAXIMO])
	for h: Dictionary in _campanha.herois:
		var ficha := _tela.ficha_heroi(h, "%s\nSalário: %d no dia %d%s" % [_campanha.situacao(h), h.salario, _campanha.dia + _campanha.dias_ate_pagamento(),
			", mais %d em atraso" % h.atraso if h.atraso > 0 else ""])
		var botoes: Control = ficha.get_meta("botoes")
		botoes.add_child(Estilo.botao("Equipar", func() -> void:
			_heroi = h.id
			_equipando = true
			_mostrar()))
		botoes.add_child(Estilo.botao("Baralho", func() -> void: _tela.montar.emit(h.id)))
		if h.atraso > 0:
			botoes.add_child(_tela.botao_ouro("Pagar", h.atraso, func() -> void: _fazer(_campanha.pagar_atraso(h.id), "vitoria"), "Paga o salário atrasado."))
		botoes.add_child(_tela.botao_ouro("Dispensar", _campanha.custo_dispensa(h), _dispensar.bind(h), "Paga a multa do contrato e o que estiver atrasado. Leva o equipamento que está usando."))
		equipe.add_child(ficha)
	if _campanha.herois.is_empty():
		_vazio(equipe, "Você ainda não contratou ninguém. Um soldado na frente e um mago atrás são um bom começo.")


func _dispensar(h: Dictionary) -> void:
	_tela.perguntar("Dispensar %s?" % h.nome, "Custa %d de ouro, e o equipamento em uso vai embora junto." % _campanha.custo_dispensa(h), [
		["Manter na equipe", func() -> void: pass], ["Dispensar", func() -> void: _fazer(_campanha.dispensar(h.id))]])


func _ver_baralho(h: Dictionary) -> void:
	var janela := Estilo.dialogo(_tela)
	var coluna: VBoxContainer = janela.get_meta("coluna")
	coluna.add_child(Estilo.titulo("Baralho de %s: %d cartas" % [h.nome, h.baralho.size()], 24, Estilo.DESTAQUE))
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(1010, 480)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var grade := _grade(rolagem)
	var vistas := {}
	for carta: String in h.baralho:
		vistas[carta] = vistas.get(carta, 0) + 1
	for carta: String in vistas:
		var celula := _carta(carta)
		celula.add_child(_centro(Estilo.titulo("×%d" % vistas[carta], 16)))
		grade.add_child(celula)
	coluna.add_child(Estilo.botao("Fechar", janela.queue_free))


static func _centro(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _grade(pai: Control) -> HFlowContainer:
	var grade := HFlowContainer.new()
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 12)
	pai.add_child(grade)
	return grade


## Carta reduzida, com espaço embaixo para o que a tela precisar.
static func _carta(carta: String) -> VBoxContainer:
	return _moldura(CartaVisual.da_mente(carta, Cartas.obter(carta).custo))


static func _moldura(visual: CartaVisual) -> VBoxContainer:
	var celula := VBoxContainer.new()
	celula.add_theme_constant_override("separation", 4)
	var lugar := Control.new()
	lugar.custom_minimum_size = CartaVisual.TAMANHO * ESCALA
	celula.add_child(lugar)
	visual.pivot_offset = Vector2.ZERO
	visual.scale = Vector2.ONE * ESCALA
	lugar.add_child(visual)
	return celula


# --- Equipamento ---

func _mostrar_equipamento() -> void:
	var h := _campanha.heroi(_heroi)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	_corpo.add_child(topo)
	topo.add_child(_tela.ficha_heroi(h, _campanha.situacao(h)))
	var pronto := Estilo.colorir(Estilo.botao("Concluir", func() -> void:
		_equipando = false
		_mostrar()), Estilo.DESTAQUE)
	pronto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pronto.custom_minimum_size = Vector2(150, 46)
	topo.add_child(pronto)
	var lista := _lista(_corpo)
	for espaco: String in ESPACOS:
		lista.add_child(Estilo.titulo(ESPACOS[espaco], 18))
		var grade := _grade(lista)
		if h[espaco] != "":
			var atual := _peca(espaco, h[espaco], true)
			if espaco == "arma":
				atual.add_child(_centro(Estilo.rotulo("Em uso", 14, Estilo.DESTAQUE)))
			else:
				atual.add_child(Estilo.botao("Retirar", func() -> void: _fazer(_campanha.equipar(h.id, espaco, ""))))
			grade.add_child(atual)
		for item: String in _campanha.deposito:
			if CampanhaDB.espaco(item) == espaco:
				var peca := _peca(espaco, item)
				peca.add_child(Estilo.botao("Equipar (%d)" % _campanha.deposito[item], func() -> void: _fazer(_campanha.equipar(h.id, espaco, item))))
				grade.add_child(peca)
		if grade.get_child_count() == 0:
			_vazio(grade, "Nada no depósito. O Mercado vende equipamentos.")


static func _peca(espaco: String, item: String, usando := false) -> VBoxContainer:
	var ficha := CorposDB.ficha(espaco, item)
	return _moldura(CartaVisual.do_corpo(item, ficha.nome, ficha.custo, ficha.texto, "", usando))


# --- Mercado ---

func _mostrar_mercado() -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	_corpo.add_child(linha)
	var juntos := ButtonGroup.new()
	for par: Array in [["vender", "Vender"], ["arma", "Armas"], ["armadura", "Armaduras"], ["escudo", "Escudos"]]:
		var b := Estilo.botao_filtro(par[1], Color("b98a2e"))
		b.custom_minimum_size = Vector2(130, 36)
		b.button_group = juntos
		b.button_pressed = _aba == par[0]
		b.pressed.connect(func() -> void:
			_aba = par[0]
			_mostrar())
		linha.add_child(b)
	if _aba == "vender":
		_mostrar_venda(linha)
		return
	var grade := _grade(_lista(_corpo))
	for item: String in CorposDB.ESPACOS[_aba]:
		var peca := _peca(_aba, item)
		peca.add_child(_tela.botao_ouro("Comprar", CampanhaDB.PRECOS[item], func() -> void: _fazer(_campanha.comprar(item))))
		var tem: int = _campanha.deposito.get(item, 0)
		peca.add_child(_centro(Estilo.rotulo("No depósito: %d" % tem, 13, Estilo.TEXTO if tem > 0 else Estilo.APAGADO)))
		grade.add_child(peca)


func _mostrar_venda(linha: HBoxContainer) -> void:
	var itens := {}
	for item: String in _campanha.deposito:
		if CampanhaDB.ITENS.has(item):
			itens[item] = _campanha.deposito[item]
	if not itens.is_empty():
		var tudo := Estilo.colorir(Estilo.botao("Vender materiais e tesouros: %d de ouro" % Campanha.valor_de(itens), func() -> void:
			for item: String in itens:
				_campanha.vender(item, itens[item])
			_fazer("", "vitoria")), Estilo.DESTAQUE)
		linha.add_child(tudo)
	var lista := _lista(_corpo)
	if _campanha.deposito.is_empty():
		_vazio(lista, "O depósito está vazio. Monstros e salas de tesouro dão o que vender.")
		return
	var grade := _grade(lista)
	for item: String in _campanha.deposito:
		var quantos: int = _campanha.deposito[item]
		var painel := PanelContainer.new()
		painel.custom_minimum_size.x = 258
		painel.add_theme_stylebox_override("panel", Estilo.caixa(Color("2a1b10"), Estilo.BORDA, 1, 10, 5))
		grade.add_child(painel)
		var dentro := HBoxContainer.new()
		dentro.add_theme_constant_override("separation", 10)
		painel.add_child(dentro)
		dentro.add_child(TelaCampanha.icone(item, 64))
		var coluna := VBoxContainer.new()
		coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		coluna.add_theme_constant_override("separation", 3)
		dentro.add_child(coluna)
		coluna.add_child(Estilo.titulo("%s ×%d" % [CampanhaDB.nome(item), quantos], 15, Estilo.DESTAQUE))
		coluna.add_child(Estilo.rotulo("%d de ouro cada" % CampanhaDB.valor(item), 13, Estilo.APAGADO))
		var botoes := HBoxContainer.new()
		coluna.add_child(botoes)
		botoes.add_child(Estilo.botao("Vender 1", func() -> void: _fazer(_campanha.vender(item))))
		if quantos > 1:
			botoes.add_child(Estilo.botao("Todos", func() -> void: _fazer(_campanha.vender(item, quantos))))


# --- Centro de treinamento ---

func _mostrar_treino() -> void:
	if _campanha.herois.is_empty():
		_vazio(_corpo, "Contrate alguém na Guilda antes de treinar.")
		return
	if _campanha.heroi(_heroi).is_empty():
		_heroi = _campanha.herois[0].id
	var lados := HBoxContainer.new()
	lados.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lados.add_theme_constant_override("separation", 18)
	_corpo.add_child(lados)
	var equipe := _lista(lados)
	equipe.get_parent().size_flags_horizontal = Control.SIZE_FILL
	equipe.get_parent().custom_minimum_size.x = 350
	for h: Dictionary in _campanha.herois:
		var ficha := _tela.ficha_heroi(h, _campanha.situacao(h))
		if h.id == _heroi:
			ficha.add_theme_stylebox_override("panel", Estilo.caixa(Color("4a3018"), Estilo.DESTAQUE, 2, 8, 5))
		else:
			ficha.get_meta("botoes").add_child(Estilo.botao("Escolher", func() -> void:
				_heroi = h.id
				_plano = {}
				_mostrar()))
		equipe.add_child(ficha)
	var h := _campanha.heroi(_heroi)
	var direita := VBoxContainer.new()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.add_theme_constant_override("separation", 8)
	lados.add_child(direita)
	var livre := _campanha.pronto(h)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	direita.add_child(topo)
	if h.nivel < CampanhaDB.NIVEL_MAXIMO:
		var texto := Estilo.rotulo("Nível %d: espaço para mais um truque e mais uma melhoria de vigor\nno baralho, e acesso às habilidades do nível. Leva %d dias." % [h.nivel + 1, CampanhaDB.DIAS_TREINO], 15)
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(texto)
		var subir := _tela.botao_ouro("Subir de nível", _campanha.custo_treino(h), func() -> void: _fazer(_campanha.treinar(h.id), "melhoria"))
		subir.disabled = subir.disabled or not livre
		topo.add_child(subir)
	else:
		topo.add_child(Estilo.rotulo("%s já está no nível máximo." % h.nome, 15))
	if not livre:
		direita.add_child(Estilo.rotulo("%s: %s." % [h.nome, _campanha.situacao(h).to_lower()], 15, Estilo.DESTAQUE))
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 8)
	direita.add_child(abas)
	var juntos := ButtonGroup.new()
	for par: Array in [["habilidade", "Habilidades"], ["truque", "Truques"], ["vigor", "Vigor"]]:
		var b := Estilo.botao_filtro(par[1], Color("b98a2e"))
		b.custom_minimum_size = Vector2(130, 36)
		b.button_group = juntos
		b.button_pressed = _aba_treino == par[0]
		b.pressed.connect(func() -> void:
			_aba_treino = par[0]
			_mostrar())
		abas.add_child(b)
	if _aba_treino == "vigor":
		_mostrar_vigor(direita, h, livre)
		return
	direita.add_child(Estilo.rotulo("Cada carta leva %d %s e fica no arsenal para sempre. Quanto maior o arsenal, maior o salário." % [CampanhaDB.DIAS_LICAO, "dia" if CampanhaDB.DIAS_LICAO == 1 else "dias"], 14, Estilo.APAGADO))
	var lista := _lista(direita)
	var licoes := _campanha.licoes(h).filter(func(carta: String) -> bool: return Cartas.obter(carta).tipo == _aba_treino)
	if licoes.is_empty():
		_vazio(lista, "%s já sabe tudo o que o nível %d permite." % [h.nome, h.nivel] if _aba_treino == "habilidade" else "%s já sabe todos os truques." % h.nome)
		return
	var grade := _grade(lista)
	for carta: String in licoes:
		var celula := _carta(carta)
		var b := _tela.botao_ouro("Aprender", Campanha.custo_licao(carta), func() -> void: _fazer(_campanha.aprender(h.id, carta), "melhoria"))
		b.disabled = b.disabled or not livre
		celula.add_child(b)
		grade.add_child(celula)


## Escolhe as cartas de vigor do baralho; só paga e treina ao confirmar.
func _mostrar_vigor(pai: Control, h: Dictionary, livre: bool) -> void:
	if _plano.is_empty():
		for carta: String in Campanha.vigores_de(h.baralho):
			_plano[carta] = _plano.get(carta, 0) + 1
	pai.add_child(Estilo.rotulo("Leva %d dia, não importa quantas cartas mudem. Cada carta comum posta ou tirada custa %d.\nUma melhoria custa %d vezes o grau e entra no lugar de uma carta comum." % [
		CampanhaDB.DIAS_VIGOR, CampanhaDB.VIGOR_COMUM, CampanhaDB.VIGOR_MELHORIA], 14, Estilo.APAGADO))
	var lista := _lista(pai)
	for grau in 4:
		var espacos := VigorDB.espacos(grau, h.nivel) if grau > 0 else 0
		if grau > 0 and espacos == 0:
			continue
		var cartas := VigorDB.CARTAS.keys().filter(func(id: String) -> bool:
			return VigorDB.CARTAS[id].get("grau", 0) == grau and VigorDB.CARTAS[id].get("classe", h.classe) == h.classe)
		var usadas := 0
		for carta: String in cartas:
			usadas += _plano.get(carta, 0)
		lista.add_child(Estilo.titulo("Vigor comum" if grau == 0 else "Melhorias de grau %d (%d de %d)" % [grau, usadas, espacos], 17))
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		lista.add_child(linha)
		for carta: String in cartas:
			linha.add_child(_contador_vigor(carta, h, grau > 0 and usadas >= espacos))
	var novas: Array = []
	for carta: String in _plano:
		for i in _plano[carta]:
			novas.append(carta)
	var baralho: Array = novas + h.baralho.filter(func(carta: String) -> bool: return Cartas.obter(carta).tipo != "vigor")
	var recusas := Campanha.recusas_baralho(h, baralho)
	var custo := Campanha.custo_vigor(h, novas)
	var mudou := not Campanha._mesmas(novas, Campanha.vigores_de(h.baralho))
	pai.add_child(Estilo.rotulo("Baralho: %d cartas, %d de vigor (mínimo %d)." % [baralho.size(), novas.size(), ceili(baralho.size() * Balanceamento.VIGOR_MINIMO - 0.0001)], 15))
	if not recusas.is_empty():
		var erro := Estilo.rotulo("\n".join(recusas), 14, Color("ff9a86"))
		erro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pai.add_child(erro)
	var fim := HBoxContainer.new()
	fim.add_theme_constant_override("separation", 8)
	pai.add_child(fim)
	var treinar := _tela.botao_ouro("Treinar vigor", custo, func() -> void:
		var erro := _campanha.treinar_vigor(h.id, novas)
		if erro == "":
			_plano = {}
		_fazer(erro, "melhoria"))
	treinar.disabled = treinar.disabled or not livre or not mudou or not recusas.is_empty()
	fim.add_child(treinar)
	var desfazer := Estilo.botao("Desfazer", func() -> void:
		_plano = {}
		_mostrar())
	desfazer.disabled = not mudou
	fim.add_child(desfazer)


func _contador_vigor(carta: String, h: Dictionary, cheio: bool) -> Control:
	var painel := PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel.add_theme_stylebox_override("panel", Estilo.caixa(Color("2a1b10"), Estilo.BORDA, 1, 8, 5))
	var coluna := VBoxContainer.new()
	painel.add_child(coluna)
	var nome := HBoxContainer.new()
	nome.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_child(nome)
	var gera: Dictionary = VigorDB.CARTAS[carta].gera
	for tipo: String in gera:
		nome.add_child(Gema.criar(tipo, "+%d" % gera[tipo], 27))
	nome.add_child(Estilo.rotulo(Cartas.nome(carta), 14))
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 10)
	coluna.add_child(linha)
	var menos := Estilo.botao("−", _planejar.bind(carta, -1, h.classe))
	menos.disabled = _plano.get(carta, 0) == 0
	var mais := Estilo.botao("+", _planejar.bind(carta, 1, h.classe))
	mais.disabled = cheio
	for b: Button in [menos, mais]:
		b.custom_minimum_size = Vector2(38, 34)
	var numero := _centro(Estilo.titulo(str(_plano.get(carta, 0)), 18))
	numero.custom_minimum_size.x = 26
	linha.add_child(menos)
	linha.add_child(numero)
	linha.add_child(mais)
	return painel


## Muda o plano. A melhoria troca de lugar com uma carta comum: a da classe ou, sem ela, a mais numerosa.
func _planejar(carta: String, quanto: int, classe: String) -> void:
	_plano[carta] = _plano.get(carta, 0) + quanto
	if VigorDB.CARTAS[carta].has("grau"):
		var comum := "vigor_inteligencia" if classe == "mago" else "vigor_forca"
		if _plano.get(comum, 0) == 0:
			for id: String in ["vigor_forca", "vigor_destreza", "vigor_inteligencia"]:
				if _plano.get(id, 0) > _plano.get(comum, 0):
					comum = id
		_plano[comum] = maxi(0, _plano.get(comum, 0) - quanto)
	Som.tocar("carta")
	_mostrar()


# --- Enfermaria ---

func _mostrar_enfermaria() -> void:
	_corpo.add_child(Estilo.rotulo("Quem cai em combate fica fora até ser tratado. A cura leva %d dias. Também dá para dispensar e contratar outra pessoa." % CampanhaDB.DIAS_CURA, 15))
	var caidos := _campanha.herois.filter(func(h: Dictionary) -> bool: return h.caido)
	var lista := _lista(_corpo)
	if caidos.is_empty():
		_vazio(lista, "Os leitos estão vazios. Que continuem assim.")
		return
	for h: Dictionary in caidos:
		var ficha := _tela.ficha_heroi(h, _campanha.situacao(h))
		if h.ocupado.is_empty():
			ficha.get_meta("botoes").add_child(_tela.botao_ouro("Tratar", _campanha.custo_cura(h), func() -> void: _fazer(_campanha.curar(h.id), "cura")))
			ficha.get_meta("botoes").add_child(_tela.botao_ouro("Dispensar", _campanha.custo_dispensa(h), _dispensar.bind(h)))
		lista.add_child(ficha)
