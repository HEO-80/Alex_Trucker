extends PantallaMenu
## Los productos de datos/productos/, en tres páginas. Lo que aún no hace nada sale con candado.


const ARRIBA := 192.0  ## Donde empiezan las filas

var productos: Array[Producto] = []  ## Los de la página abierta
var fichas: Array[Ficha] = []
var pagina := 0

var _meta := Meta.new(1180)
var _pestanas: Array[Button] = []
var _dinero: Contador
var _flecha: Control
var _zona := ScrollContainer.new()  # baja y sube con lo que se señala, con la rueda o con el dedo
var _lista := Control.new()
var _mas: Array[Control] = []  # hay más filas por arriba y por abajo


func _ready() -> void:
	montar("")
	if encima:
		volver.text = "SEGUIR"
	_dinero = Contador.new("icono_moneda", 230)
	interfaz.add_child(_dinero)
	_dinero.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_dinero.offset_left = -240
	_dinero.offset_right = -10
	_dinero.offset_top = 28
	_dinero.offset_bottom = 86
	_dinero.poner(Ui.euros(Guardado.leer("dinero")))
	interfaz.add_child(_meta)
	_meta.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_meta.offset_left = -590
	_meta.offset_right = 590
	_meta.offset_top = 108
	_meta.offset_bottom = 108 + Meta.ALTO
	var consejo := Ui.texto(Vueltas.consejo(), 23, Ui.AMARILLO, 8)
	interfaz.add_child(consejo)
	consejo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	consejo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	consejo.offset_left = -625
	consejo.offset_right = 625
	consejo.offset_top = 156
	_zona.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_zona.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_zona.follow_focus = true
	interfaz.add_child(_zona)
	_zona.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zona.offset_top = ARRIBA
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.mouse_filter = Control.MOUSE_FILTER_PASS
	_zona.add_child(_lista)
	for lado: String in ["arriba", "abajo"]:
		var f := Ayuda.flecha(lado, 60)
		interfaz.add_child(f)
		f.set_anchors_preset(Control.PRESET_CENTER_TOP if lado == "arriba" else Control.PRESET_CENTER_BOTTOM)
		f.offset_left = -30
		f.offset_right = 30
		f.offset_top = ARRIBA - 8 if lado == "arriba" else -62.0
		f.offset_bottom = f.offset_top + 60
		_mas.append(f)
	for i in 3:
		var b := Ui.boton(["ALMACÉN", "CRECER" if Partida.propio() else "MÁS COSAS", "CAMIÓN"][i], [240, 270, 220][i])
		interfaz.add_child(b)
		b.set_anchors_preset(Control.PRESET_CENTER_TOP)
		b.offset_left = [-375, -125, 155][i]
		b.offset_right = b.offset_left + b.custom_minimum_size.x
		b.offset_top = 10
		b.offset_bottom = 106
		b.pressed.connect(abrir_pagina.bind(i))
		_pestanas.append(b)

	var id := Partida.producto_senalado
	Partida.producto_senalado = ""
	for p in Producto.en_venta():
		if p.id == id:
			pagina = p.pagina
	abrir_pagina(pagina)
	fichas[0].grab_focus()
	if id != "":
		_senalar(id)


func abrir_pagina(n: int) -> void:
	pagina = n
	_quitar_flecha()
	for f in fichas:
		f.queue_free()
	fichas.clear()
	productos.assign(Producto.en_venta().filter(func(p: Producto) -> bool: return p.pagina == n))
	for i in _pestanas.size():
		_pestanas[i].modulate = Color.WHITE if i == n else Color(0.55, 0.55, 0.62)
	for p in productos:
		var f := Ficha.new()
		f.pressed.connect(_elegir.bind(p))
		f.mouse_filter = Control.MOUSE_FILTER_PASS  # para arrastrar la lista con el dedo encima
		_lista.add_child(f)
		fichas.append(f)
		if String(p.id) in Vueltas.ayudan(Vueltas.proximo()):
			f.resaltar()
	Ficha.repartir(fichas, 0)
	_lista.custom_minimum_size.y = fichas[-1].offset_bottom + 8
	_zona.scroll_vertical = 0
	_pintar()


func _process(_delta: float) -> void:
	_mas[0].visible = _zona.scroll_vertical > 8
	_mas[1].visible = _zona.scroll_vertical + _zona.size.y < _lista.size.y - 8


## Todas, porque al gastar cambia lo que falta para las demás.
func _pintar() -> void:
	_meta.pintar()
	for i in productos.size():
		var p := productos[i]
		var pie := p.motivo()
		var color := Ui.ROJO if p.disponible else Color.WHITE
		if p.por_montar() and (p.precios.is_empty() or p.comprado() or p.motivo() != ""):
			pie = "SE MONTA EN EL ALMACÉN"
			color = Ui.VERDE
		elif p.comprado():
			pie = "YA LO TIENES PARA ESTE CAMIÓN" if p.consumible else "COMPRADO"
			if p.usos():
				pie = "TE DURA %d PEDIDO%s" % [p.usos(), "" if p.usos() == 1 else "S"]
			if p.id == &"herramientas":
				pie = "QUEDA%s %d ARREGLO%s" % (["", 1, ""] if int(Guardado.leer("arreglos")) == 1 else ["N", Guardado.leer("arreglos"), "S"])
			color = Ui.VERDE
		elif pie == "":
			pie = "PUEDES COMPRARLO"
			color = Ui.AMARILLO
		var precio := "" if p.comprado() or not p.disponible else Ui.euros(p.cuesta())
		if precio != "" and p.cuesta() < p.precio_normal():
			precio += "\nantes %s" % Ui.miles(p.precio_normal())
		fichas[i].poner(p.foto, p.nombre + ("\n%d de %d" % [p.nivel(), p.precios.size()] if p.precios else ""), precio, p.explica(), pie, color, not p.disponible)


## Una flecha que bota sobre el producto que conviene ahora.
func _senalar(id: String) -> void:
	for i in productos.size():
		if productos[i].id != id:
			continue
		fichas[i].grab_focus()
		_flecha = Ayuda.flecha("abajo", 72)
		_lista.add_child(_flecha)
		_flecha.position = Vector2(interfaz.size.x / 2 + fichas[i].offset_left + Ficha.TAM.x / 2 - 36, 0)
		var y := maxf(0.0, fichas[i].offset_top - 34)
		var bota := _flecha.create_tween().set_loops()
		bota.tween_property(_flecha, "position:y", y + 24, 0.35).from(y).set_trans(Tween.TRANS_SINE)
		bota.tween_property(_flecha, "position:y", y, 0.35).set_trans(Tween.TRANS_SINE)
		await get_tree().process_frame  # hasta entonces la lista no tiene su tamaño
		if i < fichas.size():
			_zona.ensure_control_visible(fichas[i])


func _quitar_flecha() -> void:
	if _flecha:
		_flecha.queue_free()
		_flecha = null


func _elegir(p: Producto) -> void:
	if p.comprado():
		return
	var motivo := p.motivo()
	if motivo != "":
		abrir(Ui.avisar(interfaz, p.nombre.to_upper(), p.explica() + "\n" + motivo + "."))
	elif p.pide_sin_deuda:
		abrir(Ui.confirmar(interfaz, "DEJAR AL JEFE", _aviso_despedida(p), _comprar.bind(p)))
	else:
		abrir(Ui.confirmar(interfaz, p.nombre.to_upper() + (": NIVEL %d" % (p.nivel() + 1) if p.precios else ""), p.explica() + p.cuando() + "\n¿Comprar por %s?" % Ui.euros(p.cuesta()), _comprar.bind(p)))


## Lo que se pierde y lo que se conserva, antes de decir que sí.
func _aviso_despedida(p: Producto) -> String:
	return "\n".join(["Compras el %s por %s y trabajas por tu cuenta." % [p.nombre.to_lower(), Ui.euros(p.cuesta())], "",
		"PIERDES todo lo comprado: cajas, flejes,", "herramientas y máquinas. Se quedan con el jefe.", "",
		"CONSERVAS %s, tus méritos, tu habilidad y tu móvil." % Ui.euros(Guardado.leer("dinero") - p.cuesta()), "",
		"No se puede deshacer. ¿Lo compras?"])


func _comprar(p: Producto) -> void:
	var antes: float = Guardado.leer("dinero")
	if p.comprar():
		Sonido.sonar("puntos")
		if p.pide_sin_deuda:
			Partida.a_la_tienda = false
			Partida.continuar.call_deferred(get_tree())
			return
		comprado.emit(String(p.id))
		_dinero.contar(antes, Guardado.leer("dinero"), Ui.euros)
		_pintar()
		_quitar_flecha()
