class_name Efeitos
extends Node3D
## Efeitos visuais passageiros. Cada um se remove sozinho ao terminar.

static var _ponto: GradientTexture2D


func _tween() -> Tween:
	return create_tween().set_speed_scale(Tabuleiro.velocidade)


static func textura_ponto() -> Texture2D:
	if _ponto == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		_ponto = GradientTexture2D.new()
		_ponto.gradient = g
		_ponto.width = 64
		_ponto.height = 64
		_ponto.fill = GradientTexture2D.FILL_RADIAL
		_ponto.fill_from = Vector2(0.5, 0.5)
		_ponto.fill_to = Vector2(1.0, 0.5)
	return _ponto


static func luz(cor: Color, textura := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = cor
	if textura:
		m.albedo_texture = textura_ponto()
	return m


func _forma(malha: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var m := Modelos.malha(self, malha, material, pos)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Faíscas. subir: gravidade para cima, para magia e cura.
func faiscas(pos: Vector3, cor: Color, quantidade := 24, forca := 3.0, subir := false, vida := 0.6) -> void:
	var c := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.13)
	var material := luz(Color.WHITE, true)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	c.mesh = quad
	c.position = pos
	c.amount = quantidade
	c.lifetime = vida
	c.one_shot = true
	c.explosiveness = 0.6 if subir else 1.0
	c.speed_scale = Tabuleiro.velocidade
	c.direction = Vector3.UP
	c.spread = 25.0 if subir else 180.0
	c.gravity = Vector3(0, 1.5, 0) if subir else Vector3(0, -6, 0)
	c.initial_velocity_min = forca * 0.4
	c.initial_velocity_max = forca
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.5
	if subir:
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		c.emission_sphere_radius = 0.35
	var rampa := Gradient.new()
	rampa.colors = PackedColorArray([cor.lightened(0.5), cor, Color(cor, 0)])
	rampa.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	c.color_ramp = rampa
	add_child(c)
	c.emitting = true
	_tween().tween_callback(c.queue_free).set_delay(vida * 2 + 0.2)


func clarao(pos: Vector3, cor: Color, tamanho := 1.6, tempo := 0.25) -> void:
	var quad := QuadMesh.new()
	var material := luz(cor, true)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.no_depth_test = true
	var m := _forma(quad, material, pos)
	m.scale = Vector3.ONE * tamanho * 0.4
	var t := _tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE * tamanho, tempo).set_ease(Tween.EASE_OUT)
	t.tween_property(material, "albedo_color:a", 0.0, tempo).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)


func onda(pos: Vector3, cor: Color, raio := 1.2, tempo := 0.45) -> void:
	var material := luz(cor)
	var m := _forma(Modelos.toro(0.88, 1.0), material, pos + Vector3.UP * 0.05)
	m.scale = Vector3(0.15, 0.3, 0.15)
	var t := _tween().set_parallel()
	t.tween_property(m, "scale", Vector3(raio, 0.3, raio), tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(material, "albedo_color:a", 0.0, tempo).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)


func coluna(pos: Vector3, cor: Color, tempo := 0.6) -> void:
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.42
	cilindro.bottom_radius = 0.42
	cilindro.height = 3.0
	cilindro.cap_top = false
	cilindro.cap_bottom = false
	var material := luz(Color(cor, 0.35))
	var m := _forma(cilindro, material, pos + Vector3.UP * 1.5)
	m.scale = Vector3(0.3, 1, 0.3)
	var t := _tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE, tempo * 0.5).set_ease(Tween.EASE_OUT)
	t.tween_property(material, "albedo_color:a", 0.0, tempo).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)


func cupula(pos: Vector3, cor: Color, tempo := 0.7) -> void:
	var esfera := Modelos.esfera(0.85)
	var material := luz(Color(cor, 0.0))
	material.rim_enabled = true
	var m := _forma(esfera, material, pos + Vector3.UP * 0.5)
	m.scale = Vector3.ONE * 0.6
	var t := _tween()
	t.tween_property(m, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(material, "albedo_color:a", 0.35, 0.12)
	t.tween_property(material, "albedo_color:a", 0.0, tempo - 0.18)
	t.tween_callback(m.queue_free)
	onda(pos, cor, 0.95)


## Rastro em meia-lua do golpe corpo a corpo.
func corte(de: Vector3, ate: Vector3, cor := Color("ff9a3d"), tamanho := 1.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 21:
		var f := i / 20.0
		var angulo := lerpf(-1.25, 1.25, f)
		var largura := 0.42 * sin(f * PI)
		st.set_color(Color(1.6, 1.6, 1.6, f))
		st.add_vertex(Vector3(cos(angulo), 0, sin(angulo)) * 1.0)
		st.set_color(Color(1, 1, 1, f * 0.2))
		st.add_vertex(Vector3(cos(angulo), 0, sin(angulo)) * (1.0 - largura))
	var material := luz(cor)
	var d := ate - de
	var m := _forma(st.commit(), material, ate - d.normalized() * 0.55 + Vector3.UP * 0.25)
	material.no_depth_test = true
	m.scale = Vector3.ONE * tamanho
	m.rotation = Vector3(0.45, atan2(-d.z, d.x) + 0.9, 0)
	var t := _tween().set_parallel()
	t.tween_property(m, "rotation:y", m.rotation.y - 1.5, 0.28).set_ease(Tween.EASE_OUT)
	t.tween_property(material, "albedo_color:a", 0.0, 0.36).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)


## Escolhe o rastro pelo tipo da arma.
func golpe(arma: String, de: Vector3, ate: Vector3) -> void:
	match arma:
		"martelo", "clava", "escudo":
			esmagar(ate)
		"lanca", "adaga", "lanca_goblin":
			estocada(de, ate)
		"presas", "presas_alfa":
			mordida(ate)
		"garras_dragao":
			for i in 3:
				corte(de + Vector3.UP * (0.22 * i - 0.22), ate + Vector3.UP * (0.22 * i - 0.22), Color("ff9a5a"))
		"machado", "cutelo":
			corte(de, ate, Color("ffb46a"), 1.35)
		_:
			corte(de, ate, Color("e8eef6"), 1.1)


## Pancada: poeira rente ao chão e duas ondas de choque.
func esmagar(pos: Vector3) -> void:
	var chao := Vector3(pos.x, 0.0, pos.z)
	onda(chao, Color("ffe2b0"), 1.7, 0.4)
	onda(chao, Color("b08a5c"), 1.1, 0.55)
	clarao(pos, Color("ffd9a0"), 2.0, 0.2)
	poeira(chao, 34)


func poeira(chao: Vector3, quantidade := 24) -> void:
	faiscas(chao + Vector3.UP * 0.12, Color("a89070"), quantidade, 2.8, false, 0.55)


## Perfuração: um risco fino que atravessa o alvo.
func estocada(de: Vector3, ate: Vector3) -> void:
	var d := (ate - de).normalized()
	var fim := ate + d * 0.55
	var material := luz(Color(1.6, 1.6, 1.7))
	material.no_depth_test = true
	var comprido := de.distance_to(fim)
	var m := _forma(Modelos.cone(0.075, 0.004, comprido, 8), material, (de + fim) / 2)
	m.basis = Basis(Quaternion(Vector3.UP, d))
	var t := _tween().set_parallel()
	t.tween_property(m, "scale", Vector3(0.05, 1, 0.05), 0.24).set_ease(Tween.EASE_IN)
	t.tween_property(material, "albedo_color:a", 0.0, 0.26).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)
	clarao(ate, Color("dfe8ff"), 1.3, 0.2)


## Mordida: duas fileiras de dentes que se fecham sobre o alvo.
func mordida(pos: Vector3) -> void:
	var no := Node3D.new()
	add_child(no)
	no.position = pos
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		no.rotation = camera.global_rotation
	var material := luz(Color("fff1d0"))
	material.no_depth_test = true
	var t := _tween().set_parallel()
	for lado: float in [-1.0, 1.0]:
		var fileira := Node3D.new()
		no.add_child(fileira)
		fileira.position.y = 0.62 * lado
		for i in 5:
			var alto := 0.34 if i in [1, 3] else 0.22
			var dente := Modelos.malha(fileira, Modelos.cone(0.07, 0.002, alto, 6), material, Vector3(0.17 * (i - 2), -0.05 * absf(i - 2) * lado, 0), Vector3(PI if lado > 0 else 0.0, 0, 0))
			dente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.tween_property(fileira, "position:y", 0.13 * lado, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(material, "albedo_color:a", 0.0, 0.2).set_delay(0.18)
	t.chain().tween_callback(no.queue_free)


## pedra: rocha arremessada, em arco mais alto.
func projetil(de: Vector3, ate: Vector3, cor: Color, magico: bool, pedra := false) -> void:
	var no := Node3D.new()
	add_child(no)
	no.position = de
	no.look_at_from_position(de, ate)
	if magico:
		var nucleo := Modelos.malha(no, Modelos.esfera(0.11), Modelos.brilho(cor.lightened(0.4), 2.5))
		nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif pedra:
		Modelos.malha(no, Modelos.esfera(0.19, 7), Modelos.texturizado("pedra", Color("a39c8c"), 3.0))
	else:
		var haste := Modelos.malha(no, Modelos.caixa(0.03, 0.03, 0.6), Modelos.liso(Color("b07b45")))
		var ponta := Modelos.malha(haste, PrismMesh.new(), Modelos.liso(Color("e6edf5")), Vector3(0, 0, -0.34))
		ponta.scale = Vector3(0.1, 0.14, 0.03)
		ponta.rotation.x = -PI / 2
	clarao(de, cor, 0.9, 0.18)
	var tempo := clampf(de.distance_to(ate) * 0.055, 0.12, 0.4)
	var t := _tween()
	var arco := 0.0 if magico else 0.9 if pedra else 0.35
	var ultimo := [0.0]
	t.tween_method(func(f: float) -> void:
		no.position = de.lerp(ate, f) + Vector3.UP * sin(f * PI) * arco
		if f - ultimo[0] > 0.09:
			ultimo[0] = f
			if magico:
				clarao(no.position, cor, 0.55, 0.35), 0.0, 1.0, tempo)
	await t.finished
	no.queue_free()


func feixe(de: Vector3, ate: Vector3, cor: Color) -> void:
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 1.0
	cilindro.bottom_radius = 1.0
	cilindro.height = de.distance_to(ate)
	for par: Array in [[0.22, Color(cor, 0.5)], [0.08, Color.WHITE]]:
		var material := luz(par[1])
		var m := _forma(cilindro, material, (de + ate) / 2)
		m.look_at(ate)
		m.rotate_object_local(Vector3.RIGHT, PI / 2)
		m.scale = Vector3(0.01, 1, 0.01)
		var t := _tween()
		t.tween_property(m, "scale", Vector3(par[0], 1, par[0]), 0.08)
		t.tween_property(m, "scale", Vector3(0.01, 1, 0.01), 0.35).set_ease(Tween.EASE_IN)
		t.tween_callback(m.queue_free)
	clarao(de, cor, 1.6)


func explosao(pos: Vector3, cor: Color) -> void:
	var material := luz(Color(cor, 0.6))
	var m := _forma(Modelos.esfera(1.0), material, pos)
	m.scale = Vector3.ONE * 0.1
	var t := _tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE * 1.35, 0.3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	t.tween_property(material, "albedo_color:a", 0.0, 0.4).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)
	clarao(pos, cor.lightened(0.6), 2.6, 0.3)
	onda(pos, cor, 1.9, 0.5)
	faiscas(pos, cor, 60, 5.0)


## Ao jogar uma carta que não ataca, cada tipo tem sua própria presença.
func aura(pos: Vector3, subtipo: String) -> void:
	var cor: Color = Estilo.SUBTIPOS.get(subtipo, Color.WHITE).lightened(0.15)
	match subtipo:
		"defesa":
			cupula(pos, cor)
		"melhoria":
			coluna(pos, Estilo.DESTAQUE, 0.8)
			faiscas(pos, Estilo.DESTAQUE, 30, 2.0, true, 0.8)
		"movimento", "esquiva":
			for i in 3:
				onda(pos + Vector3.UP * 0.35 * i, cor, 0.7 + 0.1 * i, 0.35 + 0.1 * i)
			faiscas(pos, cor, 16, 1.5, true)
		"reacao":
			onda(pos, cor, 0.9)
			faiscas(pos, Color("ff8a4a"), 36, 2.4, true, 0.7)
		_:
			onda(pos, cor, 1.0)
			coluna(pos, cor, 0.5)
