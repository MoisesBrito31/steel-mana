class_name Mao
extends Control
## Mão de cartas em leque. Apontar amplia a carta; dá para clicar ou arrastar até o tabuleiro.

signal clicada(i: int)
signal arraste_iniciado(i: int)
signal arrastada(lugar: Vector2)
signal solta(i: int, lugar: Vector2)

const ESCALA := 0.74
const LARGURA_MAXIMA := 820.0
const FOLGA := 10.0

var travada := false
## Se falso, as cartas só podem ser lidas.
var interativa := true

var _cartas: Array[CartaVisual] = []
var _ids: Array = []
var _apontada := -1
var _pressionada := -1
var _inicio := Vector2.ZERO
var _arrastando := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_arrumar.bind(false))


## Troca as cartas mostradas. As que já estavam na mão deslizam; as novas vêm do baralho.
func mostrar(cartas: Array[CartaVisual], ids: Array, fixas: Array[int] = []) -> void:
	var lugares := {}
	for i in _cartas.size():
		if not lugares.has(_ids[i]):
			lugares[_ids[i]] = []
		if _cartas[i].visible:
			lugares[_ids[i]].append([_cartas[i].position, _cartas[i].rotation, _cartas[i].scale])
		remove_child(_cartas[i])
		_cartas[i].queue_free()
	_cartas = cartas
	_ids = ids
	_apontada = -1
	_pressionada = -1
	_arrastando = false
	var novas := 0
	for i in cartas.size():
		var c := cartas[i]
		add_child(c)
		c.gui_input.connect(_ao_receber.bind(i))
		c.mouse_entered.connect(_apontar.bind(i))
		c.mouse_exited.connect(func() -> void: if _apontada == i: _apontar(-1))
		if i in fixas:
			c.set_meta("fixa", true)
		var antigos: Array = lugares.get(ids[i], [])
		if antigos.is_empty():
			novas += 1
			c.position = Vector2(size.x + 60, size.y - 180)
			c.rotation = 0.5
			c.scale = Vector2.ONE * 0.4
		else:
			var antigo: Array = antigos.pop_front()
			c.position = antigo[0]
			c.rotation = antigo[1]
			c.scale = antigo[2]
	if novas > 0:
		Som.tocar("comprar" if novas > 1 else "carta")
	_arrumar(true)
	# Mantém a ampliação se o mouse já estiver sobre uma carta.
	for i in range(cartas.size() - 1, -1, -1):
		if interativa and is_inside_tree() and _repouso(i).has_point(get_local_mouse_position()):
			_apontar(i)
			break


## Esconde a carta jogada e devolve o centro dela na tela.
func tirar(i: int) -> Vector2:
	if i >= _cartas.size():
		return get_viewport_rect().get_center()
	_cartas[i].visible = false
	return centro(i)


func centro(i: int) -> Vector2:
	return _cartas[i].get_global_transform() * (CartaVisual.TAMANHO / 2)


func quantidade() -> int:
	return _cartas.size()


func _passo() -> float:
	return minf(CartaVisual.TAMANHO.x * ESCALA + FOLGA, minf(LARGURA_MAXIMA, size.x - 460) / maxf(1, _cartas.size()))


func _repouso(i: int) -> Rect2:
	var x := size.x / 2 + (i - (_cartas.size() - 1) / 2.0) * _passo()
	return Rect2(x - _passo() / 2, size.y - 200, _passo(), 200)


func _apontar(i: int) -> void:
	if _arrastando or i == _apontada:
		return
	_apontada = i
	if i >= 0:
		Som.tocar("apontar")
	_arrumar(true)


func _arrumar(animar: bool) -> void:
	for i in _cartas.size():
		if i == _pressionada and _arrastando:
			continue
		var c := _cartas[i]
		var desvio := i - (_cartas.size() - 1) / 2.0
		var base := Vector2(size.x / 2 + desvio * _passo(), size.y + 34 + desvio * desvio * 3.0)
		var giro := desvio * 0.03
		var escala := ESCALA
		if i == _apontada:
			base.y = size.y - 6
			base.x = clampf(base.x, CartaVisual.TAMANHO.x / 2 + 6, size.x - CartaVisual.TAMANHO.x / 2 - 6)
			giro = 0
			escala = 1.0
		elif c.has_meta("fixa"):
			base.y -= 42
		elif _apontada >= 0:
			base.x += signf(i - _apontada) * 34.0 / absf(i - _apontada)
		c.z_index = 10 if i == _apontada else 0
		var lugar := base - c.pivot_offset
		if c.has_meta("tween"):
			(c.get_meta("tween") as Tween).kill()
		if not animar:
			c.position = lugar
			c.rotation = giro
			c.scale = Vector2.ONE * escala
			continue
		var t := c.create_tween().set_parallel().set_speed_scale(Tabuleiro.velocidade)
		t.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		var tempo := 0.18 if _apontada >= 0 else 0.35
		t.tween_property(c, "position", lugar, tempo)
		t.tween_property(c, "rotation", giro, tempo)
		t.tween_property(c, "scale", Vector2.ONE * escala, tempo)
		c.set_meta("tween", t)


func _ao_receber(e: InputEvent, i: int) -> void:
	if not interativa or i >= _cartas.size():
		return
	var c := _cartas[i]
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if not travada:
				_pressionada = i
				_inicio = get_global_mouse_position() if e.global_position == Vector2.ZERO else _na_tela(c, e.position)
		elif _pressionada == i:
			var arrastava := _arrastando
			_pressionada = -1
			_arrastando = false
			if arrastava:
				_arrumar(true)
				solta.emit(i, _na_tela(c, e.position))
			else:
				clicada.emit(i)
	elif e is InputEventMouseMotion and _pressionada == i:
		var lugar := _na_tela(c, e.position)
		if not _arrastando and lugar.distance_to(_inicio) > 14 and c.motivo == "":
			_arrastando = true
			if c.has_meta("tween"):
				(c.get_meta("tween") as Tween).kill()
			c.rotation = 0
			c.scale = Vector2.ONE * 0.55
			c.z_index = 20
			arraste_iniciado.emit(i)
		if _arrastando:
			# A carta fica acima do cursor, para não esconder o alvo.
			c.global_position = lugar - c.pivot_offset - Vector2(0, 26)
			arrastada.emit(lugar)


func _na_tela(c: Control, local: Vector2) -> Vector2:
	return c.get_global_transform() * local
