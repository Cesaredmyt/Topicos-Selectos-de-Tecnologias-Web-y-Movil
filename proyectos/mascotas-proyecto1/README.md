# Mascotas / veterinaria

Proyecto 1 de Tópicos Selectos de Tecnologías Web y Móvil (22121331).

El sistema recomienda un **nivel de atención** (leve, normal, prioritaria o urgente) para una mascota. Es una orientación, no un diagnóstico.

Arquitectura: **microservicios con gateway y PostgreSQL** (por qué, en `docs/DECISION_ARQUITECTURA.md`).

```
Flutter ──► gateway (nginx :8080) ──► pedidos (Django + PostgreSQL): catálogo y solicitudes con folio
                                  └─► recomendar (Flask): modelos .joblib + reglas de seguridad
```

## Levantar todo (Docker)

Hace falta Docker Desktop encendido.

```
cd backend
docker compose up -d --build
```

Eso crea la base PostgreSQL, las tablas, carga los 12 productos de prueba y deja todo en **http://127.0.0.1:8080**. La primera vez tarda unos minutos porque construye las imágenes.

| Comando | Para qué |
| --- | --- |
| `docker compose ps` | Ver los contenedores |
| `docker compose logs -f recomendar` | Ver el registro de un servicio |
| `docker compose stop recomendar` | Apagar un servicio y ver el plan B |
| `docker compose start recomendar` | Volver a encenderlo |
| `docker compose down` | Apagar todo (la base se conserva en el volumen `datos`) |
| `docker compose down -v` | Apagar todo y borrar la base |

### Endpoints (todos por el gateway, `:8080`)

| Método y ruta | Quién responde | Qué hace |
| --- | --- | --- |
| `GET /mascotas/productos/?q=texto` | pedidos | Lista del catálogo, con búsqueda por nombre |
| `GET /mascotas/productos/<id>/` | pedidos | Detalle de un producto |
| `POST /mascotas/recomendar/` | **recomendar** | Recibe los 8 datos del caso (y opcionalmente `modelo`) y devuelve nivel, confianza, si las reglas corrigieron, ranking y proceso. No guarda nada |
| `POST /mascotas/pedidos/` | pedidos → recomendar | Igual que el anterior, pero además guarda la solicitud y devuelve el folio (`MAS-XXXX`). Si `recomendar` no responde: 503 con folio y `plan_b: true` |
| `GET /mascotas/pedidos/<folio>/` | pedidos | Consulta una solicitud por folio |
| `GET /salud/pedidos`, `GET /salud/recomendar` | cada servicio | Revisa que el servicio responde |

Ejemplo de cuerpo para los `POST` (`modelo` puede ser `arbol`, `bosque` —el de por defecto— o `red`):

```json
{
  "especie": "perro", "edad_meses": 36, "sintoma": "picazon", "horas_sintoma": 30,
  "come_y_toma": 0, "sangrado_convulsion": 0, "vacunas_al_dia": 1, "medicacion": "sin_medicacion",
  "modelo": "bosque"
}
```

Este es el caso de ejemplo: el modelo dice `normal` y las reglas lo suben a `prioritaria` (más de 24 horas sin comer ni tomar agua). Pasa con los tres modelos.

## Pruebas

Se pueden correr sin Docker, con un entorno virtual en `backend/.venv`:

```
cd backend
python -m venv .venv
.venv\Scripts\activate
pip install -r pedidos\requirements.txt -r recomendar\requirements.txt
```

```
cd backend\pedidos
python manage.py test
```

```
cd backend\recomendar
python -m unittest tests -v
```

```
cd app
flutter test
flutter analyze
```

Resultado de la última corrida: pedidos 15 pruebas, recomendar 12, Flutter 5, `flutter analyze` sin problemas.

## Correr los servicios sin Docker (opcional)

Sirve para depurar un servicio. Con SQLite (sin PostgreSQL):

```
cd backend\recomendar
python app.py                      # :8002
```

```
cd backend\pedidos
python manage.py migrate
python manage.py loaddata productos.json
python manage.py runserver         # :8000
```

Sin el gateway, la app Flutter no encuentra `/mascotas/recomendar/` (esa ruta la resuelve nginx), así que para la app completa hay que usar Docker.

## Regenerar los modelos (`.joblib`)

```
cd backend\dataset-urgencia
python generar_dataset.py          # casos_urgencia.csv (10 000 casos sintéticos, semilla 42)
python entrenar_arbol.py           # modelo_urgencia.joblib  (árbol)
python entrenar_modelos.py         # modelo_bosque.joblib y modelo_red.joblib
python comparar_algoritmos.py      # tabla con los cinco algoritmos (tarda unos minutos)
copy modelo_urgencia.joblib ..\recomendar\modelo\
copy modelo_bosque.joblib ..\recomendar\modelo\
copy modelo_red.joblib ..\recomendar\modelo\
docker compose build recomendar    # solo esta imagen: pedidos y gateway no se tocan
docker compose up -d recomendar
```

El resultado de la comparación está en `backend/dataset-urgencia/comparacion_algoritmos.txt`.

## Correr la app Flutter

Con el backend corriendo (Docker):

```
cd app
flutter pub get
flutter run -d chrome
```

La app solo habla con el gateway. La URL base se cambia al correr:

| Dónde corre | Comando |
| --- | --- |
| Chrome | `flutter run -d chrome` (usa `http://127.0.0.1:8080`) |
| Emulador Android | `flutter run --dart-define=URL_BASE=http://10.0.2.2:8080` |
| Celular físico | `flutter run --dart-define=URL_BASE=http://<IP de la PC>:8080` |

También se puede construir la versión web y que la sirva el gateway (mismo origen, sin CORS):

```
cd app
flutter build web
cd ..\backend
docker compose restart gateway
```

y abrir **http://127.0.0.1:8080**.

## Carpetas

```
mascotas-proyecto1/
├── backend/
│   ├── docker-compose.yml    db, migrar, pedidos, recomendar, gateway
│   ├── gateway/              nginx.conf (única puerta de entrada)
│   ├── pedidos/              Django: plataforma/ y mascotas/ (models, repositorio, caso, cliente_recomendar, views, urls, tests)
│   ├── recomendar/           Flask: app.py, caso.py, reglas.py, recomendador.py, tests.py
│   │   └── modelo/           modelo_urgencia.joblib (árbol), modelo_bosque.joblib, modelo_red.joblib
│   └── dataset-urgencia/     generar_dataset.py, entrenar_arbol.py, entrenar_modelos.py, comparar_algoritmos.py, casos_urgencia.csv
├── app/                      Flutter (lib/modelos, servicios, pantallas, widgets, tema.dart)
└── docs/                     EXPLICACION_P1.md, DECISION_ARQUITECTURA.md, analisis_patrones.md
```

## Auditoría con IA

Auditoría con IA libre — 2026-11-24 — `gemma3:4b`, `gemma4:e4b` y `qwen2.5-coder:7b` (Ollama, local) — 2 hallazgos confirmados (permiso de internet del APK, contrato duplicado), 3 parciales y 5 falsos positivos documentados. Detalle en [el informe de auditoría](<../../Auditar el proyecto con IA libre (sin costo).md>).
