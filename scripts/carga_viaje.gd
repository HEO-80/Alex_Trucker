class_name CargaViaje
extends HBoxContainer
## Lo que lleva el camión en la carretera. Cada sacudida se suma a los palets y, cuando
## uno no aguanta más, se le rompe una caja. También los enseña arriba, uno por uno.

const LADO := 50.0

var carga: Array = []  ## [tipo, columna, fila, piso, precintado, rotas, film, girado], como en Guardado
var rotas := 0  ## Las de este viaje

var _vuelta: float = Ajustes.MENEO_VUELTA[Vueltas.grado(int(Guardado.leer("pedido")))]
var _meneo: Array[float] = []  # de 0 a 1, lo que ha sufrido cada palet
var _dibujos: Array[TextureRect] = []
var _cifras: Array[Label] = []


func _init(p_carga: Array) -> void:
	carga = p_carga.duplicate(true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	for c: Array in carga:
		var tipo: TipoPalet = Pedido.tipo(c[0])
		var d := Ui.imagen("carga_pesada", Vector2(LADO, LADO))
		if tipo.textura_precintada:
			d.texture = (tipo.textura_film() if CargaViaje.con_film(c) else tipo.textura_precintada) if c[4] else tipo.caja.monton
		add_child(d)
		var t := Ui.texto("", 21, Ui.ROJO, 10)
		t.position = Vector2(LADO - 20, LADO - 28)
		d.add_child(t)
		_dibujos.append(d)
		_cifras.append(t)
		_meneo.append(0.0)
	_pintar()


## Las cargas guardadas de antes del film no llevan el último dato.
static func con_film(c: Array) -> bool:
	return c.size() > 6 and c[6]


static func doble(c: Array) -> bool:
	return c.size() > 8 and c[8]


static func cruzado(c: Array) -> bool:
	return c.size() > 7 and c[7]


func _tipo(i: int) -> TipoPalet:
	return Pedido.tipo(carga[i][0])


func _sana(i: int) -> bool:
	return _tipo(i).caja != null and _tipo(i).caja.fragilidad > 0 and carga[i][5] < _tipo(i).cajas()


func _apilado(i: int) -> bool:
	return carga.any(func(c: Array) -> bool: return c != carga[i] and c[1] == carga[i][1] and c[2] == carga[i][2])


## `fuerza` 1: le rompe una caja a un palet normal suelto. Devuelve cuántas se rompen.
func sacudir(fuerza: float) -> int:
	fuerza *= Partida.meneo()
	if Partida.propio():
		fuerza *= Ajustes.SUSPENSION_NUEVA
	var nuevas := 0
	for i in carga.size():
		if not _sana(i):
			continue
		var f := fuerza * _vuelta * _tipo(i).inestabilidad * _tipo(i).caja.fragilidad
		if carga[i][0] == "nevera":
			f *= Ajustes.REFRIGERACION[Partida.pieza("refrigeracion")]
		f *= 1.0 - 0.09 * (i * 3 % 7)  # no todos van igual de sujetos: no se rompen a la vez
		if cruzado(carga[i]):
			f *= Ajustes.CRUZADO_MENEO
		if carga[i][4]:
			f *= Ajustes.DOBLE_AGUANTA if doble(carga[i]) else (Ajustes.FILM_AGUANTA if con_film(carga[i]) else Ajustes.PRECINTADO_AGUANTA)
		elif carga[i][0] != "nevera":
			f *= Ajustes.SUELTO_AGUANTA * (Ajustes.SUELTO_APILADO if _apilado(i) else 1.0)
		_meneo[i] += f
		while _meneo[i] >= 1.0 and _sana(i):
			_meneo[i] -= 1.0
			carga[i][5] += 1
			nuevas += 1
	rotas += nuevas
	_pintar()
	return nuevas


## Un golpe rompe al menos una, si no se salva.
func golpear(fuerza: float) -> int:
	var nuevas := sacudir(fuerza)
	return nuevas if nuevas > 0 else romper()


## Le toca a una caja del palet que peor va, mejor si va suelto. Las buenas y las atadas se
## salvan a veces. Devuelve cuántas se rompen.
func romper() -> int:
	var peor := -1
	for i in carga.size():
		if _sana(i) and (peor < 0 or _peligro(i) > _peligro(peor)):
			peor = i
	if peor < 0 or randf() >= probabilidad(peor):
		return 0
	carga[peor][5] += 1
	rotas += 1
	_pintar()
	return 1


## De que se rompa la que le toca a ese palet.
func probabilidad(i: int) -> float:
	var p: float = _tipo(i).caja.fragilidad
	if carga[i][0] == "nevera":
		return p * Ajustes.REFRIGERACION[Partida.pieza("refrigeracion")]
	if carga[i][4]:
		p *= 1.0 - Ajustes.ATADO_SALVA["doble" if doble(carga[i]) else ("film" if con_film(carga[i]) else "flejes")]
	return p


func _peligro(i: int) -> float:
	return _meneo[i] + (0.0 if carga[i][4] else 1.0)


## Como estaba en un viaje a medias.
func recuperar(p_carga: Array, p_rotas: int, meneo: Array) -> void:
	carga = p_carga.duplicate(true)
	rotas = p_rotas
	_meneo.assign(meneo)
	_pintar()


## De blanco a rojo según lo que le falta para que se rompa algo.
func _pintar() -> void:
	for i in carga.size():
		var m := _meneo[i]
		_dibujos[i].modulate = Color.WHITE.lerp(Color(1, 0.75, 0.3), minf(m * 2, 1)).lerp(Color(1, 0.35, 0.3), clampf(m * 2 - 1, 0, 1))
		_cifras[i].text = str(int(carga[i][5])) if carga[i][5] > 0 else ""


## OK, CUIDADO o PELIGRO, según el palet que peor va.
func estado() -> int:
	var peor := 0.0
	for i in carga.size():
		if _sana(i):
			peor = maxf(peor, _meneo[i])
	return 2 if peor > 0.7 else (1 if peor > 0.4 else 0)
