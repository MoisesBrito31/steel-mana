class_name Boneco
extends Node3D
## Um combatente articulado. A frente é +X. Só representa o personagem; quem decide é o motor.
##
## Ombros, cotovelos, quadris e joelhos são pivôs: girar +Z leva o membro para a frente.

var p: Personagem
var classe := "soldado"
var altura := 1.32
## Vida mostrada na barra. Muda junto com a animação do golpe.
var vida := 0.0
## Parte da barra que acabou de ser perdida: some um pouco depois.
var rastro := 0.0
## Ícones sobre o boneco: {id, valor, texto}.
var estados: Array = []
## Quanto a barra saiu do lugar para não cobrir outra.
var desvio := Vector2.ZERO
var caida := false
var retrato: Texture2D

var _corpo := Node3D.new()
var _tronco := Node3D.new()
var _cabeca := Node3D.new()
var _ombros: Array[Node3D] = []
var _cotovelos: Array[Node3D] = []
var _maos: Array[Node3D] = []
var _pernas: Array[Node3D] = []
var _joelhos: Array[Node3D] = []
var _capa: Node3D
var _cristal: MeshInstance3D
var _pecas_armadura: Array[Node3D] = []
var _escudo: Node3D
## Formato da armadura. As arcanas reaproveitam o das físicas, com prata e runas.
var _molde := ""
var _repouso := {}
var _marcas := {}
var _tempo := randf() * 6.0
var _marcha := 0.0
var _pose: Tween


## tipo: "soldado" ou "mago". O equipamento vem do personagem.
static func criar(personagem: Personagem, tipo: String) -> Boneco:
	var b: Boneco = Boneco.new() if personagem.monstro == "" else Monstro.new()
	b.p = personagem
	b.classe = tipo
	b.vida = personagem.vida
	b.rastro = b.vida
	b._montar()
	return b


# --- Construção ---

func _montar() -> void:
	var cor := (Color("2b4f80") if p.time == 0 else Color("7d211b"))
	var pele := Modelos.liso(Color("d9a679") if p.time == 0 else Color("b97f58"))
	var couro := Modelos.liso(Color("4e3220"))
	var tecido := Modelos.texturizado("ruido", cor.lightened(0.18), 2.2)
	var malha_ferro := Modelos.texturizado("pedra", Color("8b95a3"), 9.0)
	malha_ferro.metallic = 0.4
	malha_ferro.roughness = 0.5
	var aco := Modelos.metal(Color("aeb8c4"))
	var ouro := Modelos.metal(Color("c79a45"))
	_molde = {"cota_de_prata": "cota_de_malha", "placas_runicas": "placas"}.get(p.armadura, p.armadura)
	if _molde != p.armadura:
		malha_ferro.albedo_color = Color("dfe8ff")
		aco = Modelos.metal(Color("8f86c9"))
	var mago := classe == "mago"
	add_child(_corpo)
	var quadril := Node3D.new()
	quadril.position.y = 0.46
	_corpo.add_child(quadril)
	var perna_mat: Material = {"placas": aco, "cota_de_malha": malha_ferro}.get(_molde, Modelos.liso(Color("5b4a38")))
	for lado: float in [-1.0, 1.0]:
		var perna := _pivo(quadril, Vector3(0, 0, 0.095 * lado))
		Modelos.malha(perna, Modelos.capsula(0.07, 0.29), perna_mat, Vector3(0, -0.1, 0))
		var joelho := _pivo(perna, Vector3(0, -0.21, 0))
		Modelos.malha(joelho, Modelos.capsula(0.058, 0.25), perna_mat, Vector3(0, -0.09, 0))
		Modelos.malha(joelho, Modelos.cone(0.075, 0.07, 0.15), couro, Vector3(0, -0.13, 0))
		Modelos.malha(joelho, Modelos.capsula(0.058, 0.21), couro, Vector3(0.045, -0.205, 0), Vector3(0, 0, PI / 2))
		_pernas.append(perna)
		_joelhos.append(joelho)
	quadril.add_child(_tronco)
	_tronco.position.y = 0.02
	var peito: Array = [Vector2(0.15, -0.04), Vector2(0.155, 0.06), Vector2(0.18, 0.2), Vector2(0.195, 0.32), Vector2(0.17, 0.4), Vector2(0.06, 0.45), Vector2(0, 0.45)]
	var chato := Vector3(0.78, 1, 1)
	Modelos.malha(_tronco, Modelos.torno(peito), tecido, Vector3.ZERO, Vector3.ZERO, chato)
	if mago:
		var manto := Modelos.malha(_tronco, Modelos.torno([Vector2(0.33, -0.44), Vector2(0.3, -0.36), Vector2(0.2, -0.05), Vector2(0.165, 0.08)]), tecido)
		manto.scale = Vector3(0.95, 1, 1)
		Modelos.malha(_tronco, Modelos.torno([Vector2(0.335, -0.445), Vector2(0.322, -0.39)]), ouro, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1, 1))
		Modelos.malha(_tronco, Modelos.torno([Vector2(0.235, 0.27), Vector2(0.2, 0.38), Vector2(0.08, 0.46)]), Modelos.liso(cor.darkened(0.35)), Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1, 1))
	else:
		Modelos.malha(_tronco, Modelos.torno([Vector2(0.23, -0.2), Vector2(0.17, -0.02), Vector2(0.155, 0.05)]), tecido, Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1, 1))
	Modelos.malha(_tronco, Modelos.torno([Vector2(0.17, 0.0), Vector2(0.18, 0.03), Vector2(0.172, 0.06)]), couro, Vector3.ZERO, Vector3.ZERO, Vector3(0.83, 1, 1.02))
	Modelos.malha(_tronco, Modelos.caixa(0.02, 0.06, 0.07), ouro, Vector3(0.15, 0.03, 0))
	if CorposDB.protege(CorposDB.ARMADURAS.get(p.armadura, {}), true):
		_runas(ouro)
	_vestir(peito, chato, couro, malha_ferro, aco, ouro, cor)
	_criar_cabeca(pele, tecido, couro, malha_ferro, aco, ouro, cor)

	var manga: Material = {"placas": aco, "cota_de_malha": malha_ferro}.get(_molde, tecido)
	for lado: float in [-1.0, 1.0]:
		var ombro := _pivo(_tronco, Vector3(0, 0.36, 0.215 * lado))
		Modelos.malha(ombro, Modelos.capsula(0.06, 0.23), manga, Vector3(0, -0.08, 0))
		var cotovelo := _pivo(ombro, Vector3(0, -0.17, 0))
		Modelos.malha(cotovelo, Modelos.capsula(0.048, 0.2), manga if _molde != "" else pele, Vector3(0, -0.07, 0))
		if mago:
			Modelos.malha(cotovelo, Modelos.cone(0.105, 0.05, 0.17), tecido, Vector3(0, -0.07, 0))
		else:
			Modelos.malha(cotovelo, Modelos.cone(0.052, 0.062, 0.1), couro if _molde != "placas" else aco, Vector3(0, -0.1, 0))
		var mao := _pivo(cotovelo, Vector3(0, -0.175, 0))
		Modelos.malha(mao, Modelos.esfera(0.05, 14), pele if _molde != "placas" else aco)
		_ombros.append(ombro)
		_cotovelos.append(cotovelo)
		_maos.append(mao)
	_empunhar(cor)
	if not mago:
		_capa = _pivo(_tronco, Vector3(-0.03, 0.4, 0))
		var pano := Modelos.liso(cor.darkened(0.3))
		Modelos.malha(_capa, Modelos.torno([Vector2(0.31, -0.7), Vector2(0.27, -0.45), Vector2(0.21, -0.12), Vector2(0.15, 0.02)], 16, PI * 0.62, PI * 1.38), pano)
	_ir_para(_repouso, 0.0)


func _pivo(pai: Node3D, pos: Vector3) -> Node3D:
	var no := Node3D.new()
	no.position = pos
	pai.add_child(no)
	return no


func _vestir(peito: Array, chato: Vector3, couro: Material, malha_ferro: Material, aco: Material, ouro: Material, cor: Color) -> void:
	var por := func(forma: Mesh, material: Material, pos := Vector3.ZERO, escala := Vector3.ONE) -> void:
		_pecas_armadura.append(Modelos.malha(_tronco, forma, material, pos, Vector3.ZERO, escala))
	match _molde:
		"couro_reforcado":
			por.call(Modelos.torno(peito.map(func(q: Vector2) -> Vector2: return Vector2(q.x * 1.08, q.y)).slice(1, 6)), Modelos.texturizado("ruido", Color("8a5a36"), 3.0), Vector3.ZERO, chato)
			for i in 3:
				por.call(Modelos.torno([Vector2(0.185 + 0.012 * i, 0.1 + 0.09 * i), Vector2(0.192 + 0.012 * i, 0.125 + 0.09 * i)]), couro, Vector3.ZERO, Vector3(0.83, 1, 1.02))
			for lado: float in [-1.0, 1.0]:
				por.call(Modelos.esfera(0.09, 16), Modelos.liso(Color("6a4228")), Vector3(0, 0.37, 0.21 * lado), Vector3(1, 0.75, 1))
		"cota_de_malha":
			por.call(Modelos.torno([Vector2(0.24, -0.23), Vector2(0.185, -0.02), Vector2(0.17, 0.06), Vector2(0.2, 0.2), Vector2(0.212, 0.33), Vector2(0.18, 0.41), Vector2(0.07, 0.46)]), malha_ferro, Vector3.ZERO, Vector3(0.84, 1, 1.02))
			por.call(Modelos.caixa(0.37, 0.62, 0.2), Modelos.liso(cor), Vector3(0, 0.08, 0), Vector3(1.02, 1, 1))
			por.call(Modelos.caixa(0.385, 0.05, 0.12), ouro, Vector3(0, 0.24, 0))
			por.call(Modelos.caixa(0.385, 0.2, 0.035), ouro, Vector3(0, 0.22, 0))
		"placas":
			por.call(Modelos.torno(peito.map(func(q: Vector2) -> Vector2: return Vector2(q.x * 1.17, q.y)).slice(1, 6)), aco, Vector3.ZERO, chato)
			por.call(Modelos.torno([Vector2(0.26, -0.18), Vector2(0.24, -0.08), Vector2(0.2, 0.0), Vector2(0.18, 0.07)]), aco, Vector3.ZERO, Vector3(0.87, 1, 1.02))
			por.call(Modelos.caixa(0.03, 0.26, 0.03), ouro, Vector3(0.165, 0.24, 0))
			for lado: float in [-1.0, 1.0]:
				por.call(Modelos.esfera(0.125, 20), aco, Vector3(0, 0.38, 0.23 * lado), Vector3(1, 0.8, 1))
				por.call(Modelos.toro(0.1, 0.122), ouro, Vector3(0, 0.36, 0.235 * lado))


## Detalhes luminosos das armaduras arcanas. Somem quando ela quebra.
func _runas(ouro: Material) -> void:
	var luz := Modelos.brilho(Color("a77bff"), 1.6)
	var por := func(forma: Mesh, material: Material, pos: Vector3, giro := Vector3.ZERO, escala := Vector3.ONE) -> void:
		_pecas_armadura.append(Modelos.malha(_tronco, forma, material, pos, giro, escala))
	por.call(Modelos.toro(0.05, 0.066), ouro, Vector3(0.215, 0.26, 0), Vector3(0, 0, PI / 2))
	por.call(Modelos.esfera(0.045, 16), luz, Vector3(0.21, 0.26, 0))
	if _molde == "manto_runico":
		por.call(Modelos.torno([Vector2(0.27, 0.22), Vector2(0.235, 0.36), Vector2(0.1, 0.46)]), Modelos.liso(Color("3b2a5c")), Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1, 1))
		por.call(Modelos.torno([Vector2(0.278, 0.215), Vector2(0.272, 0.24)]), luz, Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1, 1))
	else:
		for lado: float in [-1.0, 1.0]:
			por.call(Modelos.esfera(0.035, 12), luz, Vector3(0.06, 0.45, 0.25 * lado))


func _criar_cabeca(pele: Material, tecido: Material, couro: Material, malha_ferro: Material, aco: Material, ouro: Material, cor: Color) -> void:
	_tronco.add_child(_cabeca)
	_cabeca.position.y = 0.46
	var escuro := Modelos.liso(Color("1d130d"))
	Modelos.malha(_cabeca, Modelos.cone(0.06, 0.055, 0.1), pele)
	Modelos.malha(_cabeca, Modelos.esfera(0.14), pele, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3(0.98, 1.08, 0.94))
	Modelos.malha(_cabeca, Modelos.esfera(0.028, 10), pele, Vector3(0.142, 0.125, 0))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(_cabeca, Modelos.esfera(0.019, 10), escuro, Vector3(0.124, 0.165, 0.052 * lado))
		Modelos.malha(_cabeca, Modelos.caixa(0.02, 0.014, 0.05), escuro, Vector3(0.126, 0.2, 0.052 * lado), Vector3(0.25 * lado, 0, 0))
	if classe == "mago":
		var branca := Modelos.liso(Color("e6e0d2"))
		Modelos.malha(_cabeca, Modelos.torno([Vector2(0.0, -0.24), Vector2(0.05, -0.14), Vector2(0.09, 0.0), Vector2(0.1, 0.09), Vector2(0.06, 0.12)], 16), branca, Vector3(0.06, 0, 0), Vector3(0, 0, 0.22), Vector3(0.75, 1, 1))
		Modelos.malha(_cabeca, Modelos.capsula(0.022, 0.13), branca, Vector3(0.14, 0.095, 0), Vector3(PI / 2, 0, 0))
		Modelos.malha(_cabeca, Modelos.torno([Vector2(0.15, 0.19), Vector2(0.15, 0.05), Vector2(0.12, -0.06)], 16, PI * 0.5, PI * 1.5), branca)
		var chapeu := _pivo(_cabeca, Vector3(-0.01, 0.215, 0))
		chapeu.rotation.z = 0.12
		var pano := Modelos.liso(cor.darkened(0.2))
		Modelos.malha(chapeu, Modelos.torno([Vector2(0.27, -0.02), Vector2(0.28, 0.0), Vector2(0.15, 0.03), Vector2(0.12, 0.12), Vector2(0.085, 0.22)], 28), pano)
		Modelos.malha(chapeu, Modelos.torno([Vector2(0.152, 0.03), Vector2(0.143, 0.075)]), ouro)
		var ponta := _pivo(chapeu, Vector3(0, 0.21, 0))
		ponta.rotation.z = 0.5
		Modelos.malha(ponta, Modelos.torno([Vector2(0.088, 0), Vector2(0.045, 0.12), Vector2(0, 0.22)], 20), pano)
		altura = 1.45
		return
	match _molde:
		"placas":
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.155, 0.0), Vector2(0.165, 0.1), Vector2(0.165, 0.24), Vector2(0.13, 0.31), Vector2(0, 0.335)]), aco)
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.168, 0.15), Vector2(0.168, 0.18)], 16, -1.1, 1.1), escuro)
			Modelos.malha(_cabeca, Modelos.caixa(0.02, 0.27, 0.025), ouro, Vector3(0.166, 0.14, 0))
			_penacho(cor, 0.32)
		"cota_de_malha":
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.17, -0.07), Vector2(0.155, 0.05), Vector2(0.155, 0.2)], 20, 0.75, TAU - 0.75), malha_ferro)
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.158, 0.19), Vector2(0.152, 0.25), Vector2(0.09, 0.34), Vector2(0, 0.38)]), aco)
			Modelos.malha(_cabeca, Modelos.caixa(0.02, 0.12, 0.028), aco, Vector3(0.155, 0.17, 0))
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.162, 0.185), Vector2(0.162, 0.215)]), ouro)
		"couro_reforcado":
			var cabelo := Modelos.liso(Color("5a3419") if p.time == 0 else Color("22160f"))
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.152, 0.02), Vector2(0.156, 0.2)], 16, 1.1, TAU - 1.1), cabelo)
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.155, 0.19), Vector2(0.15, 0.25), Vector2(0.1, 0.31), Vector2(0, 0.33)]), aco)
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.16, 0.185), Vector2(0.162, 0.22)]), couro)
			_barba(cabelo)
			_penacho(cor, 0.31)
		_:
			var cabelo := Modelos.liso(Color("7a4a22") if p.time == 0 else Color("22160f"))
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.15, 0.0), Vector2(0.158, 0.18)], 16, 1.15, TAU - 1.15), cabelo)
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.157, 0.18), Vector2(0.14, 0.26), Vector2(0.07, 0.31), Vector2(0, 0.315)]), cabelo)
			Modelos.malha(_cabeca, Modelos.torno([Vector2(0.16, 0.19), Vector2(0.16, 0.22)]), tecido)
			_barba(cabelo)


func _barba(cabelo: Material) -> void:
	Modelos.malha(_cabeca, Modelos.torno([Vector2(0.06, -0.04), Vector2(0.115, 0.02), Vector2(0.135, 0.095)], 14, -1.2, 1.2), cabelo, Vector3(0.018, 0, 0))


func _penacho(cor: Color, base: float) -> void:
	var pluma := Modelos.liso(cor.lightened(0.12))
	for i in 7:
		var f := i / 6.0
		Modelos.malha(_cabeca, Modelos.esfera(0.05 - 0.022 * f, 10), pluma, Vector3(0.06 - 0.26 * f, base + 0.05 * sin(f * PI) + 0.02 - 0.08 * f * f, 0), Vector3.ZERO, Vector3(1.2, 1, 0.55))


## Coloca arma, escudo e cajado nas mãos e define a postura de repouso.
func _empunhar(cor: Color) -> void:
	var longe := ataca_de_longe()
	var arco := p.arma.begins_with("arco")
	_repouso = {"ombro_d": 0.3, "cotovelo_d": 1.15, "ombro_e": 0.1, "cotovelo_e": 0.35, "tronco": 0.0, "giro": 0.0, "punho_d": -PI / 2, "abre": 0.18}
	# O Mago já leva um cajado na outra mão, a menos que ela esteja com o escudo.
	if p.arma != "" and not (p.arma == "cajado" and classe == "mago" and p.escudo == ""):
		var arma := Modelos.arma(p.arma)
		if p.arma == "cajado":
			_por_cristal(arma)
		arma.rotation.z = -PI / 2
		_maos[0 if arco else 1].add_child(arma)
		if p.arma in ["lanca", "cajado"]:
			_repouso.cotovelo_d = 1.27
	if longe and not arco and p.arma != "cajado":
		_repouso.ombro_d = 0.25
		_repouso.cotovelo_d = 0.95
	if arco:
		_repouso.ombro_e = 0.35
		_repouso.cotovelo_e = 0.75
		_repouso.ombro_d = 0.1
		_repouso.cotovelo_d = 0.5
	if p.escudo != "":
		_repouso.ombro_e = 0.45
		_repouso.cotovelo_e = 1.0
		_escudo = _pivo(_maos[0], Vector3(0, 0.03, 0))
		_escudo.rotation.z = -1.45
		var e := Modelos.escudo(p.escudo, cor)
		e.position = Vector3(0.07, 0, 0)
		_escudo.add_child(e)
	elif classe == "mago" and not arco:
		_repouso.ombro_e = 0.4
		_repouso.cotovelo_e = 1.0
		var cajado := Modelos.arma("cajado")
		cajado.rotation.z = -1.4
		_maos[0].add_child(cajado)
		_por_cristal(cajado)
	elif p.arma != "" and CorposDB.ARMAS[p.arma].maos == 2 and not arco:
		_repouso.ombro_e = 0.45
		_repouso.cotovelo_e = 1.2


func _por_cristal(cajado: Node3D) -> void:
	_cristal = Modelos.malha(cajado, Modelos.esfera(0.06, 8), Modelos.brilho(Estilo.TIMES[p.time].lightened(0.1), 0.7), Vector3(0, 0.71, 0), Vector3.ZERO, Vector3(1, 1.5, 1))


func ataca_de_longe() -> bool:
	return p.dados_arma().get("tipo", "") == "projetil"


# --- Poses ---

## Leva as juntas até a pose. O que não for citado volta ao repouso.
func _ir_para(pose: Dictionary, tempo: float, tipo := Tween.TRANS_SINE, suave := Tween.EASE_IN_OUT) -> Tween:
	var alvo := _repouso.merged(pose, true)
	var juntas := [[_ombros[1], "ombro_d"], [_cotovelos[1], "cotovelo_d"], [_ombros[0], "ombro_e"], [_cotovelos[0], "cotovelo_e"]]
	if tempo <= 0.0:
		for par: Array in juntas:
			par[0].rotation.z = alvo[par[1]]
		_ombros[0].rotation.x = alvo.abre
		_ombros[1].rotation.x = -alvo.abre
		return null
	if _pose != null:
		_pose.kill()
	_pose = _tween().set_parallel().set_trans(tipo).set_ease(suave)
	for par: Array in juntas:
		_pose.tween_property(par[0], "rotation:z", alvo[par[1]], tempo)
	_pose.tween_property(_ombros[0], "rotation:x", alvo.abre, tempo)
	_pose.tween_property(_ombros[1], "rotation:x", -alvo.abre, tempo)
	_pose.tween_property(_tronco, "rotation:z", alvo.tronco, tempo)
	_pose.tween_property(_tronco, "rotation:y", alvo.giro, tempo)
	# O primeiro filho é a própria mão; o segundo, a arma.
	if _maos[1].get_child_count() > 1:
		_pose.tween_property(_maos[1].get_child(1), "rotation:z", alvo.punho_d, tempo)
	return _pose


func _process(delta: float) -> void:
	delta *= Tabuleiro.velocidade
	_tempo += delta
	if caida:
		return
	var passo := sin(_tempo * 13.0)
	for i in 2:
		var s := passo * (1.0 if i == 0 else -1.0)
		_pernas[i].rotation.z = s * 0.75 * _marcha
		_joelhos[i].rotation.z = -maxf(0.0, -s) * 1.1 * _marcha - 0.15 * _marcha
	_tronco.position.y = 0.02 + 0.008 * sin(_tempo * 2.1) + absf(passo) * 0.03 * _marcha
	_cabeca.rotation.y = 0.12 * sin(_tempo * 0.7) * (1.0 - _marcha)
	if _capa != null:
		_capa.rotation.z = -0.06 - 0.03 * sin(_tempo * 1.7) - 0.4 * _marcha
	if _cristal != null:
		_cristal.scale = Vector3(1, 1.5, 1) * (1.0 + 0.1 * sin(_tempo * 3.0))
	if _marcas.has("atordoado"):
		_marcas.atordoado.rotation.y = _tempo * 3.0
	if _marcas.has("envenenado"):
		_marcas.envenenado.rotation.y = _tempo * 0.8
		_marcas.envenenado.position.y = 0.05 * sin(_tempo * 2.5)
	if _marcas.has("lento"):
		_marcas.lento.scale = Vector3.ONE * (1.0 + 0.08 * sin(_tempo * 3.0))


func topo() -> Vector3:
	return global_position + Vector3.UP * altura


func meio() -> Vector3:
	return global_position + Vector3.UP * 0.72


func _tween() -> Tween:
	return create_tween().set_speed_scale(Tabuleiro.velocidade)


# --- Animações ---

func olhar(ponto: Vector3) -> void:
	var d := ponto - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	var alvo := rotation.y + angle_difference(rotation.y, atan2(-d.z, d.x))
	_tween().tween_property(self, "rotation:y", alvo, 0.15).set_trans(Tween.TRANS_SINE)


## Caminha uma casa. parar: volta à postura ao chegar.
func andar(ponto: Vector3, parar: bool) -> void:
	olhar(ponto)
	var t := _tween()
	t.tween_property(self, "_marcha", 1.0, 0.08)
	t.parallel().tween_property(self, "position", ponto, 0.27 * maxf(1.0, position.distance_to(ponto)))
	if parar:
		_tween().tween_property(self, "_marcha", 0.0, 0.12).set_delay(0.22)
	await t.finished


func deslizar(ponto: Vector3) -> void:
	_ir_para({"tronco": 0.35, "ombro_d": 1.0, "ombro_e": 1.0}, 0.1)
	var t := _tween()
	t.tween_property(self, "position", ponto, 0.32).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	await t.finished
	_ir_para({}, 0.25)


## Arma o golpe, avança e devolve o controle no momento do impacto.
func investir(ponto: Vector3, com_escudo := false) -> void:
	olhar(ponto)
	var distancia := Vector2(ponto.x - global_position.x, ponto.z - global_position.z).length()
	var avanco := clampf(distancia - 0.85, 0.12, 0.6)
	var estoca := p.arma in ["lanca", "adaga", "lanca_goblin"]
	var pesada := p.arma in ["martelo", "machado", "clava"]
	var armar := {"ombro_d": 2.7, "cotovelo_d": 0.7, "tronco": 0.16, "giro": -0.35, "abre": 0.1}
	var bater := {"ombro_d": 0.95, "cotovelo_d": 0.15, "tronco": -0.4, "giro": 0.3, "punho_d": -PI / 2 - 0.45, "abre": 0.05}
	if pesada:
		armar.ombro_e = 2.5
		armar.cotovelo_e = 0.8
		bater.ombro_e = 1.0
		bater.cotovelo_e = 0.3
	if estoca:
		armar = {"ombro_d": -0.5, "cotovelo_d": 1.9, "tronco": 0.1, "giro": -0.5, "punho_d": -PI + 0.15}
		bater = {"ombro_d": 1.4, "cotovelo_d": 0.1, "tronco": -0.25, "giro": 0.45, "punho_d": -PI + 0.05}
	if com_escudo:
		armar = {"ombro_e": 0.0, "cotovelo_e": 1.6, "giro": 0.5, "tronco": 0.12}
		bater = {"ombro_e": 1.35, "cotovelo_e": 0.15, "giro": -0.5, "tronco": -0.35}
	var t := _tween()
	t.tween_interval(0.08)
	t.tween_callback(_ir_para.bind(armar, 0.24 if pesada else 0.17, Tween.TRANS_QUAD, Tween.EASE_OUT))
	t.tween_interval(0.28 if pesada else 0.2)
	t.tween_callback(_ir_para.bind(bater, 0.1, Tween.TRANS_QUAD, Tween.EASE_IN))
	t.tween_property(_corpo, "position:x", avanco, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	var volta := _tween()
	volta.tween_interval(0.16)
	volta.tween_callback(_ir_para.bind({}, 0.32))
	volta.tween_property(_corpo, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)


## Ergue a arma de projétil ou o cajado; devolve o controle no disparo.
func mirar(magico: bool) -> void:
	var pose := {"ombro_d": 1.45, "cotovelo_d": 0.12, "abre": 0.02}
	if magico:
		pose = {"ombro_e": 1.7, "cotovelo_e": 0.5, "ombro_d": 1.5, "cotovelo_d": 0.2, "tronco": 0.12, "abre": 0.3}
	elif p.arma.begins_with("arco"):
		pose = {"ombro_e": 1.5, "cotovelo_e": 0.07, "ombro_d": 1.45, "cotovelo_d": 2.1, "giro": 0.25, "abre": 0.0}
	_ir_para(pose, 0.2, Tween.TRANS_QUAD, Tween.EASE_OUT)
	var t := _tween()
	t.tween_interval(0.32)
	await t.finished


func disparar(magico: bool) -> void:
	var t := _tween()
	t.tween_callback(_ir_para.bind({"ombro_d": 1.6, "cotovelo_d": 0.3, "ombro_e": 1.6 if magico or p.arma.begins_with("arco") else _repouso.ombro_e, "cotovelo_e": 0.1, "tronco": -0.25 if magico else 0.15}, 0.07))
	t.tween_interval(0.25)
	t.tween_callback(_ir_para.bind({}, 0.3))


## Gesto ao jogar uma carta que não ataca.
func gesto(forte: bool) -> void:
	var t := _tween()
	t.tween_callback(_ir_para.bind({"ombro_d": 2.9, "cotovelo_d": 0.15, "tronco": 0.1} if forte else {"ombro_d": 1.3, "cotovelo_d": 0.8, "ombro_e": 1.3, "cotovelo_e": 0.8}, 0.18))
	t.tween_interval(0.4)
	t.tween_callback(_ir_para.bind({}, 0.3))


func bloquear() -> void:
	var t := _tween()
	t.tween_callback(_ir_para.bind({"ombro_e": 1.15, "cotovelo_e": 0.35, "giro": -0.3, "tronco": -0.08}, 0.12))
	t.tween_interval(0.9)
	t.tween_callback(_ir_para.bind({}, 0.3))


func tremer(forca := 0.12) -> void:
	_ir_para({"tronco": 0.2 + forca, "ombro_d": 0.8, "ombro_e": 0.8, "giro": randf_range(-0.3, 0.3)}, 0.06)
	var t := _tween()
	t.tween_property(_corpo, "position:x", -0.1 - forca * 0.6, 0.06)
	for i in 3:
		t.tween_property(_corpo, "position:z", (0.5 - i % 2) * forca * 0.5, 0.04)
	t.tween_callback(_ir_para.bind({}, 0.3))
	t.tween_property(_corpo, "position", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_SINE)


## O corpo todo acende por um instante ao ser atingido.
func piscar(cor := Color.WHITE) -> void:
	var brilho := StandardMaterial3D.new()
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brilho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brilho.albedo_color = Color(cor, 0.42)
	var malhas := _corpo.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in malhas:
		m.material_overlay = brilho
	var t := _tween()
	t.tween_property(brilho, "albedo_color:a", 0.0, 0.16).set_delay(0.03)
	t.tween_callback(func() -> void:
		for m: Variant in malhas:
			if is_instance_valid(m) and m.material_overlay == brilho:
				m.material_overlay = null)


func esquivar(origem: Vector3) -> void:
	olhar(origem)
	_ir_para({"tronco": 0.45, "giro": 0.5}, 0.09)
	var t := _tween()
	t.tween_property(_corpo, "position", Vector3(-0.15, 0, 0.38), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.14)
	t.tween_callback(_ir_para.bind({}, 0.25))
	t.tween_property(_corpo, "position", Vector3.ZERO, 0.25).set_trans(Tween.TRANS_SINE)


func tombar() -> void:
	mostrar_condicoes([])
	var t := _tween()
	t.tween_callback(_ir_para.bind({"tronco": -0.5, "ombro_d": 0.4, "ombro_e": 0.4}, 0.25))
	t.tween_property(_corpo, "position:y", -0.12, 0.28)
	t.parallel().tween_property(_joelhos[0], "rotation:z", -1.2, 0.28)
	t.parallel().tween_property(_joelhos[1], "rotation:z", -1.2, 0.28)
	t.tween_callback(func() -> void: caida = true)
	t.tween_callback(_ir_para.bind({"tronco": 0.0, "ombro_d": 2.6, "ombro_e": 0.25, "cotovelo_d": 0.2, "cotovelo_e": 0.3, "abre": 0.55}, 0.35))
	t.tween_property(_corpo, "rotation:z", PI / 2, 0.38).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_corpo, "position:y", 0.17, 0.3)
	t.parallel().tween_property(_corpo, "position:x", 0.45, 0.3)
	t.parallel().tween_property(_joelhos[0], "rotation:z", -0.2, 0.3)
	t.parallel().tween_property(_joelhos[1], "rotation:z", 0.0, 0.3)
	t.tween_interval(0.5)
	await t.finished


func comemorar() -> void:
	_ir_para({"ombro_d": 3.0, "cotovelo_d": 0.1, "ombro_e": 2.6, "cotovelo_e": 0.3, "abre": 0.3}, 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)


## A armadura ou o escudo se parte e some do boneco.
func quebrar(parte: String) -> void:
	if parte == "escudo":
		if _escudo != null:
			_escudo.queue_free()
			_escudo = null
			_repouso.ombro_e = 0.1
			_repouso.cotovelo_e = 0.35
			_ir_para({}, 0.3)
		return
	for peca in _pecas_armadura:
		peca.queue_free()
	_pecas_armadura.clear()


func mudar_vida(valor: int) -> void:
	_tween().tween_property(self, "vida", float(valor), 0.3).set_trans(Tween.TRANS_SINE)


## Some de vista até ser chamado por escalar(1).
func encolher() -> void:
	_corpo.scale = Vector3.ONE * 0.01


## Encolhe ou cresce, para o teleporte.
func escalar(valor: float) -> void:
	var t := _tween()
	t.tween_property(_corpo, "scale", Vector3(valor, 1.0 if valor == 1.0 else 1.8, valor).max(Vector3.ONE * 0.01), 0.16)
	await t.finished


func condicoes_visiveis() -> Array:
	return _marcas.keys()


func mostrar_condicoes(lista: Array) -> void:
	for nome_marca: String in _marcas.keys():
		if not nome_marca in lista:
			_marcas[nome_marca].queue_free()
			_marcas.erase(nome_marca)
	for nome_marca: String in lista:
		if _marcas.has(nome_marca):
			continue
		var marca := Node3D.new()
		add_child(marca)
		_marcas[nome_marca] = marca
		match nome_marca:
			"enraizado":
				for i in 7:
					_raiz(marca, TAU * i / 7, 0.5 + 0.18 * (i % 3))
			"atordoado":
				marca.position.y = altura + 0.08
				for i in 4:
					var estrela := Modelos.malha(marca, Modelos.prisma(0.1, 0.1, 0.04), Modelos.brilho(Estilo.DESTAQUE, 1.4), Vector3(0.26, 0, 0).rotated(Vector3.UP, TAU * i / 4))
					estrela.rotation.y = TAU * i / 4
			"envenenado":
				for i in 6:
					Modelos.malha(marca, Modelos.esfera(0.04 + 0.012 * (i % 3), 10), Modelos.brilho(Color("8fdc4a"), 0.9), Vector3(0.38, 0.25 + 0.17 * i, 0).rotated(Vector3.UP, TAU * i / 6))
			"lento":
				for i in 2:
					Modelos.malha(marca, Modelos.toro(0.4 + 0.05 * i, 0.44 + 0.05 * i), Modelos.brilho(Color("6a7dff"), 0.9), Vector3(0, 0.06 + 0.18 * i, 0))
		marca.scale = Vector3.ONE * 0.01
		_tween().tween_property(marca, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Raiz que sobe em espiral pelas pernas.
func _raiz(pai: Node3D, inicio: float, alto: float) -> void:
	var material := Modelos.liso(Color("4d6b2f"))
	var antes := Vector3.ZERO
	for i in 9:
		var f := i / 8.0
		var angulo := inicio + f * 1.6
		var raio := lerpf(0.46, 0.2, f)
		var ponto := Vector3(cos(angulo) * raio, 0.02 + f * alto, sin(angulo) * raio)
		if i > 0:
			var m := Modelos.malha(pai, Modelos.capsula(lerpf(0.045, 0.016, f), antes.distance_to(ponto) + 0.05), material, (antes + ponto) / 2)
			m.basis = Basis(Quaternion(Vector3.UP, (ponto - antes).normalized()))
		antes = ponto
