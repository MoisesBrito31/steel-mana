class_name TelaCampanha
extends Control
## Moldura da campanha: barra do topo, avisos e a tela do momento (cidade, região ou calabouço).

signal lutar
signal montar(id_heroi: int)
signal ajustar_som
signal sair

const PALCO := Vector2(1280, 720)

var campanha: Campanha
## Resultado do último combate, mostrado ao voltar dele.
var relatorio := {}
## Local da cidade reaberto ao voltar da montagem do baralho.
var local_aberto := ""

var _palco := Control.new()
var _topo: PanelContainer
var _dia := Estilo.titulo("", 18, Estilo.DESTAQUE)
var _ouro := Estilo.titulo("", 18, Color("ffd86a"))
var _equipe := Estilo.titulo("", 16)
var _passar: Button
var _aviso: PanelContainer
var _janela: Control
var _estudios := Node.new()
var _retratos := {}


static func criar(estado: Campanha) -> TelaCampanha:
	var t := TelaCampanha.new()
	t.campanha = estado
	return t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_estudios)
	add_child(_palco)
	_criar_topo()
	resized.connect(_centralizar)
	_centralizar()
	atualizar()
	if not relatorio.is_empty():
		_mostrar_relatorio()


func _draw() -> void:
	draw_texture_rect(Modelos.textura("madeira"), Rect2(Vector2.ZERO, size), true, Color(0.35, 0.32, 0.3))


func _centralizar() -> void:
	_palco.size = PALCO
	_palco.position = ((size - PALCO) / 2).floor()


func _criar_topo() -> void:
	_topo = PanelContainer.new()
	_topo.add_theme_stylebox_override("panel", Estilo.madeira(7))
	add_child(_topo)
	_topo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 6)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	_topo.add_child(linha)
	linha.add_child(_dia)
	linha.add_child(Estilo.imagem(arte("ouro"), Vector2(26, 26), false))
	linha.add_child(_ouro)
	linha.add_child(_equipe)
	var vao := Control.new()
	vao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(vao)
	_passar = Estilo.botao("Passar o dia", func() -> void:
		var cidade := _palco.get_child(0) as Cidade
		if cidade != null:
			local_aberto = cidade.lugar_aberto()
		campanha.passar_dia()
		atualizar(), "Um dia a mais para curas, treinos e novos calabouços.")
	linha.add_child(_passar)
	linha.add_child(Estilo.botao("Opções", func() -> void: ajustar_som.emit()))
	linha.add_child(Estilo.botao("Menu", _abrir_menu))


# --- O que mostrar ---

## Guarda a campanha e redesenha a tela do momento.
func atualizar() -> void:
	if not campanha.salvar():
		avisar("Não foi possível guardar a campanha no disco.")
	atualizar_topo()
	var tela: Control
	if campanha.expedicao.is_empty():
		tela = Cidade.criar(self)
	elif campanha.expedicao.fase == "dentro":
		tela = TelaCalabouco.criar(self)
	else:
		tela = Regiao.criar(self)
	trocar(tela)
	if not relatorio.is_empty():
		return
	if not campanha.folha.is_empty():
		_mostrar_folha()
	elif campanha.faliu():
		_mostrar_falencia()


func atualizar_topo() -> void:
	_dia.text = "Dia %d" % campanha.dia
	_ouro.text = str(campanha.ouro)
	_equipe.text = "Equipe %d de %d      Selados %d" % [campanha.herois.size(), CampanhaDB.HEROIS_MAXIMO, campanha.selados]
	if not campanha.herois.is_empty():
		_equipe.text += "      Salários: %d no dia %d" % [campanha.total_salarios(), campanha.dia + campanha.dias_ate_pagamento()]
	_passar.visible = campanha.expedicao.is_empty()


func trocar(tela: Control) -> void:
	for filho in _palco.get_children():
		_palco.remove_child(filho)
		filho.queue_free()
	_palco.add_child(tela)


## Executa uma ação da campanha: guarda se deu certo, avisa se não deu.
func fazer(erro: String, som := "carta") -> bool:
	if erro != "":
		avisar(erro)
		return false
	Som.tocar(som)
	campanha.salvar()
	atualizar_topo()
	_conferir_falencia.call_deferred()
	return true


# --- Avisos e janelas ---

func avisar(texto: String) -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.queue_free()
	var caixa := PanelContainer.new()
	_aviso = caixa
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_stylebox_override("panel", Estilo.pergaminho(16))
	caixa.add_child(Estilo.rotulo(texto, 17, Estilo.TINTA))
	add_child(caixa)
	caixa.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 22)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var t := caixa.create_tween()
	t.tween_interval(2.6)
	t.tween_property(caixa, "modulate:a", 0.0, 0.5)
	t.tween_callback(caixa.queue_free)


func fechar_janela() -> void:
	if _janela != null:
		_janela.queue_free()
		_janela = null


## Pergunta com botões. opcoes: [[texto, ação], ...]; a primeira é a principal.
func perguntar(titulo: String, texto: String, opcoes: Array, itens := {}) -> void:
	fechar_janela()
	_janela = Estilo.dialogo(self)
	var coluna: VBoxContainer = _janela.get_meta("coluna")
	var cabeca := Estilo.titulo(titulo, 26, Estilo.DESTAQUE)
	cabeca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(cabeca)
	if texto != "":
		var l := Estilo.rotulo(texto, 17)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 460
		coluna.add_child(l)
	if not itens.is_empty():
		coluna.add_child(lista_itens(itens))
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 12)
	coluna.add_child(linha)
	for i in opcoes.size():
		var b := Estilo.botao(opcoes[i][0], func() -> void:
			fechar_janela()
			opcoes[i][1].call())
		b.custom_minimum_size = Vector2(150, 46)
		linha.add_child(Estilo.colorir(b, Estilo.DESTAQUE) if i == 0 else b)


func _abrir_menu() -> void:
	perguntar(campanha.nome, "A campanha é guardada sozinha a cada passo. Para trocar de campanha, volte ao menu principal.", [
		["Continuar", func() -> void: pass],
		["Menu principal", func() -> void: sair.emit()],
		["Recomeçar", func() -> void: perguntar("Recomeçar do zero?", "%s volta ao dia 1, e o progresso não poderá ser recuperado. As outras campanhas não mudam." % campanha.nome, [
			["Manter a atual", func() -> void: pass], ["Apagar e recomeçar", recomecar]])]])


func recomecar() -> void:
	# Fica no mesmo arquivo e com o mesmo nome.
	var nova := Campanha.nova()
	nova.arquivo = campanha.arquivo
	nova.nome = campanha.nome
	campanha = nova
	fechar_janela()
	_passar.disabled = false
	relatorio = {}
	local_aberto = ""
	atualizar()


## A última compra também pode quebrar a guilda, sem trocar de tela.
func _conferir_falencia() -> void:
	if not esperando() and campanha.faliu():
		_mostrar_falencia()


func _mostrar_falencia() -> void:
	fechar_janela()
	_passar.disabled = true
	Som.tocar("derrota")
	_janela = Estilo.dialogo(self)
	_janela.color = Color(0.06, 0.01, 0.01, 0.9)
	var coluna: VBoxContainer = _janela.get_meta("coluna")
	coluna.custom_minimum_size.x = 560
	var saida := campanha.saida_mais_barata()
	var como := "Contratar o aventureiro mais barato"
	if saida.tipo == "heroi":
		como = "Pôr %s de volta ao trabalho" % saida.nome
	elif saida.nome != "":
		como = "Contratar %s" % saida.nome
	var textos := [
		Estilo.titulo("Fim de jogo", 44, Color("ff8a78")),
		Estilo.titulo("A guilda “%s” faliu" % campanha.nome, 22, Estilo.DESTAQUE),
		Estilo.rotulo("Ninguém pode partir em expedição, e não há como pagar para mudar isso. %s custa %d de ouro, e a guilda só consegue juntar %d, mesmo vendendo tudo." % [como,
			saida.custo, campanha.fundos()], 17),
		Estilo.titulo("Durou %d %s      Selou %d %s" % [campanha.dia, "dia" if campanha.dia == 1 else "dias", campanha.selados,
			"calabouço" if campanha.selados == 1 else "calabouços"], 18)]
	for l: Label in textos:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		coluna.add_child(l)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 12)
	coluna.add_child(linha)
	linha.add_child(Estilo.colorir(Estilo.botao("Recomeçar do dia 1", recomecar), Estilo.DESTAQUE))
	linha.add_child(Estilo.botao("Menu principal", func() -> void: sair.emit()))


## Há algo para o jogador ler antes de a viagem continuar.
func esperando() -> bool:
	return not relatorio.is_empty() or not campanha.folha.is_empty()


func _mostrar_folha() -> void:
	var f := campanha.folha
	var lista := func(pares: Array) -> String: return juntar(pares.map(func(p: Array) -> String: return "%s (%d)" % [p[0], p[1]]))
	var textos: PackedStringArray = []
	if not f.pagos.is_empty():
		textos.append("A guilda pagou %d de ouro: %s." % [f.pagos.reduce(func(t: int, p: Array) -> int: return t + p[1], 0), lista.call(f.pagos)])
	if not f.devem.is_empty():
		textos.append("Faltou ouro para %s. Sem receber, ninguém treina nem parte em expedição. Se faltar de novo no próximo pagamento, vão embora." % lista.call(f.devem))
	if not f.sairam.is_empty():
		textos.append(("%s cansou de esperar e deixou a guilda." if f.sairam.size() == 1 else "%s cansaram de esperar e deixaram a guilda.") % juntar(f.sairam))
	if not campanha.herois.is_empty():
		textos.append("Salários reajustados. Próximo pagamento, no dia %d: %d de ouro." % [f.dia + CampanhaDB.DIAS_SALARIO, campanha.total_salarios()])
	perguntar("Dia de pagamento", "\n\n".join(textos), [["Continuar", func() -> void:
		campanha.folha = {}
		atualizar()]])


func _mostrar_relatorio() -> void:
	var r := relatorio
	var textos: PackedStringArray = []
	if r.recompensa > 0:
		textos.append("O calabouço foi selado! A cidade paga %d de ouro." % r.recompensa)
	if not r.caidos.is_empty():
		textos.append(("%s caiu e precisa da enfermaria." if r.caidos.size() == 1 else "%s caíram e precisam da enfermaria.") % juntar(r.caidos))
	if r.venceu:
		textos.append("Vai para a mochila:")
	elif r.perdidos.is_empty():
		textos.append("O grupo foi levado de volta à cidade.")
	else:
		textos.append("O grupo foi levado de volta à cidade e perdeu a mochila:")
	perguntar(("Chefe derrotado!" if r.tipo == "chefe" else "Vitória!") if r.venceu else "Derrota", "\n".join(textos),
		[["Continuar", func() -> void:
			# A viagem de volta só começa depois de lido o resultado.
			relatorio = {}
			atualizar()]], r.itens if r.venceu else r.perdidos)


static func juntar(nomes: Array) -> String:
	if nomes.size() < 2:
		return "".join(nomes)
	return ", ".join(nomes.slice(0, -1)) + " e " + str(nomes.back())


# --- Peças usadas pelas telas ---

static func arte(id: String) -> Texture2D:
	return load("res://arte/campanha/%s.svg" % id)


## Ícone de um item ou equipamento.
static func icone(id: String, lado := 48.0) -> TextureRect:
	return Estilo.imagem(arte(id) if CampanhaDB.ITENS.has(id) else Estilo.arte(id), Vector2(lado, lado), not CampanhaDB.ITENS.has(id))


static func lista_itens(itens: Dictionary, lado := 56.0) -> Control:
	var lista := HFlowContainer.new()
	lista.alignment = FlowContainer.ALIGNMENT_CENTER
	lista.add_theme_constant_override("h_separation", 8)
	for id: String in itens:
		var caixa := PanelContainer.new()
		caixa.add_theme_stylebox_override("panel", Estilo.caixa(Color("2a1b10"), Estilo.BORDA, 1, 4, 5))
		caixa.tooltip_text = "%s\nVale %d de ouro." % [CampanhaDB.nome(id), CampanhaDB.valor(id)]
		caixa.add_child(icone(id, lado))
		var n := Estilo.titulo("×%d" % itens[id], 15, Color.WHITE)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.size_flags_vertical = Control.SIZE_SHRINK_END
		n.add_theme_constant_override("outline_size", 6)
		n.add_theme_color_override("font_outline_color", Color.BLACK)
		caixa.add_child(n)
		lista.add_child(caixa)
	return lista


## Botão com um preço em ouro.
func botao_ouro(texto: String, preco: int, acao: Callable, dica := "") -> Button:
	var b := Estilo.botao("%s  %d" % [texto, preco], acao, dica)
	b.icon = arte("ouro")
	b.add_theme_constant_override("icon_max_width", 20)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.disabled = campanha.ouro < preco
	if b.disabled:
		b.tooltip_text = "Falta ouro."
	return b


## Foto do aventureiro com o equipamento atual. Cada combinação é fotografada uma vez só.
func retrato(h: Dictionary, lado := Vector2(66, 72)) -> Control:
	var chave := "%s/%s/%s/%s" % [h.classe, h.arma, h.armadura, h.escudo]
	if not _retratos.has(chave):
		var estudio := Tabuleiro.estudio_de(Personagem.criar(h), h.classe, Vector2i(136, 152), Vector3(0, 1.12 if h.classe == "mago" else 1.05, 0), 1.0)
		_estudios.add_child(estudio)
		_retratos[chave] = estudio.get_texture()
	var quadro := PanelContainer.new()
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quadro.add_theme_stylebox_override("panel", Estilo.caixa(Color("c8ab78"), Estilo.BORDA, 2, 2, 4))
	quadro.add_child(Estilo.imagem(_retratos[chave], lado))
	if h.caido:
		quadro.modulate = Color(0.55, 0.45, 0.45)
	return quadro


## Retrato, nome, estilo, nível e situação. Os botões de cada tela entram em get_meta("botoes").
func ficha_heroi(h: Dictionary, detalhe := "") -> PanelContainer:
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.caixa(Color("2a1b10"), Estilo.BORDA, 1, 8, 5))
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	painel.add_child(linha)
	linha.add_child(retrato(h))
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 3)
	linha.add_child(coluna)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 8)
	coluna.add_child(topo)
	topo.add_child(Estilo.titulo(h.nome, 18, Estilo.DESTAQUE))
	topo.add_child(Estilo.selo("Nível %d" % h.nivel, Estilo.MOLDURAS[h.classe]))
	coluna.add_child(Estilo.rotulo(h.estilo, 13, Estilo.APAGADO))
	if detalhe != "":
		coluna.add_child(Estilo.rotulo(detalhe, 13, Color("ff9a86") if h.caido else Color("8fd6a0") if campanha.pronto(h) else Estilo.TEXTO))
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 6)
	coluna.add_child(botoes)
	painel.set_meta("botoes", botoes)
	return painel


static func barra_vida(h: Dictionary) -> Control:
	var barra := ProgressBar.new()
	barra.max_value = Balanceamento.VIDA
	barra.value = h.vida
	barra.show_percentage = false
	barra.custom_minimum_size.y = 18
	barra.add_theme_stylebox_override("background", Estilo.caixa(Color("120b07"), Estilo.BORDA, 1, 0, 2))
	barra.add_theme_stylebox_override("fill", Estilo.caixa(Estilo.cor_vida(float(h.vida) / Balanceamento.VIDA).darkened(0.15), Color(1, 1, 1, 0.25), 1, 0, 2))
	var n := Estilo.rotulo("%d / %d" % [h.vida, Balanceamento.VIDA], 13)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	barra.add_child(n)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return barra


## Figura clicável de um mapa, com o nome embaixo. "base" é o ponto do chão.
static func marco(id: String, base: Vector2, ancora: Vector2, nome: String, acao: Callable, dica := "") -> Control:
	var textura := arte(id)
	var no := Control.new()
	no.position = base - ancora
	no.size = textura.get_size()
	var b := TextureButton.new()
	b.texture_normal = textura
	b.tooltip_text = dica
	b.pivot_offset = ancora
	b.pressed.connect(func() -> void:
		Som.tocar("botao")
		acao.call())
	no.add_child(b)
	var placa := PanelContainer.new()
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := Estilo.madeira(4)
	fundo.content_margin_left = 12
	fundo.content_margin_right = 12
	placa.add_theme_stylebox_override("panel", fundo)
	placa.add_child(Estilo.titulo(nome, 15, Color("fff0cc")))
	no.add_child(placa)
	# Centralizada sob a figura, sem passar da borda do mapa.
	placa.ready.connect(func() -> void:
		placa.reset_size()
		placa.position = Vector2(clampf(base.x - placa.size.x / 2, 28, PALCO.x - 28 - placa.size.x) - no.position.x, ancora.y + 8))
	b.mouse_entered.connect(func() -> void:
		b.self_modulate = Color(1.18, 1.14, 1.04)
		b.create_tween().tween_property(b, "scale", Vector2.ONE * 1.07, 0.1))
	b.mouse_exited.connect(func() -> void:
		b.self_modulate = Color.WHITE
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	no.set_meta("botao", b)
	return no
