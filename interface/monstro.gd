class_name Monstro
extends Boneco
## Bonecos dos monstros: dois formatos de base, o que anda em pé e o de quatro patas.
## Usam as mesmas animações de Boneco; os de quatro patas traduzem as poses para pescoço, boca e corpo.

## Ponto e distância da foto no painel.
const FOTO := {
	"lobo": [Vector3(0.25, 0.62, 0), 0.95], "goblin_lanceiro": [Vector3(0, 0.82, 0), 0.85], "goblin_arqueiro": [Vector3(0, 0.82, 0), 0.85],
	"alfa_anciao": [Vector3(0.32, 0.9, 0), 1.35], "lobo_alfa": [Vector3(0.28, 0.76, 0), 1.15], "goblin_xama": [Vector3(0, 0.88, 0), 0.95], "goblin_campeao": [Vector3(0, 1.0, 0), 1.05],
	"necromante": [Vector3(0, 1.1, 0), 1.0], "esqueleto": [Vector3(0, 1.08, 0), 0.95], "ogro": [Vector3(0, 1.35, 0), 1.5], "dragao": [Vector3(0.45, 1.25, 0), 1.6],
}

var _pescoco: Node3D
var _boca: Node3D
var _cauda: Array[Node3D] = []
var _asas: Array[Node3D] = []
## Corpo inteiro na escala da espécie. O _corpo fica livre para as animações.
var _porte: Node3D
## Olhos e detalhes acesos: âmbar no comum, vermelho no elite e roxo no corrompido.
var _luz: Material


func _montar() -> void:
	add_child(_corpo)
	_porte = _pivo(_corpo, Vector3.ZERO)
	_luz = Modelos.brilho({"elite": Color("ff4a3a"), "corrompido": Color("d65cff")}.get(p.variante, Color("d65cff") if p.monstro in ["esqueleto", "necromante", "goblin_xama", "dragao"] else Color("ffc04a")), 1.6)
	_repouso = {"ombro_d": 0.3, "cotovelo_d": 1.1, "ombro_e": 0.15, "cotovelo_e": 0.5, "tronco": 0.0, "giro": 0.0, "punho_d": -PI / 2, "abre": 0.2}
	match p.monstro:
		"lobo", "lobo_alfa", "alfa_anciao": _montar_lobo()
		"dragao": _montar_dragao()
		"ogro": _montar_ogro()
		"esqueleto", "necromante": _montar_esqueleto()
		_: _montar_goblin()
	_marcar_variante()
	_ir_para(_repouso, 0.0)


## Cor da pele ou do pelo: o corrompido fica arroxeado e escuro.
func _tom(cor: Color) -> Color:
	return cor.lerp(Color("4a2160"), 0.6) if p.variante == "corrompido" else cor


## Elite: maior, com coleira e espinhos de ouro. Corrompido: cristais de Miasma crescendo no corpo.
func _marcar_variante() -> void:
	if p.variante == "":
		return
	var quatro_patas := _pescoco != null
	var pai: Node3D = _pescoco if quatro_patas else _tronco
	var alto: float = {"lobo": 0.06, "lobo_alfa": 0.06, "alfa_anciao": 0.06, "dragao": 0.12, "ogro": 0.45, "esqueleto": 0.41, "necromante": 0.41}.get(p.monstro, 0.36)
	var largo: float = {"dragao": 0.19, "ogro": 0.27, "esqueleto": 0.13, "necromante": 0.15}.get(p.monstro, 0.14)
	if p.variante == "elite":
		_porte.scale *= 1.12
		altura *= 1.12
		var ouro := Modelos.metal(Color("e0ac3e"))
		var coleira := _pivo(pai, Vector3(0.05 if quatro_patas else 0.0, alto, 0))
		coleira.rotation.z = -0.75 if quatro_patas else 0.0
		Modelos.malha(coleira, Modelos.toro(largo - 0.02, largo + 0.02), ouro)
		for i in 8:
			var a := TAU * i / 8
			Modelos.malha(coleira, Modelos.cone(0.022, 0.001, 0.09, 6), ouro, Vector3(cos(a), 0, sin(a)) * (largo + 0.05), Vector3(0, -a, -PI / 2))
		return
	for i in 5:
		var lado := -1.0 if i % 2 else 1.0
		var lugar := Vector3(-0.1 - 0.05 * (i % 3), alto + 0.03 * i - (0.0 if quatro_patas else 0.16), (largo * 0.55 + 0.01 * i) * lado)
		Modelos.malha(pai, Modelos.cone(0.035, 0.002, 0.16 + 0.03 * (i % 3), 5), _luz, lugar, Vector3(0.7 * lado, 0, 0.6))


func meio() -> Vector3:
	return global_position + Vector3.UP * altura * 0.55


# --- Em pé ---

## Esqueleto comum dos que andam em pé: quadril, pernas, tronco, braços e cabeça.
func _em_pe(escala: float, pele: Material, medidas: Dictionary) -> void:
	_porte.scale = Vector3.ONE * escala
	var quadril := _pivo(_porte, Vector3(0, 0.46, 0))
	var g: float = medidas.membro
	for lado: float in [-1.0, 1.0]:
		var perna := _pivo(quadril, Vector3(0, 0, medidas.quadril * lado))
		Modelos.malha(perna, Modelos.capsula(g * 1.15, 0.28), medidas.get("calca", pele), Vector3(0, -0.1, 0))
		var joelho := _pivo(perna, Vector3(0, -0.21, 0))
		Modelos.malha(joelho, Modelos.capsula(g, 0.26), pele, Vector3(0, -0.09, 0))
		Modelos.malha(joelho, Modelos.esfera(g * 1.15, 12), pele, Vector3(0.05, -0.215, 0), Vector3.ZERO, Vector3(1.7, 0.7, 1.1))
		_pernas.append(perna)
		_joelhos.append(joelho)
	quadril.add_child(_tronco)
	for lado: float in [-1.0, 1.0]:
		var ombro := _pivo(_tronco, Vector3(0, medidas.ombro_alto, medidas.ombro * lado))
		Modelos.malha(ombro, Modelos.capsula(g, 0.24), pele, Vector3(0, -0.08, 0))
		var cotovelo := _pivo(ombro, Vector3(0, -0.17, 0))
		Modelos.malha(cotovelo, Modelos.capsula(g * 0.9, 0.22), pele, Vector3(0, -0.07, 0))
		var mao := _pivo(cotovelo, Vector3(0, -0.175, 0))
		Modelos.malha(mao, Modelos.esfera(g * 1.1, 14), pele)
		_ombros.append(ombro)
		_cotovelos.append(cotovelo)
		_maos.append(mao)
	_tronco.add_child(_cabeca)
	_cabeca.position = medidas.cabeca


func _armar(mao: int) -> void:
	var arma := Modelos.arma(p.arma)
	arma.rotation.z = -PI / 2
	_maos[mao].add_child(arma)


func _olhos(pai: Node3D, frente: float, alto: float, afastados: float, raio: float) -> void:
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(pai, Modelos.esfera(raio, 10), _luz, Vector3(frente, alto, afastados * lado))


func _montar_goblin() -> void:
	var campeao := p.monstro == "goblin_campeao"
	var pele := Modelos.liso(_tom(Color("6b8f45") if campeao else Color("7fa352")))
	var couro := Modelos.liso(Color("5e3d24"))
	_em_pe(0.8, pele, {"membro": 0.045, "quadril": 0.085, "ombro": 0.17, "ombro_alto": 0.31, "cabeca": Vector3(0.05, 0.4, 0), "calca": couro})
	Modelos.malha(_tronco, Modelos.torno([Vector2(0.18, -0.16), Vector2(0.15, 0.0), Vector2(0.155, 0.16), Vector2(0.14, 0.32), Vector2(0.05, 0.4), Vector2(0, 0.4)]), Modelos.texturizado("ruido", Color("8a5a36"), 3.0), Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1, 1))
	Modelos.malha(_tronco, Modelos.torno([Vector2(0.165, 0.0), Vector2(0.17, 0.04)]), couro, Vector3.ZERO, Vector3.ZERO, Vector3(0.87, 1, 1))
	Modelos.malha(_tronco, Modelos.torno([Vector2(0.2, 0.24), Vector2(0.16, 0.36), Vector2(0.07, 0.42)]), Modelos.liso(Color("7d211b")), Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1, 1))
	Modelos.malha(_cabeca, Modelos.esfera(0.17), pele, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1, 0.9, 1.08))
	Modelos.malha(_cabeca, Modelos.cone(0.045, 0.012, 0.17, 10), pele, Vector3(0.2, 0.1, 0), Vector3(0, 0, -PI / 2 - 0.35))
	for lado: float in [-1.0, 1.0]:
		var orelha := Modelos.placa(PackedVector2Array([Vector2(0, -0.05), Vector2(0.3, 0.09), Vector2(0.02, 0.09)]), 0.02)
		Modelos.malha(_cabeca, orelha, pele, Vector3(-0.02, 0.13, 0.15 * lado), Vector3(0, -PI / 2 * lado + 0.35 * lado, 0))
		Modelos.malha(_cabeca, Modelos.cone(0.014, 0.002, 0.06, 6), Modelos.liso(Color("f4ecd0")), Vector3(0.145, 0.045, 0.045 * lado))
	Modelos.malha(_cabeca, Modelos.caixa(0.03, 0.012, 0.13), Modelos.liso(Color("2b1410")), Vector3(0.143, 0.03, 0))
	_olhos(_cabeca, 0.145, 0.155, 0.062, 0.026)
	Modelos.malha(_cabeca, Modelos.torno([Vector2(0.176, 0.17), Vector2(0.15, 0.24), Vector2(0.08, 0.3), Vector2(0, 0.31)]), couro)
	altura = 1.05
	if p.monstro == "goblin_xama":
		# Cocar de penas e colar de dentes.
		for i in 5:
			var pena := Modelos.placa(PackedVector2Array([Vector2(-0.025, 0), Vector2(0.025, 0), Vector2(0.035, 0.2), Vector2(0, 0.3), Vector2(-0.035, 0.2)]), 0.012)
			Modelos.malha(_cabeca, pena, Modelos.liso([Color("c9302a"), Color("e0ac3e")][i % 2]), Vector3(-0.03, 0.24, 0.05 * (i - 2)), Vector3(0.28 * (i - 2), PI / 2, 0))
		for i in 5:
			Modelos.malha(_tronco, Modelos.cone(0.016, 0.001, 0.07, 6), Modelos.liso(Color("f4ecd0")), Vector3(0.15, 0.27 - 0.012 * (2 - absi(i - 2)), 0.045 * (i - 2)), Vector3(PI, 0, 0))
	if campeao:
		_porte.scale = Vector3(1.08, 1.02, 1.12)
		altura = 1.3
		var ferro := Modelos.metal(Color("7b838e"))
		Modelos.malha(_cabeca, Modelos.torno([Vector2(0.185, 0.16), Vector2(0.165, 0.25), Vector2(0.09, 0.32), Vector2(0, 0.34)]), ferro)
		for lado: float in [-1.0, 1.0]:
			Modelos.malha(_cabeca, Modelos.cone(0.03, 0.002, 0.18, 8), Modelos.liso(Color("f4ecd0")), Vector3(0, 0.3, 0.15 * lado), Vector3(0.6 * lado, 0, 0))
			Modelos.malha(_tronco, Modelos.esfera(0.1, 14), ferro, Vector3(0, 0.34, 0.19 * lado), Vector3.ZERO, Vector3(1, 0.75, 1))
		var sucata := Modelos.escudo("escudo_madeira", Color("7d211b"))
		sucata.position = Vector3(0.1, 0, 0)
		_maos[0].add_child(sucata)
	if p.arma == "arco_goblin":
		_repouso.merge({"ombro_e": 0.35, "cotovelo_e": 0.75, "ombro_d": 0.1, "cotovelo_d": 0.5}, true)
		_armar(0)
		Modelos.malha(_tronco, Modelos.cone(0.045, 0.055, 0.32), couro, Vector3(-0.17, 0.25, 0.04), Vector3(0.4, 0, 0.2))
		for i in 3:
			Modelos.malha(_tronco, Modelos.caixa(0.012, 0.12, 0.03), Modelos.liso(Color("9fe05c")), Vector3(-0.2, 0.44, 0.1 + 0.025 * i), Vector3(0.4, 0, 0.2))
	else:
		_repouso.merge({"cotovelo_d": 1.27, "ombro_e": 0.45, "cotovelo_e": 1.2}, true)
		_armar(1)


func _montar_esqueleto() -> void:
	var osso := Modelos.liso(_tom(Color("e6dcc3")), 0.7)
	var escuro := Modelos.liso(Color("1a1210"))
	var necromante := p.monstro == "necromante"
	_em_pe(1.0, osso, {"membro": 0.03, "quadril": 0.085, "ombro": 0.19, "ombro_alto": 0.38, "cabeca": Vector3(0.01, 0.5, 0)})
	Modelos.malha(_tronco, Modelos.capsula(0.032, 0.52), osso, Vector3(-0.03, 0.22, 0))
	Modelos.malha(_tronco, Modelos.esfera(0.12, 16), osso, Vector3.ZERO, Vector3.ZERO, Vector3(0.7, 0.45, 1.0))
	Modelos.malha(_tronco, Modelos.capsula(0.026, 0.42), osso, Vector3(0, 0.39, 0), Vector3(PI / 2, 0, 0))
	for i in 4:
		var largo: float = [0.105, 0.135, 0.14, 0.125][i]
		Modelos.malha(_tronco, Modelos.toro(largo - 0.022, largo), osso, Vector3(0.01, 0.16 + 0.062 * i, 0), Vector3(0, 0, -0.2), Vector3(0.82, 1.2, 1.1))
	Modelos.malha(_tronco, Modelos.esfera(0.05, 12), _luz, Vector3(0.0, 0.26, 0))
	Modelos.malha(_tronco, Modelos.torno([Vector2(0.24, -0.26), Vector2(0.16, -0.05), Vector2(0.13, 0.02)], 14, 0.6, TAU - 0.6), Modelos.liso(Color("4a2f33")), Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 1, 1))
	Modelos.malha(_cabeca, Modelos.esfera(0.135), osso, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(1.05, 1, 0.95))
	Modelos.malha(_cabeca, Modelos.caixa(0.13, 0.08, 0.13), osso, Vector3(0.055, 0.05, 0))
	Modelos.malha(_cabeca, Modelos.caixa(0.012, 0.012, 0.1), escuro, Vector3(0.12, 0.045, 0))
	for i in 5:
		Modelos.malha(_cabeca, Modelos.caixa(0.012, 0.045, 0.006), escuro, Vector3(0.12, 0.045, -0.04 + 0.02 * i))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(_cabeca, Modelos.esfera(0.038, 12), escuro, Vector3(0.112, 0.155, 0.05 * lado))
	Modelos.malha(_cabeca, Modelos.prisma(0.03, 0.035, 0.03), escuro, Vector3(0.137, 0.105, 0))
	_olhos(_cabeca, 0.142, 0.155, 0.05, 0.017)
	var ferro := Modelos.metal(Color("6d6a62"))
	if necromante:
		var manto := Modelos.liso(Color("3a2350"))
		Modelos.malha(_tronco, Modelos.torno([Vector2(0.3, -0.4), Vector2(0.2, -0.05), Vector2(0.17, 0.2), Vector2(0.2, 0.38), Vector2(0.08, 0.45)], 20, 0.5, TAU - 0.5), manto, Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1, 1))
		Modelos.malha(_cabeca, Modelos.torno([Vector2(0.17, 0.02), Vector2(0.175, 0.17), Vector2(0.12, 0.29), Vector2(0, 0.36)], 20, 0.75, TAU - 0.75), manto)
	else:
		Modelos.malha(_cabeca, Modelos.torno([Vector2(0.15, 0.19), Vector2(0.14, 0.25), Vector2(0.08, 0.31), Vector2(0, 0.325)]), ferro)
	Modelos.malha(_tronco, Modelos.esfera(0.09, 14), ferro if not necromante else osso, Vector3(0, 0.41, 0.2), Vector3.ZERO, Vector3(1, 0.7, 1))
	altura = 1.32
	_armar(1)


func _montar_ogro() -> void:
	var pele := Modelos.texturizado("ruido", _tom(Color("b3a26c")), 1.6)
	var couro := Modelos.liso(Color("5a3822"))
	var marfim := Modelos.liso(Color("f4ecd0"))
	_em_pe(1.3, pele, {"membro": 0.085, "quadril": 0.13, "ombro": 0.31, "ombro_alto": 0.4, "cabeca": Vector3(0.1, 0.46, 0), "calca": couro})
	Modelos.malha(_tronco, Modelos.esfera(0.29), pele, Vector3(0.04, 0.12, 0), Vector3.ZERO, Vector3(0.95, 0.95, 1.0))
	Modelos.malha(_tronco, Modelos.esfera(0.25), pele, Vector3(-0.02, 0.34, 0), Vector3.ZERO, Vector3(0.85, 0.7, 1.25))
	Modelos.malha(_tronco, Modelos.torno([Vector2(0.33, -0.22), Vector2(0.31, -0.06), Vector2(0.295, 0.02)]), couro, Vector3(0.02, 0, 0), Vector3.ZERO, Vector3(0.95, 1, 1))
	Modelos.malha(_tronco, Modelos.toro(0.27, 0.32), Modelos.liso(Color("3a2415")), Vector3(0.03, 0.02, 0))
	Modelos.malha(_tronco, Modelos.esfera(0.06, 14), marfim, Vector3(0.33, 0.02, 0))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(_tronco, Modelos.esfera(0.13, 16), couro if lado > 0 else pele, Vector3(0, 0.42, 0.29 * lado), Vector3.ZERO, Vector3(1, 0.8, 1))
	for i in 3:
		Modelos.malha(_tronco, Modelos.cone(0.03, 0.002, 0.12, 8), marfim, Vector3(-0.06 + 0.06 * i, 0.56, 0.29))
	Modelos.malha(_cabeca, Modelos.esfera(0.15), pele, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1, 1, 1.02))
	Modelos.malha(_cabeca, Modelos.esfera(0.12, 18), pele, Vector3(0.06, 0.035, 0), Vector3.ZERO, Vector3(1, 0.65, 1.15))
	Modelos.malha(_cabeca, Modelos.caixa(0.05, 0.035, 0.2), pele, Vector3(0.125, 0.165, 0))
	Modelos.malha(_cabeca, Modelos.esfera(0.035, 12), pele, Vector3(0.165, 0.105, 0))
	Modelos.malha(_cabeca, Modelos.caixa(0.02, 0.014, 0.15), Modelos.liso(Color("2b1410")), Vector3(0.17, 0.045, 0))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(_cabeca, Modelos.cone(0.022, 0.003, 0.1, 8), marfim, Vector3(0.165, 0.09, 0.065 * lado))
		Modelos.malha(_cabeca, Modelos.esfera(0.045, 12), pele, Vector3(-0.01, 0.12, 0.155 * lado), Vector3.ZERO, Vector3(0.6, 1.1, 0.8))
	_olhos(_cabeca, 0.142, 0.135, 0.055, 0.018)
	altura = 1.62
	_repouso.merge({"ombro_d": 0.15, "cotovelo_d": 1.3, "abre": 0.32}, true)
	_armar(1)


# --- De quatro patas ---

## Pernas em pares: as duas da frente e as duas de trás. As de trás dobram para o outro lado.
func _patas(frente: float, tras: float, alto: float, lado_z: float, grossura: float, material: Material, garra: Material) -> void:
	for x: float in [frente, tras]:
		for lado: float in [-1.0, 1.0]:
			var perna := _pivo(_porte, Vector3(x, alto, lado_z * lado))
			Modelos.malha(perna, Modelos.esfera(grossura * 1.9, 14), material, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1.1, 1.4, 0.75))
			Modelos.malha(perna, Modelos.capsula(grossura, alto * 0.62), material, Vector3(0.0, -alto * 0.27, 0))
			var joelho := _pivo(perna, Vector3(0, -alto * 0.5, 0))
			Modelos.malha(joelho, Modelos.capsula(grossura * 0.78, alto * 0.56), material, Vector3(0, -alto * 0.22, 0))
			Modelos.malha(joelho, Modelos.esfera(grossura * 1.2, 12), material, Vector3(grossura * 0.6, -alto * 0.45, 0), Vector3.ZERO, Vector3(1.5, 0.65, 1.1))
			for i in 3:
				Modelos.malha(joelho, Modelos.cone(grossura * 0.28, 0.001, grossura * 1.1, 6), garra, Vector3(grossura * 2.3, -alto * 0.47, grossura * 0.65 * (i - 1)), Vector3(0, 0, -PI / 2 - 0.3))
			_pernas.append(perna)
			_joelhos.append(joelho)


func _montar_lobo() -> void:
	var anciao := p.monstro == "alfa_anciao"
	var alfa := p.monstro == "lobo_alfa" or anciao
	var pelo := Modelos.texturizado("ruido", _tom(Color("cfd0d6") if anciao else Color("4c4650") if alfa else Color("8b8378")), 3.0)
	var escuro := Modelos.texturizado("ruido", _tom(Color("6d7484") if anciao else Color("e2dccf") if alfa else Color("544c46")), 3.0)
	var marfim := Modelos.liso(Color("f4ecd0"))
	_patas(0.26, -0.27, 0.42, 0.1, 0.038, escuro, marfim)
	_porte.add_child(_tronco)
	_tronco.position.y = 0.02
	var tronco := _pivo(_tronco, Vector3(0, 0.46, 0))
	Modelos.malha(tronco, Modelos.esfera(0.17), pelo, Vector3(0.2, 0.02, 0), Vector3.ZERO, Vector3(1.15, 1.1, 0.85))
	Modelos.malha(tronco, Modelos.capsula(0.13, 0.56), pelo, Vector3(-0.04, 0.02, 0), Vector3(0, 0, PI / 2), Vector3(1, 1, 0.95))
	Modelos.malha(tronco, Modelos.esfera(0.145), pelo, Vector3(-0.27, 0.0, 0), Vector3.ZERO, Vector3(1, 1.05, 0.85))
	for i in 5:
		Modelos.malha(tronco, Modelos.cone(0.045, 0.002, 0.17 - 0.015 * i, 6), escuro if i % 2 or p.variante != "corrompido" else _luz, Vector3(0.24 - 0.12 * i, 0.19 - 0.012 * i, 0), Vector3(0, 0, 0.55))
	_pescoco = _pivo(tronco, Vector3(0.3, 0.08, 0))
	Modelos.malha(_pescoco, Modelos.capsula(0.105, 0.34), pelo, Vector3(0.05, 0.07, 0), Vector3(0, 0, -0.75))
	_pescoco.add_child(_cabeca)
	_cabeca.position = Vector3(0.15, 0.17, 0)
	Modelos.malha(_cabeca, Modelos.esfera(0.115), pelo, Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 0.95, 0.95))
	Modelos.malha(_cabeca, Modelos.cone(0.07, 0.04, 0.2, 12), pelo, Vector3(0.16, -0.01, 0), Vector3(0, 0, -PI / 2), Vector3(0.8, 1, 0.9))
	Modelos.malha(_cabeca, Modelos.esfera(0.026, 10), Modelos.liso(Color("17110f")), Vector3(0.265, 0.01, 0))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(_cabeca, Modelos.cone(0.045, 0.002, 0.15, 6), escuro, Vector3(-0.04, 0.13, 0.065 * lado), Vector3(0.2 * lado, 0, 0.2))
		for i in 3:
			Modelos.malha(_cabeca, Modelos.cone(0.011, 0.001, 0.05, 5), marfim, Vector3(0.24 - 0.04 * i, -0.055, 0.03 * lado), Vector3(PI, 0, 0))
	_olhos(_cabeca, 0.09, 0.035, 0.055, 0.02)
	_boca = _pivo(_cabeca, Vector3(0.05, -0.05, 0))
	Modelos.malha(_boca, Modelos.cone(0.045, 0.028, 0.17, 10), escuro, Vector3(0.09, -0.01, 0), Vector3(0, 0, -PI / 2), Vector3(0.5, 1, 1))
	_rabo(tronco, Vector3(-0.38, 0.05, 0), 4, 0.06, 0.13, escuro)
	altura = 0.98
	if alfa:
		_porte.scale = Vector3.ONE * 1.25
		altura = 1.2
		# Juba clara em volta do pescoço.
		for i in 9:
			var a := TAU * i / 9
			Modelos.malha(_pescoco, Modelos.cone(0.05, 0.002, 0.2, 6), escuro, Vector3(-0.02, 0.05 + 0.1 * cos(a), 0.1 * sin(a)), Vector3(a, 0, 0.9))
	if anciao:
		_porte.scale = Vector3.ONE * 1.5
		altura = 1.45
		# Cicatrizes no flanco e uma segunda juba, mais longa.
		var ferida := Modelos.liso(Color("8c3b35"))
		for i in 3:
			for lado: float in [-1.0, 1.0]:
				Modelos.malha(tronco, Modelos.capsula(0.008, 0.16), ferida, Vector3(0.02 - 0.06 * i, 0.04, 0.122 * lado), Vector3(0, 0, 0.35))
		for i in 11:
			var a := TAU * i / 11
			Modelos.malha(_pescoco, Modelos.cone(0.05, 0.002, 0.28, 6), pelo, Vector3(-0.08, 0.02 + 0.13 * cos(a), 0.13 * sin(a)), Vector3(a, 0, 1.15))


func _montar_dragao() -> void:
	var escama := Modelos.texturizado("pedra", _tom(Color("c0394f")), 5.0)
	var ventre := Modelos.liso(Color("d9a25c"))
	var escuro := Modelos.liso(Color("5a1626"))
	var marfim := Modelos.liso(Color("f4ecd0"))
	_porte.scale = Vector3.ONE * 1.25
	_patas(0.24, -0.26, 0.42, 0.16, 0.058, escama, marfim)
	_porte.add_child(_tronco)
	_tronco.position.y = 0.02
	var tronco := _pivo(_tronco, Vector3(0, 0.5, 0))
	Modelos.malha(tronco, Modelos.capsula(0.205, 0.74), escama, Vector3(-0.02, 0, 0), Vector3(0, 0, PI / 2 + 0.12))
	Modelos.malha(tronco, Modelos.capsula(0.175, 0.62), ventre, Vector3(0.03, -0.05, 0), Vector3(0, 0, PI / 2 + 0.12))
	_pescoco = _pivo(tronco, Vector3(0.26, 0.1, 0))
	for i in 5:
		var f := i / 4.0
		var ponto := Vector3(0.05 + 0.13 * f + 0.05 * sin(f * PI), 0.42 * f, 0)
		Modelos.malha(_pescoco, Modelos.esfera(0.15 - 0.055 * f, 16), escama, ponto, Vector3.ZERO, Vector3(1, 1.15, 1))
		Modelos.malha(_pescoco, Modelos.esfera(0.125 - 0.045 * f, 14), ventre, ponto + Vector3(0.045, -0.01, 0))
		Modelos.malha(_pescoco, Modelos.cone(0.035, 0.002, 0.13, 6), escuro, ponto + Vector3(-0.13 + 0.05 * f, 0.07, 0), Vector3(0, 0, 0.9))
	for i in 5:
		Modelos.malha(tronco, Modelos.cone(0.045, 0.002, 0.15, 6), escuro, Vector3(0.18 - 0.13 * i, 0.24 - 0.02 * i, 0), Vector3(0, 0, 0.45))
	_pescoco.add_child(_cabeca)
	_cabeca.position = Vector3(0.24, 0.5, 0)
	Modelos.malha(_cabeca, Modelos.esfera(0.125), escama, Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 0.9, 1))
	Modelos.malha(_cabeca, Modelos.cone(0.09, 0.055, 0.24, 12), escama, Vector3(0.18, 0.0, 0), Vector3(0, 0, -PI / 2 - 0.08), Vector3(0.7, 1, 1))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(_cabeca, Modelos.cone(0.035, 0.003, 0.26, 8), marfim, Vector3(-0.12, 0.13, 0.075 * lado), Vector3(0.25 * lado, 0, 0.95))
		Modelos.malha(_cabeca, Modelos.esfera(0.02, 8), escuro, Vector3(0.285, 0.03, 0.032 * lado))
		Modelos.malha(_cabeca, Modelos.caixa(0.1, 0.025, 0.03), escuro, Vector3(0.07, 0.085, 0.075 * lado), Vector3(0, 0, -0.3))
		for i in 4:
			Modelos.malha(_cabeca, Modelos.cone(0.012, 0.001, 0.05, 5), marfim, Vector3(0.28 - 0.045 * i, -0.055, 0.045 * lado), Vector3(PI, 0, 0))
	_olhos(_cabeca, 0.1, 0.05, 0.085, 0.023)
	_boca = _pivo(_cabeca, Vector3(0.03, -0.06, 0))
	Modelos.malha(_boca, Modelos.cone(0.065, 0.04, 0.25, 10), escama, Vector3(0.14, -0.015, 0), Vector3(0, 0, -PI / 2), Vector3(0.45, 1, 1))
	Modelos.malha(_boca, Modelos.caixa(0.2, 0.012, 0.05), Modelos.brilho(Color("ff7a2e"), 1.4), Vector3(0.12, 0.014, 0))
	for lado: float in [-1.0, 1.0]:
		var asa := _pivo(tronco, Vector3(0.08, 0.17, 0.12 * lado))
		var pele := Modelos.placa(PackedVector2Array([Vector2(0.06, 0), Vector2(0.12, 0.42), Vector2(-0.12, 0.74), Vector2(-0.2, 0.5), Vector2(-0.4, 0.56), Vector2(-0.38, 0.32), Vector2(-0.5, 0.24), Vector2(-0.3, 0.04)]), 0.012)
		Modelos.malha(asa, pele, Modelos.liso(Color("8c2338")))
		for par: Array in [[Vector2(0.06, 0), Vector2(0.12, 0.42), 0.022], [Vector2(0.12, 0.42), Vector2(-0.12, 0.74), 0.016], [Vector2(0.12, 0.42), Vector2(-0.4, 0.56), 0.012], [Vector2(0.1, 0.3), Vector2(-0.5, 0.24), 0.011]]:
			var d: Vector2 = par[1] - par[0]
			var m: Vector2 = (par[0] + par[1]) / 2
			Modelos.malha(asa, Modelos.cone(par[2], par[2] * 0.6, d.length(), 8), escuro, Vector3(m.x, m.y, 0), Vector3(0, 0, d.angle() - PI / 2))
		_asas.append(asa)
	_rabo(tronco, Vector3(-0.36, 0.02, 0), 6, 0.13, 0.15, escama)
	Modelos.malha(_cauda.back(), Modelos.prisma(0.16, 0.18, 0.03), escuro, Vector3(-0.2, 0, 0), Vector3(PI / 2, 0, PI / 2))
	altura = 1.75


## Cauda em gomos, cada um preso ao anterior.
func _rabo(pai: Node3D, base: Vector3, gomos: int, raio: float, passo: float, material: Material) -> void:
	for i in gomos:
		var gomo := _pivo(pai, base if i == 0 else Vector3(-passo, 0, 0))
		var r := raio * (1.0 - 0.8 * i / gomos)
		Modelos.malha(gomo, Modelos.capsula(r, passo + r * 2), material, Vector3(-passo / 2, 0, 0), Vector3(0, 0, PI / 2))
		_cauda.append(gomo)
		pai = gomo


# --- Movimento ---

func _ir_para(pose: Dictionary, tempo: float, tipo := Tween.TRANS_SINE, suave := Tween.EASE_IN_OUT) -> Tween:
	if _pescoco == null:
		return super(pose, tempo, tipo, suave)
	var alvo := _repouso.merged(pose, true)
	# Braço erguido vira cabeça erguida; tronco para a frente vira bote.
	var erguido: float = maxf(alvo.ombro_d - _repouso.ombro_d, 0.0)
	var destino := [[_tronco, Vector3(0, alvo.giro * 0.5, alvo.tronco * 0.45)],
		[_pescoco, Vector3(0, 0, clampf(erguido * 0.16, 0.0, 0.4) + alvo.tronco * 1.1)],
		[_boca, Vector3(0, 0, -clampf(erguido * 0.45, 0.0, 0.65))]]
	if tempo <= 0.0:
		for par: Array in destino:
			par[0].rotation = par[1]
		return null
	if _pose != null:
		_pose.kill()
	_pose = _tween().set_parallel().set_trans(tipo).set_ease(suave)
	for par: Array in destino:
		_pose.tween_property(par[0], "rotation", par[1], tempo)
	return _pose


func _process(delta: float) -> void:
	super(delta)
	if caida:
		return
	for i in _cauda.size():
		_cauda[i].rotation.y = 0.16 * sin(_tempo * 1.8 - i * 0.7)
		_cauda[i].rotation.z = (0.5 if i == 0 else -0.12) if _asas.is_empty() else (0.3 if i == 0 else -0.1)
	for i in _asas.size():
		var lado := -1.0 if i == 0 else 1.0
		_asas[i].rotation.x = lado * (0.75 + 0.1 * sin(_tempo * 1.6) + 0.45 * sin(_tempo * 13.0) * _marcha)
	if _pescoco == null:
		return
	# Trote: as patas em diagonal andam juntas.
	for i in 4:
		var s := sin(_tempo * 13.0) * (1.0 if i in [0, 3] else -1.0)
		_pernas[i].rotation.z = s * 0.6 * _marcha + (0.1 if i < 2 else -0.2)
		_joelhos[i].rotation.z = -maxf(0.0, -s) * 0.8 * _marcha + (-0.15 if i < 2 else 0.35)


func tombar() -> void:
	if _pescoco == null:
		await super()
		return
	mostrar_condicoes([])
	_ir_para({"tronco": -0.4}, 0.25)
	var t := _tween()
	t.tween_interval(0.25)
	t.tween_callback(func() -> void: caida = true)
	t.tween_property(_corpo, "rotation:x", PI / 2, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_corpo, "position:y", 0.15 * _porte.scale.y, 0.35)
	t.parallel().tween_property(_corpo, "position:z", -0.4 * _porte.scale.y, 0.35)
	t.tween_interval(0.5)
	await t.finished


## Desaba em uma pilha e se ergue de novo.
func remontar() -> void:
	var t := _tween()
	t.tween_property(_porte, "scale:y", 0.12, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.45)
	t.tween_property(_porte, "scale:y", _porte.scale.y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
