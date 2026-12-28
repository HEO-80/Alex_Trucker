class_name Carretera
extends Node2D
## Monta un Recorrido con las piezas de assets/carretera/.
## Sabe por dónde se rueda y traza la línea de un carril. Se circula por la derecha.

enum Suelo { FUERA, ARCEN, CALZADA }

const CASILLA := 576.0
const MASCARA := 4.0  # las máscaras van a 1/4 de tamaño
const MARGEN := 3  # casillas de hierba alrededor del mapa

const OESTE := Vector2i.LEFT
const ESTE := Vector2i.RIGHT
const NORTE := Vector2i.UP
const SUR := Vector2i.DOWN

## Carriles que salen por cada lado, sin girar
const SALIDAS := {
	"recta_2": {OESTE: 2, ESTE: 2},
	"curva_2": {OESTE: 2, SUR: 2},
	"te_2": {OESTE: 2, ESTE: 2, SUR: 2},
	"cruce_2": {OESTE: 2, ESTE: 2, NORTE: 2, SUR: 2},
	"recta_4": {OESTE: 4, ESTE: 4},
	"curva_4": {OESTE: 4, SUR: 4},
	"cruce_4": {OESTE: 4, ESTE: 4, NORTE: 2, SUR: 2},
	"paso_4_2": {OESTE: 4, ESTE: 2},
}
## Letra del mapa: pieza y cuartos de vuelta en el sentido del reloj
const LETRAS := {
	"─": ["recta_2", 0], "│": ["recta_2", 1],
	"┐": ["curva_2", 0], "┘": ["curva_2", 1], "└": ["curva_2", 2], "┌": ["curva_2", 3],
	"┬": ["te_2", 0], "┤": ["te_2", 1], "┴": ["te_2", 2], "├": ["te_2", 3],
	"┼": ["cruce_2", 0],
	"═": ["recta_4", 0], "║": ["recta_4", 1],
	"╗": ["curva_4", 0], "╝": ["curva_4", 1], "╚": ["curva_4", 2], "╔": ["curva_4", 3],
	"╪": ["cruce_4", 0], "╫": ["cruce_4", 1],
	">": ["paso_4_2", 0], "v": ["paso_4_2", 1], "<": ["paso_4_2", 2], "^": ["paso_4_2", 3],
}
## Distancia de la línea central al centro del carril
const CARRIL_2 := 44.0
const CARRIL_4_DENTRO := 42.0
const CARRIL_4_FUERA := 114.0
const ROTONDA_RADIO := 192.0

var recorrido: Recorrido

var nevada := false  ## Con las piezas de nieve

var tierra := {}  ## Casillas con camino de tierra: casilla -> [pieza, giro]. La letra del mapa no cambia

var _mascaras := {}
var _rotondas: Array[Vector2i] = []


func montar(p_recorrido: Recorrido) -> void:
	recorrido = p_recorrido
	var ancho := 0
	for fila in recorrido.mapa:
		ancho = maxi(ancho, fila.length())
	for y in range(-MARGEN, recorrido.mapa.size() + MARGEN):
		for x in range(-MARGEN, ancho + MARGEN):
			var c := Vector2i(x, y)
			var l := recorrido.letra(c)
			if l == "O":
				_rotondas.append(c)
			elif LETRAS.has(l):
				var p := _pieza(c)
				_poner(p[0], c, p[1])
			elif l != "o":
				_poner("hierba", c, posmod(x * 7 + y * 3, 4))
	for c in _rotondas:
		_poner("rotonda", c, 0)
	for e in errores(recorrido):
		push_error(e)


## Hasta dónde se puede ir campo a través, sin que se vea el final de la hierba.
func limites() -> Rect2:
	var ancho := 0
	for fila in recorrido.mapa:
		ancho = maxi(ancho, fila.length())
	return Rect2(Vector2.ZERO, Vector2(ancho, recorrido.mapa.size()) * CASILLA).grow(CASILLA * 1.2)


func _poner(pieza: String, c: Vector2i, giro: int) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/%s/%s.png" % ["carretera_nevada" if nevada else "carretera", pieza])
	s.position = centro(c)
	s.rotation = giro * PI / 2
	add_child(s)
	if pieza != "hierba" and not _mascaras.has(pieza):
		var im: Image = load("res://assets/carretera/%s_suelo.png" % pieza).get_image()
		if im.is_compressed():
			im.decompress()
		_mascaras[pieza] = im


func _pieza(c: Vector2i) -> Array:
	return tierra.get(c, LETRAS[recorrido.letra(c)])


## Pone de tierra un tramo recto, con el paso desde el asfalto en cada punta.
func poner_tierra(casillas: Array) -> void:
	var va: Vector2i = casillas[1] - casillas[0]
	var giro := posmod(roundi(Vector2(va).angle() / (PI / 2)), 4)
	for c: Vector2i in casillas:
		tierra[c] = ["tierra", giro]
	tierra[casillas[0]] = ["tierra_paso", giro]
	tierra[casillas[-1]] = ["tierra_paso", (giro + 2) % 4]


func en_tierra(p: Vector2) -> bool:
	var c := casilla_en(p)
	if not tierra.has(c):
		return false
	return tierra[c][0] == "tierra" or (p - centro(c)).rotated(-tierra[c][1] * PI / 2).x > 0


static func centro(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CASILLA


static func casilla_en(p: Vector2) -> Vector2i:
	return Vector2i((p / CASILLA).floor())


## Carriles que salen de una casilla hacia un lado (0 si no hay calzada).
static func carriles(r: Recorrido, c: Vector2i, lado: Vector2i) -> int:
	var l := r.letra(c)
	if l == "O":
		return 2
	if l == "o":
		return 2 if r.letra(c - lado) == "O" else 0
	if not LETRAS.has(l):
		return 0
	return SALIDAS[LETRAS[l][0]].get(_girar(lado, -LETRAS[l][1]), 0)


static func _girar(v: Vector2i, cuartos: int) -> Vector2i:
	for i in posmod(cuartos, 4):
		v = Vector2i(-v.y, v.x)
	return v


## Uniones que no casan. Vacío si el mapa está bien. Las salidas que dan fuera
## del mapa se admiten: son carreteras que continúan.
static func errores(r: Recorrido) -> PackedStringArray:
	var mal := PackedStringArray()
	for y in r.mapa.size():
		for x in r.mapa[y].length():
			var c := Vector2i(x, y)
			var l := r.letra(c)
			if l == "O":
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if Vector2i(dx, dy) != Vector2i.ZERO and r.letra(c + Vector2i(dx, dy)) != "o":
							mal.append("Rotonda en %s: faltan casillas o alrededor" % c)
				continue
			if not LETRAS.has(l) and l not in [".", " ", "o"]:
				mal.append("Letra desconocida en %s: %s" % [c, l])
			for lado: Vector2i in [ESTE, SUR]:
				var v := c + lado
				if v.y >= r.mapa.size() or v.x >= r.mapa[v.y].length() or (l == "o" and r.letra(v) in ["o", "O"]):
					continue
				if r.letra(v) != "O" and carriles(r, c, lado) != carriles(r, v, -lado):
					mal.append("No casan %s %s con %s %s" % [c, l, v, r.letra(v)])
	return mal


func suelo_en(p: Vector2) -> Suelo:
	var c := casilla_en(p)
	var l := recorrido.letra(c)
	var pieza := "rotonda"
	var giro := 0
	var lado := CASILLA * 3
	var origen := centro(c)
	if l == "o" or l == "O":
		for r in _rotondas:
			if absi(r.x - c.x) <= 1 and absi(r.y - c.y) <= 1:
				origen = centro(r)
	elif LETRAS.has(l):
		pieza = _pieza(c)[0]
		giro = _pieza(c)[1]
		lado = CASILLA
	else:
		return Suelo.FUERA
	var q := (p - origen).rotated(-giro * PI / 2) + Vector2(lado, lado) / 2
	var im: Image = _mascaras[pieza]
	# El borde de la imagen no vale: en la junta entre dos piezas parecería hierba
	var px := Vector2i(q / MASCARA).clamp(Vector2i.ONE, im.get_size() - Vector2i.ONE * 2)
	var v := im.get_pixelv(px).r
	return Suelo.CALZADA if v > 0.8 else (Suelo.ARCEN if v > 0.3 else Suelo.FUERA)


## Línea del carril derecho por una lista de casillas contiguas.
func trazar(casillas: Array[Vector2i], carril_4 := CARRIL_4_FUERA) -> Curve2D:
	var puntos := PackedVector2Array()
	for i in casillas.size():
		var c := casillas[i]
		var entra := (c - casillas[i - 1]).sign() if i > 0 else (casillas[1] - c).sign()
		var sale := (casillas[i + 1] - c).sign() if i < casillas.size() - 1 else entra
		var o := centro(c)
		var n0 := Vector2(-entra.y, entra.x)  # a la derecha de la marcha
		var n1 := Vector2(-sale.y, sale.x)
		var d0 := _desvio(c, -entra, carril_4)
		var d1 := _desvio(c, sale, carril_4)
		var e := Vector2(entra)
		var s := Vector2(sale)
		if recorrido.letra(c) == "O":
			puntos.append(o - e * CASILLA * 1.5 + n0 * d0)
			puntos.append(o - e * 310 + n0 * d0)
			var a0 := (-e).angle() - 0.5
			var a1 := s.angle() + 0.5
			while a1 > a0:
				a1 -= TAU
			var pasos := maxi(1, int((a0 - a1) / 0.15))
			for k in pasos + 1:
				puntos.append(o + Vector2.from_angle(lerpf(a0, a1, float(k) / pasos)) * ROTONDA_RADIO)
			puntos.append(o + s * 310 + n1 * d1)
			puntos.append(o + s * CASILLA * 1.5 + n1 * d1)
		elif entra == sale:
			puntos.append(o - e * CASILLA * 0.5 + n0 * d0)
			if not is_equal_approx(d0, d1):
				puntos.append(o - e * 130 + n0 * d0)
				puntos.append(o + e * 130 + n1 * d1)
			puntos.append(o + s * CASILLA * 0.5 + n1 * d1)
		else:
			var medio := 216.0 if carriles(recorrido, c, sale) == 4 else 127.0
			var eje := o - e * medio + s * medio
			var a := -s
			var b := e
			var derecha := n0.dot(s) > 0
			var r := medio + (-d0 if derecha else d0)
			puntos.append(o - e * CASILLA * 0.5 + n0 * d0)
			for k in 9:
				puntos.append(eje + a.slerp(b, k / 8.0) * r)
			puntos.append(o + s * CASILLA * 0.5 + n1 * d1)
	var curva := Curve2D.new()
	curva.bake_interval = 12.0
	for p in _suavizar(puntos):
		if curva.point_count == 0 or curva.get_point_position(curva.point_count - 1).distance_to(p) > 1.0:
			curva.add_point(p)
	return curva


func _desvio(c: Vector2i, lado: Vector2i, carril_4: float) -> float:
	return carril_4 if carriles(recorrido, c, lado) == 4 else CARRIL_2


## Redondea los picos (Chaikin), sin tocar los extremos.
static func _suavizar(p: PackedVector2Array) -> PackedVector2Array:
	for vuelta in 2:
		var q := PackedVector2Array([p[0]])
		for i in p.size() - 1:
			q.append(p[i].lerp(p[i + 1], 0.25))
			q.append(p[i].lerp(p[i + 1], 0.75))
		q.append(p[-1])
		p = q
	return p
