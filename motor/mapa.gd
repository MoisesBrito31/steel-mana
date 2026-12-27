class_name Mapa
extends RefCounted
## Geometria do tabuleiro: obstáculos, alcance, linha de visão e área.

const RETAS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIAGONAIS: Array[Vector2i] = [Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]

var nome := ""
var tamanho := Vector2i.ZERO
var obstaculos := {}
var entradas: Array[Array] = [[], []]


static func carregar(id: String) -> Mapa:
	var m := Mapa.new()
	var dados: Dictionary = MapasDB.MAPAS[id]
	m.nome = dados.nome
	m.tamanho = Vector2i(str(dados.linhas[0]).length(), dados.linhas.size())
	var extras: Array[Array] = [[], []]
	for y in m.tamanho.y:
		for x in m.tamanho.x:
			match str(dados.linhas[y])[x]:
				"#": m.obstaculos[Vector2i(x, y)] = true
				"1": m.entradas[0].append(Vector2i(x, y))
				"2": m.entradas[1].append(Vector2i(x, y))
				"a": extras[0].append(Vector2i(x, y))
				"b": extras[1].append(Vector2i(x, y))
	for time in 2:
		m.entradas[time].append_array(extras[time])
	return m


func dentro(casa: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, tamanho).has_point(casa)


func livre(casa: Vector2i) -> bool:
	return dentro(casa) and not obstaculos.has(casa)


static func distancia(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## Visível se a linha estiver livre em pelo menos um dos sentidos.
func visivel(a: Vector2i, b: Vector2i) -> bool:
	return _linha_livre(a, b) or _linha_livre(b, a)


func _linha_livre(a: Vector2i, b: Vector2i) -> bool:
	for casa in Geometry2D.bresenham_line(a, b):
		if casa != a and casa != b and obstaculos.has(casa):
			return false
	return true


func casas_no_alcance(origem: Vector2i, alcance: Dictionary) -> Array[Vector2i]:
	var casas: Array[Vector2i] = []
	var minimo: int = alcance.get("alcance_min", 1)
	var maximo: int = alcance.alcance_max
	if alcance.tipo == "linha":
		var direcoes: Array[Vector2i] = []
		if "reto" in alcance.direcoes:
			direcoes.append_array(RETAS)
		if "diagonal" in alcance.direcoes:
			direcoes.append_array(DIAGONAIS)
		for direcao in direcoes:
			for passo in range(1, maximo + 1):
				var casa := origem + direcao * passo
				if not livre(casa):
					break
				if passo >= minimo:
					casas.append(casa)
	else:
		for y in tamanho.y:
			for x in tamanho.x:
				var casa := Vector2i(x, y)
				var d := distancia(origem, casa)
				if d < minimo or d > maximo or not livre(casa):
					continue
				if alcance.get("ignora_obstaculos", false) or visivel(origem, casa):
					casas.append(casa)
	return casas


func casas_da_area(centro: Vector2i, matriz: Array) -> Array[Vector2i]:
	var casas: Array[Vector2i] = []
	var meio := Vector2i(int(matriz[0].size() / 2.0), int(matriz.size() / 2.0))
	for y in matriz.size():
		for x in matriz[y].size():
			var casa := centro + Vector2i(x, y) - meio
			if matriz[y][x] == 1 and livre(casa):
				casas.append(casa)
	return casas


## Casas da linha que parte da origem e passa pela casa escolhida.
func casas_da_linha(origem: Vector2i, casa: Vector2i, maximo: int) -> Array[Vector2i]:
	var casas: Array[Vector2i] = []
	var direcao := (casa - origem).sign()
	for passo in range(1, maximo + 1):
		var atual := origem + direcao * passo
		if not livre(atual):
			break
		casas.append(atual)
	return casas
