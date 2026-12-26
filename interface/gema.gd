class_name Gema
extends Control
## Gema de vigor com um número: custo nas cartas e reserva nos painéis.

var cor := Color.WHITE
var valor := ""


static func criar(tipo: String, texto: String, lado := 34.0) -> Gema:
	var g := Gema.new()
	g.cor = Estilo.VIGOR.get(tipo, Color("8a93a3"))
	g.valor = texto
	g.custom_minimum_size = Vector2(lado, lado)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _draw() -> void:
	var centro := size / 2
	var raio := minf(size.x, size.y) / 2 - 1
	var fora := PackedVector2Array()
	for i in 6:
		fora.append(centro + Vector2.from_angle(TAU * i / 6 - PI / 2) * raio)
	draw_colored_polygon(fora, cor.darkened(0.25))
	for i in 6:
		var luz: float = [0.3, -0.05, -0.3, -0.35, -0.1, 0.4][i]
		var a := fora[i]
		var b := fora[(i + 1) % 6]
		draw_colored_polygon(PackedVector2Array([a, b, centro.lerp(b, 0.68), centro.lerp(a, 0.68)]), cor.lightened(luz) if luz > 0 else cor.darkened(-luz))
	fora.append(fora[0])
	draw_polyline(fora, Color(0, 0, 0, 0.7), 1.5, true)
	var fonte := Estilo.fonte_numero()
	var tamanho := int(raio * (1.15 if valor.length() < 3 else 0.85))
	var largura := fonte.get_string_size(valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var lugar := centro + Vector2(-largura / 2, tamanho * 0.36)
	draw_string_outline(fonte, lugar, valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 5, Color(0, 0, 0, 0.75))
	draw_string(fonte, lugar, valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Color.WHITE)
