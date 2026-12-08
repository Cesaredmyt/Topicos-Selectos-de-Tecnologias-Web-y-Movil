# Mascotas / veterinaria — Proyecto 1

Cesar Enrique Díaz Maldonado — 22121331

Recomienda el nivel de atención de una mascota (leve, normal, prioritaria o urgente). Es una orientación, no un diagnóstico.

```
Flutter ──► gateway (nginx :8080) ──► pedidos (Django): catálogo y solicitudes con folio
                                  └─► recomendar (Flask): modelos .joblib + reglas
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

El análisis de patrones está en `docs/analisis_patrones.md`.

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
