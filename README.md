# Seraph Conn3ct

Aplicación de mensajería para Android y Windows desarrollada con Flutter. La [documentación técnica](Arquitectura/DOCUMENTACION_TECNICA.md) explica la arquitectura, la instalación, la compilación y el mantenimiento. Las especificaciones originales se encuentran en [Arquitectura](Arquitectura/README.md).

## Descargas

Los instaladores más recientes de Windows y Android están en [Releases](https://github.com/Gabriel-Borja9020/Conn3ct/releases/latest). En cada versión se publican ambos.

## Estado

La aplicación incluye creación de cuentas abierta (sin invitación) y también registro con código de invitación, inicio de sesión, restauración y cierre de sesión contra PocketBase. La sesión se conserva en el almacenamiento seguro de la plataforma. La pantalla de conversaciones incorpora una barra para buscar usuarios por identificador público, un botón de configuración que permite ver y editar el perfil propio y generar invitaciones personales con un código aleatorio de 9 dígitos válido durante 24 horas, y un chat directo con envío de mensajes en tiempo real, selector de emojis, reacciones y mensajes fijados, presencia de los contactos y foto de perfil. Al registrarse con un código, la cuenta queda vinculada a quien invitó mediante un contacto y una conversación directa. Al abrir el perfil público de un usuario encontrado en la búsqueda se puede pulsar **Enviar solicitud** para crear el contacto y la conversación directa y empezar a chatear. El chat de muestra con datos temporales se conserva como ruta interna.

## Desarrollo

Con Flutter instalado, ejecuta `flutter pub get` y después `flutter run -d windows` o selecciona un dispositivo Android mediante `flutter run`.

Para comprobar el código, ejecuta `dart format --output=none --set-exit-if-changed lib test tool`, `flutter analyze` y `flutter test`.

Consulta [PROGRESS.md](PROGRESS.md) para continuar el desarrollo.

## PocketBase local

El cliente usa `http://127.0.0.1:8090` por defecto. Se puede cambiar al compilar con `--dart-define=POCKETBASE_URL=...` o en cada dispositivo con el botón **Servidor** de la bienvenida. Para arrancar el servidor en la red local, usa `tool/start_pocketbase.ps1`.

El backend local necesita los hooks de `backend/pb_hooks/` copiados en `pb_hooks/` y las migraciones de `backend/pb_migrations/` copiadas en `pb_migrations/` antes de iniciar PocketBase. El hook `POST /api/seraph/register` valida los datos en el servidor, crea la cuenta de forma atómica y devuelve una sesión iniciada; si recibe `invitation_code`, valida y consume la invitación en la misma transacción y crea el contacto y la conversación directa con quien invitó. El inicio de sesión usa el endpoint nativo `auth-with-password` de `users`. La migración `1797873000_restore_users_delete_rule.js` restaura `createRule` y `deleteRule` en `null` para que los clientes no puedan crear ni borrar cuentas saltándose esas reglas. `1797874000_contacts_unique_pair_index.js` evita contactos duplicados, `1797874100_add_messages_created_field.js` añade la fecha de creación de mensajes para ordenar el historial y `1797874200_add_message_reactions_and_pins.js` añade `reactions` (JSON), `pinned` y `pinned_at` a `messages`; `1797875000_v5_presence_and_avatar.js` crea `presence`, corrige el límite de `users.avatar` (10 bytes) a 5 MB e indexa el historial. Después de copiar hooks o migraciones nuevas, reinicia PocketBase para que se carguen y se apliquen.

Las rutas de búsqueda e invitaciones también viven en `backend/pb_hooks/` y estas son sus condiciones:

- `GET /api/seraph/users/search?q=<public_id>&page=<n>` requiere sesión de usuario, busca por identificador público, devuelve páginas de 5 perfiles y solo expone `id`, `public_id`, `display_name`, `bio` y `avatar`.
- `POST /api/seraph/invitations/create` requiere sesión de usuario. Genera en el servidor un código aleatorio de 9 dígitos válido 24 horas, guarda solo su HMAC con `SERAPH_INVITATION_PEPPER`, deriva el emisor de la sesión y limita la creación a 10 invitaciones por hora y usuario en `seraph_rate_limits`. El código en claro se devuelve una única vez y no se registra en logs.
- `GET /api/seraph/conversations?page=<n>` requiere sesión de usuario, devuelve solo las conversaciones donde participa y proyecta el perfil público de la otra persona.
- `POST /api/seraph/contacts/request` requiere sesión de usuario, recibe `user_id` de otro perfil visible y crea de forma idempotente el contacto y la conversación directa entre ambos; devuelve la conversación y el perfil público de la otra persona.
- `POST /api/seraph/messages/send` requiere sesión de usuario, comprueba que pertenece a la conversación, deriva el remitente de la sesión y actualiza la actividad de la conversación en la misma transacción. Acepta un `id` elegido por el cliente para que reintentar no duplique el mensaje.
- `POST /api/seraph/presence` requiere sesión de usuario, recibe `{ "active": true|false }` y registra la última conexión y la última actividad con la hora del servidor.
- `POST /api/seraph/messages/{id}/reactions` requiere sesión de usuario y pertenencia a la conversación; recibe `{ "emoji": "👍" }` y alterna la reacción de esa persona en el mapa `reactions` del mensaje (`{ "<emoji>": ["<userId>", ...] }`), con un máximo de 8 reacciones distintas por mensaje.
- `POST /api/seraph/messages/{id}/pin` requiere sesión de usuario y pertenencia a la conversación; recibe `{ "pinned": true|false }`, fija o deja de fijar el mensaje y guarda `pinned_at`. Se permiten hasta 20 mensajes fijados por conversación.
- Las rutas administrativas `POST /api/seraph/invitations` y `POST /api/seraph/invitations/{id}/revoke` continúan siendo exclusivas de superusuario. La colección `invitations` sigue denegada a clientes.

La persistencia de sesión usa `flutter_secure_storage` 11.2.0. En Windows, `windows/CMakeLists.txt` incluye `windows/compat/atlstr.h` solo cuando el componente ATL de Visual Studio no está instalado. Si `flutter pub get` avisa de que los plugins requieren soporte de enlaces simbólicos, activa el Modo para desarrolladores de Windows o crea las uniones de `windows/flutter/ephemeral/.plugin_symlinks` antes de compilar. En Android se añadió el permiso `INTERNET` y `minSdk = 24`.

Para comprobar la respuesta del servidor desde el SDK, ejecuta `dart --packages=.dart_tool/package_config.json tool/check_pocketbase.dart` después de `flutter pub get`.

------------------------------------------------------------------------------------------------------------------------------------------------------------


La cabecera de conversaciones incluye la barra **Buscar usuarios** y el botón **Configuración**:

- La búsqueda se hace por identificador público (se normalizan `@`, mayúsculas y espacios), espera 350 ms entre pulsaciones, pagina de 5 en 5 y contempla estados de carga, vacío, error y reintento. Al tocar un resultado se muestra su perfil público sin correo ni datos privados. El perfil incluye el botón **Enviar solicitud**: al pulsarlo se crea el contacto y la conversación directa (o se recupera si ya existe) y la aplicación abre el chat con esa persona. La otra persona recibe la conversación nueva en tiempo real.
- **Configuración** abre un diálogo con dos secciones. **Mi perfil** muestra la foto, el nombre visible, el identificador público, el correo y la biografía de la sesión actual, permite cambiar la foto (JPG, PNG o GIF de hasta 5 MB), y el botón **Editar perfil** permite cambiar solo el nombre visible (1–40 caracteres) y la biografía (vacía o de 4 a 160 caracteres) mediante `PATCH /api/collections/users/records/{id}`; el servidor rechaza cambios en el identificador público, el correo y campos administrativos. La sección **Invitar a una persona** permite **Generar invitación**: se pide el código al servidor, la app muestra el código de 9 dígitos y su caducidad, y ofrece **Copiar invitación** para copiar al portapapeles un mensaje listo para compartir. La app no guarda ni registra el código. En **Crear cuenta**, el botón **Tengo un código** muestra un campo para escribir el código de 9 dígitos; al crear la cuenta, la invitación se consume y la persona queda vinculada con quien la invitó. Sin código, el registro sigue siendo abierto.
- ----------------------------------------------------------------------------------------------------------------------------------------------------------
## Comunicación con PocketBase

| **Operación** | **Vía** |
|---|---|
| Iniciar sesión, renovarla, editar perfil y subir foto | API nativa de `users` |
| Leer mensajes y mensajes fijados | API nativa de `messages`, según sus reglas |
| Leer presencia | API nativa de `presence`, según sus reglas |
| Registro, conversaciones con perfil, búsqueda, invitaciones | Rutas `/api/seraph/*` |
| Enviar, reaccionar, fijar, solicitar contacto, latido | Rutas `/api/seraph/*` |
| Novedades | Suscripciones a `conversations`, `messages` y `presence` |

La dirección se resuelve en este orden:

1. La guardada en el dispositivo (botón **Servidor** de la bienvenida).
2. La fijada al compilar mediante `POCKETBASE_URL`.
3. `http://127.0.0.1:8090` como valor predeterminado.

Antes de guardar una dirección se comprueba que responde. Cambiarla cierra la sesión.

**Tiempos de espera:**
- Peticiones: 30 segundos como máximo.
- Latido (heartbeat): 8 segundos.

## Tecnologías

| **Componente** | **Versión** | **Uso** |
|---|---|---|
| Flutter / Dart | 3.50.3 / 3.14.3 | Aplicación |
| PocketBase | 0.43.3 | Servidor |
| `pocketbase` | 0.26 | SDK |
| `flutter_riverpod` | 3.5 | Estado e inyección |
| `go_router` | 18.2 | Navegación |
| `flutter_secure_storage` | 11.2 | Sesión y servidor |
| `image_picker` | 1.2 | Foto de perfil |
| `http` | 1.7 | Límite de espera y subida de archivos |
| `unicode_emojis`, `material_ui` | 0.6, 1.1 | Interfaz |


Instalar el entorno en otro equipo
Solo usar la aplicación: copia la carpeta de Windows o instala el APK, abre Servidor en la bienvenida y escribe la IP de la laptop.
Desarrollar:
Instala Git, Flutter 3.50.3, Visual Studio Build Tools 2022 con C++ y, para Android, Android SDK 36 con JDK 17 o posterior.
Activa el Modo para desarrolladores de Windows, necesario para los enlaces de los plugins.
Clona el repositorio y ejecuta flutter pub get y flutter doctor.
Servidor nuevo:
Coloca pocketbase.exe 0.43.3 en una carpeta fuera de OneDrive.
Copia ahí pb_data y pb_migrations del servidor actual, con ambos servidores detenidos. Las migraciones de este repositorio parten de una base existente y no crean las colecciones iniciales; para una base vacía, importa antes pb_schema.json desde el panel.
Copia backend/pb_hooks/ en pb_hooks/ y backend/pb_migrations/ en pb_migrations/.
Define la variable de usuario SERAPH_INVITATION_PEPPER con al menos 32 caracteres aleatorios. Conserva la anterior si migras datos.
Ejecuta tool\start_pocketbase.ps1 -PocketBaseDir <carpeta> -RegisterAtLogon.
Autoriza el puerto solo para la red local, en PowerShell como administrador:
```powershell
New-NetFirewallRule -DisplayName 'Conn3ct PocketBase' -Direction Inbound -Protocol TCP -LocalPort 8090 -RemoteAddress LocalSubnet -Action Allow
```

9. Compilar
```powershell
flutter build windows --release --dart-define=POCKETBASE_URL=http://IP_DE_LA_LAPTOP:8090
flutter build apk --release --dart-define=POCKETBASE_URL=http://IP_DE_LA_LAPTOP:8090
```

Windows: distribuye completa la carpeta build/windows/x64/runner/Release/. Para equipos sin el entorno de Visual C++, añade msvcp140.dll, vcruntime140.dll y vcruntime140_1.dll desde VC/Redist/MSVC de las Build Tools.
Android: build/app/outputs/flutter-apk/app-release.apk. Está firmado con la clave de depuración, válida para instalarlo a mano. Un APK compilado en otro equipo no actualizará al anterior; para publicarlo hace falta una clave propia.
Ejecución y mantenimiento
Arrancar el servidor: powershell -ExecutionPolicy Bypass -File tool\start_pocketbase.ps1. Con -RegisterAtLogon crea un acceso directo en la carpeta Inicio de Windows; borrarlo desactiva el arranque automático.
Actualizar el servidor: detén PocketBase, copia pb_data, pb_hooks y pb_migrations a un respaldo, copia los archivos de backend/ y vuelve a arrancar. Actualiza el servidor antes que las aplicaciones.
Pruebas:
```powershell
flutter analyze
flutter test
```

Las dos pruebas siguientes crean cuentas y mensajes. Úsalas solo con un PocketBase temporal, nunca con el real:
```powershell
node backend/test/integration.mjs http://127.0.0.1:8097
$env:SERAPH_TEST_SERVER='http://127.0.0.1:8097'; flutter test test/live_server_test.dart
```

## Problemas frecuentes

| **Síntoma** | **Causa probable** |
|---|---|
| Aviso «Sin conexión con el servidor» en todos los dispositivos | PocketBase detenido, laptop apagada o suspendida. |
| Funciona en la laptop, pero no en los demás dispositivos | Cortafuegos, otra red Wi-Fi o servidor escuchando solo en `127.0.0.1`. |
| Dejó de funcionar tras reiniciar el router | Cambió la IP de la laptop. Actualízala en **Servidor** o resérvala en el router. |

