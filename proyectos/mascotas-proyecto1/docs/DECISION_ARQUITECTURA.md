# Decisión de arquitectura — ¿monolito o microservicios? (Proyecto 1)

- **Nombre:** Cesar Enrique Díaz Maldonado
- **Matrícula:** 22121331
- **Decisión:** microservicios con gateway y PostgreSQL, **desde el Proyecto 1**.

## 1. Qué decía cada fuente

| Fuente | Qué dice |
| --- | --- |
| Notas del profe (Proyecto 1) | El recomendador vive en el monolito Django; gateway y microservicios van después. |
| Apuntes de clase (Proyecto 1) | Hay que **justificar** si hace falta usar microservicios. La idea es que, si se cae un servicio, no se caiga toda la aplicación. En los apuntes quedó anotado que es mejor con microservicios. |
| Proyecto de entregas (el de clase) | Ya trae la versión con microservicios: `gateway` (nginx), `pedidos` y `recomendar`, y la versión Django con PostgreSQL. |

Las Notas y los apuntes no dicen lo mismo. Las Notas piden monolito en el 1; los apuntes piden justificar la decisión. Por eso la decisión se justifica aquí y no se deja a la suerte.

## 2. ¿Era justificable quedarse en monolito?

Sí, era defendible, y hay que decirlo claro:

- Es un solo desarrollador y un solo dominio.
- La carga es mínima (una persona probando).
- Menos piezas significa menos cosas que se rompan.
- Es lo que piden literalmente las Notas para el Proyecto 1.

Si solo se midiera «qué es lo más sencillo que cumple el enunciado», ganaba el monolito.

## 3. Por qué se pasó a microservicios de todos modos

La pregunta de los apuntes no es «qué es más sencillo» sino «¿si se cae un servicio, se cae todo?». Con el monolito la respuesta es **sí**: si el modelo falla al cargarse, también deja de funcionar el catálogo y el registro de solicitudes. Con este sistema, no:

1. **El modelo es la pieza frágil y pesada.** Es la única parte que importa scikit-learn, carga archivos `.joblib` (el bosque pesa unos 7 MB) y tarda en arrancar. Separarla evita que un problema ahí tumbe lo demás.
2. **Se comprobó que la falla queda aislada** (sección 5): con `recomendar` apagado, el catálogo sigue y la solicitud **se registra igual** con un plan B; con `pedidos` apagado, sigue funcionando la recomendación.
3. **El modelo cambia por separado.** Si solo cambia un `.joblib` (por ejemplo, otro algoritmo), se reconstruye solo la imagen de `recomendar`; `pedidos` y el gateway no se tocan. Es el mismo argumento de la actividad de microservicios con Docker.
4. **Hay tres modelos intercambiables** (árbol, bosque, red). Elegirlos es un parámetro (`modelo`) que viaja hasta el servicio que los tiene.
5. **El trabajo no se tira.** El Proyecto 3 pide gateway o microservicios, y la separación ya está hecha.
6. **PostgreSQL deja de ser opcional.** Con varios contenedores y posibles réplicas, un archivo SQLite compartido no sirve (varios procesos escribiendo el mismo archivo). Por eso en Compose se usa PostgreSQL, igual que en el proyecto de entregas. Sin Docker, el mismo código usa SQLite (así corren las pruebas y `db.sqlite3` sigue existiendo).

## 4. Qué se hizo y qué no (para no pasarse)

**Se separó solo lo que tiene sentido separar:**

| Servicio | Qué tiene | Tecnología |
| --- | --- | --- |
| `gateway` | La única puerta de entrada (puerto 8080), CORS y la app web. | nginx |
| `pedidos` | Catálogo, solicitudes con folio y la base de datos. | Django + PostgreSQL |
| `recomendar` | Los modelos `.joblib` y las reglas de seguridad. | Flask + scikit-learn |

Django sigue siendo el núcleo del sistema (modelos, ORM, migraciones, panel de administración). **No** se partió en más servicios.

## 5. Cómo se comprobó que sirve

Con `docker compose up`:

| Prueba | Resultado |
| --- | --- |
| Apagar `recomendar` y registrar una solicitud | Respuesta 503 con folio y `plan_b: true`, en unos 4 segundos. La solicitud queda guardada con nivel `urgente` por precaución. |
| Apagar `recomendar` y pedir una recomendación | 502 con un JSON claro (`un servicio no responde`). La app muestra el aviso y la pastilla «Recomendar» se pone en rojo. |
| Apagar `recomendar` y abrir el catálogo | Sigue funcionando (200). |
| Apagar `pedidos` y pedir una recomendación | Sigue funcionando: el gateway manda `/mascotas/recomendar/` directo a `recomendar`. |
| Apagar `pedidos` y abrir el catálogo | 502 con un JSON claro; la app muestra el aviso. |
| Volver a encender | Todo regresa sin reiniciar el gateway (nginx busca cada servicio en cada petición). |

### Plan B: por qué `urgente`

En el proyecto de entregas, si `recomendar` no responde se asigna la camioneta: es el medio que nunca rompe una regla. Aquí el equivalente es el nivel **más alto**, porque ninguna regla de seguridad puede exigir más que `urgente`. Es una decisión de precaución (mejor una alarma de más que un caso grave sin atender) y se cambia en `NIVEL_POR_DEFECTO` (`pedidos/mascotas/views.py`). La solicitud queda marcada `plan_b` y la pantalla dice claramente que **no fue evaluada por el modelo**. No es un circuit breaker completo: es un tiempo de espera de 3 segundos con una respuesta de respaldo.

## 6. Costos y riesgos (lo que se pierde)

- **Más piezas:** 5 contenedores (db, migrar, pedidos, recomendar, gateway) en lugar de 1.
- **El contrato está escrito dos veces.** Los 8 campos y sus límites se validan en `pedidos/mascotas/caso.py` y en `recomendar/caso.py`. Pedidos valida antes de guardar (la base tiene columnas con tipo y no debe recibir basura aunque `recomendar` esté caído) y `recomendar` valida porque es un servicio independiente. Si cambia un campo, hay que cambiarlo en los dos lados.
- **Hay una llamada por red** donde antes había un `import`: puede fallar o tardar. Por eso existen el tiempo de espera y el plan B.
- **Se aparta de lo que dicen las Notas** para el Proyecto 1 (recomendador dentro del monolito). Si el profe pide ceñirse a eso, volver es sencillo:
  1. Copiar `recomendar/reglas.py`, `recomendar/recomendador.py`, `recomendar/caso.py` y `recomendar/modelo/` a `pedidos/mascotas/`.
  2. En `views.crear_pedido`, cambiar `cliente_recomendar.sugerir(...)` por `obtener_recomendador(modelo).explicar(caso)`.
  3. Quitar `recomendar` y el `location = /mascotas/recomendar/` del gateway, y agregar la vista `recomendar` a `urls.py`.

  El resto (modelos Django, catálogo, folio, Flutter) no cambia.

## 7. Qué se queda pendiente (honestamente)

- Por defecto hay un solo contenedor `pedidos`. Con `docker compose up -d --scale pedidos=3` se levantaron tres copias y el catálogo siguió respondiendo, pero **no se midió cómo se reparten las peticiones** entre ellas.
- El gateway no autentica ni limita peticiones (igual que en la actividad de Docker).
- Las contraseñas de PostgreSQL en `docker-compose.yml` son de desarrollo.
