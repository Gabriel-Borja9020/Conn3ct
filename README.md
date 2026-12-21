# Seraph Conn3ct

Aplicación de mensajería para Android y Windows desarrollada con Flutter. Las especificaciones se encuentran en [Arquitectura](Arquitectura/README.md).

## Estado

La etapa 1 establece el proyecto Flutter, la ruta inicial, el tema y la integración básica de Riverpod y GoRouter. Las funciones de mensajería y la conexión al backend están pendientes.

## Desarrollo

Con Flutter instalado, ejecuta `flutter pub get` y después `flutter run -d windows` o selecciona un dispositivo Android mediante `flutter run`.

Para comprobar el código, ejecuta `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze` y `flutter test`.

Consulta [PROGRESS.md](PROGRESS.md) para continuar el desarrollo.

## PocketBase local

El cliente Flutter usa `http://127.0.0.1:8090` por defecto. Para indicar otra dirección al ejecutar Windows, usa `flutter run -d windows --dart-define=POCKETBASE_URL=http://127.0.0.1:8090`.

Para comprobar la respuesta del servidor desde el SDK, ejecuta `dart --packages=.dart_tool/package_config.json tool/check_pocketbase.dart` después de `flutter pub get`.

**Abrir conversaciones** consulta las colecciones de PocketBase y permite cargar páginas adicionales. **Explorar chat de muestra** sigue usando datos temporales. La vista conectada es de lectura y ordena los mensajes por ID hasta disponer de una fecha de creación en el esquema.
