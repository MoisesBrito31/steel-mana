class_name Cenario
extends Node3D
## O campo de batalha em volta e sob a grade: terreno, acampamentos, árvores e obstáculos.

const TERRENO := "shader_type spatial;
uniform sampler2D grama : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D terra : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrenos : filter_linear, repeat_disable;
uniform vec2 meio;
uniform vec3 tom_grama;
uniform vec3 tom_terra;
uniform vec3 cor_agua;
uniform float secura;
varying vec3 lugar;
void vertex() { lugar = VERTEX; }
void fragment() {
	vec2 p = lugar.xz;
	float n = texture(ruido, p * 0.043).r;
	float fino = texture(ruido, p * 0.31).r;
	vec2 fora = abs(p) - meio;
	float borda = max(fora.x, fora.y);
	float pisado = 0.13 * (1.0 - smoothstep(-1.0, 3.0, borda));
	float m = smoothstep(0.47, 0.6, n + secura + pisado + (fino - 0.5) * 0.35);
	vec3 cor = mix(texture(grama, p * 0.23).rgb * 1.15 * tom_grama * 2.0, texture(terra, p * 0.27).rgb * tom_terra * 2.0, m);
	cor *= 0.5 + 0.5 * texture(ruido, p * 0.017).r;
	// Terrenos: água no vermelho, trilha no verde e pântano no azul, com beiradas irregulares.
	vec2 mapa = (p + meio + 1.0) / (2.0 * meio + 2.0);
	vec2 treme = (vec2(texture(ruido, p * 0.21).r, texture(ruido, p * 0.21 + 0.5).r) - 0.5) * 0.35 / (2.0 * meio + 2.0);
	vec3 tipo = texture(terrenos, mapa + treme).rgb * (1.0 - smoothstep(6.0, 14.0, borda));
	float caminho = smoothstep(0.38, 0.55, tipo.g);
	cor = mix(cor, texture(terra, p * 0.4).rgb * vec3(1.55, 1.35, 1.05) * (0.75 + 0.5 * fino) * mix(vec3(1.0), tom_terra * 2.0, 0.8), caminho * 0.92);
	float lama = smoothstep(0.36, 0.52, tipo.b);
	float poca = lama * smoothstep(0.5, 0.58, texture(ruido, p * 0.17 + 0.3).r + 0.03 * sin(TIME + p.x * 3.0));
	cor = mix(cor, texture(terra, p * 0.33).rgb * vec3(0.34, 0.5, 0.16), lama);
	cor = mix(cor, vec3(0.10, 0.15, 0.05), poca * 0.9);
	cor += vec3(0.05, 0.08, 0.02) * lama * (1.0 - smoothstep(0.0, 0.03, abs(tipo.b - 0.42)));
	float beira = smoothstep(0.26, 0.42, tipo.r);
	float agua = smoothstep(0.40, 0.47, tipo.r);
	cor = mix(cor, vec3(0.11, 0.085, 0.05), beira * 0.75);
	float onda = texture(ruido, p * 0.19 + vec2(0.012, 0.05) * TIME).r + texture(ruido, p * 0.27 - vec2(0.03, 0.02) * TIME).r;
	vec3 fundo = mix(cor_agua * 1.5, cor_agua * 0.7, smoothstep(0.45, 0.8, tipo.r));
	fundo += (cor_agua * 0.9 + 0.05) * smoothstep(1.05, 1.32, onda);
	fundo += vec3(0.25) * (1.0 - smoothstep(0.0, 0.05, abs(tipo.r - 0.47 - 0.015 * sin(TIME * 1.5 + p.y * 2.0))));
	cor = mix(cor, fundo, agua);
	if (borda < 0.05) {
		vec2 g = abs(fract(p + meio) - 0.5);
		float linha = smoothstep(0.462, 0.49, max(g.x, g.y));
		vec2 c = floor(p + meio);
		cor *= mod(c.x + c.y, 2.0) < 1.0 ? 1.12 : 0.88;
		cor = mix(cor, vec3(0.05, 0.035, 0.02), linha * (1.0 - 0.45 * agua) * (0.45 + 0.35 * smoothstep(-0.12, 0.0, borda)));
	}
	ALBEDO = cor;
	ROUGHNESS = mix(0.95, 0.18, max(agua, poca * 0.8));
	SPECULAR = mix(0.15, 0.5, max(agua, poca));
}"
const CAPIM := "shader_type spatial;
render_mode cull_disabled;
varying float alto;
void vertex() {
	alto = UV.y;
	vec3 lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += alto * alto * 0.07 * sin(TIME * 1.7 + lugar.x * 0.9 + lugar.z * 0.6);
}
void fragment() {
	ALBEDO = mix(vec3(0.10, 0.13, 0.05), COLOR.rgb, alto);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}"

## Aparência de cada estilo de campo. As cores do chão são multiplicadores, com 0.5 no neutro.
## "arredores": o que cerca o campo. "obstaculos": o que aparece nas casas bloqueadas.
const VISUAL := {
	"clareira": {},
	"rio": {"grama": Color(0.46, 0.55, 0.42), "agua": Color(0.07, 0.24, 0.32), "secura": -0.06, "obstaculos": ["pedras", "toco", "arbusto", "carga"]},
	"pantano": {"grama": Color(0.36, 0.36, 0.27), "terra": Color(0.36, 0.37, 0.29), "agua": Color(0.06, 0.12, 0.09), "secura": -0.08, "capim": [Color("3f4a22"), Color("6b6a35")],
		"arvores": "mortas", "obstaculos": ["arvore_morta", "toco", "pedras", "arvore_morta"],
		"ceu": [Color("4d5f56"), Color("9ba884")], "nevoa": Color("8a9678"), "densidade": 0.012, "sol": Color("dfe6b4"), "forca": 0.7, "ambiente": Color("8fa896")},
	"ruinas": {"grama": Color(0.44, 0.45, 0.4), "terra": Color(0.5, 0.5, 0.5), "agua": Color(0.06, 0.18, 0.2), "secura": 0.07, "capim": [Color("5b5f38"), Color("8d8558")],
		"arredores": "ruinas", "obstaculos": ["muro", "coluna", "muro", "coluna_caida"],
		"ceu": [Color("4b4f7c"), Color("d9a08a")], "nevoa": Color("b89aa0"), "densidade": 0.01, "sol": Color("ffc9a0"), "forca": 0.9, "ambiente": Color("9a9ac8")},
	"caverna": {"grama": Color(0.33, 0.33, 0.42), "terra": Color(0.42, 0.45, 0.54), "agua": Color(0.03, 0.16, 0.22), "secura": 0.3, "capim": [],
		"arredores": "caverna", "obstaculos": ["estalagmites", "pedras", "cristal", "estalagmites"], "brilho": Color("4ad0ff"),
		"ceu": [Color("0a0d14"), Color("1a2230")], "nevoa": Color("141b26"), "densidade": 0.018, "sol": Color("b8ccf8"), "forca": 0.85, "ambiente": Color("7088b8")},
	"covil": {"grama": Color(0.33, 0.27, 0.27), "terra": Color(0.38, 0.35, 0.36), "agua": Color(0.10, 0.09, 0.11), "secura": 0.3, "capim": [],
		"arredores": "caverna", "obstaculos": ["estalagmites", "ossada", "pedras", "cristal"], "brilho": Color("ff6a2a"),
		"ceu": [Color("1a0c0a"), Color("5a2415")], "nevoa": Color("2e1a16"), "densidade": 0.012, "sol": Color("ffc8a4"), "forca": 0.85, "ambiente": Color("a08c8c")},
}

var _visual := {}
var _mapa: Mapa
var _meio: Vector2
var _sorte := RandomNumberGenerator.new()
var _ruido := FastNoiseLite.new()
var _fogo: OmniLight3D
var _tempo := 0.0
var _panos: Array[Node3D] = []


static func criar(mapa: Mapa, ponto: Callable) -> Cenario:
	var c := Cenario.new()
	c._mapa = mapa
	c._visual = visual(mapa.estilo)
	c._meio = Vector2(mapa.tamanho) / 2
	c._sorte.seed = 20
	c._ruido.seed = 4
	c._ruido.frequency = 0.09
	c._terreno()
	c._capim(mapa, ponto)
	for casa: Vector2i in mapa.pontes:
		var ponte := c._ponte()
		ponte.position = ponto.call(casa)
		c.add_child(ponte)
	for casa: Vector2i in mapa.obstaculos:
		var semente := casa.x * 7 + casa.y * 3
		var no := c._obstaculo(semente)
		no.position = ponto.call(casa)
		c.add_child(no)
	for casa: Vector2i in mapa.terrenos:
		if mapa.terrenos[casa] == "pantano":
			var juncos := c._juncos(casa.x * 5 + casa.y * 3)
			juncos.position = ponto.call(casa)
			c.add_child(juncos)
	c._arredores()
	# Os panos de quem ficaria sobre o rio ou a trilha não chegaram a entrar.
	c._panos = c._panos.filter(func(pano: Variant) -> bool: return is_instance_valid(pano))
	return c


static func visual(estilo: String) -> Dictionary:
	return VISUAL.get(estilo, {}).merged({"grama": Color(0.5, 0.5, 0.5), "terra": Color(0.5, 0.5, 0.5), "agua": Color(0.06, 0.2, 0.27), "secura": 0.0,
		"capim": [Color("56632c"), Color("8a7d40")], "arvores": "vivas", "arredores": "acampamento", "obstaculos": ["pedras", "muro", "carga", "toco"], "brilho": Color("4ad0ff"),
		"ceu": [Color("4a6a94"), Color("e2b98a")], "nevoa": Color("c9a988"), "densidade": 0.006, "sol": Color("ffdcae"), "forca": 0.95, "ambiente": Color("93a3c8")})


func _process(delta: float) -> void:
	_tempo += delta
	if is_instance_valid(_fogo):
		_fogo.light_energy = 2.2 + 0.5 * sin(_tempo * 11.0) + 0.3 * sin(_tempo * 17.3)
	for i in _panos.size():
		_panos[i].rotation.y = 0.22 * sin(_tempo * 1.6 + i * 1.3)


## Altura do terreno: plano na grade, com colinas ao longe.
func altura(x: float, z: float) -> float:
	var fora := maxf(absf(x) - _meio.x - 0.6, absf(z) - _meio.y - 0.6)
	if fora <= 0:
		return 0.0
	var n := _ruido.get_noise_2d(x, z) * 0.5 + 0.5
	var h := smoothstep(0.0, 5.0, fora) * n * 0.7 + smoothstep(7.0, 22.0, fora) * (2.0 + n * 6.5)
	h *= 1.0 - _leito(x, z)
	# Do lado da câmera o terreno fica baixo, para não tampar a vista.
	return h * lerpf(1.0, 0.12, smoothstep(2.0, 7.0, z))


## Quanto o rio ou a trilha que sai da grade passa por este ponto, de 0 a 1.
func _leito(x: float, z: float) -> float:
	var perto := 0.0
	for casa: Vector2i in _saidas():
		var centro := Vector2(casa) + Vector2(0.5, 0.5) - _meio
		var longe := absf(x - centro.x) if casa.y in [0, _mapa.tamanho.y - 1] and signf(z) == signf(centro.y) and absf(z) > _meio.y else 99.0
		if casa.x in [0, _mapa.tamanho.x - 1] and signf(x) == signf(centro.x) and absf(x) > _meio.x:
			longe = minf(longe, absf(z - centro.y))
		perto = maxf(perto, 1.0 - smoothstep(0.7, 2.2, longe))
	return perto


## Casas da borda por onde o rio e a trilha continuam para fora.
func _saidas() -> Array:
	if not has_meta("saidas"):
		set_meta("saidas", _mapa.terrenos.keys().filter(func(c: Vector2i) -> bool:
			return _mapa.terrenos[c] != "pantano" and (c.x in [0, _mapa.tamanho.x - 1] or c.y in [0, _mapa.tamanho.y - 1])))
	return get_meta("saidas")


## Uma cor por casa, com uma volta a mais em torno da grade para o que continua para fora.
func _textura_terrenos() -> ImageTexture:
	var t := _mapa.tamanho + Vector2i(2, 2)
	var imagem := Image.create_empty(t.x, t.y, false, Image.FORMAT_RGB8)
	var saidas := _saidas()
	for y in t.y:
		for x in t.x:
			var casa := (Vector2i(x, y) - Vector2i.ONE).clamp(Vector2i.ZERO, _mapa.tamanho - Vector2i.ONE)
			if casa != Vector2i(x, y) - Vector2i.ONE and not casa in saidas:
				continue
			var tipo := _mapa.terreno(casa)
			if _mapa.pontes.has(casa):
				tipo = "agua"
			if tipo != "":
				imagem.set_pixel(x, y, {"agua": Color.RED, "trilha": Color.GREEN, "pantano": Color.BLUE}[tipo])
	return ImageTexture.create_from_image(imagem)


func _terreno() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 100
	var passo := 0.6
	for iz in n + 1:
		for ix in n + 1:
			var x := (ix - n / 2.0) * passo
			var z := (iz - n / 2.0) * passo
			st.add_vertex(Vector3(x, altura(x, z), z))
	for iz in n:
		for ix in n:
			var a := iz * (n + 1) + ix
			for i: int in [a, a + 1, a + n + 2, a, a + n + 2, a + n + 1]:
				st.add_index(i)
	st.generate_normals()
	var shader := Shader.new()
	shader.code = TERRENO
	var m := ShaderMaterial.new()
	m.shader = shader
	for nome: String in ["grama", "terra", "ruido"]:
		m.set_shader_parameter(nome, Modelos.textura(nome))
	m.set_shader_parameter("meio", _meio)
	m.set_shader_parameter("terrenos", _textura_terrenos())
	m.set_shader_parameter("secura", _visual.secura)
	for par: Array in [["tom_grama", "grama"], ["tom_terra", "terra"], ["cor_agua", "agua"]]:
		m.set_shader_parameter(par[0], _visual[par[1]])
	Modelos.malha(self, st.commit(), m)


func _capim(mapa: Mapa, ponto: Callable) -> void:
	if _visual.capim.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var angulo := TAU * i / 5
		var lado := Vector3(cos(angulo), 0, sin(angulo))
		var centro := Vector3(-lado.z, 0, lado.x) * 0.05
		for par: Array in [[centro - lado * 0.02, 0.0], [centro + lado * 0.02, 0.0], [centro * 2.2 + Vector3.UP * (0.16 + 0.05 * (i % 3)), 1.0]]:
			st.set_uv(Vector2(0, par[1]))
			st.add_vertex(par[0])
	var tufo := st.commit()
	var lugares: Array[Vector3] = []
	for i in 2600:
		var q := Vector2(_sorte.randf_range(-15, 15), _sorte.randf_range(-13, 11))
		if (absf(q.x) > _meio.x + 0.15 or absf(q.y) > _meio.y + 0.15) and _leito(q.x, q.y) < 0.5:
			lugares.append(Vector3(q.x, altura(q.x, q.y), q.y))
	for i in 170:
		# Dentro da grade, só nos cantos das casas.
		var casa := Vector2i(_sorte.randi_range(0, mapa.tamanho.x - 1), _sorte.randi_range(0, mapa.tamanho.y - 1))
		if mapa.terreno(casa) in ["agua", "trilha"]:
			continue
		var canto := Vector3([-0.42, 0.42].pick_random(), 0, _sorte.randf_range(-0.42, 0.42))
		lugares.append(ponto.call(casa) + canto)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tufo
	mm.instance_count = lugares.size()
	for i in lugares.size():
		var escala := _sorte.randf_range(0.7, 1.5) * (1.0 if maxf(absf(lugares[i].x) - _meio.x, absf(lugares[i].z) - _meio.y) > 0 else 0.6)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _sorte.randf() * TAU).scaled(Vector3.ONE * escala), lugares[i]))
		mm.set_instance_color(i, _visual.capim[0].lerp(_visual.capim[1], _sorte.randf()))
	var shader := Shader.new()
	shader.code = CAPIM
	var material := ShaderMaterial.new()
	material.shader = shader
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = material
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


# --- Obstáculos da grade ---

func _obstaculo(semente: int) -> Node3D:
	return call("_" + _visual.obstaculos[semente % 4], semente)


func _pedras(semente: int) -> Node3D:
	var no := Node3D.new()
	var pedra := Modelos.texturizado("pedra", Color(0.85, 0.85, 0.88), 0.9)
	for dados: Array in [[Vector3(0, 0.2, 0), 0.36, Vector3(1, 0.95, 0.85)], [Vector3(0.26, 0.1, 0.2), 0.2, Vector3(1, 0.8, 1)], [Vector3(-0.27, 0.1, 0.16), 0.18, Vector3(1.1, 0.8, 0.9)], [Vector3(-0.1, 0.38, -0.08), 0.22, Vector3(1, 1.1, 0.9)]]:
		Modelos.malha(no, _rocha(semente), pedra, dados[0], Vector3(semente, dados[1] * 20, 0.3), dados[2] * dados[1])
	return no


func _rocha(semente: int) -> ArrayMesh:
	var base := Modelos.esfera(1.0, 9).get_mesh_arrays()
	var pontos: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 0.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Uma normal por face, para a pedra parecer lascada.
	st.set_smooth_group(-1)
	for i: int in base[Mesh.ARRAY_INDEX]:
		st.add_vertex(pontos[i] * (1.0 + 0.45 * ruido.get_noise_3dv(pontos[i])))
	st.generate_normals()
	return st.commit()


func _muro(semente: int) -> Node3D:
	var no := Node3D.new()
	var pedra := Modelos.texturizado("pedra", Color(0.92, 0.88, 0.8), 1.3)
	for fila in 4:
		for i in 3:
			if fila == 3 and i != semente % 3 or fila == 2 and i == (semente + 1) % 3:
				continue
			var x := (i - 1) * 0.29 + (0.07 if fila % 2 == 1 else -0.05)
			Modelos.malha(no, Modelos.caixa(0.275, 0.165, 0.3), pedra, Vector3(x, 0.085 + fila * 0.172, 0), Vector3(0, _sorte.randf_range(-0.07, 0.07), 0))
	Modelos.malha(no, Modelos.caixa(0.22, 0.15, 0.2), pedra, Vector3(0.2, 0.07, 0.32), Vector3(0.2, 0.7, 0))
	Modelos.malha(no, Modelos.caixa(0.16, 0.12, 0.15), pedra, Vector3(-0.22, 0.05, 0.3), Vector3(0, 0.3, 0.3))
	no.rotation.y = 0.25 * (semente % 3 - 1)
	return no


func _carga(semente: int) -> Node3D:
	var no := Node3D.new()
	var madeira := Modelos.texturizado("madeira", Color(1.05, 0.95, 0.85), 1.6)
	var ferro := Modelos.metal(Color("5c636d"))
	var barril := func(pos: Vector3, giro: Vector3) -> void:
		var b := Node3D.new()
		b.position = pos
		b.rotation = giro
		no.add_child(b)
		Modelos.malha(b, Modelos.torno([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.21, 0.13), Vector2(0.215, 0.23), Vector2(0.21, 0.33), Vector2(0.17, 0.46), Vector2(0.15, 0.44), Vector2(0, 0.44)], 18), madeira)
		for y: float in [0.09, 0.36]:
			Modelos.malha(b, Modelos.torno([Vector2(0.207, y - 0.02), Vector2(0.215, y + 0.02)], 18), ferro)
	barril.call(Vector3(-0.2, 0, -0.12), Vector3.ZERO)
	barril.call(Vector3(0.3, 0.2, 0.26), Vector3(PI / 2, 0.9, 0))
	Modelos.malha(no, Modelos.caixa(0.38, 0.36, 0.38), madeira, Vector3(0.2, 0.18, -0.16), Vector3(0, 0.2, 0))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(no, Modelos.caixa(0.41, 0.05, 0.41), Modelos.texturizado("madeira", Color(0.6, 0.5, 0.42), 1.6), Vector3(0.2, 0.18 + 0.16 * lado, -0.16), Vector3(0, 0.2, 0))
	no.rotation.y = semente * 0.6
	return no


func _toco(semente: int) -> Node3D:
	var no := Node3D.new()
	var casca := Modelos.texturizado("madeira", Color(0.55, 0.45, 0.38), 1.4)
	var miolo := Modelos.texturizado("madeira", Color(1.5, 1.3, 1.05), 2.0)
	Modelos.malha(no, Modelos.torno([Vector2(0.4, 0), Vector2(0.28, 0.08), Vector2(0.24, 0.24), Vector2(0.25, 0.46)], 12), casca, Vector3(-0.08, 0, -0.08))
	Modelos.malha(no, Modelos.cone(0.245, 0.245, 0.02, 12), miolo, Vector3(-0.08, 0.455, -0.08))
	Modelos.malha(no, Modelos.cone(0.12, 0.13, 0.75, 12), casca, Vector3(0.1, 0.12, 0.3), Vector3(0, 0.3, PI / 2))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(no, Modelos.cone(0.115, 0.115, 0.01, 12), miolo, Vector3(0.1, 0.12, 0.3) + Vector3(0.375 * lado, 0, 0).rotated(Vector3.UP, 0.3), Vector3(0, 0.3, PI / 2))
	var machado := Modelos.arma("machado")
	machado.position = Vector3(0.1, 0.92, -0.1)
	machado.rotation = Vector3(0, 0.4, -2.6)
	no.add_child(machado)
	no.rotation.y = semente * 0.35
	return no


## Moita de taboas num canto da casa de pântano, para reconhecê-la mesmo com alguém em cima.
func _juncos(semente: int) -> Node3D:
	var no := Node3D.new()
	var haste := Modelos.liso(Color("6f7d38"))
	var espiga := Modelos.liso(Color("5a371f"))
	for i in 7:
		var canto := Vector3([-0.36, 0.36][(i / 4 + semente) % 2], 0, [-0.34, 0.34][i / 4]) + Vector3(0.05 * (i % 3 - 1), 0, 0.04 * (i % 2))
		var alto := 0.34 + 0.07 * ((i + semente) % 4)
		var giro := Vector3(0.1 * sin(i * 2.0 + semente), 0, 0.12 * cos(i * 3.0))
		Modelos.malha(no, Modelos.cone(0.012, 0.007, alto, 4), haste, canto + Vector3(0, alto / 2, 0), giro)
		if i % 2 == 0:
			Modelos.malha(no, Modelos.cone(0.024, 0.024, 0.1, 6), espiga, canto + Vector3(-giro.z * alto / 2, alto, giro.x * alto / 2), giro)
	return no


func _ponte() -> Node3D:
	var no := Node3D.new()
	var tabua := Modelos.texturizado("madeira", Color(0.95, 0.78, 0.6), 1.6)
	var viga := Modelos.texturizado("madeira", Color(0.55, 0.42, 0.33), 1.6)
	for i in 6:
		Modelos.malha(no, Modelos.caixa(0.17, 0.05, 0.86), tabua, Vector3((i - 2.5) * 0.185, 0.045, 0.02 * (i % 2)), Vector3(0, 0.03 * (i % 3 - 1), 0))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(no, Modelos.caixa(1.12, 0.07, 0.07), viga, Vector3(0, 0.09, 0.44 * lado))
		for ponta: float in [-1.0, 1.0]:
			Modelos.malha(no, Modelos.cone(0.05, 0.045, 0.42, 8), viga, Vector3(0.5 * ponta, 0.14, 0.44 * lado))
	return no


func _arbusto(semente: int) -> Node3D:
	var no := Node3D.new()
	var folha := Modelos.texturizado("grama", Color(0.6, 0.85, 0.5), 0.9)
	for q: Vector3 in [Vector3(0, 0.3, 0), Vector3(0.24, 0.2, 0.14), Vector3(-0.23, 0.22, 0.1), Vector3(0.03, 0.2, -0.24)]:
		Modelos.malha(no, _rocha(semente), folha, q, Vector3(0, q.x * 7, 0), Vector3(0.3, 0.32, 0.3))
	return no


func _arvore_morta(semente: int) -> Node3D:
	var no := Node3D.new()
	var casca := Modelos.texturizado("madeira", Color(0.42, 0.38, 0.33), 1.4)
	Modelos.malha(no, Modelos.torno([Vector2(0.34, 0), Vector2(0.18, 0.12), Vector2(0.13, 0.6), Vector2(0.09, 1.1), Vector2(0, 1.25)], 9), casca, Vector3.ZERO, Vector3(0.06, 0, 0.08))
	for i in 4:
		var galho := Node3D.new()
		galho.position = Vector3(0, 0.55 + 0.17 * i, 0)
		galho.rotation = Vector3(0, i * 2.1 + semente, 0.75 + 0.1 * (i % 2))
		no.add_child(galho)
		Modelos.malha(galho, Modelos.cone(0.05, 0.012, 0.6 - 0.07 * i, 6), casca, Vector3(0, 0.28, 0))
		Modelos.malha(galho, Modelos.cone(0.022, 0.004, 0.28, 5), casca, Vector3(0.08, 0.42, 0), Vector3(0, 0, -0.8))
	no.rotation.y = semente
	return no


func _coluna(semente: int) -> Node3D:
	var no := Node3D.new()
	var pedra := Modelos.texturizado("pedra", Color(0.95, 0.92, 0.86), 1.2)
	Modelos.malha(no, Modelos.caixa(0.72, 0.14, 0.72), pedra, Vector3(0, 0.07, 0))
	for i in 2 + semente % 3:
		Modelos.malha(no, Modelos.cone(0.25, 0.235, 0.34, 10), pedra, Vector3(0.012 * (i % 2), 0.31 + 0.345 * i, 0), Vector3(0, i * 0.7, 0.02 * (i % 2)))
	Modelos.malha(no, Modelos.caixa(0.2, 0.14, 0.16), pedra, Vector3(0.36, 0.07, 0.3), Vector3(0.2, 0.7, 0.1))
	no.rotation.y = 0.15 * (semente % 3)
	return no


func _coluna_caida(semente: int) -> Node3D:
	var no := Node3D.new()
	var pedra := Modelos.texturizado("pedra", Color(0.95, 0.92, 0.86), 1.2)
	for i in 3:
		Modelos.malha(no, Modelos.cone(0.24, 0.23, 0.3, 10), pedra, Vector3((i - 1) * 0.33, 0.22, 0.05 * (i % 2)), Vector3(0, 0.1 * (i - 1), PI / 2))
	Modelos.malha(no, Modelos.caixa(0.34, 0.14, 0.3), pedra, Vector3(0.1, 0.07, -0.34), Vector3(0, 0.5, 0.1))
	no.rotation.y = 0.5 * (semente % 5)
	return no


func _estalagmites(semente: int) -> Node3D:
	var no := Node3D.new()
	var pedra := Modelos.texturizado("pedra", _visual.terra * 1.7, 1.1)
	for i in 6:
		var alto := [0.95, 0.6, 0.45, 0.7, 0.35, 0.3][(i + semente) % 6] as float
		var longe := 0.0 if i == 0 else 0.27
		Modelos.malha(no, Modelos.cone(0.12 + alto * 0.12, 0.01, alto, 7), pedra, Vector3(cos(i * 1.3) * longe, alto / 2, sin(i * 1.3) * longe), Vector3(0.1 * sin(i), i, 0.1 * cos(i)))
	return no


func _cristal(semente: int) -> Node3D:
	var no := _pedras(semente)
	var luz := Modelos.brilho(_visual.brilho, 1.1)
	for i in 5:
		Modelos.malha(no, Modelos.cone(0.07, 0.015, 0.45 + 0.1 * (i % 3), 5), luz, Vector3(cos(i * 1.4) * 0.2, 0.5, sin(i * 1.4) * 0.2), Vector3(0.6 * sin(i * 1.4), 0, -0.6 * cos(i * 1.4)))
	return no


func _ossada(semente: int) -> Node3D:
	var no := Node3D.new()
	var osso := Modelos.liso(Color("d8ccae"), 0.7)
	for i in 4:
		for lado: float in [-1.0, 1.0]:
			Modelos.malha(no, Modelos.cone(0.045, 0.012, 0.75 - 0.08 * i, 6), osso, Vector3((i - 1.5) * 0.22, 0.32, 0.2 * lado), Vector3(-0.45 * lado, 0, 0))
	Modelos.malha(no, Modelos.cone(0.05, 0.05, 0.9, 7), osso, Vector3(0, 0.06, 0), Vector3(0, 0, PI / 2))
	Modelos.malha(no, Modelos.esfera(0.17, 12), osso, Vector3(0.38, 0.17, 0.28))
	for lado: float in [-1.0, 1.0]:
		Modelos.malha(no, Modelos.esfera(0.045, 8), Modelos.liso(Color("1a1210")), Vector3(0.38 + 0.065 * lado, 0.19, 0.42))
	no.rotation.y = 0.5 * (semente % 4) - 0.7
	return no


# --- Arredores ---

func _por(no: Node3D, x: float, z: float, giro := 0.0, escala := 1.0) -> void:
	# Nada bloqueia o rio nem a trilha que saem do campo.
	if _leito(x, z) > 0.35:
		no.free()
		return
	no.position = Vector3(x, altura(x, z) - 0.03, z)
	no.rotation.y += giro
	no.scale = Vector3.ONE * escala
	add_child(no)


func _arredores() -> void:
	match _visual.arredores:
		"acampamento": _acampamento()
		"ruinas":
			for i in 30:
				var angulo := _sorte.randf() * TAU
				var raio := _sorte.randf_range(7.6, 15)
				if sin(angulo) < 0.45:
					_por([_coluna(i), _muro(i), _coluna_caida(i)][i % 3], cos(angulo) * raio, sin(angulo) * raio, _sorte.randf() * TAU, _sorte.randf_range(1.0, 2.1))
		"caverna":
			for i in 70:
				var angulo := _sorte.randf() * TAU
				var raio := _sorte.randf_range(7.8, 17)
				if sin(angulo) < 0.4:
					_por(_cristal(i) if i % 6 == 0 else _estalagmites(i), cos(angulo) * raio, sin(angulo) * raio, _sorte.randf() * TAU, _sorte.randf_range(0.9, 1.4) * raio / 7.5)
			for lugar: Vector3 in [Vector3(-6.5, 1.2, -4), Vector3(6.5, 1.2, -4), Vector3(-6.5, 1.2, 3), Vector3(6.5, 1.2, 3)]:
				var luz := OmniLight3D.new()
				luz.light_color = _visual.brilho
				luz.light_energy = 0.8
				luz.omni_range = 6.0
				luz.position = lugar
				add_child(luz)
	if _visual.arredores != "caverna":
		_mata()
	for i in 16:
		var angulo := _sorte.randf() * TAU
		var raio := _sorte.randf_range(7.4, 12)
		_por(_pedras(i), cos(angulo) * raio, sin(angulo) * raio * 0.85, angulo, _sorte.randf_range(0.4, 1.1))


func _acampamento() -> void:
	for lado in 2:
		var s := -1.0 if lado == 0 else 1.0
		_por(_tenda(lado), s * 8.4, -2.6, 0.4 * -s, 1.25)
		_por(_tenda(lado), s * 9.6, 1.4, 0.1 * -s, 1.1)
		_por(_estandarte(lado), s * 5.9, -4.9)
		_por(_estandarte(lado), s * 6.1, -0.6)
		_por(_estandarte(lado), s * 6.0, 3.6)
		for i in 4:
			_por(_estacas(), s * (6.7 + 0.15 * (i % 2)), -3.9 + i * 0.95 + (4.6 if i > 1 else 0.0), PI / 2 * s)
		_por(_armas_fincadas(lado), s * 6.8, 2.7 - lado * 1.0, 0.5)
	_por(_fogueira(), -7.3, 0.7)
	_restos()


func _mata() -> void:
	for i in 46:
		var x := _sorte.randf_range(-19, 19)
		var z := _sorte.randf_range(-19, -6.8) if i < 34 else _sorte.randf_range(-6, 4)
		if i >= 34:
			x = signf(x) * _sorte.randf_range(11.5, 18)
		if _visual.arvores == "vivas":
			_por(_arvore(i), x, z, _sorte.randf() * TAU, _sorte.randf_range(0.9, 1.6))
		else:
			_por(_arvore_morta(i), x, z, _sorte.randf() * TAU, _sorte.randf_range(1.5, 2.8))


## Marcas da batalha: flechas cravadas, escudos e armas caídas.
func _restos() -> void:
	var haste := Modelos.liso(Color("6b4a2c"))
	for i in 44:
		var x := _sorte.randf_range(-10, 10)
		var z := _sorte.randf_range(-7.5, 6.5)
		if absf(x) < _meio.x + 0.3 and absf(z) < _meio.y + 0.3:
			continue
		var flecha := Node3D.new()
		Modelos.malha(flecha, Modelos.cone(0.012, 0.012, 0.6, 5), haste, Vector3(0, 0.25, 0))
		for giro in 2:
			Modelos.malha(flecha, Modelos.caixa(0.09, 0.13, 0.006), Modelos.liso(Estilo.TIMES[i % 2].darkened(0.3) if i % 3 == 0 else Color("cbbf9f")), Vector3(0, 0.49, 0), Vector3(0, PI / 2 * giro, 0))
		flecha.rotation = Vector3(_sorte.randf_range(0.2, 0.6), 0, _sorte.randf_range(-0.3, 0.3))
		_por(flecha, x, z)
	for i in 9:
		var lado := -1.0 if i % 2 == 0 else 1.0
		var x := lado * _sorte.randf_range(_meio.x + 0.7, _meio.x + 3.2)
		var z := _sorte.randf_range(-5, 5)
		var resto := Node3D.new()
		var item := Modelos.escudo(["escudo_madeira", "escudo_metal"][i % 2], Estilo.TIMES[i % 2]) if i < 5 else Modelos.arma(["espada", "machado", "lanca"][i % 3])
		item.position.y = 0.08
		item.rotation = Vector3(0, 0, PI / 2 - 0.12) if i < 5 else Vector3(PI / 2, 0, 0)
		resto.add_child(item)
		_por(resto, x, z, _sorte.randf() * TAU)


func _arvore(semente: int) -> Node3D:
	var no := Node3D.new()
	Modelos.malha(no, Modelos.cone(0.14, 0.08, 0.9, 8), Modelos.texturizado("madeira", Color(0.55, 0.45, 0.4), 1.2), Vector3(0, 0.4, 0))
	var folha := Modelos.texturizado("grama", Color(0.62, 0.8, 0.55) if semente % 3 != 0 else Color(0.95, 0.75, 0.45), 0.6)
	if semente % 2 == 0:
		for i in 4:
			Modelos.malha(no, Modelos.cone(0.72 - 0.15 * i, 0.12, 0.75, 9), folha, Vector3(0, 0.95 + 0.42 * i, 0), Vector3(0, i, 0))
	else:
		for q: Vector3 in [Vector3(0, 1.5, 0), Vector3(0.38, 1.2, 0.15), Vector3(-0.36, 1.25, -0.1), Vector3(0.02, 1.15, 0.38), Vector3(0, 1.25, -0.4)]:
			Modelos.malha(no, _rocha(semente), folha, q, Vector3(0, q.x * 5, 0), Vector3(0.52, 0.45, 0.52))
	return no


func _tenda(time: int) -> Node3D:
	var no := Node3D.new()
	var pano := Modelos.liso(Color("c9b48a"))
	var faixa := Modelos.liso(Estilo.TIMES[time].darkened(0.35))
	for i in 8:
		Modelos.malha(no, Modelos.torno([Vector2(1.0, 0), Vector2(0.95, 0.75), Vector2(0.5, 1.2), Vector2(0.03, 1.75)], 1, TAU * i / 8, TAU * (i + 1) / 8), pano if i % 2 == 0 else faixa)
	Modelos.malha(no, Modelos.cone(0.03, 0.03, 0.5, 6), Modelos.liso(Color("4e3220")), Vector3(0, 1.9, 0))
	var bandeira := _pivo_pano(no, Vector3(0, 2.08, 0))
	Modelos.malha(bandeira, Modelos.placa([Vector2(0, 0.1), Vector2(0.4, 0.0), Vector2(0, -0.1)]), Modelos.liso(Estilo.TIMES[time].darkened(0.15)))
	return no


func _pivo_pano(pai: Node3D, pos: Vector3) -> Node3D:
	var no := Node3D.new()
	no.position = pos
	pai.add_child(no)
	_panos.append(no)
	return no


func _estandarte(time: int) -> Node3D:
	var no := Node3D.new()
	var madeira := Modelos.liso(Color("4e3220"))
	Modelos.malha(no, Modelos.cone(0.035, 0.03, 2.0, 8), madeira, Vector3(0, 1.0, 0))
	Modelos.malha(no, Modelos.cone(0.0, 0.05, 0.16, 6), Modelos.metal(Color("c79a45")), Vector3(0, 2.08, 0), Vector3(PI, 0, 0))
	var pano := _pivo_pano(no, Vector3(0, 1.85, 0))
	Modelos.malha(pano, Modelos.cone(0.02, 0.02, 0.62, 6), madeira, Vector3.ZERO, Vector3(0, 0, PI / 2))
	Modelos.malha(pano, Modelos.placa([Vector2(-0.27, 0), Vector2(0.27, 0), Vector2(0.27, -0.85), Vector2(0, -0.65), Vector2(-0.27, -0.85)], 0.015), Modelos.liso(Estilo.TIMES[time].darkened(0.3)), Vector3(0, 0, 0.04))
	var ouro := Modelos.metal(Color("d0a552"))
	if time == 0:
		Modelos.malha(pano, Modelos.placa([Vector2(-0.12, -0.18), Vector2(0.12, -0.18), Vector2(0.11, -0.38), Vector2(0, -0.52), Vector2(-0.11, -0.38)], 0.02), ouro, Vector3(0, 0, 0.055))
	else:
		Modelos.malha(pano, Modelos.placa([Vector2(0, -0.14), Vector2(0.13, -0.33), Vector2(0, -0.52), Vector2(-0.13, -0.33)], 0.02), ouro, Vector3(0, 0, 0.055))
	return no


func _estacas() -> Node3D:
	var no := Node3D.new()
	var madeira := Modelos.texturizado("madeira", Color(0.8, 0.7, 0.6), 1.5)
	for i in 4:
		Modelos.malha(no, Modelos.cone(0.045, 0.004, 0.8, 7), madeira, Vector3((i - 1.5) * 0.22, 0.3, 0), Vector3(-0.6 + 0.1 * (i % 2), 0, 0.05 * (i - 1.5)))
	Modelos.malha(no, Modelos.cone(0.035, 0.035, 0.95, 7), madeira, Vector3(0, 0.2, 0.08), Vector3(0, 0, PI / 2))
	return no


func _armas_fincadas(time: int) -> Node3D:
	var no := Node3D.new()
	for i in 3:
		var arma := Modelos.arma(["lanca", "espada", "lanca"][i])
		arma.position = Vector3(i * 0.3, 0.6 if i != 1 else 0.55, 0.1 * i)
		arma.rotation.z = 0.12 * (i - 1) + (PI if i == 1 else 0.0)
		no.add_child(arma)
	var escudo := Modelos.escudo("escudo_metal", Estilo.TIMES[time])
	escudo.position = Vector3(0.3, 0.24, 0.3)
	escudo.rotation = Vector3(0, -1.3, 0.3)
	no.add_child(escudo)
	return no


func _fogueira() -> Node3D:
	var no := Node3D.new()
	var pedra := Modelos.texturizado("pedra", Color(0.6, 0.6, 0.62), 2.0)
	var lenha := Modelos.texturizado("madeira", Color(0.4, 0.3, 0.25), 2.0)
	for i in 8:
		Modelos.malha(no, _rocha(i), pedra, Vector3(0.36, 0.05, 0).rotated(Vector3.UP, TAU * i / 8), Vector3.ZERO, Vector3.ONE * 0.1)
	for i in 4:
		Modelos.malha(no, Modelos.cone(0.045, 0.04, 0.5, 7), lenha, Vector3(0, 0.14, 0), Vector3(0.9, TAU * i / 4, 0))
	_fogo = OmniLight3D.new()
	_fogo.light_color = Color("ff9a42")
	_fogo.omni_range = 5.5
	_fogo.position.y = 0.7
	no.add_child(_fogo)
	no.add_child(particulas(Color("ffb04a"), Color("d9401a"), 26, 0.8, 1.0, 0.26, 0.14))
	var fumaca := particulas(Color(0.35, 0.33, 0.32, 0.35), Color(0.4, 0.4, 0.4, 0.0), 14, 3.5, 0.7, 0.6, 0.1)
	fumaca.position.y = 0.7
	no.add_child(fumaca)
	return no


static func particulas(de: Color, ate: Color, quantidade: int, duracao: float, subida: float, tamanho: float, raio: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * tamanho
	var material := Efeitos.luz(Color.WHITE, true)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	c.mesh = quad
	c.amount = quantidade
	c.lifetime = duracao
	c.preprocess = duracao
	c.direction = Vector3.UP
	c.spread = 12
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = subida * 0.6
	c.initial_velocity_max = subida
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = raio
	var rampa := Gradient.new()
	rampa.colors = PackedColorArray([de, ate, Color(ate, 0)])
	rampa.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	c.color_ramp = rampa
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0.25 if tamanho < 0.5 else 1.0))
	c.scale_amount_curve = curva
	return c
