class_name Mapa
extends RefCounted
## Geometria do tabuleiro: obstáculos, terrenos, alcance, linha de visão e área.

const RETAS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIAGONAIS: Array[Vector2i] = [Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]

var nome := ""
## Id em MapasDB: um estilo ou um mapa fixo.
var estilo := ""
var tamanho := Vector2i.ZERO
var obstaculos := {}
## Casa -> id em MapasDB.TERRENOS. As casas comuns ficam de fora.
var terrenos := {}
## Trilhas por cima do rio.
var pontes := {}
## Resultados de custos_ate já calculados. O mapa não muda durante o combate.
var _custos := {}
var entradas: Array[Array] = [[], []]


static func carregar(id: String) -> Mapa:
	var m := Mapa.new()
	var dados: Dictionary = MapasDB.MAPAS[id]
	m.nome = dados.nome
	m.estilo = id
	m.tamanho = Vector2i(str(dados.linhas[0]).length(), dados.linhas.size())
	var extras: Array[Array] = [[], []]
	for y in m.tamanho.y:
		for x in m.tamanho.x:
			var letra := str(dados.linhas[y])[x]
			if MapasDB.LETRAS.has(letra):
				m.terrenos[Vector2i(x, y)] = MapasDB.LETRAS[letra]
			match letra:
				"#": m.obstaculos[Vector2i(x, y)] = true
				"1": m.entradas[0].append(Vector2i(x, y))
				"2": m.entradas[1].append(Vector2i(x, y))
				"a": extras[0].append(Vector2i(x, y))
				"b": extras[1].append(Vector2i(x, y))
	for time in 2:
		m.entradas[time].append_array(extras[time])
	return m


## Campo novo de um estilo. A mesma semente dá sempre o mesmo campo.
static func gerar(id: String, semente: int) -> Mapa:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var m: Mapa = null
	while m == null or not m._serve():
		m = Mapa.new()
		m.estilo = id
		m.nome = MapasDB.ESTILOS[id].nome
		m.tamanho = MapasDB.TAMANHO
		m._sortear(MapasDB.ESTILOS[id], rng)
	return m


func _sortear(dados: Dictionary, rng: RandomNumberGenerator) -> void:
	var fim := tamanho.x - 1
	for time in 2:
		# Os times entram nas duas primeiras colunas do seu lado, o primeiro personagem à frente.
		var linha := rng.randi_range(3, tamanho.y - 4)
		var lado := rng.randi_range(0, 1) * 2 - 1
		for casa: Vector2i in [Vector2i(1, linha), Vector2i(1, linha - 2 * lado), Vector2i(1, linha + 2 * lado), Vector2i(0, linha + lado)]:
			entradas[time].append(casa if time == 0 else Vector2i(fim - casa.x, casa.y))
	var rio: bool = rng.randf() < dados.rio
	if rio:
		var x := rng.randi_range(4, fim - 4)
		for y in tamanho.y:
			terrenos[Vector2i(x, y)] = "agua"
			if y % 2 == 1 and rng.randf() < 0.5:
				x = clampi(x + rng.randi_range(0, 1) * 2 - 1, 3, fim - 3)
				terrenos[Vector2i(x, y)] = "agua"
	if rio or rng.randf() < dados.trilha:
		var y := rng.randi_range(2, tamanho.y - 3)
		for x in tamanho.x:
			if terreno(Vector2i(x, y)) == "agua":
				pontes[Vector2i(x, y)] = true
			terrenos[Vector2i(x, y)] = "trilha"
			# Sobre a água a trilha segue reta, como ponte.
			if not rio and x % 2 == 1 and rng.randf() < 0.6 or rio and x in [1, fim - 2] and rng.randf() < 0.6:
				y = clampi(y + rng.randi_range(0, 1) * 2 - 1, 1, tamanho.y - 2)
				terrenos[Vector2i(x, y)] = "trilha"
	for i in rng.randi_range(dados.lagos[0], dados.lagos[1]):
		_mancha("agua", rng.randi_range(3, 5), rng)
	for i in rng.randi_range(dados.brejos[0], dados.brejos[1]):
		_mancha("pantano", rng.randi_range(3, 6), rng)
	var faltam := rng.randi_range(dados.obstaculos[0], dados.obstaculos[1])
	for tentativa in 80:
		var casa := Vector2i(rng.randi_range(2, fim - 2), rng.randi_range(0, tamanho.y - 1))
		if faltam > 0 and not terrenos.has(casa) and not obstaculos.has(casa):
			obstaculos[casa] = true
			faltam -= 1


## Espalha um terreno a partir de uma casa do meio, sem cobrir outro nem encostar na borda.
func _mancha(tipo: String, casas: int, rng: RandomNumberGenerator) -> void:
	var meio := Rect2i(2, 1, tamanho.x - 4, tamanho.y - 2)
	var feitas: Array[Vector2i] = []
	for tentativa in 60:
		if feitas.size() == casas:
			return
		var casa := Vector2i(rng.randi_range(2, tamanho.x - 3), rng.randi_range(1, tamanho.y - 2))
		if not feitas.is_empty():
			casa = feitas[rng.randi_range(0, feitas.size() - 1)] + RETAS[rng.randi_range(0, 3)]
		if meio.has_point(casa) and not terrenos.has(casa):
			terrenos[casa] = tipo
			feitas.append(casa)


## Todos se alcançam sem pisar na água, nenhuma casa fica isolada e há terreno que faça diferença.
func _serve() -> bool:
	var secas := _ligadas(entradas[0][0], false)
	for time in 2:
		for casa: Vector2i in entradas[time]:
			if not secas.has(casa) or terreno(casa) in ["agua", "pantano"]:
				return false
	return terrenos.size() >= 4 and _ligadas(entradas[0][0], true).size() == tamanho.x * tamanho.y - obstaculos.size()


func _ligadas(origem: Vector2i, com_agua: bool) -> Dictionary:
	var vistas := {origem: true}
	var fila: Array[Vector2i] = [origem]
	while not fila.is_empty():
		var casa: Vector2i = fila.pop_back()
		for direcao in RETAS:
			var nova := casa + direcao
			if livre(nova) and not vistas.has(nova) and (com_agua or terreno(nova) != "agua"):
				vistas[nova] = true
				fila.append(nova)
	return vistas


## Id do terreno da casa, ou "" se for comum.
func terreno(casa: Vector2i) -> String:
	return terrenos.get(casa, "")


func custo(casa: Vector2i) -> int:
	var tipo := terreno(casa)
	return 1 if tipo == "" else MapasDB.TERRENOS[tipo].custo


## Movimento para ir de cada casa até o destino, contornando obstáculos e sem contar personagens.
func custos_ate(destino: Vector2i) -> Dictionary:
	if _custos.has(destino):
		return _custos[destino]
	var custos := {destino: 0}
	var fila: Array[Vector2i] = [destino]
	while not fila.is_empty():
		var casa: Vector2i = fila.pop_front()
		for direcao in RETAS:
			var de := casa + direcao
			var total: int = custos[casa] + custo(casa)
			if livre(de) and total < custos.get(de, 999):
				custos[de] = total
				fila.append(de)
	_custos[destino] = custos
	return custos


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
