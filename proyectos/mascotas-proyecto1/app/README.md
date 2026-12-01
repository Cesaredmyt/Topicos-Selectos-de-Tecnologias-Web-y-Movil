# mascotas_app

App Flutter de Mascotas / veterinaria (web y móvil, el mismo código). Pide el nivel de atención de una mascota, registra la solicitud con folio y muestra el catálogo.

Solo habla con el **gateway** del backend (`backend/docker-compose.yml`), nunca con la dirección de un servicio. Instrucciones completas en el `README.md` de la carpeta de arriba.

```
flutter pub get
flutter run -d chrome
```

URL base (por defecto `http://127.0.0.1:8080`):

| Dónde corre | Comando |
| --- | --- |
| Emulador Android | `flutter run --dart-define=URL_BASE=http://10.0.2.2:8080` |
| Celular físico | `flutter run --dart-define=URL_BASE=http://<IP de la PC>:8080` |

Versión web servida por el gateway: `flutter build web`, luego `docker compose restart gateway` (en `backend/`) y abrir http://127.0.0.1:8080.

Pruebas: `flutter test` y `flutter analyze`.

## Carpetas (`lib/`)

| Carpeta | Qué tiene |
| --- | --- |
| `modelos/` | `Producto`, `Caso`, `Recomendacion`, `Mensaje` |
| `servicios/` | `api_mascotas.dart`: URL base y llamadas HTTP |
| `pantallas/` | `atencion.dart`, `catalogo.dart`, `detalle_producto.dart` |
| `widgets/` | Piezas reutilizables (tarjeta, campos, pastillas, panel de resultado, avisos) |
| `tema.dart` | Colores y estilo |
