# Progreso de Seraph Conn3ct

## Versión visual 0.2.0

- El logo PNG del propietario aparece en grande en la bienvenida y sustituye el icono y título anteriores. Se conservan el original y una copia recortada en `assets/branding/`.
- `flutter analyze` y las 11 pruebas pasaron. Se verificó la compilación Windows Release con el logo incluido.
- Distribución Windows en `build/distribution/SeraphConn3ct-v0.2.0-ui-preview/`.
- Esta versión es una vista previa visual. Se conserva la lectura básica de PocketBase y el backend completo continúa pendiente.

## Conexión de cuentas con PocketBase (21/12/2026)

- Se implementó la capa de autenticación en Flutter: `AuthUser`, `AuthRepository`, `PocketBaseAuthRepository`, `AuthController` de Riverpod y un mapeador de errores con mensajes seguros para la interfaz.
- **Iniciar sesión** abre un formulario de correo y contraseña que usa `auth-with-password` de PocketBase. **Soy nuevo en la plataforma** abre el formulario real de registro con correo, contraseña y confirmación, nombre visible e identificador público; al crear la cuenta se inicia sesión automáticamente. Ambos formularios bloquean envíos duplicados, muestran progreso y errores comprensibles.
- La sesión se persiste con `flutter_secure_storage` 11.2.0 y `AsyncAuthStore`. Al arrancar la aplicación se restaura y renueva el token contra el servidor; si expiró o no es válido, se limpia. **Cerrar sesión** limpia el almacén seguro. No se registran tokens ni contraseñas.
- Se añadieron los hooks de `backend/pb_hooks/`: `POST /api/seraph/register` implementa el registro abierto sin invitación con validación, límite de intentos, comprobación de duplicados y creación atómica; devuelve una sesión iniciada. La migración `backend/pb_migrations/1797873000_restore_users_delete_rule.js` restaura `createRule = null` y `deleteRule = null` en `users`; antes `deleteRule` vacío permitía borrar cuentas sin autenticación.
- Se actualizó el PocketBase local de `127.0.0.1:8090` con esos hooks y la migración, tras guardar una copia de `pb_data` y `pb_hooks` en `~\OneDrive\Desktop\PocketBase\seraph_backup_20261221_111437`. El servidor reinició correctamente y `DELETE` anónimo sobre `users` ahora responde 403.
- `dart format --output=none --set-exit-if-changed lib test tool` y `flutter analyze` pasaron sin incidencias. `flutter test` aprobó 28 pruebas, incluidas las de interfaz de registro, inicio y cierre de sesión, las del repositorio con HTTP simulado y las existentes. Las 4 pruebas del paquete `backend/` también pasaron.
- `flutter build windows --debug` terminó correctamente y generó `build/windows/x64/runner/Debug/seraph_conn3ct.exe`, ya con el plugin de almacenamiento seguro y la cabecera de compatibilidad de ATL.
- `tool/check_auth.dart` se ejecutó contra el PocketBase local real: registro abierto, cierre de sesión, inicio de sesión, restauración y cierre de sesión. Una segunda pasada confirmó que el correo duplicado se traduce a un mensaje comprensible y que el inicio de sesión sigue funcionando. Se creó la cuenta local de verificación `verif_111450` (`verif.111450@example.com`), que puede eliminarse desde el panel de administración.

## Etapas completadas

### Etapa 1 — Estructura Flutter

- Inicializado Git en la raíz y guardada la documentación base.
- Generado el proyecto para Android y Windows.
- Añadidos Riverpod y GoRouter, tema inicial, ruta de bienvenida y prueba de interfaz.
- Verificados `dart format`, `flutter analyze` sin incidencias y `flutter test` con una prueba aprobada.
- Entorno utilizado: Flutter 3.50.3 y Dart 3.14.3.

## Etapa 2 — trabajos previos

Antes de conectar las cuentas se verificó un módulo de dominio independiente en `backend/`.

Se añadió una vista previa del formulario de registro con tema claro, botones azules y navegación desde la bienvenida. Incluye correo, contraseña y confirmación, con opción de mostrar u ocultar los campos de contraseña. El botón muestra un aviso de vista previa y todavía no crea cuentas.

Se añadió **Explorar chat de muestra** desde la bienvenida. La vista adapta la lista y el chat al ancho disponible y permite escribir mensajes temporales en memoria. Los datos se pierden al reiniciar la aplicación y no se envían a PocketBase.

El chat de muestra ahora permite buscar por nombre, conservar borradores al cambiar de conversación, escribir varias líneas e insertar emojis. Los borradores se conservan mientras la pantalla está abierta.

Se integró `unicode_emojis` 0.6.0 con un panel de emojis por categorías, búsqueda, recientes y variantes de tono de piel. El catálogo se muestra en el chat de muestra. La búsqueda incluye términos frecuentes en español y nombres Unicode en inglés. Los recientes duran mientras la pantalla está abierta.

El análisis Flutter pasó y se aprobaron 11 pruebas. Se compiló una distribución Windows Release en `build/distribution/SeraphConn3ct-emoji/` para conservar abierta la versión anterior. La primera biblioteca visual evaluada requería enlaces simbólicos de Windows, por lo que se eligió un catálogo Dart sin ese requisito.

`flutter analyze` pasó sin incidencias y las 10 pruebas de Flutter pasaron. Se recompilaron correctamente Windows Debug y Release con estas mejoras.

Se añadió el SDK PocketBase 0.26.0, un proveedor Riverpod y una URL base configurable mediante `POCKETBASE_URL`. La consulta de salud con el SDK desde `tool/check_pocketbase.dart` respondió correctamente en `http://127.0.0.1:8090`.

Se integró **Abrir conversaciones** con la lectura paginada de `conversations` y `messages` mediante el SDK. La pantalla permite actualizar y reintentar cargas. La consulta local de conversaciones respondió con cero registros visibles. Las pruebas de interfaz usan un repositorio simulado.

El JSON disponible no declara fecha de creación para `messages`. Por eso la vista ordena por ID y lo indica en pantalla. El envío, las actualizaciones en tiempo real y el historial cronológico siguen pendientes.

`flutter analyze` pasó sin incidencias y las 9 pruebas de Flutter pasaron.

Se recompiló Windows en modos Debug y Release después de integrar la lectura de conversaciones. Ambas compilaciones terminaron correctamente. La carpeta distribuible es `build/windows/x64/runner/Release/` completa.

La comprobación de salud inicial verificó la comunicación básica con el servidor.

`flutter analyze` pasó sin incidencias y `flutter test` aprobó 5 pruebas. También se completó `flutter build windows --debug` y se generó `build/windows/x64/runner/Debug/seraph_conn3ct.exe`.

`dart format`, `flutter analyze` y `flutter test` finalizaron correctamente. Las 3 pruebas de interfaz pasaron, incluida la del aviso al pulsar **Crear cuenta**.

- `lib/messaging.dart` convierte registros de mensajes y pagina en memoria por fecha e ID.
- `lib/contacts.dart` calcula contactos compartidos a partir de amistades suministradas.
- `test/messaging_test.dart` cubre orden, continuación, límites, fechas y contactos compartidos.
- `dart format --output=none --set-exit-if-changed lib test`, `dart analyze` y `dart test` pasaron en `backend/` con 4 pruebas aprobadas.

## Pendientes y limitaciones

- La creación de cuentas, el inicio y cierre de sesión y la restauración de sesión ya están conectados a PocketBase. El envío de mensajes, los contactos, las invitaciones para agregar contactos, la sincronización en tiempo real y el despliegue productivo siguen pendientes.
- La bienvenida permite iniciar sesión, crear una cuenta, abrir el chat de muestra y leer conversaciones de PocketBase. El envío de mensajes y la gestión de contactos siguen pendientes.
- La compilación Windows está verificada. Android sigue pendiente de verificación nativa.
- El paquete `backend/` no inicia un servidor por sí solo; los hooks y la migración deben copiarse a PocketBase. La lectura paginada de conversaciones y mensajes ya está disponible en Flutter.
- No están implementados el envío de mensajes, los contactos, las invitaciones para agregar contactos, la sincronización en tiempo real ni el despliegue productivo. Queda una cuenta local de verificación (`verif_111450`) en el PocketBase local.

## Decisiones técnicas

- El registro es abierto a cualquier persona sin invitación. Se implementó en el hook `POST /api/seraph/register` y en el formulario Flutter; las invitaciones para agregar contactos quedan como función independiente.

- Se utiliza `material_ui` conforme a la indicación del analizador de la versión instalada de Flutter.
- Se conserva `pb_schema.json` sin modificaciones.
- La estructura inicial se limita a componentes que ya tienen uso.
- La lógica de dominio recibe datos ya obtenidos y no decide permisos de acceso.

## Próximos pasos

1. Implementar el envío de mensajes, los contactos y la sincronización en tiempo real.
2. Verificar la compilación y el almacenamiento seguro en Android de forma nativa.
3. Completar las pruebas de aceptación del resto de funciones antes de cerrar la etapa. No crear etiqueta de etapa mientras siga incompleta.
