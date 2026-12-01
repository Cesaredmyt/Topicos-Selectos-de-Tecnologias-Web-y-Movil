# Explicación — Proyecto 1 (Mascotas / veterinaria)

## 1. Qué es y cómo fluye

Una app Flutter (atención + catálogo) conectada a un backend con **microservicios**: un gateway (nginx), el servicio `pedidos` (Django + PostgreSQL) y el servicio `recomendar` (Flask, con los modelos). El sistema recomienda cuánta prisa tiene una mascota en ser atendida. Por qué se separó así, en `DECISION_ARQUITECTURA.md`.

```
Flutter ──HTTP──► gateway (nginx :8080)
                    ├─ /mascotas/recomendar/ ──► recomendar (Flask): modelo .joblib + reglas de seguridad
                    └─ /mascotas/…           ──► pedidos (Django): urls → views → repositorio → PostgreSQL
                                                   └─ cliente_recomendar ──HTTP──► recomendar
```

Flujo del usuario:

1. **Atención:** formulario con 8 datos (y el modelo que decide) → `POST /mascotas/recomendar/` → panel con nivel, confianza, corrección por reglas, ranking y proceso paso a paso. **No guarda nada.**
2. **Registrar:** el botón «Registrar solicitud» manda `POST /mascotas/pedidos/`: `pedidos` valida, le pregunta a `recomendar`, guarda en PostgreSQL y devuelve el folio (`MAS-XXXX`).
3. **Consultar:** el cuadro «Consultar una solicitud» usa `GET /mascotas/pedidos/<folio>/`.
4. **Catálogo:** lista (`GET /productos/`), búsqueda (`?q=`) y detalle (`GET /productos/<id>/`).

La app **solo habla con el gateway**. No conoce las direcciones de `pedidos` ni de `recomendar`.

## 2. Qué decide el modelo y por qué urgencia

Se eligió urgencia en vez de tamaño de kit porque con un solo recomendador no se duplican dataset, reglas, pantallas y análisis.

- **Clases (4, ordenadas):** leve, normal, prioritaria, urgente.
- **Entradas (8):** especie, edad (meses), síntoma principal, horas con el síntoma, si come y toma agua, si hay sangrado o convulsión, vacunas al día y medicación.

## 3. El dataset y la elección del algoritmo

**Dataset sintético** (`dataset-urgencia/generar_dataset.py`). Igual que el generador del profe, pero de mascotas: cada caso es aleatorio, la etiqueta se calcula con un **puntaje de gravedad** y se le agrega ruido.

- Puntos por síntoma: picazón 0, tos y cojera 1, diarrea 1.5, vómito, no come y herida 2, decaimiento 3, dificultad para respirar 5.
- Suman: más de 24 h (+1), más de 72 h (+1), vómito o diarrea por más de 12 h (+1), cría de menos de 4 meses o mascota de más de 10 años (+1), no come ni toma (+1.5), sin vacunas (+0.5, o +1 si es menor de un año), con medicación (+0.5), sangrado o convulsión (+6).
- Resta: «ya se trató» (−1).
- Umbrales: menos de 1.5 leve, menos de 3.5 normal, menos de 5.5 prioritaria, el resto urgente.
- Ruido: variación aleatoria en el puntaje y 3 % de etiquetas cambiadas a un nivel vecino.

**Los datos y los puntos son inventados para el ejercicio.** No vienen de una clínica ni de un veterinario, y no deben presentarse como criterio médico real.

**¿Está balanceado?** Reparto de las clases: leve 21.0 %, normal 42.0 %, prioritaria 25.6 %, urgente 11.4 %. No es perfecto, pero ninguna clase está casi vacía (no pasa lo de «5 casos contra 9 995»), así que el modelo no se va por la clase más grande. La más chica es justo la más delicada (urgente), por eso se mira su *recall* aparte.

**¿Qué algoritmo da el mejor resultado?** Los apuntes piden decidirlo con datos, así que `comparar_algoritmos.py` entrena cinco con el mismo 80 % de entrenamiento y los prueba con el mismo 20 % (resultado completo en `comparacion_algoritmos.txt`):

| Algoritmo | Exactitud | Validación cruzada (5 partes) | Recall de «urgente» |
| --- | --- | --- | --- |
| Árbol de decisión (profundidad 8) | 72.4 % | 72.4 % ± 0.7 | 61.2 % |
| Regresión logística | 74.2 % | 73.6 % ± 1.1 | 70.9 % |
| **Random Forest** | **77.0 %** | **76.8 % ± 1.1** | 72.2 % |
| Gradient Boosting | 76.0 % | 76.2 % ± 0.9 | 65.2 % |
| Red neuronal (MLP) | 76.7 % | 76.5 % ± 0.9 | **77.5 %** |

- **Random Forest** tiene la mejor exactitud y es el modelo por defecto.
- La **red neuronal** casi empata en exactitud (la diferencia está dentro del margen de error de la validación cruzada) y es la que **detecta más casos urgentes**.
- El **árbol** es el peor en exactitud y en urgentes, pero es el más fácil de explicar y de entrenar (0.2 s).
- Regresión logística y Gradient Boosting se compararon pero no se dejaron en el servicio: no ganan en nada.

Por eso la app deja **elegir entre los tres** (tarjetas «¿Qué modelo decide?»), igual que la app de entregas. Los tres se entrenaron una sola vez (`entrenar_arbol.py` y `entrenar_modelos.py`) y se consultan muchas veces.

Limitación honesta: el 77 % **no** es una medida de qué tan bien aconseja el sistema, sino de qué tan bien aprendió una regla inventada con ruido. Los errores casi siempre son entre niveles vecinos y lo grave lo cubren las reglas.

## 4. Las reglas de seguridad

`recomendar/reglas.py` define 4 reglas, cada una devuelve un nivel **mínimo**:

| Regla | Mínimo |
| --- | --- |
| Sangrado o convulsión | urgente |
| Dificultad para respirar | urgente |
| Cría (menos de 4 meses) con vómito o diarrea por más de 12 h | prioritaria |
| Más de 24 h sin comer ni tomar agua | prioritaria |

Si el modelo da un nivel **menor** al mínimo, se sube; si da uno igual o mayor, se respeta. Las reglas solo suben, nunca bajan. Así el sistema nunca queda por debajo de lo que exige la seguridad. Hay una prueba que lo revisa con los tres modelos (`test_las_reglas_nunca_bajan_el_nivel`).

**Qué se observó** (con el árbol, probando 3 888 combinaciones de casos): las reglas actuaron 198 veces (contadas por regla): «más de 24 h sin comer» 108, «dificultad para respirar» 78 y «cría con vómito o diarrea» 12. En ninguna el modelo falló con sangrado o convulsión, así que esa regla es una red de seguridad que no llegó a actuar. No se repitió este conteo con el bosque ni con la red.

**Confianza en un caso corregido:** es la probabilidad que el modelo le dio al nivel final. En el caso de ejemplo el árbol daba 94 % a `normal` y solo 6 % a `prioritaria`; la pantalla muestra «Confianza: 6 %» junto con el aviso de que las reglas subieron el nivel. Puede parecer raro, pero es honesto.

## 5. Backend: qué hace cada archivo

**Servicio `recomendar`** (`backend/recomendar/`):

| Archivo | Para qué |
| --- | --- |
| `app.py` | Flask. `POST /sugerir` y `GET /salud`. Carga el modelo al arrancar para no tardar en la primera petición. |
| `caso.py` | Los 8 campos, sus límites y la validación. |
| `reglas.py` | Las reglas de seguridad (Strategy). |
| `recomendador.py` | Carga el modelo elegido, calcula el ranking con `predict_proba`, aplica las reglas y arma el proceso paso a paso (Adapter). |
| `modelo/` | Los tres `.joblib`. |
| `tests.py` | 12 pruebas. |

**Servicio `pedidos`** (`backend/pedidos/`, Django):

| Archivo | Para qué |
| --- | --- |
| `mascotas/models.py` | `Producto` (catálogo) y `Pedido` (folio, los 8 datos, modelo usado, nivel, confianza, si hubo corrección, motivo, si fue plan B, fecha). |
| `mascotas/repositorio.py` | Las consultas: listar y buscar productos, crear el pedido con su folio, buscar por folio. |
| `mascotas/caso.py` | Valida el JSON que llega antes de guardar nada. |
| `mascotas/cliente_recomendar.py` | Le pide el nivel a `recomendar` por HTTP (3 s de espera) y traduce la respuesta a una `Sugerencia`. |
| `mascotas/views.py` | Arma cada respuesta. `crear_pedido` coordina todo y aplica el plan B. |
| `mascotas/urls.py` | Las rutas (sin `/recomendar/`: esa va directo a `recomendar` por el gateway). |
| `plataforma/settings.py` | Usa PostgreSQL si existe `POSTGRES_HOST` y SQLite si no. |

**Gateway** (`backend/gateway/nginx.conf`): manda `/mascotas/recomendar/` a `recomendar`, el resto de `/mascotas/` a `pedidos`, `/salud/…` a cada servicio y `/` a la app web si está construida. Pone los encabezados CORS (y quita los de Django para que no salgan duplicados, lo que el navegador rechaza). Si un servicio no existe, contesta un JSON `502` en vez de caerse.

**Validación** (`pedidos/mascotas/caso.py`): revisa que el cuerpo sea JSON en UTF-8, que estén los 8 campos, que los números sean números y estén en rango (por ejemplo, edad de 0 a 300 meses), que las opciones sean válidas y que el modelo exista. Si algo falla, responde 400 y no llama a `recomendar` ni guarda nada.

**Folio** (`repositorio._nuevo_folio`): `MAS-` más 4 caracteres hexadecimales al azar; se repite hasta que no exista.

**`POST /pedidos/` siempre consulta a `recomendar` otra vez**, aunque la app ya haya pedido la recomendación. Así el servidor **no confía en lo que diga el cliente**: nadie puede registrar una solicitud con un nivel inventado.

**Plan B:** si `recomendar` no responde en 3 s o contesta un error suyo (500 o más), la solicitud **sí se guarda**, con nivel `urgente` por precaución, `plan_b = true` y confianza 0. La respuesta es 503 con el folio. Si `recomendar` contesta 400 (caso mal armado), **no** se guarda nada: el plan B escondería el problema.

## 6. Flutter: qué hace cada archivo

| Archivo | Para qué |
| --- | --- |
| `main.dart` | Arranca, la barra superior, las pastillas «Pedidos» y «Recomendar» (revisan `/salud/…`) y las dos secciones (Atención y Catálogo). |
| `tema.dart` | Paleta naranja/terracota, café y crema, el estilo de los campos y el color de cada nivel. |
| `modelos/` | `Producto`, `Caso` (arma el JSON), `Recomendacion` (lee las tres respuestas del servidor) y los textos de cada nivel. |
| `servicios/api_mascotas.dart` | La URL base y las llamadas. `_llamarCrudo` y `_llamar` unifican el manejo de errores. |
| `pantallas/atencion.dart` | Formulario con validación, ejemplos, elección del modelo, registro y consulta por folio. |
| `pantallas/catalogo.dart` y `detalle_producto.dart` | Tarjetas con búsqueda y detalle, con `FutureBuilder`. |
| `widgets/` | Piezas reutilizables: barra superior, tarjeta numerada, campo numérico, opciones en pastilla, interruptor, rejilla adaptable, panel de resultado, estado de servicios y avisos. |

La interfaz parte de la estructura de la app de entregas (panel de resultado a la derecha con ranking y proceso paso a paso, estado de servicios y ejemplos con un clic). Es sencilla, solo con lo que se usa, en los tonos terracota, café y crema del proyecto Adopciones CAAM. En pantallas angostas el panel pasa debajo del formulario. Los cuatro niveles tienen color: leve (verde), normal (azul), prioritaria (ámbar) y urgente (rojo).

**Errores de red** (`_llamarCrudo`): tiempo agotado a los 10 s, sin conexión (mensaje con la URL a la que se intentó), respuesta que no es JSON y códigos 400 o más (se muestra el `error` que manda el servidor). Un registro con plan B se muestra con un aviso amarillo y el folio. En el catálogo hay botón **Reintentar**.

## 7. Qué se probó

| Prueba | Resultado |
| --- | --- |
| `python manage.py test` (pedidos) | 15 pruebas pasan: validación, cliente de `recomendar` (éxito, sin conexión, 500, 400), plan B, folio, 404, catálogo y cuerpos que no son UTF-8 |
| `python -m unittest tests -v` (recomendar) | 12 pruebas pasan: reglas, los tres modelos, reglas que nunca bajan el nivel, datos malos |
| `flutter test` / `flutter analyze` | 5 pruebas pasan, sin problemas |
| `docker compose up` | PostgreSQL (se vieron las filas en la tabla `mascotas_pedido`), migraciones, 12 productos y los 4 servicios funcionando |
| API por el gateway | Recomendación con los tres modelos, registro con folio, consulta por folio, catálogo |
| App web servida por el gateway, en el navegador | Los dos servicios en verde, ejemplo «las reglas corrigen» (perro, picazón, 30 h sin comer: de `normal` a `prioritaria`), registro con folio, ejemplo de sangrado (urgente), búsqueda «arena» (2 resultados), detalle de un producto |
| `recomendar` apagado | Catálogo sigue; recomendar en rojo; el registro sale con plan B y folio |
| `pedidos` apagado | La recomendación sigue; el catálogo avisa con un JSON claro |
| Tres copias de `pedidos` | Levantan y el catálogo responde (no se midió el reparto) |

**No se probó:** emulador Android ni celular (la app solo se corrió en el navegador); el reparto de carga entre réplicas.

**Un error que apareció al probar:** un cuerpo que no venía en UTF-8 (lo mandó `curl` desde Windows con acentos) daba 500 en lugar de 400, porque `json.loads` lanza `UnicodeDecodeError` y solo se atrapaba `JSONDecodeError`. Se corrigió atrapando `ValueError` y tiene su prueba. Otro, de la versión anterior: la búsqueda no filtraba por escribir `setState(() => _productos = listarProductos(...))`, porque la flecha devuelve el `Future` y `setState` no lo acepta; se arregló con llaves. Por cosas como estas se prueba corriendo y no solo con `flutter analyze`.

## 8. Limitaciones

- No hay autenticación ni límite de peticiones en el gateway.
- Los datos del catálogo y del dataset son inventados.
- La búsqueda del catálogo es solo por nombre.
