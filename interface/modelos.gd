class_name Modelos
## Malhas e materiais feitos em código, usados pelos bonecos, pelo cenário e pelos efeitos.

static var _guardados := {}


# --- Materiais ---

static func textura(nome: String) -> Texture2D:
	if not _guardados.has(nome):
		var imagem: Image = (load("res://arte/texturas/%s.png" % nome) as Texture2D).get_image()
		imagem.generate_mipmaps()
		_guardados[nome] = ImageTexture.create_from_image(imagem)
	return _guardados[nome]


static func liso(cor: Color, aspereza := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = aspereza
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func metal(cor := Color("8e98a6")) -> StandardMaterial3D:
	var m := liso(cor, 0.35)
	m.metallic = 0.45
	m.metallic_specular = 0.7
	return m


static func texturizado(nome: String, cor := Color.WHITE, escala := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = textura(nome)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * escala
	m.roughness = 0.9
	return m


static func brilho(cor: Color, forca := 1.0) -> StandardMaterial3D:
	var m := liso(cor, 0.4)
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = forca
	return m


# --- Malhas ---

static func malha(pai: Node3D, forma: Mesh, material: Material, pos := Vector3.ZERO, giro := Vector3.ZERO, escala := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forma
	m.material_override = material
	m.position = pos
	m.rotation = giro
	m.scale = escala
	pai.add_child(m)
	return m


static func caixa(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func esfera(raio: float, lados := 24) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio * 2
	m.radial_segments = lados
	m.rings = lados / 2
	return m


static func capsula(raio: float, altura: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = raio
	m.height = altura
	m.radial_segments = 16
	m.rings = 4
	return m


static func cone(base: float, topo: float, altura: float, lados := 16) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = base
	m.top_radius = topo
	m.height = altura
	m.radial_segments = lados
	m.rings = 1
	return m


static func toro(interno: float, externo: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = interno
	m.outer_radius = externo
	return m


static func prisma(x: float, y: float, z: float) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(x, y, z)
	return m


## Gira um perfil (raio, altura) em torno do eixo vertical, entre dois ângulos.
static func torno(perfil: Array, lados := 28, inicio := 0.0, fim := TAU) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normais: Array[Vector2] = []
	for i in perfil.size() - 1:
		var d: Vector2 = perfil[i + 1] - perfil[i]
		normais.append(Vector2(d.y, -d.x).normalized())
	for i in normais.size():
		var baixo := normais[i]
		var cima := normais[i]
		if i > 0 and normais[i - 1].dot(normais[i]) > 0.6:
			baixo = (normais[i - 1] + normais[i]).normalized()
		if i < normais.size() - 1 and normais[i + 1].dot(normais[i]) > 0.6:
			cima = (normais[i + 1] + normais[i]).normalized()
		for lado in lados:
			var a := lerpf(inicio, fim, float(lado) / lados)
			var b := lerpf(inicio, fim, float(lado + 1) / lados)
			for canto: Array in [[perfil[i], baixo, a], [perfil[i + 1], cima, b], [perfil[i + 1], cima, a],
					[perfil[i], baixo, a], [perfil[i], baixo, b], [perfil[i + 1], cima, b]]:
				var giro := Vector3(cos(canto[2]), 1, sin(canto[2]))
				st.set_normal(Vector3(canto[1].x, canto[1].y, canto[1].x) * giro)
				st.add_vertex(Vector3(canto[0].x, canto[0].y, canto[0].x) * giro)
	return st.commit()


## Placa plana com o contorno dado no plano XY, para lâminas e estandartes.
static func placa(contorno: PackedVector2Array, espessura := 0.02) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := Geometry2D.triangulate_polygon(contorno)
	for lado: float in [-1.0, 1.0]:
		st.set_normal(Vector3(0, 0, lado))
		for i in faces:
			st.add_vertex(Vector3(contorno[i].x, contorno[i].y, lado * espessura / 2))
	for i in contorno.size():
		var a := contorno[i]
		var b := contorno[(i + 1) % contorno.size()]
		var n := (b - a).orthogonal().normalized()
		st.set_normal(Vector3(n.x, n.y, 0))
		for v: Vector3 in [Vector3(a.x, a.y, -1), Vector3(b.x, b.y, -1), Vector3(b.x, b.y, 1), Vector3(a.x, a.y, -1), Vector3(b.x, b.y, 1), Vector3(a.x, a.y, 1)]:
			st.add_vertex(v * Vector3(1, 1, espessura / 2))
	return st.commit()


# --- Armas e escudos ---

## Armas corpo a corpo apontam para +Y. Arcos e bestas disparam para +X. A mão fica na origem.
static func arma(id: String) -> Node3D:
	var no := Node3D.new()
	var aco := metal(Color("b9c3cf"))
	var ferro := metal(Color("6d7580"))
	var ouro := metal(Color("c79a45"))
	var madeira := texturizado("madeira", Color(1.1, 1.0, 0.9), 3.0)
	match id:
		"espada", "adaga":
			var c := 0.62 if id == "espada" else 0.3
			malha(no, placa([Vector2(-0.035, 0.07), Vector2(0.035, 0.07), Vector2(0.03, c), Vector2(0, c + 0.09), Vector2(-0.03, c)], 0.022), aco)
			malha(no, caixa(0.2 if id == "espada" else 0.14, 0.03, 0.045), ouro, Vector3(0, 0.06, 0))
			malha(no, cone(0.02, 0.02, 0.15), liso(Color("4a2c1c")), Vector3(0, -0.02, 0))
			malha(no, esfera(0.032, 12), ouro, Vector3(0, -0.11, 0))
		"machado":
			malha(no, cone(0.022, 0.022, 0.85), madeira, Vector3(0, 0.2, 0))
			malha(no, placa([Vector2(0, 0.43), Vector2(0.1, 0.45), Vector2(0.24, 0.35), Vector2(0.27, 0.5), Vector2(0.24, 0.66), Vector2(0.1, 0.56), Vector2(0, 0.58)], 0.035), aco)
			malha(no, prisma(0.12, 0.12, 0.03), ferro, Vector3(-0.07, 0.5, 0), Vector3(0, 0, PI / 2))
		"martelo":
			malha(no, cone(0.024, 0.024, 0.9), madeira, Vector3(0, 0.2, 0))
			malha(no, caixa(0.36, 0.2, 0.2), ferro, Vector3(0, 0.62, 0))
			for lado: float in [-1.0, 1.0]:
				malha(no, caixa(0.05, 0.23, 0.23), ouro, Vector3(0.16 * lado, 0.62, 0))
		"lanca_goblin":
			malha(no, cone(0.018, 0.022, 0.7), madeira, Vector3(0, -0.05, 0), Vector3(0, 0, 0.05))
			malha(no, cone(0.016, 0.018, 0.6), madeira, Vector3(-0.005, 0.55, 0), Vector3(0, 0, -0.04))
			malha(no, placa([Vector2(-0.02, 0.8), Vector2(0.07, 0.88), Vector2(0.03, 0.93), Vector2(0.01, 1.1), Vector2(-0.05, 0.92)], 0.025), ferro)
			malha(no, cone(0.032, 0.032, 0.08), liso(Color("7d211b")), Vector3(0.01, 0.8, 0))
		"lamina_ossea":
			var osso := liso(Color("e6dcc3"), 0.6)
			malha(no, placa([Vector2(-0.03, 0.05), Vector2(0.04, 0.05), Vector2(0.075, 0.35), Vector2(0.05, 0.75), Vector2(-0.01, 0.45), Vector2(-0.07, 0.4), Vector2(-0.025, 0.33), Vector2(-0.075, 0.24), Vector2(-0.03, 0.2)], 0.03), osso)
			malha(no, cone(0.022, 0.022, 0.18), liso(Color("4a2c1c")), Vector3(0, -0.03, 0))
			malha(no, esfera(0.035, 10), brilho(Color("d65cff"), 1.4), Vector3(0, 0.07, 0))
		"cutelo":
			malha(no, placa([Vector2(-0.04, 0.1), Vector2(0.05, 0.1), Vector2(0.15, 0.2), Vector2(0.16, 0.55), Vector2(0.09, 0.64), Vector2(-0.05, 0.6)], 0.03), aco)
			malha(no, cone(0.026, 0.026, 0.24), liso(Color("4a2c1c")), Vector3(0, 0, 0))
		"cajado_osso":
			malha(no, cone(0.022, 0.018, 1.05), madeira, Vector3(0, 0.05, 0))
			malha(no, esfera(0.075, 14), liso(Color("e6dcc3"), 0.6), Vector3(0, 0.62, 0))
			malha(no, esfera(0.04, 10), brilho(Color("d65cff"), 1.8), Vector3(0.05, 0.62, 0))
			for lado: float in [-1.0, 1.0]:
				malha(no, cone(0.018, 0.002, 0.14, 6), liso(Color("e6dcc3")), Vector3(0, 0.7, 0.06 * lado), Vector3(0.5 * lado, 0, 0))
		"clava":
			malha(no, torno([Vector2(0.028, -0.2), Vector2(0.035, 0.1), Vector2(0.08, 0.35), Vector2(0.11, 0.6), Vector2(0.08, 0.72), Vector2(0, 0.74)], 14), madeira)
			for i in 6:
				var lugar := Vector3(0.1, 0.42 + 0.12 * (i % 3), 0).rotated(Vector3.UP, TAU * i / 6)
				malha(no, cone(0.022, 0.002, 0.09, 6), ferro, lugar * Vector3(1.2, 1, 1.2), Vector3(0, -lugar.signed_angle_to(Vector3(1, lugar.y, 0), Vector3.UP), -PI / 2))
		"lanca":
			malha(no, cone(0.02, 0.02, 1.35), madeira, Vector3(0, 0.2, 0))
			malha(no, placa([Vector2(0, 0.86), Vector2(0.055, 0.92), Vector2(0, 1.12), Vector2(-0.055, 0.92)], 0.025), aco)
			malha(no, cone(0.03, 0.03, 0.06), ouro, Vector3(0, 0.86, 0))
		"arco_curto", "arco_longo", "arco_goblin":
			var alto := 0.52 if id == "arco_longo" else 0.36
			var antes := Vector2(-0.12, -alto)
			for i in range(1, 13):
				var f := i / 6.0 - 1.0
				var atual := Vector2(0.06 - 0.18 * f * f, alto * f)
				var d := atual - antes
				malha(no, cone(0.018, 0.018, d.length() + 0.01, 8), madeira, Vector3((antes.x + atual.x) / 2, (antes.y + atual.y) / 2, 0), Vector3(0, 0, d.angle() - PI / 2))
				antes = atual
			malha(no, cone(0.004, 0.004, alto * 2, 5), liso(Color("e8dfc8")), Vector3(-0.12, 0, 0))
			malha(no, cone(0.026, 0.026, 0.12), liso(Color("4a2c1c")), Vector3(0.06, 0, 0))
		"besta_leve", "besta_pesada":
			var g := 1.0 if id == "besta_leve" else 1.25
			malha(no, caixa(0.52 * g, 0.05, 0.05), madeira, Vector3(0.12, 0.04, 0))
			for lado: float in [-1.0, 1.0]:
				malha(no, caixa(0.03, 0.03, 0.25 * g), madeira if g == 1.0 else ferro, Vector3(0.3 * g, 0.05, 0.11 * lado * g), Vector3(0, 0.35 * lado, 0))
				malha(no, caixa(0.3 * g, 0.006, 0.006), liso(Color("e8dfc8")), Vector3(0.16 * g, 0.06, 0.11 * lado * g), Vector3(0, -0.72 * lado, 0))
			malha(no, caixa(0.4 * g, 0.012, 0.012), aco, Vector3(0.2, 0.075, 0))
		"cajado":
			malha(no, cone(0.024, 0.02, 1.15), madeira, Vector3(0, 0.05, 0))
			for i in 3:
				malha(no, caixa(0.018, 0.16, 0.018), madeira, Vector3(0.05, 0.67, 0).rotated(Vector3.UP, TAU * i / 3), Vector3(0, -TAU * i / 3, 0) + Vector3(0, 0, 0.15))
	return no


## Escudos ficam de frente para +X.
static func escudo(id: String, cor: Color) -> Node3D:
	var no := Node3D.new()
	var ouro := metal(Color("c79a45"))
	match id:
		"escudo_madeira":
			malha(no, cone(0.24, 0.24, 0.035, 28), texturizado("madeira", Color.WHITE, 2.0), Vector3.ZERO, Vector3(0, 0, PI / 2))
			malha(no, toro(0.215, 0.25), metal(Color("7b838e")), Vector3.ZERO, Vector3(0, 0, PI / 2))
			malha(no, esfera(0.065, 16), metal(Color("9aa3ae")), Vector3(0.02, 0, 0))
		"escudo_torre":
			malha(no, caixa(0.04, 0.66, 0.4), liso(cor.darkened(0.25), 0.6))
			for lado: float in [-1.0, 1.0]:
				malha(no, caixa(0.055, 0.68, 0.035), ouro, Vector3(0, 0, 0.19 * lado))
				malha(no, caixa(0.055, 0.035, 0.41), ouro, Vector3(0, 0.33 * lado, 0))
			malha(no, caixa(0.055, 0.5, 0.045), ouro)
			malha(no, caixa(0.056, 0.045, 0.28), ouro, Vector3(0, 0.08, 0))
		"broquel_runico":
			malha(no, cone(0.2, 0.2, 0.035, 28), liso(Color("3b2a5c"), 0.5), Vector3.ZERO, Vector3(0, 0, PI / 2))
			malha(no, toro(0.18, 0.21), metal(Color("cfd8e6")), Vector3.ZERO, Vector3(0, 0, PI / 2))
			malha(no, toro(0.1, 0.115), brilho(Color("a77bff"), 1.5), Vector3(0.02, 0, 0), Vector3(0, 0, PI / 2))
			malha(no, esfera(0.045, 16), brilho(Color("c9a8ff"), 1.5), Vector3(0.025, 0, 0))
		"escudo_espelhado":
			malha(no, cone(0.27, 0.27, 0.03, 8), ouro, Vector3.ZERO, Vector3(0, 0, PI / 2))
			var espelho := metal(Color("dcebff"))
			espelho.roughness = 0.12
			malha(no, cone(0.235, 0.235, 0.045, 8), espelho, Vector3.ZERO, Vector3(0, 0, PI / 2))
			malha(no, esfera(0.04, 16), brilho(Color("8fc4ff"), 1.5), Vector3(0.025, 0, 0))
		"orbe_protetor":
			malha(no, esfera(0.085), brilho(Color("a77bff"), 1.8), Vector3(0.05, 0.04, 0))
			malha(no, toro(0.135, 0.15), ouro, Vector3(0.05, 0.04, 0), Vector3(0.5, 0, PI / 2))
			malha(no, toro(0.16, 0.172), metal(Color("cfd8e6")), Vector3(0.05, 0.04, 0), Vector3(-0.6, 0.4, 0.3))
		_:
			var forma := func(k: float) -> PackedVector2Array:
				var pontos := PackedVector2Array()
				for q: Vector2 in [Vector2(-0.2, 0.22), Vector2(0, 0.26), Vector2(0.2, 0.22), Vector2(0.19, 0.0), Vector2(0.12, -0.17), Vector2(0, -0.29), Vector2(-0.12, -0.17), Vector2(-0.19, 0.0)]:
					pontos.append(q * k)
				return pontos
			malha(no, placa(forma.call(1.12), 0.03), ouro, Vector3.ZERO, Vector3(0, PI / 2, 0))
			malha(no, placa(forma.call(1.0), 0.05), liso(cor.darkened(0.2), 0.5), Vector3.ZERO, Vector3(0, PI / 2, 0))
			malha(no, caixa(0.06, 0.4, 0.045), ouro)
			malha(no, caixa(0.06, 0.045, 0.3), ouro, Vector3(0, 0.06, 0))
	return no
