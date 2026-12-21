# Seraph Conn3ct

Aplicación de mensajería para Android y Windows desarrollada con Flutter. Las especificaciones se encuentran en [Arquitectura](Arquitectura/README.md).

## Estado

La aplicación incluye creación de cuentas abierta (sin invitación), inicio de sesión, restauración y cierre de sesión contra PocketBase. La sesión se conserva en el almacenamiento seguro de la plataforma. También están disponibles la lectura paginada de conversaciones y el chat de muestra con datos temporales; el envío de mensajes y las funciones sociales siguen pendientes.

## Desarrollo

Con Flutter instalado, ejecuta `flutter pub get` y después `flutter run -d windows` o selecciona un dispositivo Android mediante `flutter run`.

Para comprobar el código, ejecuta `dart format --output=none --set-exit-if-changed lib test tool`, `flutter analyze` y `flutter test`.

Consulta [PROGRESS.md](PROGRESS.md) para continuar el desarrollo.

## PocketBase local

El cliente Flutter usa `http://127.0.0.1:8090` por defecto. Para indicar otra dirección al ejecutar Windows, usa `flutter run -d windows --dart-define=POCKETBASE_URL=http://127.0.0.1:8090`.

El backend local necesita los hooks de `backend/pb_hooks/` copiados en `pb_hooks/` y la migración `backend/pb_migrations/1797873000_restore_users_delete_rule.js` copiada en `pb_migrations/` antes de iniciar PocketBase. El hook `POST /api/seraph/register` valida los datos en el servidor, crea la cuenta de forma atómica y devuelve una sesión iniciada. El inicio de sesión usa el endpoint nativo `auth-with-password` de `users`. La migración restaura `createRule` y `deleteRule` en `null` para que los clientes no puedan crear ni borrar cuentas saltándose esas reglas.

La persistencia de sesión usa `flutter_secure_storage` 11.2.0. En Windows, `windows/CMakeLists.txt` incluye `windows/compat/atlstr.h` solo cuando el componente ATL de Visual Studio no está instalado. Si `flutter pub get` avisa de que los plugins requieren soporte de enlaces simbólicos, activa el Modo para desarrolladores de Windows o crea las uniones de `windows/flutter/ephemeral/.plugin_symlinks` antes de compilar. En Android se añadió el permiso `INTERNET` y `minSdk = 24`.

Para comprobar la respuesta del servidor desde el SDK, ejecuta `dart --packages=.dart_tool/package_config.json tool/check_pocketbase.dart` después de `flutter pub get`.

Para probar el flujo real de registro, inicio de sesión, restauración y cierre de sesión contra PocketBase, define las variables `SERAPH_TEST_EMAIL`, `SERAPH_TEST_PASSWORD`, `SERAPH_TEST_DISPLAY_NAME` y `SERAPH_TEST_PUBLIC_ID` y ejecuta `dart --packages=.dart_tool/package_config.json tool/check_auth.dart`. La herramienta no imprime tokens ni contraseñas.

**Abrir conversaciones** consulta las colecciones de PocketBase y permite cargar páginas adicionales. **Explorar chat de muestra** sigue usando datos temporales. La vista conectada es de lectura y ordena los mensajes por ID hasta disponer de una fecha de creación en el esquema.
