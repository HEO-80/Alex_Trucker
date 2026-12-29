class_name TipoPalet
extends Resource
## Un palet con su carga. Los datos están en datos/palets/.

@export var id: StringName
@export var nombre := ""
## Largo y ancho en casillas de 10 cm (12x8: europeo)
@export var medida := Vector2i(12, 8)
## Casillas que ocupa en la cuadrícula del camión: columnas y filas
@export var casillas_camion := Vector2i(2, 1)
@export var textura: Texture2D
@export var textura_rota: Texture2D
@export_group("Carga")
@export var caja: TipoCaja
@export var cajas_por_capa := 2
@export var alturas := 2
@export var ancho_caja := 40.0  ## Px en pantalla
@export var aplasta_cajas := false  ## Si se pone encima de cajas, las rompe
@export var nada_encima := false  ## Si se le pone algo encima, se cae todo
@export var viene_precintado := false  ## Ya trae los flejes puestos
## Dibujo de toda la carga junta. Sin él, se montan las cajas una a una
@export var textura_suelta: Texture2D
@export var ancho_suelta := 0.0  ## Px en pantalla
@export var textura_precintada: Texture2D
@export var ancho_precintada := 0.0
@export_group("Placa")
@export var placa := false  ## No es un palet: tapa baches y huecos
@export var aguanta_toro := false
@export_group("Manejo")
@export var inestabilidad := 1.0
@export var velocidad := 1.0  ## Multiplica la del vehículo


func vacio() -> bool:
	return alturas == 0


## Lo que sube una pila con él: 1 uno bajo, 2 uno de cajas altas, 0 vacío.
func altura() -> int:
	return 0 if vacio() else (2 if nada_encima else 1)


func cajas() -> int:
	return cajas_por_capa * alturas


## El mismo palet con otras cajas. La carga pesada no lleva cajas y se queda como está.
func con_caja(otra: TipoCaja) -> TipoPalet:
	if caja == null or caja.cubo == null or caja == otra:
		return self
	var p: TipoPalet = duplicate()
	p.caja = otra
	if textura_suelta:
		p.textura_suelta = otra.monton
		p.ancho_suelta = otra.ancho_monton
	var torre := cajas_por_capa == 1
	p.textura_precintada = otra.torre if torre else otra.cubo
	p.ancho_precintada = otra.ancho_torre if torre else otra.ancho_cubo
	return p


## El dibujo de la carga envuelta en film. Los hace herramientas/preparar_imagenes.py.
func textura_film() -> Texture2D:
	return load("res://assets/sprites/film_%s_%s.png" % ["torre" if cajas_por_capa == 1 else "cubo", caja.id])


## Si sus cajas se pueden romper por el camino.
func se_rompe() -> bool:
	return caja != null and caja.textura_rota != null
