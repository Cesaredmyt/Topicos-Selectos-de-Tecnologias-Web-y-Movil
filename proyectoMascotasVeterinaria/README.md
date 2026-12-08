# Mascotas / veterinaria — Proyectos 1 y 2

Cesar Enrique Díaz Maldonado — 22121331

Recomienda el nivel de atención de una mascota (leve, normal, prioritaria o urgente). Es una orientación, no un diagnóstico.

```
Flutter ──► gateway (nginx :8080) ──► pedidos (Django): catálogo y solicitudes con folio
                                  ├─► recomendar (Flask): modelos .joblib + reglas
                                  └─► asistente (Flask): intención + documentos de la clínica
```

## Correr con Docker

```
cd backend
docker compose up -d --build
```

Usa PostgreSQL y carga los 12 productos de prueba.

## App Flutter

```
cd app
flutter pub get
flutter run -d chrome
```

La URL del servidor se cambia con `--dart-define=URL_BASE=...` (en emulador Android, `http://10.0.2.2:8080`).

Para que la sirva el gateway en http://127.0.0.1:8080:

```
flutter build web
cd ../backend
docker compose restart gateway
```

## APK

```
cd app
flutter build apk --release --dart-define=URL_BASE=http://10.0.2.2:8080
```

Queda en `app/build/app/outputs/flutter-apk/app-release.apk`. `10.0.2.2` es para el emulador; en un celular se pone la IP de la computadora en el WiFi.

## Django sin Docker (SQLite)

```
cd backend/pedidos
pip install -r requirements.txt
python manage.py migrate
python manage.py loaddata productos.json
python manage.py runserver
```

## Regenerar los modelos

```
cd backend/dataset-urgencia
pip install -r ../recomendar/requirements.txt
python generar_dataset.py
python entrenar_arbol.py
python entrenar_modelos.py
python comparar_algoritmos.py
```

Después se copian los tres `.joblib` a `backend/recomendar/modelo/`.

## Rutas

| Método y ruta | Qué hace |
| --- | --- |
| `GET /mascotas/productos/?q=` | Catálogo y búsqueda por nombre |
| `GET /mascotas/productos/<id>/` | Detalle |
| `POST /mascotas/recomendar/` | Recomendación, sin guardar |
| `POST /mascotas/pedidos/` | Recomienda, guarda y da el folio |
| `GET /mascotas/pedidos/` | Lista las 50 solicitudes más recientes |
| `GET /mascotas/pedidos/<folio>/` | Consulta por folio |
| `POST /mascotas/asistente/` | Pregunta al asistente: `{"mensaje": "..."}` |

El análisis de patrones está en `docs/analisis_patrones.md`.

## Asistente (Proyecto 2)

Un clasificador de intención (TF-IDF + regresión logística) decide qué se pregunta. Según el caso, el asistente consulta el servicio de pedidos (folio y catálogo), revisa que el recomendador esté disponible o busca el trozo más parecido en `backend/asistente/corpus/`. No genera texto: contesta con lo que encontró y dice de dónde salió. Tampoco decide urgencias: el recomendador necesita 8 datos que una frase no trae, y adivinarlos sería inventar la decisión. Por eso manda a la sección Atención.

El corpus se corta por título (trozos de unas 100 palabras). Cada trozo se puntúa por su oración más parecida y se usan hasta 3; el segundo y el tercero solo si se parecen casi tanto como el primero.

Los horarios, el teléfono y la política de citas del corpus son datos de ejemplo.

En la prueba, el clasificador acierta 75.9 % (29 frases que no vio; es una muestra chica).

Para reentrenar el clasificador:

```
cd backend/dataset-asistente
pip install -r ../asistente/requirements.txt
python entrenar_asistente.py
```

Después se copia el `.joblib` a `backend/asistente/modelo/`. El índice de los documentos se arma solo al construir la imagen (`python indexar.py`).

## GitHub Actions

El archivo `.github/workflows/mascotas.yml` (en la raíz del repo) levanta el backend y lo prueba, y construye la web y el apk. Corre al subir cambios de esta carpeta o a mano desde la pestaña **Actions → Run workflow**; la web y el apk se descargan de ahí.

## Capturas

Caso: perro con picazón desde hace 30 horas, sin comer ni tomar agua.

**1. Entradas y recomendación**

![Entradas y recomendación](docs/capturas/1-entradas-y-recomendacion.jpg)

**2. Las reglas corrigen al modelo**

![Reglas](docs/capturas/2-reglas.jpg)

**3. Registro con folio**

![Registro](docs/capturas/3-registro-con-folio.jpg)

**4. Consulta por folio**

![Consulta](docs/capturas/4-consulta-por-folio.jpg)

## Capturas del asistente

**Saludo**

![Saludo](docs/capturas/5-asistente-saludo.jpg)

**Consulta de un folio (servicio de pedidos)**

![Consulta de un folio (servicio de pedidos)](docs/capturas/6-asistente-folio.jpg)

**Pregunta de la clínica (documentos)**

![Pregunta de la clínica (documentos)](docs/capturas/7-asistente-documentos.jpg)

**Pregunta fuera del tema**

![Pregunta fuera del tema](docs/capturas/8-asistente-fuera-de-tema.jpg)

**Pregunta de urgencia: manda al recomendador**

![Pregunta de urgencia: manda al recomendador](docs/capturas/9-asistente-urgencia.jpg)
