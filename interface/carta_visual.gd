class_name CartaVisual
extends Button
## Uma carta. Desenhada no tamanho grande; a mão a mostra reduzida.

const TAMANHO := Vector2(220, 316)

var motivo := ""
var texto_carta: Label


## dados: {id, titulo, custo, x?, subtipo, texto, cor, moldura}
## motivo: por que a carta não pode ser usada agora ("" se puder).
static func criar(dados: Dictionary, motivo_recusa := "", selecionada := false) -> CartaVisual:
	var c := CartaVisual.new()
	var cor: Color = dados.cor
	var moldura: Color = dados.moldura
	c.motivo = motivo_recusa
	c.custom_minimum_size = TAMANHO
	c.size = TAMANHO
	c.pivot_offset = Vector2(TAMANHO.x / 2, TAMANHO.y)
	c.focus_mode = Control.FOCUS_NONE
	var fundo := moldura.darkened(0.62)
	var brilho := Color(Estilo.DESTAQUE, 0.75) if selecionada else Color(0, 0, 0, 0.55)
	var borda := Estilo.DESTAQUE if selecionada else moldura
	c.add_theme_stylebox_override("normal", Estilo.com_sombra(Estilo.caixa(fundo, borda, 3, 0, 7), 12 if selecionada else 7, brilho))
	for estado: String in ["hover", "pressed"]:
		c.add_theme_stylebox_override(estado, Estilo.com_sombra(Estilo.caixa(fundo.lightened(0.04), Estilo.DESTAQUE, 3, 0, 7), 12, Color(Estilo.DESTAQUE, 0.45)))
	if motivo_recusa != "":
		c.modulate = Color(0.6, 0.57, 0.54)

	var folha := Panel.new()
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.add_theme_stylebox_override("panel", Estilo.pergaminho())
	c.add_child(folha)
	folha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	var coluna := VBoxContainer.new()
	coluna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 13)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 4)
	c.add_child(coluna)
	var nome := Estilo.titulo(dados.titulo, 18 if str(dados.titulo).length() < 18 else 15, Estilo.TINTA_TITULO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nome.custom_minimum_size.y = 24
	nome.clip_text = true
	coluna.add_child(nome)

	var quadro := PanelContainer.new()
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.add_theme_stylebox_override("panel", Estilo.caixa(Color.BLACK, Color("8a5a2a"), 2, 2, 1))
	var arte := Estilo.imagem(Estilo.arte(dados.id), Vector2(0, 108))
	quadro.add_child(arte)
	coluna.add_child(quadro)
	var gemas := HBoxContainer.new()
	gemas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gemas.add_theme_constant_override("separation", 1)
	gemas.size_flags_horizontal = Control.SIZE_SHRINK_END
	gemas.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for tipo: String in dados.custo:
		gemas.add_child(Gema.criar(tipo, str(dados.custo[tipo])))
	if dados.get("x", "") in ["F", "D", "I"]:
		gemas.add_child(Gema.criar(dados.x, "+X"))
	for tipo: String in dados.get("gera", {}):
		gemas.add_child(Gema.criar(tipo, "+%d" % dados.gera[tipo]))
	quadro.add_child(gemas)

	var faixa := PanelContainer.new()
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo_faixa := Estilo.caixa(cor.darkened(0.35), Color("8a5a2a"), 1, 1, 1)
	faixa.add_theme_stylebox_override("panel", estilo_faixa)
	var tipo_carta := Estilo.rotulo(dados.tipo, 13, Color("fbeecb"))
	tipo_carta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	faixa.add_child(tipo_carta)
	coluna.add_child(faixa)

	var corpo := Estilo.rotulo(dados.texto, 14 if str(dados.texto).length() < 125 else 13, Estilo.TINTA)
	corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("line_spacing", -1)
	corpo.clip_text = true
	coluna.add_child(corpo)
	c.texto_carta = corpo
	return c


static func da_mente(id: String, custo_atual: Dictionary, motivo_recusa := "", selecionada := false) -> CartaVisual:
	var carta := Cartas.obter(id)
	var dados := {"id": id, "titulo": carta.nome, "custo": custo_atual, "x": carta.get("x", ""), "texto": carta.texto,
		"tipo": Estilo.NOMES[carta.subtipo], "moldura": Estilo.MOLDURAS.get(carta.get("classe", carta.tipo), Color("6b7280"))}
	if carta.tipo == "vigor":
		var principal: String = carta.gera.keys()[0]
		dados.cor = Estilo.VIGOR[principal]
		dados.moldura = dados.cor
		if carta.has("grau"):
			dados.gera = carta.gera
			dados.tipo = "Vigor melhorado · %s" % str(carta.classe).capitalize()
		else:
			dados.titulo = "%s +%d" % [carta.nome, carta.gera[principal]]
	else:
		dados.cor = Estilo.SUBTIPOS[carta.subtipo]
		if carta.has("nivel"):
			dados.tipo += " · %s nv. %d" % [str(carta.classe).capitalize(), carta.nivel]
	return criar(dados, motivo_recusa, selecionada)


static func do_corpo(id: String, titulo: String, custo: Dictionary, texto: String, motivo_recusa := "", selecionada := false) -> CartaVisual:
	var defesa: String = CorposDB.ARMADURAS.get(id, CorposDB.ESCUDOS.get(id, {})).get("defesa", "")
	return criar({"id": id, "titulo": titulo, "custo": custo, "texto": texto,
		"tipo": {"fisica": "Defesa física", "arcana": "Defesa arcana"}.get(defesa, Estilo.NOMES.equipamento),
		"cor": Estilo.SUBTIPOS.tatica if defesa == "arcana" else Estilo.SUBTIPOS.equipamento, "moldura": Estilo.MOLDURAS.soldado}, motivo_recusa, selecionada)
