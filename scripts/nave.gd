class_name Nave
## El plano de la nave, sin gráficos: el muelle, el almacén pequeño a la izquierda (la antesala),
## la sala de máquinas a la derecha y el almacén mediano abajo. Las cuatro salas están en la misma
## escena, una debajo de otra, y se pasa de una a otra por PASOS. Se vuelve por donde se entró.

enum { MUELLE, ANTESALA, MAQUINAS, MEDIANO }

const NOMBRES: Array[String] = ["MUELLE", "ALMACÉN PEQUEÑO", "MÁQUINAS", "ALMACÉN MEDIANO"]
const SEPARA := 3000.0  ## Px entre sala y sala
const SUELO_MUELLE := Rect2(62, 232, 1156, 568)
const CERCA := 12.0  ## A esto de la pared se cruza el paso
const PASILLO := Rect2(62, 650, 1156, 150)  ## Abajo del muelle, de entrada a entrada: tampoco
const FONDO_PASO := 120.0  ## Delante de un paso no se dejan palets

## El suelo de cada sala sobre su imagen, que mide 1344 de ancho: `k`, la escala; arriba y abajo;
## y cada pared, [x, y, cuánto se aparta por px, tope].
const SALAS := {
	ANTESALA: {"fondo": "antesala", "k": 2.0, "arriba": 381.0, "abajo": 602.0, "izq": [464.0, 381.0, -0.6304, 326.0], "der": [879.0, 381.0, 0.6348, 1018.0],
		"camara": Rect2(1284, 900, 120, 100), "fuera": Color("0a1128")},
	MAQUINAS: {"fondo": "sala_maquinas", "k": 0.97, "arriba": 324.0, "abajo": 742.0, "izq": [181.0, 398.0, -0.597, 84.0], "der": [1156.0, 324.0, 0.46, 1262.0],
		"camara": Rect2(640, 360, 24, 90), "fuera": Color("1d1c1e")},
	MEDIANO: {"fondo": "almacen_mediano_entradas", "k": 1.4, "arriba": 263.0, "abajo": 740.0, "izq": [104.0, 263.0, -0.53, 8.0], "der": [1240.0, 263.0, 0.53, 1336.0],
		"camara": Rect2(640, 360, 601, 456), "fuera": Color("1b1d22")},
}
const CAMARA_MUELLE := Rect2(640, 312, 0, 200)

## Cada paso y el que tiene al otro lado, de dos en dos: el 0 da al 1, el 2 al 3... `entre`: por
## dónde se pasa, a lo largo de la pared, ya en px de la sala.
const PASOS := [
	{"sala": MUELLE, "lado": Vector2i.LEFT, "entre": [385.0, 500.0]}, {"sala": ANTESALA, "lado": Vector2i.RIGHT, "entre": [888.0, 1014.0]},
	{"sala": MUELLE, "lado": Vector2i.RIGHT, "entre": [385.0, 500.0]}, {"sala": MAQUINAS, "lado": Vector2i.LEFT, "entre": [388.0, 520.0]},
	{"sala": MUELLE, "lado": Vector2i.DOWN, "entre": [226.0, 414.0]}, {"sala": MEDIANO, "lado": Vector2i.UP, "entre": [466.0, 602.0]},
	{"sala": MUELLE, "lado": Vector2i.DOWN, "entre": [877.0, 1065.0]}, {"sala": MEDIANO, "lado": Vector2i.UP, "entre": [1282.0, 1420.0]},
]

## Los cuatro rectángulos de la antesala, en px de su imagen, y lo que separa sus cuatro palets
const RECTANGULOS: Array[Vector2] = [Vector2(808, 423), Vector2(848, 532), Vector2(542, 423), Vector2(498, 532)]
const SEPARA_PALETS := Vector2(96, 48)
## Dónde se aparca cada máquina y el recuadro de su plaza, en px de la imagen
const PLAZAS := {"traspaleta": Vector2(400, 372), "electrica": Vector2(385, 466), "toro": Vector2(330, 684), "toro_agil": Vector2(360, 566)}
const PLAZA_HUELLA := {"traspaleta": Vector2(100, 28), "electrica": Vector2(100, 28), "toro": Vector2(120, 32), "toro_agil": Vector2(120, 32)}
const BATERIAS := Rect2(765, 400, 440, 235)
## Los agujeros de los pasillos principales, dos en cada almacén, en px de su imagen
const AGUJEROS := {ANTESALA: [Vector2(672, 420), Vector2(672, 562)], MEDIANO: [Vector2(402, 458), Vector2(945, 585)]}
const ESTANTES: Array[Vector2] = [Vector2(266, 400), Vector2(534, 400), Vector2(811, 400), Vector2(1078, 400),
	Vector2(231, 520), Vector2(522, 520), Vector2(823, 520), Vector2(1113, 520), Vector2(190, 658), Vector2(508, 658), Vector2(836, 658), Vector2(1155, 658)]


static func origen(sala: int) -> Vector2:
	return Vector2(0, SEPARA * sala)


static func sala_de(p: Vector2) -> int:
	return clampi(floori((p.y + 1000.0) / SEPARA), MUELLE, MEDIANO)


## De px de la imagen de una sala a su sitio en la escena.
static func punto(sala: int, p: Vector2) -> Vector2:
	return origen(sala) + p * float(SALAS[sala].k)


## Dónde está la pared de un lado (-1 o 1) a esa altura de la sala.
static func pared(sala: int, lado: int, y: float) -> float:
	if sala == MUELLE:
		return SUELO_MUELLE.position.x if lado < 0 else SUELO_MUELLE.end.x
	var s: Dictionary = SALAS[sala]
	var p: Array = s.izq if lado < 0 else s.der
	var x: float = p[0] + (y / s.k - p[1]) * p[2]
	return s.k * (maxf(x, p[3]) if lado < 0 else minf(x, p[3]))


## Lo que falta para que un rectángulo toque la pared de ese lado. Negativo: la pisa.
static func falta(sala: int, lado: Vector2i, r: Rect2) -> float:
	r.position -= origen(sala)
	if lado.x != 0:
		var x := pared(sala, lado.x, r.position.y)
		return r.position.x - x if lado.x < 0 else x - r.end.x
	if sala == MUELLE:
		return r.position.y - SUELO_MUELLE.position.y if lado.y < 0 else SUELO_MUELLE.end.y - r.end.y
	return r.position.y - SALAS[sala].arriba * SALAS[sala].k if lado.y < 0 else SALAS[sala].abajo * SALAS[sala].k - r.end.y


static func dentro(sala: int, r: Rect2) -> bool:
	return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].all(func(l: Vector2i) -> bool: return falta(sala, l, r) > 0.0)


## El centro de un paso, en la pared.
static func centro_paso(i: int) -> Vector2:
	var p: Dictionary = PASOS[i]
	var medio: float = (p.entre[0] + p.entre[1]) / 2.0
	if p.lado.x != 0:
		return origen(p.sala) + Vector2(pared(p.sala, p.lado.x, medio), medio)
	return origen(p.sala) + Vector2(medio, SUELO_MUELLE.end.y if p.sala == MUELLE else SALAS[p.sala].arriba * SALAS[p.sala].k)


## Lo que tiene que quedar libre delante de un paso.
static func zona_paso(i: int) -> Rect2:
	var p: Dictionary = PASOS[i]
	var c := centro_paso(i)
	var ancho: float = p.entre[1] - p.entre[0]
	if p.lado.x != 0:
		return Rect2(c.x if p.lado.x < 0 else c.x - FONDO_PASO, c.y - ancho / 2, FONDO_PASO, ancho)
	return Rect2(c.x - ancho / 2, c.y if p.lado.y < 0 else c.y - FONDO_PASO, ancho, FONDO_PASO)


static func tapa_paso(r: Rect2) -> bool:
	return PASILLO.intersects(r) or range(PASOS.size()).any(func(i: int) -> bool: return zona_paso(i).intersects(r))


## El paso para ir de una sala a otra, el más cercano a `p`. Todas dan al muelle.
static func paso_hacia(de: int, a: int, p: Vector2) -> int:
	var mejor := -1
	for i in PASOS.size():
		if PASOS[i].sala == de and (de != MUELLE or PASOS[i ^ 1].sala == a):
			if mejor < 0 or centro_paso(i).distance_to(p) < centro_paso(mejor).distance_to(p):
				mejor = i
	return mejor


## Lo que hay que andar de un sitio a otro, por los pasos.
static func distancia(a: Vector2, b: Vector2) -> float:
	var sa := sala_de(a)
	var sb := sala_de(b)
	if sa == sb:
		return a.distance_to(b)
	var i := paso_hacia(sa, sb, a)
	return a.distance_to(centro_paso(i)) + distancia(centro_paso(i ^ 1), b)


## Los 16 sitios de la antesala. Los de la fila de atrás de cada rectángulo, primero.
static func sitios_antesala() -> Array[Vector2]:
	var r: Array[Vector2] = []
	for c in RECTANGULOS:
		for fila: float in [-0.5, 0.5]:
			for col: float in [0.5, -0.5]:
				r.append(punto(ANTESALA, c) + Vector2(col, fila) * SEPARA_PALETS)
	return r


## Dónde se mira: el centro de la cámara cuando Alex está en `p`.
static func camara(p: Vector2) -> Vector2:
	var s := sala_de(p)
	var c: Rect2 = CAMARA_MUELLE if s == MUELLE else SALAS[s].camara
	var va := p - origen(s) - Vector2(0, 100 if s == MUELLE else 0)
	return origen(s) + va.clamp(c.position, c.end)
