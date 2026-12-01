# Proyecto 1 — Análisis de patrones (Mascotas / veterinaria)

- **Nombre:** Cesar Enrique Díaz Maldonado
- **Matrícula:** 22121331
- **Dominio:** Mascotas / veterinaria (el recomendador decide el nivel de atención)
- **Arquitectura:** gateway (nginx) + `pedidos` (Django, PostgreSQL) + `recomendar` (Flask, modelos). Por qué, en `DECISION_ARQUITECTURA.md`.

Rutas abreviadas: `pedidos/` es `backend/pedidos/mascotas/`, `recomendar/` es `backend/recomendar/` y `app/` es `app/lib/`.

## Patrones del servidor (web)

| Patrón | Archivo | Problema que evita |
| --- | --- | --- |
| **Strategy** (reglas) | `recomendar/reglas.py` (`REGLAS` y `nivel_minimo`) | Sin él, las reglas de seguridad serían una cadena de `if` dentro del recomendador. Cada regla es una función aparte con un solo trabajo, y agregar una nueva es agregar una función a la lista `REGLAS`. |
| **Strategy** (modelo) | `recomendar/recomendador.py` (`MODELOS`, `RecomendadorSklearn(clave)`) | Árbol, bosque y red son intercambiables: el servicio los elige por el parámetro `modelo`. Sin esto habría un `if modelo == …` en la vista y una clase por algoritmo. |
| **Adapter** (en `recomendar`) | `recomendar/recomendador.py` (`RecomendadorSklearn`, `ResultadoRecomendacion`) | El modelo de scikit-learn habla en `predict_proba` y arreglos. El adaptador lo convierte en nivel, confianza, corrección, ranking y proceso. El servicio solo conoce ese resultado; si se cambia el algoritmo, `app.py` no se toca. |
| **Adapter** (en `pedidos`) | `pedidos/cliente_recomendar.py` (`Sugerencia.desde_json`, `sugerir`) | `pedidos` no tiene el modelo: recibe un JSON por red. El adaptador lo convierte en un objeto `Sugerencia` y traduce las fallas de red a dos excepciones (`RecomendarNoDisponible`, `RecomendarRechazo`). Si `recomendar` cambia su formato, solo se toca este archivo. |
| **Repository** | `pedidos/repositorio.py` | Las vistas no escriben consultas al ORM. Pedir productos, crear el pedido y buscar el folio están en un solo archivo. Por eso `views.py` solo valida y responde. |
| **Gateway** | `backend/gateway/nginx.conf` | Una sola puerta de entrada para el cliente. Sin ella, Flutter tendría que conocer la dirección de cada servicio (y el `.apk` quedaría con direcciones internas de Docker). Además pone el CORS en un solo lugar. |
| **Front Controller** | `gateway/nginx.conf` (rutas por prefijo), `pedidos/urls.py` y `plataforma/urls.py` | Toda petición entra por una tabla de rutas que decide quién la atiende (nginx elige el servicio; Django elige la vista). Evita que cada servicio o vista revise la ruta por su cuenta. |
| **Facade** (ligera) | `pedidos/views.py` (`crear_pedido`) | La app manda un solo `POST` y no sabe que detrás hay validación, una llamada a otro servicio, el plan B y el guardado en la base. |
| **Timeout + plan B** (fallback; no es un circuit breaker completo) | `pedidos/cliente_recomendar.py` (3 s) y `pedidos/views.py` (`_plan_b`, `NIVEL_POR_DEFECTO`) | Si `recomendar` se cae o tarda, `pedidos` se quedaría esperando o respondería un error sin registrar nada. Con el plan B la solicitud se guarda con un nivel de precaución y se marca como no evaluada. |
| **MVC** (versión de Django, MVT sin plantillas) | `pedidos/models.py` (modelo), `pedidos/views.py` (controlador), el JSON como «vista» | Separa los datos, la lógica de la petición y lo que se devuelve. Cambiar el formato de la respuesta no toca las tablas. |

**Patrones que no aplican (todavía):** *Observer* (no hay efectos después de guardar), *BFF* (hay un solo cliente, Flutter, para web y móvil; el gateway ya sirve de puerta única).

## Patrones y decisiones del cliente (Flutter)

| Patrón o decisión | Archivo | Problema que evita |
| --- | --- | --- |
| **Servicio separado de la pantalla** (parecido a Repository) | `app/servicios/api_mascotas.dart` | Si las pantallas hicieran sus propias llamadas HTTP, repetirían la URL, el manejo de errores y el `jsonDecode` en cada una. Con el servicio, un cambio de URL o de error se hace en un solo lugar. |
| **Modelos con `fromJson` / `toJson`** | `app/modelos/` | Evita pasar mapas sueltos (`datos['nivel']`) por toda la app, donde un error de escritura solo se descubre al correrla. Una sola clase `Recomendacion` lee las tres respuestas del servidor (recomendar, registrar y consultar). |
| **Composición de widgets** | `app/widgets/` (`Tarjeta`, `CampoNumero`, `OpcionesPastilla`, `InterruptorTarjeta`, `Rejilla`, `PanelResultado`) | Evita repetir el mismo campo con el mismo estilo y la misma validación en cada formulario. |
| **Tema único** | `app/tema.dart` | Los colores y el color de cada nivel están en un solo archivo; cambiar la paleta no toca las pantallas. |
| **Estado local con `setState`** | `app/pantallas/atencion.dart`, `catalogo.dart` | La app tiene pocas pantallas y el estado (`_resultado`, `_registrando`, el modelo elegido) no se comparte, así que no hace falta nada más pesado (BLoC, Riverpod). Es una decisión de diseño; si crece, es lo primero que se revisa. |
| **`FutureBuilder`** | `app/pantallas/catalogo.dart`, `detalle_producto.dart` | Pinta carga, error o lista según el estado de la petición, sin variables a mano para cada caso. |
| **Pantalla delgada** | `app/widgets/panel_resultado.dart` | El panel solo muestra lo que devuelve el servidor. Las reglas de seguridad viven en `recomendar`, para no escribirlas dos veces ni que se puedan saltar desde el cliente. |
| **MVC** (a grandes rasgos) | `app/pantallas/` (vista), `app/modelos/` (modelo), `app/servicios/` (acceso al servidor) | Separa lo que se ve, los datos y la comunicación. |
| **Pestañas que conservan estado** | `app/main.dart` (`Visibility` con `maintainState`) | Cambiar de pestaña no borra lo que se escribió en el formulario. |

## Diferencia web y móvil

El mismo código Flutter corre en Chrome y en Android. Lo único que cambia es la URL base (`127.0.0.1:8080` en Chrome, `10.0.2.2:8080` en el emulador), que se pasa con `--dart-define=URL_BASE=…`. Por eso no hay una arquitectura distinta por plataforma. El CORS lo pone el gateway (solo lo necesita Chrome cuando la app corre en otro puerto; si la app web la sirve el mismo gateway, ni eso). Android no lo necesita.

## Un caso donde las reglas corrigen al modelo

Perro de 36 meses con picazón desde hace 30 horas, que no come ni toma agua, con vacunas al día y sin medicación.

| | Árbol | Random Forest | Red neuronal |
| --- | --- | --- | --- |
| El modelo prefiere | `normal` (94 %) | `normal` (88 %) | `normal` (90 %) |
| La regla `sin_comer_ni_beber` exige | al menos `prioritaria` | igual | igual |
| Nivel final | `prioritaria` | `prioritaria` | `prioritaria` |
| Confianza que mostraba el modelo para ese nivel | 6 % | 6 % | 3 % |

Motivo mostrado: «las reglas de seguridad subieron el nivel de normal a prioritaria: más de 24 horas sin comer ni tomar agua».

El modelo se confunde porque la picazón pesa muy poco en el dataset. La regla evita que un caso donde la mascota lleva más de un día sin comer ni tomar agua se quede como «puede esperar». Las reglas solo pueden **subir** el nivel, nunca bajarlo (`recomendar/recomendador.py`).

## Comparación con el ejemplo de clase (medios de entrega)

Se parte de la misma estructura que el proyecto de entregas: servicio `recomendar` con un modelo en `.joblib`, un adaptador que lo envuelve, reglas del negocio que revisan lo que sugiere, servicio `pedidos` con plan B y un gateway nginx. La diferencia está en cómo se usan las reglas. En medios, `es_posible` **descarta** lo imposible (un dron de noche) y se pasa al siguiente del ranking. Aquí no hay opciones imposibles sino niveles que **no pueden ser menores** a cierto mínimo, así que la regla sube directo al nivel mínimo en vez de buscar el siguiente. Por ser un tema de salud, además, el resultado se presenta como orientación y no como diagnóstico, los cuatro niveles son ordenados (leve < normal < prioritaria < urgente), cosa que los cuatro medios no eran, y el plan B no es «el medio que sirve para todo» sino el **nivel más alto**, porque es el único que nunca queda por debajo de una regla. Otra diferencia: aquí `pedidos` es Django con PostgreSQL y los pedidos se guardan de verdad (en el ejemplo de clase se guardaban en una lista en memoria).
