class_name Cobro
extends RefCounted
## Lo que pasa al acabar un pedido: las broncas del jefe, el resumen, el recibo y la
## tienda. Lo usan el almacén y el curling. Los cuadros quedan en `nivel._panel`.

var nivel: Node
var interfaz: Control


func _init(p_nivel: Node, p_interfaz: Control) -> void:
	nivel = p_nivel
	interfaz = p_interfaz


## El jefe pregunta por las cajas rotas y por el retraso. Devuelve qué parte de las
## cajas rotas se paga, según la excusa.
func broncas(rotas: int) -> float:
	if Partida.propio():
		return 1.0
	if Guardado.leer("pedido_tarde"):
		await nivel.get_tree().create_timer(0.6).timeout
		var j := await Eleccion.excusa(interfaz, "jefe_tarde")
		Partida.apuntar("Llegaste tarde", -roundf(Ajustes.RETRASO_EUROS * j.parte))
	if Guardado.leer("pedido_rotas") + rotas <= 0:
		return 1.0
	await nivel.get_tree().create_timer(0.6).timeout
	return (await Eleccion.excusa(interfaz, "jefe_cajas")).parte


## `c`: lo que devuelve Partida.acabar_descarga().
func entregado(pedido: int, c: Dictionary) -> void:
	Sonido.sonar("puntos")
	nivel._panel = Ui.cuadro(interfaz, "PEDIDO %d ENTREGADO" % pedido, c.filas, [["COBRAR", _ver.bind(c)]], c.estrellas, false)


## La primera vez el jefe explica el recibo y, al salir, se enseña la tienda. Cuando ya
## se puede comprar el almacén, la tienda va primero.
func _ver(c: Dictionary) -> void:
	nivel._panel.queue_free()
	var explica: bool = not Guardado.leer("cobro_explicado")
	Guardado.escribir("cobro_explicado", true)
	var botones := [["SIGUIENTE PEDIDO", seguir], ["TIENDA", tienda], ["MENÚ", _menu]]
	if not Guardado.leer("tienda_avisada"):
		botones = [["CONTINUAR", _avisar_tienda]]
	elif Partida.puede_irse():
		botones = [["TU ALMACÉN", _al_almacen], ["SIGUIENTE PEDIDO", seguir], ["MENÚ", _menu]]
	if Probar.activa and Probar.actual.id != "cobro":
		botones = Probar.al_acabar(botones)
	nivel._panel = Recibo.mostrar(interfaz, "COBRO", c, explica, botones)


func _avisar_tienda() -> void:
	Guardado.escribir("tienda_avisada", true)
	nivel._panel.queue_free()
	if not Partida.tiene("maquina_flejes"):
		Partida.producto_senalado = "maquina_flejes"
	nivel._panel = Ui.cuadro(interfaz, "MEJORAS", [], [["IR A LA TIENDA", tienda]], -1, false)
	Ui.poner_mensaje(nivel._panel, "Con tu dinero puedes mejorar el almacén\npara trabajar más rápido y mejor.")


func _al_almacen() -> void:
	Partida.producto_senalado = "almacen"
	tienda()


func seguir() -> void:
	Partida.continuar(nivel.get_tree())


func tienda() -> void:
	Partida.a_la_tienda = true
	nivel.get_tree().change_scene_to_file("res://escenas/tienda.tscn")


func _menu() -> void:
	nivel.get_tree().change_scene_to_file("res://escenas/menu.tscn")
