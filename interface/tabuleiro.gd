class_name Tabuleiro
extends Control
## Campo de batalha 3D: mostra o mapa e os bonecos, anima o que o motor informa e avisa os cliques.
## Não decide regras.

signal casa_clicada(casa: Vector2i)
signal casa_apontada(casa: Vector2i)
## Clique com o botão direito, sem arrastar.
signal cancelada

const FORA := Vector2i(-1, -1)
## Faixa da tela ocupada pela placa do turno.
const TOPO_LIVRE := 42.0
const BRILHO_CASA := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec4 cor : source_color;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float b = max(d.x, d.y);
	ALBEDO = cor.rgb;
	ALPHA = cor.a * (0.3 + 0.7 * smoothstep(0.78, 0.9, b)) * (0.85 + 0.15 * sin(TIME * 4.0)) * step(b, 0.96);
}"

## Multiplica a velocidade das animações.
static var velocidade := 1.0
## Se a câmera chega perto nos golpes.
static var aproximar := true

var mapa: Mapa
var destaques: Array[Vector2i] = []
var area: Array[Vector2i] = []
var cor_destaque := Color("3f7dff")
var ativo: Personagem
var apontada := FORA
## Ao escolher alvo, apontar para o corpo do boneco vale como apontar para a casa dela.
var prefere_pecas := false

var _mundo := Node3D.new()
var _camera := Camera3D.new()
var _efeitos := Efeitos.new()
var _pecas: Array[Boneco] = []
var _marcas := {}
var _cores := {}
var _cursor: MeshInstance3D
var _anel: MeshInstance3D
var _area_pendente := {}
## Última carta jogada, para escolher o gesto do golpe.
var _carta := ""
var _vitrine := false
var _tempo := 0.0

var _giro := 0.0
## Quanto o mouse andou com o botão direito apertado.
var _arrastou := 0.0
var _inclinacao := 0.78
var _distancia := 19.4
var _tremor := 0.0
## Aproximação da câmera durante um golpe: lugar, fração da distância normal e quanto já chegou (0 a 1).
var _foco := Vector3.ZERO
var _lente := 1.0
var _focado := 0.0
var _focando := false

## Personagem sob o cursor, no campo ou no painel.
var realcado: Personagem
## Dano previsto da jogada que está sendo mirada: Personagem -> dano.
var previsoes := {}
static var _icones := {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_mundo)
	_mundo.add_child(_camera)
	_mundo.add_child(_efeitos)
	mouse_exited.connect(func() -> void: _apontar(FORA))


## classes: "soldado" ou "mago" de cada personagem.
func preparar(novo_mapa: Mapa, personagens: Array[Personagem], classes: Array) -> void:
	mapa = novo_mapa
	_criar_ambiente()
	_criar_casas()
	for i in personagens.size():
		_criar_boneco(personagens[i], classes[i])
		_retratar(_pecas[i])
	_mover_camera()


## Cenário do menu: dois combatentes frente a frente, com a câmera baixa e girando devagar.
func preparar_vitrine() -> void:
	_vitrine = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var livre := Mapa.carregar("arena")
	livre.obstaculos.clear()
	preparar(livre, [], [])


## Os dois lados ficam espelhados, cada um com até quatro bonecos.
func mostrar_na_vitrine(azuis: Array, vermelhos: Array) -> void:
	for peca in _pecas:
		peca.queue_free()
	_pecas.clear()
	for time in 2:
		var configs := [azuis, vermelhos][time] as Array
		var fila: Array = [[Vector3(1, 0, 5)], [Vector3(1.1, 0, 5.4), Vector3(0.5, 0, 4.2)],
			[Vector3(0.6, 0, 6.0), Vector3(1.0, 0, 4.9), Vector3(0.4, 0, 3.6)],
			[Vector3(0.6, 0, 6.1), Vector3(1.1, 0, 5.1), Vector3(0.5, 0, 4.2), Vector3(0.6, 0, 2.9)]][configs.size() - 1] if not configs.is_empty() else []
		for i in configs.size():
			var p := Personagem.criar(configs[i])
			p.time = time
			_criar_boneco(p, configs[i].get("classe", "soldado"))
			_pecas.back().position = ponto(Vector2i.ZERO) + Vector3(5 + fila[i].x * (-1 if time == 0 else 1), 0, fila[i].z)


# --- Construção ---

func _criar_ambiente() -> void:
	var visual := Cenario.visual(mapa.estilo)
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = visual.ceu[0]
	ceu.sky_horizon_color = visual.ceu[1]
	ceu.ground_horizon_color = visual.ceu[1].darkened(0.2)
	ceu.ground_bottom_color = Color("3a3026")
	ceu.sky_curve = 0.12
	ceu.sun_angle_max = 25
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = Sky.new()
	ambiente.sky.sky_material = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = visual.ambiente
	ambiente.ambient_light_energy = 0.36
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.45
	ambiente.glow_hdr_threshold = 1.05
	ambiente.fog_enabled = true
	ambiente.fog_light_color = visual.nevoa
	ambiente.fog_density = visual.densidade
	ambiente.fog_sky_affect = 0.0
	ambiente.adjustment_enabled = true
	ambiente.adjustment_contrast = 1.1
	ambiente.adjustment_saturation = 0.95
	_camera.environment = ambiente
	_camera.fov = 35
	_camera.current = true
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.75, 0)
	sol.light_color = visual.sol
	sol.light_energy = visual.forca
	sol.shadow_enabled = true
	sol.shadow_blur = 1.3
	sol.directional_shadow_max_distance = 42
	_mundo.add_child(sol)
	var poeira := Cenario.particulas(Color(1, 0.9, 0.7, 0.0), Color(1, 0.88, 0.65, 0.4), 60, 12.0, 0.1, 0.06, 1.0)
	poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	poeira.emission_box_extents = Vector3(9, 1.8, 7)
	poeira.position.y = 2
	poeira.gravity = Vector3(0.03, 0.01, 0)
	_mundo.add_child(poeira)


func _criar_casas() -> void:
	_mundo.add_child(Cenario.criar(mapa, ponto))
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	for y in mapa.tamanho.y:
		for x in mapa.tamanho.x:
			var casa := Vector2i(x, y)
			var marca := Modelos.malha(_mundo, plano, null, ponto(casa) + Vector3.UP * 0.018)
			marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			marca.visible = false
			_marcas[casa] = marca
	_cursor = Modelos.malha(_mundo, plano, _cor_casa(Color(1, 1, 1, 0.55)))
	_cursor.visible = false
	_cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anel = Modelos.malha(_mundo, Modelos.toro(0.42, 0.47), Modelos.brilho(Estilo.DESTAQUE, 1.3))
	_anel.visible = false
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _criar_boneco(p: Personagem, classe: String) -> void:
	var boneco := Boneco.criar(p, classe)
	boneco.position = chao(p.pos)
	boneco.rotation.y = 0.0 if p.time == 0 else PI
	_mundo.add_child(boneco)
	_pecas.append(boneco)
	if not _vitrine:
		var base := Modelos.malha(boneco, Modelos.toro(0.34, 0.39), Modelos.brilho(Estilo.TIMES[p.time], 0.6), Vector3.UP * 0.02, Vector3.ZERO, Vector3(1, 0.4, 1))
		base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Um monstro invocado entra em cena, na casa em que o motor o pôs.
func _chegar(p: Personagem) -> void:
	_criar_boneco(p, "soldado")
	var peca: Boneco = _pecas.back()
	_retratar(peca)
	peca.encolher()
	Som.tocar("rugido", 0.12)
	_efeitos.coluna(peca.position, Color("ffb27a"))
	_efeitos.faiscas(peca.position + Vector3.UP * 0.2, Color("a08560"), 30, 2.2, false, 0.6)
	await peca.escalar(1.0)


## Fotografa um boneco igual, em um mundo à parte, para o painel do personagem.
func _retratar(boneco: Boneco) -> void:
	var foto: Array = Monstro.FOTO.get(boneco.p.monstro, [Vector3(0, 1.12 if boneco.classe == "mago" else 1.05, 0), 1.0])
	var estudio := estudio_de(boneco.p, boneco.classe, Vector2i(160, 192), foto[0], foto[1])
	add_child(estudio)
	boneco.retrato = estudio.get_texture()


## Estúdio com um boneco só, iluminado, que tira uma única foto ao entrar na cena.
static func estudio_de(p: Personagem, classe: String, tamanho: Vector2i, alvo: Vector3, distancia: float) -> SubViewport:
	var estudio := SubViewport.new()
	estudio.size = tamanho
	estudio.own_world_3d = true
	estudio.transparent_bg = true
	estudio.msaa_3d = Viewport.MSAA_4X
	estudio.render_target_update_mode = SubViewport.UPDATE_ONCE
	var modelo := Boneco.criar(p, classe)
	estudio.add_child(modelo)
	modelo.set_process(false)
	var lado := 1.0 if p.time == 0 else -1.0
	var camera := Camera3D.new()
	estudio.add_child(camera)
	camera.fov = 22
	camera.look_at_from_position(alvo + Vector3(2.3, 0.3, 1.25 * lado) * distancia, alvo)
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("c4bcd0")
	ambiente.ambient_light_energy = 0.7
	camera.environment = ambiente
	var luz := DirectionalLight3D.new()
	luz.light_color = Color("ffe6c4")
	luz.light_energy = 1.2
	estudio.add_child(luz)
	luz.look_at_from_position(Vector3(2, 2.5, 2.2 * lado), Vector3.ZERO)
	return estudio


func _cor_casa(cor: Color) -> ShaderMaterial:
	if not _cores.has(cor):
		var shader := Shader.new()
		shader.code = BRILHO_CASA
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("cor", cor)
		_cores[cor] = m
	return _cores[cor]


# --- Posições e câmera ---

func ponto(casa: Vector2i) -> Vector3:
	return Vector3(casa.x - (mapa.tamanho.x - 1) / 2.0, 0, casa.y - (mapa.tamanho.y - 1) / 2.0)


## Onde os pés ficam: quem está na água ou no pântano afunda um pouco.
func chao(casa: Vector2i) -> Vector3:
	return ponto(casa) + Vector3.UP * (0.07 if mapa.pontes.has(casa) else {"agua": -0.2, "pantano": -0.08}.get(mapa.terreno(casa), 0.0) as float)


## Quem está na casa e o que o afeta, ou o nome e o efeito do terreno.
func _get_tooltip(lugar: Vector2) -> String:
	# Ao mirar, a dica cobriria o alvo.
	var casa := FORA if mapa == null or _vitrine or prefere_pecas or not previsoes.is_empty() else casa_em(lugar)
	for peca in _pecas:
		if casa != FORA and not peca.caida and peca.p.pos == casa:
			var linhas: Array = ["%s: %d de %d de vida" % [peca.p.nome, peca.p.vida, peca.p.vida_max]]
			return "\n".join(linhas + peca.estados.map(func(e: Dictionary) -> String: return e.texto))
	var tipo := "" if casa == FORA else mapa.terreno(casa)
	return "" if tipo == "" else "%s: %s" % [MapasDB.TERRENOS[tipo].nome, MapasDB.TERRENOS[tipo].texto]


func peca_de(p: Personagem) -> Boneco:
	for peca in _pecas:
		if peca.p == p:
			return peca
	return null


func na_tela(posicao: Vector3) -> Vector2:
	return _camera.unproject_position(posicao)


func centro_da_casa(casa: Vector2i) -> Vector2:
	return na_tela(ponto(casa))


func casa_em(lugar: Vector2) -> Vector2i:
	if prefere_pecas:
		for peca in _pecas:
			var pe := na_tela(peca.global_position)
			var topo := na_tela(peca.topo())
			var largura := (pe.y - topo.y) * 0.3
			if not peca.caida and Rect2(pe.x - largura, topo.y, largura * 2, pe.y - topo.y + 8).has_point(lugar):
				return peca.p.pos
	var origem := _camera.project_ray_origin(lugar)
	var direcao := _camera.project_ray_normal(lugar)
	if direcao.y > -0.01:
		return FORA
	var chao := origem - direcao * (origem.y / direcao.y)
	var casa := Vector2i((Vector2(chao.x, chao.z) + Vector2(mapa.tamanho) / 2).floor())
	return casa if mapa.dentro(casa) else FORA


## Aproxima a câmera de um ou mais pontos até soltar_foco.
func focar(pontos: Array) -> void:
	if _vitrine or not aproximar:
		return
	var meio := Vector3.ZERO
	for ponto_: Vector3 in pontos:
		meio += Vector3(ponto_.x, 0, ponto_.z) / pontos.size()
	var espalhado := 0.0
	for ponto_: Vector3 in pontos:
		espalhado = maxf(espalhado, ponto_.distance_to(meio))
	_foco = meio
	_lente = clampf(0.48 + 0.08 * espalhado, 0.5, 0.95)
	_focando = true


func soltar_foco() -> void:
	_focando = false


## Segura o tempo por um instante. Conta em tempo real e sempre volta ao normal.
func _prender(tempo: float, ritmo := 0.04) -> void:
	Engine.time_scale = ritmo
	get_tree().create_timer(tempo / velocidade, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


func _mover_camera() -> void:
	var altura := 0.0
	if _vitrine:
		_giro = 0.35 * sin(_tempo * 0.12)
		_inclinacao = 0.24
		_distancia = 6.2
		altura = 0.55
	var frente := Vector3(sin(_giro) * cos(_inclinacao), sin(_inclinacao), cos(_giro) * cos(_inclinacao))
	var alvo := Vector3(0.5, altura, 0.5) if _vitrine else Vector3.ZERO
	var perto := smoothstep(0.0, 1.0, _focado)
	var distancia := _distancia * lerpf(1.0, _lente, perto)
	alvo = alvo.lerp(_foco, perto * 0.85)
	_camera.position = alvo + frente * distancia
	_camera.look_at(alvo)
	# Sobe o tabuleiro na tela, para a mão de cartas caber embaixo.
	_camera.v_offset = -distancia * (0.0 if _vitrine else 0.082)
	_camera.h_offset = 0.0
	if _tremor > 0.001:
		_camera.h_offset += randf_range(-1, 1) * _tremor
		_camera.v_offset += randf_range(-1, 1) * _tremor


func _process(delta: float) -> void:
	if mapa == null:
		return
	_tempo += delta
	_tremor = lerpf(_tremor, 0.0, minf(1.0, delta * 9 * velocidade))
	_focado = move_toward(_focado, 1.0 if _focando else 0.0, delta * (4.5 if _focando else 3.2) * velocidade)
	_mover_camera()
	for p in _pecas:
		p.rastro = maxf(p.vida, p.rastro - (0.0 if _focando else delta * velocidade * maxf(6.0, (p.rastro - p.vida) * 5.0)))
	var peca := peca_de(ativo) if ativo != null else null
	_anel.visible = peca != null and not peca.caida
	if _anel.visible:
		_anel.position = peca.position + Vector3.UP * 0.03
		_anel.scale = Vector3.ONE * (1.0 + 0.04 * sin(_tempo * 4))
	queue_redraw()


# --- Entrada ---

func _apontar(casa: Vector2i) -> void:
	if casa == apontada or mapa == null:
		return
	apontada = casa
	_cursor.visible = casa != FORA and not mapa.obstaculos.has(casa)
	if casa != FORA:
		_cursor.position = ponto(casa) + Vector3.UP * 0.016
	casa_apontada.emit(casa)


## Usado também enquanto uma carta é arrastada sobre o tabuleiro.
func apontar_em(lugar: Vector2) -> void:
	_apontar(casa_em(lugar))


func _gui_input(e: InputEvent) -> void:
	if mapa == null:
		return
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_arrastou += e.relative.length()
			_giro = clampf(_giro - e.relative.x * 0.005, -0.9, 0.9)
			_inclinacao = clampf(_inclinacao + e.relative.y * 0.004, 0.6, 1.35)
		_apontar(casa_em(e.position))
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		if e.pressed:
			_arrastou = 0.0
		elif _arrastou < 6.0:
			cancelada.emit()
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				var casa := casa_em(e.position)
				if casa != FORA:
					casa_clicada.emit(casa)
			MOUSE_BUTTON_WHEEL_UP: _distancia = maxf(11.0, _distancia - 0.8)
			MOUSE_BUTTON_WHEEL_DOWN: _distancia = minf(24.0, _distancia + 0.8)


# --- Estado mostrado ---

func atualizar_marcas() -> void:
	for casa: Vector2i in _marcas:
		var marca: MeshInstance3D = _marcas[casa]
		marca.visible = casa in destaques or casa in area
		if marca.visible:
			marca.material_override = _cor_casa(Color(Estilo.DESTAQUE, 0.95) if casa in area else Color(cor_destaque, 0.95))


## Corrige qualquer diferença entre a animação e o estado do motor.
func sincronizar(turno: int) -> void:
	soltar_foco()
	for peca in _pecas:
		if peca.caida:
			continue
		peca.position = chao(peca.p.pos)
		peca.vida = peca.p.vida
		peca.estados = estados_de(peca.p, turno)
		peca.mostrar_condicoes(peca.p.condicoes.keys().filter(func(c: String) -> bool: return peca.p.com_condicao(c, turno)))


func _draw() -> void:
	if _vitrine or mapa == null:
		return
	# De baixo para cima na tela: quem está atrás sobe a barra se ela for cobrir outra.
	var lugares: Array = []
	for peca in _pecas:
		if not peca.caida:
			lugares.append([na_tela(peca.topo()) - Vector2(0, 18), peca])
	lugares.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y > b[0].y)
	var ocupados: Array[Rect2] = []
	for par: Array in lugares:
		var peca: Boneco = par[1]
		var alto := 16.0 + (21.0 if not peca.estados.is_empty() else 0.0) + (17.0 if peca.p == realcado else 0.0)
		var caixa := Rect2(par[0] - Vector2(36, alto - 8), Vector2(72, alto + 3))
		var novo := _lugar_livre(caixa, ocupados)
		ocupados.append(Rect2(caixa.position + novo, caixa.size))
		peca.desvio = peca.desvio.lerp(novo, 0.25)
		if peca.desvio.length() > 12:
			draw_line(par[0], par[0] + peca.desvio, Color(Estilo.TIMES[peca.p.time], 0.8), 1.5)
	for par: Array in lugares:
		_desenhar_barra(par[1], par[0] + par[1].desvio)
	# Por último, para nenhuma barra cobrir a previsão.
	for par: Array in lugares:
		var dano: int = previsoes.get(par[1].p, 0)
		if dano > 0:
			var cai: bool = dano >= par[1].p.vida
			var conteudo := "−%d%s" % [dano, " derruba!" if cai else ""]
			var largo := Estilo.fonte_numero().get_string_size(conteudo, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			_escrever(Estilo.fonte_numero(), par[0] + par[1].desvio + Vector2(40 + largo / 2, 8), conteudo, 22, Color("ffd24a") if cai else Color("ff8a72"))


## Sobe a caixa até não cobrir nenhuma outra. Sem espaço em cima, tenta o mesmo mais para os lados.
func _lugar_livre(caixa: Rect2, ocupados: Array[Rect2]) -> Vector2:
	for lado: float in [0.0, 76.0, -76.0, 152.0, -152.0]:
		var teste := Rect2(caixa.position + Vector2(lado, maxf(0.0, TOPO_LIVRE - caixa.position.y)), caixa.size)
		var livre := false
		while not livre:
			livre = true
			for outra in ocupados:
				if teste.intersects(outra):
					teste.position.y = outra.position.y - teste.size.y - 0.5
					livre = false
		if teste.position.y >= TOPO_LIVRE:
			return teste.position - caixa.position
	return Vector2.ZERO


func _desenhar_barra(peca: Boneco, centro: Vector2) -> void:
	var fonte := Estilo.fonte_numero()
	var barra := Rect2(centro - Vector2(32, 6), Vector2(64, 12))
	var maximo := float(peca.p.vida_max)
	var cheia := func(valor: float) -> Rect2: return Rect2(barra.position, Vector2(barra.size.x * clampf(valor / maximo, 0.0, 1.0), barra.size.y))
	draw_rect(barra.grow(2), Color(0.05, 0.03, 0.02, 0.85))
	draw_rect(cheia.call(peca.rastro), Color("ffe9c4"))
	draw_rect(cheia.call(peca.vida), Estilo.cor_vida(peca.vida / maximo).darkened(0.12))
	var dano: int = previsoes.get(peca.p, 0)
	if dano > 0:
		var resta := maxf(0.0, peca.vida - dano)
		var perda: Rect2 = cheia.call(peca.vida)
		perda.position.x += barra.size.x * resta / maximo
		perda.size.x -= barra.size.x * resta / maximo
		draw_rect(perda, Color(1, 0.25, 0.15, 0.65 + 0.35 * sin(_tempo * 7)))
	var realce := peca.p == realcado
	draw_rect(barra.grow(2), Estilo.DESTAQUE if realce else Estilo.TIMES[peca.p.time], false, 2.5 if realce else 1.5)
	_escrever(fonte, centro + Vector2(0, 4.5), str(roundi(peca.vida)), 13, Color.WHITE)
	var topo := centro.y - 11.0
	if not peca.estados.is_empty():
		var largura := 21.0 * peca.estados.size()
		for i in peca.estados.size():
			var e: Dictionary = peca.estados[i]
			var lugar := Rect2(centro.x - largura / 2 + 21 * i, topo - 18, 20, 20)
			draw_texture_rect(_icone(e.id), lugar, false)
			if e.valor != 0:
				_escrever(fonte, lugar.position + Vector2(15, 21), str(e.valor), 12, Color.WHITE)
		topo -= 21
	if realce:
		_escrever(Estilo.fonte_titulo(), Vector2(centro.x, topo - 2), peca.p.nome, 15, Estilo.DESTAQUE)


## Texto centralizado com contorno.
func _escrever(fonte: Font, base: Vector2, conteudo: String, tamanho: int, cor: Color) -> void:
	var lugar := base - Vector2(fonte.get_string_size(conteudo, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x / 2, 0)
	draw_string_outline(fonte, lugar, conteudo, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 5, Color(0, 0, 0, 0.9))
	draw_string(fonte, lugar, conteudo, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


static func _icone(id: String) -> Texture2D:
	if not _icones.has(id):
		_icones[id] = load("res://arte/estados/%s.svg" % id)
	return _icones[id]


## O que afeta o personagem neste turno, na ordem dos ícones.
static func estados_de(p: Personagem, turno: int) -> Array:
	var lista: Array = []
	for par: Array in [["atordoado", "Atordoado: não faz mais nada neste turno."], ["enraizado", "Enraizado: não pode se mover."],
			["lento", "Lento: −2 de movimento."], ["envenenado", "Envenenado: perde vida no final do turno."]]:
		if p.com_condicao(par[0], turno):
			lista.append({"id": par[0], "valor": 0, "texto": par[1]})
	var ataque := p.soma("dano_causado", turno) + p.soma("rosnado", turno) + p.vinganca + (2 if p.furioso else 0)
	var protecao := p.soma("reducao", turno) + p.soma("reducao_fisica", turno) + p.soma("aparar", turno)
	for par: Array in [["ataque", ataque, "Causa %+d de dano."], ["exposto", p.soma("exposto", turno), "Exposto: recebe %+d de dano dos ataques."],
			["protegido", protecao, "Protegido: reduz %d de dano de certos ataques."], ["movimento", p.soma("movimento", turno), "%+d de movimento."]]:
		if par[1] != 0:
			lista.append({"id": par[0], "valor": par[1], "texto": par[2] % par[1]})
	if p.soma("forca_interior", turno) > 0:
		lista.append({"id": "ataque", "valor": p.soma("forca_interior", turno), "texto": "Força Interior: %+d de dano no próximo golpe com arma." % p.soma("forca_interior", turno)})
	if p.soma("emboscada", turno) > 0:
		lista.append({"id": "emboscada", "valor": 0, "texto": "De emboscada: ataca quem entrar no alcance."})
	if p.soma("sem_forca", turno) > 0:
		lista.append({"id": "bloqueado", "valor": 0, "texto": "Não pode pagar custos de Força."})
	if p.soma("nao_ataca", turno) > 0:
		lista.append({"id": "bloqueado", "valor": 0, "texto": "Não pode atacar neste turno."})
	return lista


func texto(posicao: Vector3, conteudo: String, cor: Color, tamanho := 24, lado := 0.0) -> void:
	var l := Estilo.rotulo(conteudo, tamanho, cor)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_font_override("font", Estilo.fonte_titulo())
	add_child(l)
	l.reset_size()
	l.pivot_offset = l.size / 2
	l.position = na_tela(posicao) - l.size / 2 - Vector2(-lado, 30 + tamanho * 0.5)
	l.scale = Vector2.ONE * 0.4
	var t := l.create_tween().set_speed_scale(velocidade)
	t.tween_property(l, "scale", Vector2.ONE * 1.15, 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "scale", Vector2.ONE, 0.1)
	t.tween_property(l, "position:y", l.position.y - 34, 0.75).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.4)
	t.tween_callback(l.queue_free)


# --- Animações ---

func _pausa(tempo: float) -> void:
	var t := create_tween().set_speed_scale(velocidade)
	t.tween_interval(tempo)
	await t.finished


func _avisar_trilha(peca: Boneco) -> void:
	texto(peca.topo(), "Trilha: +1 de movimento", Color("f0d48a"), 20)


## Anima um evento do motor e termina quando o próximo já pode começar.
func tocar(e: Dictionary) -> void:
	var peca := peca_de(e.p)
	var pos := peca.position
	if e.t in ["mover", "carta", "vigor", "teleporte", "invocar"]:
		soltar_foco()
	match e.t:
		"mover":
			for i in e.caminho.size():
				Som.tocar("passo_%d" % randi_range(1, 3), 0.1)
				await peca.andar(chao(e.caminho[i]), i == e.caminho.size() - 1)
				var tipo := mapa.terreno(e.caminho[i])
				var molhado := tipo in ["agua", "pantano"]
				_efeitos.faiscas(ponto(e.caminho[i]) + Vector3.UP * 0.05, {"agua": Color("bfe4f0"), "pantano": Color("5d6a35")}.get(tipo, Color("a08560")), 16 if molhado else 6, 2.0 if molhado else 1.2, false, 0.35)
				if tipo == "agua":
					_efeitos.onda(ponto(e.caminho[i]) + Vector3.UP * 0.02, Color("cfeaf2"), 0.5, 0.45)
				if e.caminho[i] == e.get("trilha", FORA):
					_avisar_trilha(peca)
		"terreno":
			if e.terreno == "trilha":
				_avisar_trilha(peca)
			else:
				_efeitos.faiscas(pos + Vector3.UP * 0.2, Color("5d6a35"), 18, 1.6, false, 0.5)
				texto(peca.topo(), "Pântano: −1 de movimento", Color("a9c26a"), 20)
		"carta":
			var carta := Cartas.obter(e.id)
			_carta = e.id
			var ataca: bool = carta.get("efeitos", []).any(func(f: Dictionary) -> bool: return f.tipo in ["ataque", "investida", "devolver"])
			if not ataca:
				Som.tocar({"melhoria": "melhoria", "defesa": "escudo", "movimento": "esquiva", "esquiva": "esquiva"}.get(carta.subtipo, "conjurar"))
				peca.gesto(carta.subtipo == "melhoria" or peca.classe == "mago" or e.id in ["uivo", "rugido", "tambor_de_guerra", "marcar_presa", "uivo_ancestral", "rosnar"])
				if e.id in ["uivo", "rugido", "tambor_de_guerra", "marcar_presa", "uivo_ancestral", "rosnar"]:
					Som.tocar("rugido", 0.05)
				_efeitos.aura(pos, carta.subtipo)
				await _pausa(0.3)
		"mira":
			peca.olhar(peca_de(e.alvo).position)
			_efeitos.onda(peca_de(e.alvo).position, Color("ff5a4a"), 0.75, 0.4)
			await _pausa(0.2)
		"area":
			peca.olhar(ponto(e.casa))
			_area_pendente = e
			Som.tocar("conjurar")
			for casa: Vector2i in e.casas:
				_efeitos.onda(ponto(casa), Cartas.obter(e.id).get("cor_efeito", Color("b48cff")), 0.5, 0.45)
			await peca.mirar(true)
			if e.vazia:
				_soltar_area()
				await _pausa(0.3)
		"golpe":
			await _golpe(e, peca, peca_de(e.alvo))
		"dano":
			Som.tocar("acerto_forte" if e.valor >= 8 else "acerto")
			peca.mudar_vida(e.vida)
			peca.tremer(0.05 + 0.012 * e.valor)
			peca.piscar()
			_prender(clampf(0.03 + 0.008 * e.valor, 0.04, 0.12))
			_tremor = minf(0.35, 0.02 * e.valor) * (0.6 if _focando else 1.0)
			_efeitos.clarao(peca.meio(), Color("ff6a4a"), 1.2 + 0.08 * e.valor)
			_efeitos.faiscas(peca.meio(), Color("ff8a4a"), 12 + 3 * e.valor, 3.0 + 0.15 * e.valor)
			texto(peca.topo(), "−%d" % e.valor, Color("ff6a50"), clampi(38 + 2 * e.valor, 40, 68), 62)
			await _pausa(0.4)
		"cura":
			Som.tocar("cura", 0.02)
			peca.mudar_vida(e.vida)
			_efeitos.faiscas(pos, Color("6fe08c"), 26, 1.8, true, 0.8)
			texto(peca.topo(), "+%d" % e.valor, Color("7dec9a"))
			await _pausa(0.35)
		"vigor":
			var cor: Color = Estilo.VIGOR[e.tipo].lightened(0.2)
			Som.tocar("vigor_" + e.tipo, 0.02)
			_efeitos.onda(pos, cor, 0.7, 0.35)
			_efeitos.faiscas(pos, cor, 14, 1.8, true)
			texto(peca.topo(), "+%d %s" % [e.valor, Estilo.NOMES_VIGOR[e.tipo]], cor, 18)
			await _pausa(0.18)
		"drenado":
			Som.tocar("lentidao")
			var cor_vigor: Color = Estilo.VIGOR[e.tipo].lightened(0.2)
			_efeitos.onda(pos, cor_vigor, 1.0)
			_efeitos.faiscas(pos, cor_vigor, 18, 1.8, true)
			texto(peca.topo(), "−%d %s" % [e.valor, Estilo.NOMES_VIGOR[e.tipo]], cor_vigor, 18)
			await _pausa(0.4)
		"condicao":
			Som.tocar({"enraizado": "raizes", "atordoado": "atordoado"}.get(e.condicao, "lentidao"))
			peca.mostrar_condicoes(peca.condicoes_visiveis() + [e.condicao])
			_efeitos.onda(pos, Color("b48cff"), 1.0)
			texto(peca.topo(), str(e.condicao).capitalize(), Color("cbb3ff"), 22)
			await _pausa(0.45)
		"resistiu":
			Som.tocar("resistiu")
			_efeitos.cupula(pos, Estilo.DESTAQUE, 0.5)
			texto(peca.topo(), "Resistiu!", Estilo.DESTAQUE, 22)
			await _pausa(0.4)
		"teleporte":
			Som.tocar("teleporte")
			_efeitos.coluna(pos, Color("8fc2ff"))
			_efeitos.faiscas(pos, Color("8fc2ff"), 30, 2.5, true)
			await peca.escalar(0.0)
			peca.position = chao(e.casa)
			_efeitos.coluna(peca.position, Color("8fc2ff"))
			_efeitos.onda(peca.position, Color("8fc2ff"))
			await peca.escalar(1.0)
		"empurrao":
			var origem := peca_de(e.de)
			origem.disparar(true)
			Som.tocar("empurrao")
			for i in 3:
				_efeitos.onda(origem.position, Color("b48cff"), 1.3 + 0.5 * i, 0.35 + 0.1 * i)
			_tremor = 0.08
			await _pausa(0.1)
			if peca.position.distance_to(chao(e.casa)) < 0.1:
				peca.tremer()
			await peca.deslizar(chao(e.casa))
		"escudo":
			Som.tocar("escudo")
			peca.bloquear()
			_efeitos.cupula(pos, Color("a77bff") if CorposDB.protege(CorposDB.ESCUDOS.get(e.p.escudo, {}), true) else Color("b9cbe6"))
			await _pausa(0.3)
		"remontar":
			Som.tocar("quebra")
			_efeitos.faiscas(pos + Vector3.UP * 0.2, Color("e6dcc3"), 40, 3.0, false, 0.7)
			peca.mostrar_condicoes([])
			peca.mudar_vida(e.vida)
			texto(peca.topo(), "Remontar!", Color("e9a6ff"), 24)
			await (peca as Monstro).remontar()
		"furia":
			Som.tocar("rugido", 0.05)
			peca.gesto(true)
			for i in 3:
				_efeitos.onda(pos, Color("ff5a3a"), 1.0 + 0.5 * i, 0.4 + 0.12 * i)
			_tremor = 0.2
			texto(peca.topo(), "Fúria!", Color("ff7a4a"), 30)
			await _pausa(0.7)
		"invocar":
			await _chegar(e.novo)
		"reforco":
			Som.tocar("rugido", 0.05)
			_efeitos.onda(pos, Color("ff7a4a"), e.raio, 0.6)
			for p: Personagem in e.afetados:
				if p.vivo() and peca_de(p) != null:
					_efeitos.onda(peca_de(p).position, Color("ff7a4a"), 0.8, 0.45)
					texto(peca_de(p).topo(), "+%d de dano" % e.valor, Color("ff9a6a"), 20)
			if e.afetados.is_empty():
				texto(peca.topo(), "Ninguém por perto", Color("ff9a6a"), 18)
			await _pausa(0.6)
		"vinganca":
			Som.tocar("rugido", 0.08)
			peca.gesto(true)
			_efeitos.onda(pos, Color("ff5a3a"), 1.3, 0.5)
			texto(peca.topo(), "Vingança! +1 de dano", Color("ff7a4a"), 22)
			await _pausa(0.5)
		"explosao":
			Som.tocar("magia_acerto")
			_efeitos.explosao(pos, Color("b04bc8"))
			_efeitos.faiscas(pos + Vector3.UP * 0.3, Color("d65cff"), 60, 5.0, false, 0.8)
			for i in 2:
				_efeitos.onda(pos, Color("d65cff"), 1.5 + 0.5 * i, 0.4 + 0.15 * i)
			_tremor = 0.2
			await _pausa(0.35)
		"quebra":
			Som.tocar("quebra")
			peca.quebrar(e.parte)
			_efeitos.faiscas(peca.meio(), Color("cfd8e6"), 50, 4.5, false, 0.8)
			texto(peca.topo() + Vector3.UP * 0.4, "%s quebrou!" % ("Armadura" if e.parte == "armadura" else "Escudo"), Color("dfe7f0"), 20)
			await _pausa(0.4)
		"anulada":
			Som.tocar("anulada")
			_efeitos.onda(pos, Color("ff6b5a"), 1.0)
			texto(peca.topo(), "Anulada!", Color("ff8a7a"), 22)
			await _pausa(0.45)
		"queda":
			Som.tocar("queda", 0.02)
			focar([pos])
			_prender(0.22, 0.3)
			peca.estados = []
			_efeitos.onda(pos, Estilo.TIMES[e.p.time], 1.8, 0.7)
			create_tween().set_speed_scale(velocidade).tween_callback(func() -> void:
				_tremor = 0.12
				_efeitos.poeira(pos, 36)).set_delay(0.5)
			await peca.tombar()
			soltar_foco()


func _golpe(e: Dictionary, peca: Boneco, alvo: Boneco) -> void:
	focar([peca.position, alvo.position])
	match e.forma:
		"corpo":
			var com_escudo := _carta == "golpear_escudo"
			_carta = ""
			Som.tocar("pesada" if com_escudo or peca.p.arma in ["martelo", "machado", "clava", "cutelo"] else "mordida" if peca.p.arma in ["presas", "presas_alfa", "garras_dragao"] else "espada")
			await peca.investir(alvo.position, com_escudo)
			_efeitos.golpe("escudo" if com_escudo else peca.p.arma, peca.meio(), alvo.meio())
		"projetil":
			var pedra := _carta == "arremessar_pedra"
			_carta = ""
			peca.olhar(alvo.position)
			await peca.mirar(e.magico)
			Som.tocar("dardo" if e.magico else "pesada" if pedra else "besta" if peca.p.arma.begins_with("besta") else "arco")
			peca.disparar(e.magico)
			await _efeitos.projetil(peca.meio() + Vector3.UP * 0.2 + peca.global_basis.x * 0.4, alvo.meio(), Color("3f7dff") if e.magico else Color("8b8578") if pedra else Color("ffe0b0"), e.magico, pedra)
			if not e.anulado:
				Som.tocar("magia_acerto" if e.magico else "acerto_forte" if pedra else "flecha")
		_:
			_soltar_area()
			await _pausa(0.1)
	if e.anulado:
		Som.tocar("esquiva")
		alvo.esquivar(peca.position)
		texto(alvo.topo(), "Anulado!", Color("9ff0b8"), 22)
		await _pausa(0.4)


## O raio ou a explosão aparece uma vez, no primeiro alvo atingido.
func _soltar_area() -> void:
	if _area_pendente.is_empty():
		return
	var e := _area_pendente
	_area_pendente = {}
	var origem := peca_de(e.p)
	origem.disparar(true)
	_tremor = 0.15
	focar(e.casas.map(func(casa: Vector2i) -> Vector3: return ponto(casa)))
	if Cartas.obter(e.id).alvo == "direcao":
		var fim := ponto(e.casas.back())
		var cor: Color = Cartas.obter(e.id).get("cor_efeito", Color("9a7bff"))
		var fogo: bool = Cartas.obter(e.id).has("cor_efeito")
		Som.tocar("explosao" if fogo else "raio")
		_efeitos.feixe(origem.meio(), Vector3(fim.x, 0.3 if fogo else origem.meio().y, fim.z), cor)
		if fogo:
			for casa: Vector2i in e.casas:
				_efeitos.explosao(ponto(casa) + Vector3.UP * 0.2, cor)
	else:
		Som.tocar("explosao")
		_efeitos.explosao(ponto(e.casa) + Vector3.UP * 0.3, Color("a184f0"))


func comemorar(p: Personagem) -> void:
	peca_de(p).comemorar()
