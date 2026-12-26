**Documento de Diseño de Juego: Camionero Alex**

*Concepto, mecánicas, progresión de niveles, escena final y diseño actualizado del protagonista*

**Presentación del Personaje Principal**

- **Nombre:** Alex (o el nombre que elijas)

- **Contexto:** Es su **primer día** como camionero. Es un chico joven, con ganas de demostrar que puede con el trabajo, pero con los nervios lógicos de un novato. Viste una camiseta holgada, unos vaqueros y botas de trabajo. Su expresión es una mezcla de determinación e incertidumbre.

- **Diseño visual acordado (Pixel Art / estilo Scott Pilgrim):** 24 años, moreno, gorra roja con el escudo del Real Zaragoza, jersey azul con chaleco negro, pantalones negros con línea amarilla lateral y zapatos de seguridad.

**Escena de Introducción (Mini Cutscene)**

- **JEFE (Voz ronca, con un walkie-talkie en la mano):** "¡Oye, tú, el nuevo! ¡Alex! ¡Deja de mirar las nubes y ven aquí!"

- **ALEX (Pensamiento, voz en off):** "Vale, Alex, tranquilidad. Es solo conducir un tráiler enorme y cargar toneladas de mercancía... ¿Qué podría salir mal?"

- **JEFE:** "Antes de que toques un volante, necesito que demuestres que sabes cargar el camión sin hacer una torre de Pisa. Toma las llaves de la traspaleta. La carga está en el muelle 3. Y Alex... intenta que la mercancía llegue en una sola pieza, ¿vale?"

**Pantalla 1: La Carga — "El Tetris del Camionero"**

- **Objetivo:** Cargar X número de palets en el camión antes de que se acabe el tiempo.

- **Mecánica principal:** Puzzle/logística en 2D (vista lateral o vista desde arriba).

- **Controles:**

- Deslizar el dedo para mover la traspaleta eléctrica (adelante/atrás).

- Botones en pantalla para **levantar/bajar** la horquilla y **inclinar** la paleta (para sortear obstáculos).

- **Desafíos:**

- **Palets de diferentes tamaños y tipos:**

- **Palet Estándar:** Fácil de llevar.

- **Palet Alto** (de cajas ligeras): Más inestable; se vuelca si aceleras o giras bruscamente.

- **Palet Pesado:** Más estable, pero la traspaleta va más lenta.

- **Obstáculos en el camino:**

- **Baches:** Si pasas por encima muy rápido, el palet se balancea peligrosamente.

- **Huecos en el suelo:** Tienes que esquivarlos o el palet se atasca.

- **Cajas en el pasillo:** Reducen el espacio para maniobrar.

- **Feedback visual:** Un **"medidor de equilibrio"** arriba de la traspaleta. Si se llena (por un movimiento brusco), el palet se cae y se rompe.

- **Final:** Al cargar el último palet, suena un claxon.

- **JEFE (Voz):** "¡Bien hecho, chaval! No está mal para ser el primero. Bueno, el camión está listo. Tienes las direcciones en el GPS. ¡Y no te entretengas! Las entregas no se hacen solas."

**Pantalla 2: El Reparto — "Contrarreloj en la Carretera"**

- **Objetivo:** Llegar a todos los puntos de entrega en el mapa antes de que se agote el tiempo.

- **Mecánica principal:** Conducción en 2.5D o vista superior, con física de vehículos.

- **Controles:**

- **Acelerar/Frenar** (botones o deslizar hacia arriba/abajo).

- **Girar** (botones izquierda/derecha o inclinar el móvil).

- **Botón de Turbo:** *Aumenta la velocidad notablemente durante unos segundos (con cooldown).*

- **Gestión de riesgos:** Usar el **Turbo** te ayuda a ganar tiempo, pero:

- El camión responde peor a los giros.

- Los baches y obstáculos provocan más sacudidas.

- **El Medidor de Daño:** Una barra en la parte superior de la pantalla que se va llenando de **verde** a **rojo**. Se llena con cada **choque**, **frenazo brusco** o **pasada fuerte por un bache**. Si se llena completamente:

- **Game Over (Pantalla):** Se muestra el camión parado con la carga desparramada por el suelo.

- **JEFE (Voz, exasperado):** "¡¿En serio?! ¡Era una carga de componentes electrónicos! No sé ni para qué te pago. ¡Recoge tus cosas y vete!"

- *(Reinicio al último checkpoint o menú principal).*

**Pantalla 3: La Carga Fría — "Contra el Reloj y el Espacio"**

- **Objetivo:** Llenar el camión con neveras rodantes antes de que lleguen más.

- **Mecánica principal:** Puzzle bajo presión. Es una evolución de la Pantalla 1, pero más estresante.

- **El nuevo desafío:**

- Las **neveras rodantes** aparecen en una cinta transportadora a un ritmo constante.

- Tienes que colocarlas de forma eficiente dentro del camión (como un Tetris).

- Si el camión se llena y siguen llegando neveras, tendrás que apilarlas **en la parte superior de las demás**.

- **El peligro de la prisa:**

- Las neveras **apiladas** son mucho más inestables.

- Un movimiento brusco con la traspaleta hará que las neveras superiores se caigan y se **rompan**.

- Si se rompen demasiadas, el jefe te despide.

- **Final exitoso:** Logras cargar todas las neveras sin romper muchas (o ninguna).

- **JEFE (Voz, sorprendido):** "Increíble. Al final vas a servir para esto. Buen trabajo, Alex. Mañana te espero para una ruta más larga... ¡No me falles!"

**Resumen de la Progresión del Juego (Pantallas 1–3)**

- **Fase 1 (Habilidad/Puzzle):** Aprender los controles básicos y la física de la carga.

- **Fase 2 (Arcade/Reflejos):** Aplicar la conducción bajo presión y gestionar el riesgo.

- **Fase 3 (Estrés/Gestión):** Combinar la habilidad de carga con la gestión del tiempo y el espacio, llevando la mecánica principal al límite.

**¿Por qué funciona?**

- **Variedad:** No es monótono; cambia de género sutilmente entre pantallas.

- **Progresión de dificultad:** Cada pantalla introduce una capa nueva de desafío.

- **Narrativa simple pero efectiva:** La historia del primer día de trabajo da un hilo conductor perfecto.

**Próximo paso:** *Con esta estructura clara, el siguiente paso sería hacer un boceto en papel de cada pantalla (un wireframe) para definir exactamente cómo se verá y dónde irán los botones. ¡Es el momento perfecto para ello!*

**Pantalla 4: Entrega en el "Reino de Hielo"**

- **Contexto:** Tras una tensa conducción, Alex llega al centro de distribución "Reino de Hielo". El ambiente es gélido y el suelo del muelle de descarga está cubierto de una fina capa de hielo.

**Parte 4A: Conducción de Alto Riesgo**

- **Objetivo:** Llevar el camión hasta el muelle de descarga sorteando obstáculos en una carretera helada.

- **Mecánica principal:** Conducción con física de derrape y gestión del estado de la carga.

- **Física de conducción mejorada:** El camión **derrapa** fácilmente al girar. Los frenos son menos efectivos.

- **Controles:** Se vuelven más "sensibles". Un toque brusco al girar puede hacer que el camión gire sobre sí mismo.

- **La influencia de la carga (El nuevo desafío):** En la esquina de la pantalla, un indicador muestra *"Neveras Apiladas: X"*. Cada nevera apilada añade inestabilidad:

- **Más altura = Centro de gravedad más alto:** El camión se volcará con mayor facilidad en las curvas cerradas o al esquivar obstáculos bruscamente.

- **Más peso = Mayor inercia:** Cuesta más frenar y acelerar, y los derrapes son más largos y peligrosos.

- **Obstáculos en la carretera helada:**

- **Trampas de hielo:** Zonas especialmente resbaladizas que te harán perder el control si pasas por encima.

- **Montículos de nieve:** Frenan en seco al camión, provocando que las neveras apiladas se balanceen violentamente.

- **Otros camiones estacionados:** Chocar contra ellos daña gravemente la carga.

- **El Medidor de Daño Final:** Es la misma barra de la Pantalla 2, pero ahora es **mucho más sensible**. Se llena con:

- Cada choque o volcadura.

- Cada "sacudida fuerte" (provocada por un frenazo o un bache a alta velocidad; con neveras apiladas, ¡cualquier bache es una sacudida fuerte!).

- Si el medidor se llena, se oye un estruendo y la palabra **"GAME OVER"** se congela sobre la pantalla. El jefe te despide por teléfono por haber arruinado la carga de productos congelados.

**Parte 4B: El "Curling" de las Neveras (Minijuego de Descarga)**

- **Objetivo:** Deslizar un número determinado de neveras rodantes para que se detengan dentro de las zonas delimitadas en el suelo (como las dianas del curling), antes de que se acabe el tiempo.

- **Mecánica principal:** Lógica y precisión con física realista.

- **El escenario:** Una nave enorme y congelada. El suelo es de hielo pulido. Hay varias **"dianas"** o zonas de descarga marcadas en el suelo.

- **Controles:**

- **Ajustar la dirección:** Deslizar el dedo para apuntar (una flecha indica la trayectoria).

- **Ajustar la fuerza:** Una barra de potencia que sube y baja. Debes soltar en el momento justo.

- **¡Lanzar!:** Botón de "Lanzar". La nevera se desliza por el hielo con la inercia y dirección que le hayas dado.

- **Desafíos:**

- **Suelo resbaladizo:** Las neveras no se detienen fácilmente. Hay que calcular la fuerza perfecta para que se queden *justo* dentro de la zona.

- **Zonas de diferente valor:** Algunas zonas dan más puntos o son obligatorias para pasar el nivel.

- **Obstáculos en el camino:** Puedes usar los bordes de otras neveras ya colocadas para "robar" y ajustar tu trayectoria, como en el curling real. Pero si chocas demasiado fuerte, puedes sacar una nevera que ya estaba bien colocada.

- **Final exitoso:** Al colocar la última nevera en su zona, suena una campana y los trabajadores del almacén aplauden.

**Final del Juego: La Recompensa y el Futuro**

**Escena Final — En la Oficina del Jefe:** La pantalla muestra la oficina del jefe, ahora con una vista del nuevo camión aparcado fuera.

- **JEFE (Sonriendo, con una taza de café en la mano):** "Alex, tengo que admitirlo... al principio pensé que no durarías ni medio día. Pero cargaste el camión como un veterano, te comiste la carretera con ese tráiler viejo y has descargado en el 'Reino de Hielo' como si hubieras nacido allí. Eso tiene mérito."

- **ALEX (Voz en off, más seguro):** "Gracias, jefe. Solo era mi primer día..."

- **JEFE:** "Exacto. Y por eso, ese primer día se merece una recompensa. Ese tráiler antiguo ya tiene dueño. A partir de mañana, te llevarás esta bestia." (Señala por la ventana).

- **¡Pantalla de Logro Desbloqueado!:** Se muestra un modelo 3D del **nuevo camión**, más moderno, con mejor suspensión y un diseño aerodinámico. Texto: *"¡CAMIONERO DE VERDAD DESBLOQUEADO!"*

- **JEFE (Voz en off):** "Mañana nos llega un trabajo internacional... Suiza. Montañas, nieve y cargas mucho más valiosas. ¿Crees que podrás con ello?"

- **ALEX (Voz en off, con una sonrisa):** "Intente detenerme, jefe."

<table>
<colgroup>
<col style="width: 100%" />
</colgroup>
<thead>
<tr class="header">
<th><p><em><strong>"El viaje acaba de comenzar..." — Próximamente en Camionero Alex: Rutas Internacionales</strong></em></p>
<p><em>Se muestran teasers de los nuevos trabajos: transportar coches de lujo, ganado vivo, maquinaria pesada, etc.</em></p></th>
</tr>
</thead>
<tbody>
</tbody>
</table>

**Resumen de la Experiencia Completa del Juego**

| **Pantalla**   | **Enfoque**        | **Rol en la progresión**                                                      |
|----------------|--------------------|-------------------------------------------------------------------------------|
| **Pantalla 1** | Carga              | Aprende los fundamentos.                                                      |
| **Pantalla 2** | Conducción         | Aplica la presión del tiempo.                                                 |
| **Pantalla 3** | Carga bajo presión | Combina lógica y gestión del estrés.                                          |
| **Pantalla 4** | Entrega final      | Maestría: combina conducción de precisión con un minijuego de habilidad pura. |
