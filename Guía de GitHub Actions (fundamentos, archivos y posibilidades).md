## Guía de GitHub Actions (fundamentos, archivos y posibilidades)

## ¿Qué elementos van dentro del YAML?

- `name`: es el nombre que se muestra en GitHub.
- `on`: indica cuándo se ejecuta.
- `jobs`: contiene las tareas.
- `runs-on`: define en qué computadora corre la tarea.
- `steps`: son los pasos de la tarea.
- `uses`: sirve para usar una Action ya hecha.
- `with`: son los datos que se le dan a esa Action.
- `run`: ejecuta un comando propio.

## ¿Qué tendría que tener el archivo?

```yaml
name: CI

on: [push, pull_request, workflow_dispatch]

jobs:
  construir:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: cliente_flutter
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
      - run: flutter pub get
      - run: flutter analyze
      - run: flutter test
      - run: flutter build web
      - uses: actions/upload-artifact@v4
        with:
          name: web
          path: cliente_flutter/build/web
```

Gracias a `on`, el archivo se ejecuta cuando se sube código, cuando se pide juntar cambios o cuando se presiona un botón. Después se descarga el código, se instala Flutter, se revisa, se prueba, se construye la app y se guarda el resultado.

## ¿Qué cambia para las otras plataformas?

Solo cambian la computadora, el comando y la carpeta que se guarda (también el `name`). Si se quieren varias a la vez, se copia la tarea con otro nombre.

Para Android se cambian el comando y la carpeta:

```yaml
- run: flutter build apk
# path: cliente_flutter/build/app/outputs/flutter-apk/app-release.apk
```

Para Windows se necesita una computadora con Windows:

```yaml
runs-on: windows-latest
- run: flutter build windows
# path: cliente_flutter/build/windows/x64/runner/Release
```

Para Linux, antes de construir se instalan unos programas:

```yaml
- run: sudo apt-get update && sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev libstdc++-12-dev
- run: flutter build linux
# path: cliente_flutter/build/linux/x64/release/bundle
```

Para macOS se necesita una Mac:

```yaml
runs-on: macos-latest
- run: flutter build macos
# path: cliente_flutter/build/macos/Build/Products/Release
```

Para iOS también se usa una Mac. Con este comando la app se genera sin firma, y para instalarla en un iPhone se necesita una cuenta de Apple:

```yaml
runs-on: macos-latest
- run: flutter build ios --no-codesign
# path: cliente_flutter/build/ios/iphoneos
```

## ¿Cuáles son las Actions, qué hacen y cuál es su alcance?

- `actions/checkout`: trae el código del repo. Es el primer paso, porque sin él no hay archivos.
- `subosito/flutter-action`: instala Flutter. Solo lo prepara, los comandos se escriben aparte.
- `actions/upload-artifact`: guarda el resultado para que se pueda descargar. Es temporal.
- `actions/download-artifact`: descarga en una tarea lo que se guardó en otra.
- `softprops/action-gh-release`: publica en GitHub una versión con sus archivos. No se sube nada a las tiendas.
- `docker/build-push-action`: se arma y se publica la imagen del backend, pero no se pone a correr en el servidor.

## ¿Qué cambio si mi app (Mascotas) la quiero de escritorio, Android o web?

El código de Flutter y el backend se quedan igual.

- Web: no cambio nada en el código.
- Android: ya tiene el permiso de internet. La dirección del servidor tiene que ser la IP de la PC o del servidor, y para Play Store falta firmarla.
- Escritorio: primero creo las carpetas con `flutter create --platforms=windows,linux,macos .`, y en macOS además doy permiso de red.

En el Actions solo cambio dos cosas. La carpeta, que ahora es `app` (también en el `path`):

```yaml
working-directory: app
```

Y el comando de construir, para decirle dónde está el servidor (aquí con Android):

```yaml
- run: flutter build apk --dart-define=URL_BASE=${{ vars.URL_BASE }}
```

`URL_BASE` se guarda en GitHub, en Settings, Secrets and variables, Actions, Variables. Si no la creo, la app se queda sin dirección.
