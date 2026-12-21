# Seraph Conn3ct

Aplicación de mensajería para Android y Windows desarrollada con Flutter. Las especificaciones se encuentran en [Arquitectura](Arquitectura/README.md).

## Estado

La etapa 1 establece el proyecto Flutter, la ruta inicial, el tema y la integración básica de Riverpod y GoRouter. Las funciones de mensajería y la conexión al backend están pendientes.

## Desarrollo

Con Flutter instalado, ejecuta `flutter pub get` y después `flutter run -d windows` o selecciona un dispositivo Android mediante `flutter run`.

Para comprobar el código, ejecuta `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze` y `flutter test`.

Consulta [PROGRESS.md](PROGRESS.md) para continuar el desarrollo.
