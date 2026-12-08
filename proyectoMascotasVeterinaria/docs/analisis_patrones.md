# Proyectos 1 y 2 — Análisis de patrones (Mascotas / veterinaria)

Cesar Enrique Díaz Maldonado — 22121331

Usé un gateway (nginx), `pedidos` (Django), `recomendar` (Flask) y, en el Proyecto 2, `asistente` (Flask). El enunciado pide monolito, pero lo separé para que, si falla el modelo, sigan funcionando el catálogo y el registro.

## Patrones del backend

| Patrón | Archivo | Qué evita |
| --- | --- | --- |
| Strategy | `recomendar/reglas.py` y `recomendador.py` | Una cadena de `if`: cada regla es una función y los tres modelos se pueden intercambiar |
| Adapter | `recomendar/recomendador.py` y `pedidos/mascotas/cliente_recomendar.py` | Que el resto dependa del formato del modelo o del otro servicio |
| Repository | `pedidos/mascotas/repositorio.py` | Consultas a la base repetidas en las vistas |
| Front Controller | `gateway/nginx.conf` y `pedidos/mascotas/urls.py` | Que cada parte revise las rutas por su cuenta |
| Gateway | `gateway/nginx.conf` | Que la app tenga que conocer la dirección de cada servicio |
| MVC | `models.py`, `views.py` y el JSON de respuesta | Mezclar los datos con la lógica |

No usé *Observer* porque después de guardar no pasa nada más.

## Patrones del cliente (Flutter)

| Patrón o decisión | Archivo | Qué evita |
| --- | --- | --- |
| Servicio aparte de las pantallas | `app/lib/servicios/api_mascotas.dart` | Repetir la URL y el manejo de errores en cada pantalla |
| MVC (a grandes rasgos) | `pantallas/`, `modelos/` y `servicios/` | Mezclar lo que se ve con los datos |
| Composición de widgets | `app/lib/widgets/` | Repetir el mismo campo en varios lados |
| Estado local con `setState` | `pantallas/atencion.dart` y `catalogo.dart` | Usar un manejador de estado que la app no necesita |
| Secciones que conservan estado | `app/lib/main.dart` | Perder lo escrito al cambiar de sección |

## Proyecto 2: el asistente

| Patrón o decisión | Archivo | Qué evita |
| --- | --- | --- |
| Adapter | `asistente/asistente.py` (`clasificar`) y `app/lib/modelos/mensaje.dart` | Que el resto dependa del formato del modelo o del JSON: salen una intención y unas etiquetas claras |
| Cliente de los otros servicios | `asistente/clientes.py` | Repetir direcciones, tiempo de espera y errores en cada consulta |
| Modelo cargado en el servidor | `asistente/app.py` y `asistente.py` (`obtener_modelo`) | Entrenar o cargar el `.joblib` en cada petición: se entrena aparte y se carga una vez |
| Cliente y servidor separados | `app/lib/servicios/api_mascotas.dart` y `asistente/app.py` | Meter el modelo y los documentos dentro de la app |
| Estados del chat | `app/lib/pantallas/chat_asistente.dart` | Mandar dos veces o dejar a la persona sin saber qué pasa: vacío, enviando, respuesta o error |
| Recomendador y asistente separados | `recomendar/` y `asistente/` | Que dos partes decidan la urgencia: el asistente solo remite al recomendador |

## Un caso donde las reglas corrigen al modelo

Perro de 36 meses, con picazón desde hace 30 horas y sin comer ni tomar agua. El modelo dice `normal` (82 %) porque la picazón casi no pesa, pero la regla de más de 24 horas sin comer ni beber lo sube a `prioritaria`. Las reglas solo pueden subir el nivel.

## Mi sistema frente al ejemplo de clase

El ejemplo recomienda un medio de transporte y mi sistema el nivel de atención de una mascota. Allá las reglas descartan lo imposible y se toma el siguiente; aquí exigen un nivel mínimo, y la especie cambia dos casos: un gato sin comer ([fuente](https://www.petmd.com/cat/conditions/digestive/hepatic-lipidosis-cats-fatty-liver-disease)) y un cachorro de perro sin vacunas ([fuente](https://www.msdvetmanual.com/digestive-system/infectious-diseases-of-the-gastrointestinal-tract-in-small-animals/canine-parvovirus-infection-parvoviral-enteritis-in-dogs)). Es una orientación, no un diagnóstico.
