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
@export_group("Manejo")
@export var inestabilidad := 1.0
@export var velocidad := 1.0  ## Multiplica la del vehículo


func vacio() -> bool:
	return alturas == 0
