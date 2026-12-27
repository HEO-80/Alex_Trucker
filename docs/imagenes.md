# Imágenes

Los originales están en `arte_original/` y no se modifican. `herramientas/preparar_imagenes.py` y `herramientas/preparar_carretera.py` los recortan y los dejan en `assets/`. Para que un script use una imagen, el nombre tiene que ser exactamente el que figura aquí, comas incluidas.

Revisado el 27-12-2026 buscando cada nombre en los scripts, las escenas y los datos.

## Originales

| Imagen | ¿Se usa? | Dónde |
|---|---|---|
| `01_alex_ficha.jpg` | Sí | Caras de los diálogos, introducción, oficina y menú |
| `02_jefe_ficha.jpg` | Sí | Caras de los diálogos, introducción, oficina y game over |
| `03_alex_lado_1.png`, `03_alex_lado_234.png` | Sí | Alex andando de lado |
| `04_05_alex_arriba_abajo.png` | Sí | Alex andando de espaldas y de frente |
| `06_carga.png` | En parte | Las tres traspaletas de arriba. Los palets y cajas, no: están en isométrico |
| `07_camion_almacen.png` | En parte | Camión abierto, bache, hueco, cono, cajas y pila de palets. Sobran la estantería y el palet gris |
| `08_palets_cajas_toro.png` | En parte | Palet, caja, caja rota y carga pesada. El toro vacío, no |
| `09_alex_toro.png` | Sí | Alex en el toro |
| `10_fondo_muelle.png` | Sí | Fondo de cargar y descargar |
| `11_fondo_intro.png` | Sí | Introducción. También la oficina, mientras falta su fondo |
| `12_fondo_menu.png`, `13_menu_piezas.png` | Sí | Menú |
| `14_camion_vistas.png` | Sí | Camión del jefe en la carretera |
| `15_se_cruzan.png` | Sí | Personas y animales que se cruzan |
| `16_trafico.png` | En parte | Coches y piquete. La policía y el camión rival, no |
| `17_carretera.png` | No | La sustituyen la 19 y la 20 |
| `18_trafico_frente_espaldas.png` | En parte | Coches de frente y de espaldas. La policía y el rival, no |
| `19_carretera_piezas.png`, `20_rotonda.png` | Sí | Piezas de carretera |
| `21_bocadillos_paneles.png` | Sí | Bocadillos, ventanas, contadores y barra |
| `22_iconos.png` | En parte | Todos menos el brazo |
| `23_tienda.png` | En parte | Fotos de la tienda y edificio de destino. El muelle y el hangar no se ven en la parte 1 |
| `24_flejes_rampa_placas.png` | Sí | Flejes, rampa, placas, cajas sueltas y precintadas, cartel |
| `25_cajas_herramientas.png` | Sí | Cajas reforzada, plástico y metálica; herramientas, parche y rollo |
| `26_ayudante.png.jpeg` | Todavía no | Parte 2, pequeño |
| `27_camion_nuevo.png.jpeg` | Sí | Camión de Alex: oficina, muelle, carretera y llegada |
| `28_almacen_pequeno.png,.jpeg` | Sí | La sala de Alex |
| `28_almacen_grande.png,.jpeg` | Todavía no | Parte 2, grande |
| `28.1_almacen_propio.png.jpeg` | No | Tres puertas, vista de frente: descartada |
| `28_fondo_almacen_propio.png.jpeg` | No | Descartada |
| `28_fondo_almacen_propio.pn.jpeg` | No | Vista cenital: descartada |
| `29_fondo_hangar.png.jpeg` | Todavía no | Parte 2, grande: avión |
| `30_avion_carga.png,.jpeg` | Todavía no | Parte 2, grande: avión |
| `31_maquinas.png,.jpeg` | Todavía no | Parte 2: elevadora, retráctil, trilateral y lateral |
| `32_baterias_retractiladora.png.jpeg` | Todavía no | Parte 2: baterías y retractiladora |
| `33 .2_estanterias.png,.jpeg` | En parte | El edificio pequeño de la tienda. Las estanterías, en la parte 2 |
| `33_.2 estanterias_almacenes.png.jpeg` | No | Otra versión de la 33 |
| `33_estanterias_almacenes.png.jpeg` | No | Otra versión de la 33, en isométrico |
| `33_.3estanterias.png.jpeg` | No | Copia exacta de `33 .2_estanterias.png,.jpeg` |
| `35_neveras_hielo.png.jpeg` | Todavía no | Neveras, cinta, hielo, nieve, dianas, campana y trabajadores. Es la versión con el fondo más limpio |
| `35_.2neveras_hielo.png.jpeg`, `35_.4neveras_hielo.png.jpg` | No | Otras versiones de la 35, con sombras en el fondo |
| `36_carretera_nevada.png,.jpeg` | Todavía no | Piezas de carretera nevada. Al recortarlas se quita solo el magenta, nunca la nieve |
| `37_nave_hielo.png.jpeg` | Todavía no | Fondo del curling. Las dianas van encima, de la 35 |
| `38_movil_llamadas.png.jpg` | Todavía no | Móvil, caras de quien llama, policía y multa |

## Faltan

El texto para Leonardo está en `docs/prompts_leonardo.md`.

| Imagen | Para qué | ¿Bloquea algo? |
|---|---|---|
| `34_gato_alce.png` | Gato y alce que se cruzan. Al llegar, salen solos | No |
| `39_oficina_jefe.png` | Fondo de la despedida | No: se usa el de la introducción |
| `28_almacen_mediano.png` | Sala mediana | Sí, el almacén mediano |
| Pared del muelle con camiones | Las puertas de al lado son de otros camiones, y ahora parecen pasillos. Sin nombre ni texto todavía | Sí, corregir el muelle |

## Preparadas que no usa nadie

En `assets/sprites/`: `estanteria`, `palet_gris_deco`, `alex_cara_tranquilo`, `icono_brazo`, `icono_derecha`, `icono_izquierda`, `icono_mudo`, `icono_sonido`, `trafico_policia_*` y `trafico_rival_*`. También la música `musica_persecucion`, pensada para la policía.

## Otras carpetas

- `img/`: primeras pruebas y copias de las fichas. El juego no las usa. `Nuevo Imagen de mapa de bits.bmp` está vacía.
- `docs/referencia_nivel1.jpg`: referencia del aspecto del almacén.
- `docs/capturas/`: en el README salen `menu`, `flejes`, `carretera_cortada` y `cobro`. `carga`, `despido`, `intro`, `tienda` y `viaje` son del 26-12 y ya no se enlazan.
