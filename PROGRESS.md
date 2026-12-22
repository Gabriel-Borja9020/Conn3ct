# Progreso de Seraph Conn3ct

## Versión 5: mantenimiento, presencia y fotos (21/12/2026)

Etiqueta `v5`, versión `5.1.0+5` (`5.0.0` ya estaba publicada). El detalle técnico está en `Arquitectura/DOCUMENTACION_TECNICA.md`.

- **Fallo de conexión:** PocketBase no estaba en ejecución. Se cerró al reiniciar Windows y nada volvía a iniciarlo. Se añade `tool/start_pocketbase.ps1`, que puede registrarse al iniciar sesión y escucha en la red local.
- **Servidor configurable:** cada dispositivo puede cambiar la dirección con el botón **Servidor** de la bienvenida.
- **Arquitectura:** la página de conversaciones se separó en dominio, datos, controladores y widgets. Los errores y el acceso a PocketBase quedan fuera de la interfaz.
- **Mensajes:** historial paginado por cursor, separadores por día, recuperación de lo perdido al reconectar y reintento de envío sin duplicados.
- **Presencia:** nueva colección `presence`, con estados conectado, inactivo y desconectado y última actividad.
- **Foto de perfil:** `users.avatar` estaba limitado a 10 bytes; ahora admite 5 MB.
- **Pruebas:** 88 de Flutter; 30 comprobaciones del servidor y una prueba de dos dispositivos con cortes de red, estas dos últimas contra una copia temporal de PocketBase.
- **Servidor real:** actualizado con respaldo verificado (`seraph_backup_20261221_212434`), migración aplicada y datos intactos.
- **Artefactos:** en `build/distribution/SeraphConn3ct-v5/` (fuera de git). Windows se ejecutó contra el servidor real; el APK tiene firma y alineación válidas.
- **Sin verificar:** Android en un dispositivo real.

## Reacciones y mensajes fijados (21/12/2026)

- La migración `backend/pb_migrations/1797874200_add_message_reactions_and_pins.js` añade a `messages` los campos `reactions` (JSON), `pinned` (bool) y `pinned_at` (fecha), con reversión completa. `pb_schema.json` no se modificó.
- Se añadieron las rutas autenticadas `POST /api/seraph/messages/{id}/reactions` y `POST /api/seraph/messages/{id}/pin` en `backend/pb_hooks/seraph.pb.js`, con comprobación de pertenencia a la conversación (`403` para ajenos, `401` sin sesión, `404` si el mensaje no existe, `400` para emoji o estado inválidos). Las reacciones se guardan como `{ "<emoji>": ["<userId>", ...] }`, se alternan por usuario y admiten hasta 8 emojis distintos por mensaje; el fijado guarda `pinned_at` y admite hasta 20 mensajes fijados por conversación. La lectura de `reactions` desde PocketBase se decodifica desde los bytes JSON que devuelve el SDK de hooks.
- `MessageRecord` incorpora `created`, `pinned`, `pinnedAt` y `reactions`; `ConversationRepository` añade `pinnedMessages`, `toggleReaction` y `setPinned`. Las suscripciones en tiempo real de `messages` procesan ahora eventos `create` y `update`, de modo que las reacciones y el fijado de otros participantes aparecen sin pulsar **Actualizar**.
- La interfaz muestra las reacciones como chips con contador (pulsar un chip alterna la reacción propia) y un menú por mensaje con reacciones rápidas y **Fijar mensaje** / **Dejar de fijar**. Los mensajes fijados se listan en una sección **Mensajes fijados** sobre el historial. Los errores de estas acciones se muestran en español.
- Verificación contra un PocketBase 0.43.3 temporal en el puerto 8097: reacciones de dos usuarios acumuladas, retirada individual, límites y validaciones (`400`), mensaje inexistente (`404`), usuario ajeno (`403`), petición anónima (`401`), fijado y desfijado con `pinned_at`, lectura de mensajes fijados por otro participante y rechazo de cambios no permitidos en `users`. La migración y los hooks se copiaron al PocketBase local tras respaldar `pb_data`, `pb_hooks` y `pb_migrations` en `seraph_backup_20261221_201610`; el servidor local se reinició y la migración quedó aplicada con los campos `reactions`, `pinned` y `pinned_at`.
- Se añadieron pruebas de repositorio y de interfaz para reacciones, fijado, sección de fijados y actualización en tiempo real. `dart format --output=none --set-exit-if-changed lib test tool`, `flutter analyze` y `flutter test` pasaron con 70 pruebas aprobadas.
- Versión de la aplicación actualizada a `5.0.0+4` en `pubspec.yaml`. Se recompiló Windows Release y se reemplazó `build/distribution/SeraphConn3ct-v2/` por el ejecutable actualizado (`seraph_conn3ct.exe`, `5.0.0+4`), que incluye el chat limpio, el selector de emojis, el perfil editable en Configuración, las reacciones y los mensajes fijados. La carpeta `build/` sigue ignorada por git, por lo que el ejecutable se conserva localmente y el código fuente se guarda con la etiqueta `v5.0.0`.

## Chat limpio, emojis compatibles y perfil propio (21/12/2026)

- Se eliminaron las etiquetas internas **Mensajes en orden cronológico** y **Remitente \<id\>** de la vista de conversaciones; las burbujas muestran únicamente el contenido del mensaje.
- El compositor del chat real incorpora el botón **Añadir emoji** y reutiliza el panel del chat de muestra. El catálogo se filtra por `addedIn <= 12.0` para usar glifos disponibles en Segoe UI Emoji (Windows 10/11) y Noto Color Emoji (Android 10+): 1720 emojis compatibles. Se amplió la búsqueda con términos frecuentes en español, se conservan categorías, recientes y variantes de tono de piel, y el emoji se inserta en la posición del cursor.
- **Configuración** muestra ahora **Mi perfil** con nombre visible, identificador público, correo y biografía, y permite editarlos con **Editar perfil**. Se añadió `AuthRepository.updateProfile` y su implementación en `PocketBaseAuthRepository` mediante `PATCH /api/collections/users/records/{id}` enviando solo `display_name` y `bio`; la sesión persistida y el estado de `AuthController` se actualizan al guardar. La validación de interfaz y los errores del servidor se muestran en español.
- Se añadieron pruebas del catálogo compatible, del selector de emojis en el chat real, del perfil propio (guardado y error del servidor) y del repositorio de autenticación. `dart format --output=none --set-exit-if-changed lib test tool`, `flutter analyze` y `flutter test` pasaron sin incidencias.

## Solicitudes de contacto y chat en tiempo real (21/12/2026)

- En el perfil público de la búsqueda de usuarios se añadió el botón **Enviar solicitud**. Al pulsarlo se llama a `POST /api/seraph/contacts/request`, que crea de forma idempotente el contacto y la conversación directa con la otra persona (o devuelve la existente) y la aplicación abre el chat inmediatamente.
- La ruta valida la sesión, rechaza autosolicitudes (`400`), perfiles inexistentes o no visibles (`404`) y exige que el usuario destino sea visible. La búsqueda de conversación existente comprueba ambos participantes en código porque PocketBase no evalúa dos condiciones `?=` sobre la misma relación múltiple en un solo filtro.
- La pantalla **Conversaciones** se suscribe en tiempo real a `conversations` y a los mensajes de la conversación seleccionada mediante el SDK de PocketBase. Los mensajes y conversaciones nuevas aparecen sin pulsar **Actualizar**; las reglas de lista de ambas colecciones impiden recibir eventos de conversaciones ajenas. El botón **Actualizar** se conserva como respaldo.
- Se añadieron pruebas de interfaz para el botón **Enviar solicitud**, la apertura del chat, el error de solicitud, la llegada de mensajes y conversaciones en tiempo real, y pruebas del repositorio para la nueva ruta HTTP. `dart format --output=none --set-exit-if-changed lib test tool`, `flutter analyze` y `flutter test` pasaron sin incidencias con 60 pruebas aprobadas; el paquete `backend/` mantuvo sus 4 pruebas aprobadas.
- Verificación contra un PocketBase 0.43.3 temporal: la solicitud crea contacto y conversación únicos, es idempotente, la otra persona recibe el evento `create` de la conversación en tiempo real, ambos ven el perfil público del otro, los mensajes llegan en tiempo real, una autosolicitud responde `400`, un perfil inexistente `404`, una petición anónima `401` y un envío de mensaje de un usuario ajeno `403`.
- Reacciones a mensajes y mensajes fijados: **no existen** en la aplicación. No hay campos en `messages`, rutas, lógica ni controles de interfaz para ellos, y `Arquitectura/PROJECT_SPEC.md` §4 los clasifica como funciones fuera del MVP inicial; no se implementaron.
- Los hooks actualizados se copiaron al PocketBase local de `~\OneDrive\Desktop\PocketBase`, con respaldo previo de los hooks en `seraph_hooks_backup_20261221_145155`.
- Se recompiló la versión Windows Release y se reemplazó `build/distribution/SeraphConn3ct-v2/` por el ejecutable actualizado (`seraph_conn3ct.exe`, `2.0.0+3`), que incluye el botón **Enviar solicitud** y el chat en tiempo real.

## Versión 2.0.0

- Versión de la aplicación actualizada a `2.0.0+3` en `pubspec.yaml`.
- Incluye registro abierto, registro con **Tengo un código**, consumo atómico de invitaciones, vinculación automática con quien invitó, búsqueda de usuarios, configuración de invitaciones y chat directo con envío de mensajes.
- Distribución Windows Release en `build/distribution/SeraphConn3ct-v2/`, que reemplaza a `SeraphConn3ct-estable1`. La carpeta `build/` está ignorada por git, por lo que el ejecutable se conserva localmente y el código fuente se guarda en el repositorio con la etiqueta `v2.0.0`.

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
- Se eliminó el botón **Explorar chat de muestra** de la bienvenida. Al completar el inicio de sesión o el registro, la aplicación abre automáticamente la pantalla **Conversaciones**. La vista de chat de muestra se conserva únicamente como ruta interna para sus pruebas.

## Registro con código de invitación y chat directo (21/12/2026)

- El formulario **Crear cuenta** añade un tercer botón, **Tengo un código**, debajo de **Crear cuenta** y **Ya tengo una cuenta**. Al pulsarlo aparece el campo **Código de invitación** (9 dígitos) y el botón cambia a **Quitar código**. Sin código, el registro sigue siendo abierto.
- `POST /api/seraph/register` acepta ahora `invitation_code` opcional. Cuando se envía, valida formato, HMAC, revocación, consumo previo y caducidad; consume la invitación en la misma transacción que crea la cuenta, comprueba duplicados y, si la invitación pertenece a un usuario, crea el contacto y la conversación directa con quien invitó. Un código inválido, expirado o ya usado devuelve el mensaje genérico de invitación no disponible sin crear la cuenta.
- Se añadieron las rutas autenticadas `GET /api/seraph/conversations` (con el perfil público de la otra persona) y `POST /api/seraph/messages/send` (comprueba pertenencia, deriva el remitente de la sesión y actualiza la actividad de la conversación). La pantalla **Conversaciones** muestra el nombre de la otra persona y añade un campo de mensaje con **Enviar**.
- Se añadieron las migraciones `1797874000_contacts_unique_pair_index.js` (índice único del par de usuarios en `contacts`) y `1797874100_add_messages_created_field.js` (`created` en `messages` para ordenar el historial). Deben copiarse a `pb_migrations/` del PocketBase local antes de iniciar el servidor.
- Se añadieron pruebas de interfaz y de repositorio para el botón **Tengo un código**, el envío del código normalizado, la validación del campo y el envío de mensajes. `dart format --output=none --set-exit-if-changed lib test tool`, `flutter analyze` y `flutter test` pasaron sin incidencias con 55 pruebas aprobadas; el paquete `backend/` mantuvo sus 4 pruebas aprobadas.
- Se verificó el flujo completo contra un PocketBase 0.43.3 temporal en el puerto 8099: registro abierto, emisión de invitación, registro con código, conversación directa con el perfil público del invitador, envío y respuesta de mensajes, rechazo de reutilización del código (`400`), rechazo de código inválido (`400`) y rechazo de envío por un usuario ajeno a la conversación (`403`).
- Los hooks y las dos migraciones nuevas se copiaron al PocketBase local de `~\OneDrive\Desktop\PocketBase` tras respaldar `pb_hooks`, `pb_migrations` y `pb_data` en `seraph_backup_20261221_134642`. El servidor local seguía en ejecución con los hooks anteriores: hay que reiniciarlo para que cargue los cambios y aplique las migraciones.

## Búsqueda de usuarios e invitaciones personales (21/12/2026)

- La pantalla **Conversaciones** incorporó en su cabecera una barra **Buscar usuarios** y, en la misma fila, un botón **Configuración**.
- La búsqueda consulta `GET /api/seraph/users/search` con sesión de usuario. Normaliza `@`, mayúsculas y espacios, espera 350 ms (debounce), valida el identificador público, pagina de 5 en 5, permite cargar más resultados, reintentar y abrir el perfil público sin correo ni datos privados. Al limpiar la búsqueda vuelve la lista de conversaciones.
- Se añadió la ruta autenticada `POST /api/seraph/invitations/create` en `backend/pb_hooks/`. Cualquier usuario con sesión puede emitir una invitación: el servidor genera un código aleatorio de 9 dígitos, guarda solo su HMAC con `SERAPH_INVITATION_PEPPER`, fija `expires_at` a 24 horas, deriva `created_by` de la sesión y limita la emisión a 10 invitaciones por hora y usuario en `seraph_rate_limits`. El código en claro se devuelve una sola vez y no se registra en logs. Las rutas administrativas de invitaciones siguen siendo exclusivas de superusuario.
- El botón **Configuración** abre un diálogo para **Generar invitación**. Muestra el código de 9 dígitos y su caducidad local, permite **Copiar invitación** al portapapeles con un mensaje listo para compartir y **Generar otra invitación**. Informa errores de red, sesión expirada y límite de intentos. La aplicación no almacena ni registra el código. No se integra envío de correo: la entrega es manual mediante el portapapeles.
- Se conserva el registro abierto sin código de invitación. El consumo y la aceptación de invitaciones para agregar contactos siguen pendientes de diseño.
- Se añadieron 20 pruebas nuevas (repositorios con HTTP simulado e interfaz de búsqueda, perfil, paginación, errores y diálogo de invitaciones). `dart format --output=none --set-exit-if-changed lib test tool`, `flutter analyze` y `flutter test` pasaron sin incidencias con 48 pruebas aprobadas. `tool/check_user_features.dart` verificó contra el PocketBase local real la búsqueda autenticada, la emisión de una invitación válida 24 horas y el rechazo `401` de ambas rutas sin sesión.
- Una verificación adicional contra el servidor real confirmó que un usuario autenticado recibe `403` en la ruta administrativa `POST /api/seraph/invitations`, que 10 emisiones seguidas producen códigos distintos de 9 dígitos con caducidad de 24 horas y que la emisión número 11 responde con límite de intentos (`429`, traducido a `RateLimitedError`).
- `flutter build windows --release` terminó correctamente y la distribución se actualizó en `build/distribution/SeraphConn3ct-estable1/`.
- PocketBase local se actualizó con los hooks nuevos tras respaldar `pb_hooks`, `pb_migrations` y `pb_data` en `~\OneDrive\Desktop\PocketBase\seraph_backup_20261221_123352`. No se modificó el esquema.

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

- La creación de cuentas, el inicio y cierre de sesión, la restauración de sesión, la búsqueda de perfiles públicos, la emisión y el canje de invitaciones personales, las solicitudes de contacto, el envío de mensajes, la vinculación de contactos al registrarse con código y la recepción en tiempo real de conversaciones y mensajes ya están conectados a PocketBase. La entrega automática de invitaciones, la gestión visual de contactos y el despliegue productivo siguen pendientes.
- La cabecera de conversaciones permite buscar usuarios por identificador público y abrir **Configuración** para generar y copiar una invitación de 9 dígitos válida 24 horas. La invitación no se envía por correo desde la aplicación. El perfil público encontrado permite pulsar **Enviar solicitud** para crear el contacto y la conversación directa; el registro con código vincula automáticamente al invitador mediante un contacto y una conversación directa. La gestión visual de contactos (listarlos o eliminarlos) sigue pendiente.
- La compilación Windows está verificada. Android sigue pendiente de verificación nativa.
- El paquete `backend/` no inicia un servidor por sí solo; los hooks y la migración deben copiarse a PocketBase. La lectura paginada de conversaciones y mensajes ya está disponible en Flutter.
- No están implementados la entrega automática de invitaciones, la gestión visual de contactos ni el despliegue productivo. Queda una cuenta local de verificación (`verif_111450`) en el PocketBase local. Las reacciones y los mensajes fijados ya están implementados y verificados; `Arquitectura/PROJECT_SPEC.md` §4 los mantenía fuera del MVP inicial.

## Decisiones técnicas

- El registro es abierto a cualquier persona sin invitación. Además, en **Crear cuenta** se puede pulsar **Tengo un código** para introducir una invitación personal: el servidor la consume de forma atómica, crea la cuenta y la vincula con quien invitó mediante un contacto y una conversación directa.
- Las invitaciones personales se emiten en el servidor y se comparten manualmente mediante el portapapeles. El cliente nunca lee ni escribe la colección `invitations`; solo usa `POST /api/seraph/invitations/create` con su sesión y envía el código en `POST /api/seraph/register`. El código de 9 dígitos es de un solo uso y válido 24 horas.
- Las conversaciones y los mensajes nuevos se reciben con las suscripciones en tiempo real del SDK de PocketBase, respetando las reglas de lista de `conversations` y `messages`. La búsqueda de una conversación directa existente entre dos usuarios se hace filtrando por un participante y comprobando el segundo en código, porque PocketBase no combina dos condiciones `?=` sobre la misma relación múltiple.
- Las reacciones y el fijado se modifican solo mediante rutas autenticadas del servidor porque `messages.updateRule` está vacío; el cliente nunca escribe directamente en `messages`. Las reacciones se guardan en un mapa JSON dentro del mensaje para no crear colecciones nuevas y se actualizan en tiempo real con los eventos `update`.

- Se utiliza `material_ui` conforme a la indicación del analizador de la versión instalada de Flutter.
- Se conserva `pb_schema.json` sin modificaciones.
- La estructura inicial se limita a componentes que ya tienen uso.
- La lógica de dominio recibe datos ya obtenidos y no decide permisos de acceso.

## Próximos pasos

1. Mover `pb_data` fuera de OneDrive.
2. Verificar la aplicación y el almacenamiento seguro en un dispositivo Android, y crear una clave de firma propia.
3. Completar las pruebas de aceptación del resto de funciones antes de cerrar la etapa. No crear etiqueta de etapa mientras siga incompleta.
