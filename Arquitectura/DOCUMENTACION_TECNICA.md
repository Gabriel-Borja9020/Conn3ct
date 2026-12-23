# Documentación técnica de Seraph Conn3ct 5

Describe lo que está implementado. Los demás documentos de esta carpeta recogen la especificación original; donde difieran, el código y este documento prevalecen.

## 1. Descripción general

Conn3ct es una aplicación de mensajería directa entre dos personas para Windows y Android, hecha con Flutter. El servidor es un PocketBase que se ejecuta en la laptop del propietario. Los dispositivos se conectan a él desde la misma red Wi-Fi; no está preparado para exponerse a internet.

Funciones: registro abierto o con invitación, búsqueda por identificador público, mensajes en tiempo real con historial paginado, presencia, reacciones, mensajes fijados y foto de perfil.

## 2. Arquitectura

```mermaid
flowchart TB
  subgraph App["Aplicación Flutter (Windows y Android)"]
    UI["Presentación: páginas y widgets"]
    CTRL["Controladores Riverpod<br/>Auth · ConversationList · Chat · Connection · Presence"]
    DOM["Dominio: modelos y contratos"]
    DATA["Datos: repositorios PocketBase"]
    CORE["Core: cliente, errores, dirección del servidor"]
    STORE[("Almacenamiento seguro<br/>sesión y servidor")]
  end
  subgraph Laptop["Laptop: PocketBase 0.43.3"]
    HOOKS["pb_hooks: rutas /api/seraph/*"]
    API["API nativa y reglas de acceso"]
    RT["Tiempo real (SSE)"]
    DB[("SQLite: pb_data")]
    FILES[("Archivos: fotos de perfil")]
  end
  UI --> CTRL
  CTRL --> DOM
  DATA -. implementa .-> DOM
  CTRL -->|inyección| DATA
  DATA --> CORE
  CORE --> STORE
  CORE -->|HTTP: escrituras y consultas compuestas| HOOKS
  CORE -->|HTTP: lecturas y perfil| API
  RT -->|eventos| CORE
  HOOKS --> DB
  API --> DB
  API --> FILES
  DB --> RT
```

Reglas de dependencia:

- Los widgets solo muestran estado y llaman a controladores. No conocen PocketBase.
- Los controladores contienen la lógica y dependen de contratos de `domain/`, que se obtienen por proveedor.
- Solo `data/` y `core/network/` importan el SDK de PocketBase, y todo error se traduce a `AppError`.
- El servidor deriva siempre al usuario de la sesión. El cliente nunca escribe directamente en `messages`, `conversations`, `contacts` ni `presence`.

## 3. Estructura y responsabilidades

```text
lib/
  app/                 Rutas, protección de Conversaciones y registro de interacción
  core/                Configuración, errores, red, almacenamiento, fechas y avatar
  design/              Tema visual
  features/
    auth/              Sesión, registro y datos del perfil propio
    conversations/     Lista, chat, mensajes, reacciones y fijados
    presence/          Latido, estado de la conexión y presencia de contactos
    profile/           Edición de perfil y selección de foto
    invitations/       Emisión de invitaciones
    settings/          Diálogo que reúne perfil e invitaciones
    server/            Diálogo para elegir la dirección del servidor
    users/             Búsqueda y perfiles públicos
    registration/, welcome/   Pantallas de entrada
    chat_demo/         Muestra interna sin conexión, no enlazada en la interfaz
backend/
  pb_hooks/            Rutas y validaciones del servidor
  pb_migrations/       Crean y actualizan la base de datos
  pb_collections.json  Esquema vigente, solo para consulta
  test/integration.mjs Prueba del servidor con tres usuarios
  lib/                 Utilidades Dart puras, no usadas por la aplicación
tool/                  Arranque del servidor y comprobaciones manuales
test/                  Pruebas de Flutter
```

## 4. Comunicación con PocketBase

| Operación | Vía |
|---|---|
| Iniciar sesión, renovarla, editar perfil y subir foto | API nativa de `users` |
| Leer mensajes y mensajes fijados | API nativa de `messages`, según sus reglas |
| Leer presencia | API nativa de `presence`, según sus reglas |
| Registro, conversaciones con perfil, búsqueda, invitaciones | Rutas `/api/seraph/*` |
| Enviar, reaccionar, fijar, solicitar contacto, latido | Rutas `/api/seraph/*` |
| Novedades | Suscripciones a `conversations`, `messages` y `presence` |

La dirección se resuelve así: la guardada en el dispositivo (botón **Servidor** de la bienvenida), si no la fijada al compilar con `POCKETBASE_URL`, y si no `http://127.0.0.1:8090`. Antes de guardar una dirección se comprueba que responde. Cambiarla cierra la sesión.

Las peticiones esperan la respuesta 30 segundos como máximo; el latido, 8.

## 5. Mensajería y presencia

### Mensajes

- **Historial:** se cargan los 30 más recientes. Al desplazarse hacia arriba se piden los anteriores con un cursor `(created, id)`, que no repite ni omite mensajes aunque lleguen otros.
- **Tiempo real:** cada evento se aplica al mensaje afectado, sin recargar la conversación.
- **Envío idempotente:** el cliente elige el identificador. Si se corta la red y se reintenta el mismo texto, el servidor devuelve el mensaje existente.
- **Sin conexión:** el texto se conserva en el campo y se informa del error. No hay cola de envío ni copia local del historial.
- **Reacciones:** mapa `{emoji: [ids]}` en el propio mensaje, con un máximo de 8 emojis distintos. Quién reaccionó se ve en la ayuda de cada reacción o en **Ver reacciones**.
- **Fijados:** hasta 20 por conversación, visibles para ambas personas.

### Presencia

Cada aplicación abierta con sesión envía `POST /api/seraph/presence` cada 25 segundos e indica si hubo interacción en los últimos 2 minutos. El servidor pone las fechas.

| Estado | Condición |
|---|---|
| Conectado | Último latido y última actividad hace 75 s o menos |
| Inactivo | Hay latidos, pero sin actividad reciente |
| Desconectado | Sin latidos desde hace más de 75 s |
| Estado no disponible | Este dispositivo no alcanza el servidor |

Funciona con varios dispositivos por persona. Es aproximada: una desconexión tarda hasta unos 90 segundos en verse. Android puede detener los latidos en segundo plano, y entonces la persona aparece desconectada.

### Pérdida de conexión

El latido mide si **el servidor responde**, no si hay Wi-Fi. Si falla, aparece un aviso y se reintenta cada 5 segundos. Al recuperarse se abre un canal de tiempo real nuevo, se renuevan las suscripciones y se recupera lo perdido.

## 6. Modelo de datos

```mermaid
erDiagram
  users }|--o{ conversations : "participants"
  users ||--o{ contacts : "user_a / user_b"
  users ||--o| presence : tiene
  conversations ||--o{ messages : contiene
  conversations |o--o| messages : last_message
  users ||--o{ messages : envía
  conversations ||--o{ conversation_members : reservado
  users ||--o{ conversation_members : reservado
  invitations {
    text created_by "id del emisor, sin relación"
  }
```

| Colección | Campos principales | Acceso de clientes |
|---|---|---|
| `users` | `public_id`, `display_name`, `bio`, `avatar`, `discoverable` | Leer y editar solo el registro propio |
| `contacts` | `user_a`, `user_b` (par ordenado y único) | Ninguno |
| `conversations` | `participants`, `last_activity`, `last_message` | Leer si participa |
| `messages` | `conversation`, `sender`, `content`, `created`, `reactions`, `pinned`, `pinned_at` | Leer si participa |
| `presence` | `user` (único), `last_seen_at`, `last_active_at` | Leer la propia y la de contactos |
| `invitations` | `code_hash`, `expires_at`, `used_at`, `revoked`, `created_by` | Ninguno |
| `conversation_members` | `last_read_at` | Ninguno; aún sin uso |

`avatar` admite JPG, PNG o GIF de hasta 5 MB y genera miniaturas de 200×200. El archivo es accesible para quien conozca su dirección, que incluye un nombre aleatorio.

`pb_schema.json` es la exportación original y está desactualizada. El esquema vigente está en `backend/pb_collections.json` y lo crean las migraciones.

## 7. Tecnologías

| Componente | Versión | Uso |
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

## 8. Instalar el entorno en otro equipo

**Solo usar la aplicación:** copia la carpeta de Windows o instala el APK, abre **Servidor** en la bienvenida y escribe la IP de la laptop.

**Desarrollar:**

1. Instala Git, Flutter 3.50.3, Visual Studio Build Tools 2022 con C++ y, para Android, Android SDK 36 con JDK 17 o posterior.
2. Activa el Modo para desarrolladores de Windows, necesario para los enlaces de los plugins.
3. Clona el repositorio y ejecuta `flutter pub get` y `flutter doctor`.

**Servidor nuevo y vacío:** no hay que crear colecciones a mano ni importar nada. Las migraciones crean toda la base de datos en el primer arranque.

1. Descarga PocketBase 0.43.3 de su [página oficial](https://github.com/pocketbase/pocketbase/releases/tag/v0.43.3) y coloca `pocketbase.exe` en una carpeta nueva fuera de OneDrive, por ejemplo `C:\PocketBase`.
2. Copia a esa carpeta `backend/pb_hooks` y `backend/pb_migrations` completas.
3. Crea el secreto de las invitaciones, una sola vez:

```powershell
$b = New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); [Environment]::SetEnvironmentVariable('SERAPH_INVITATION_PEPPER', [Convert]::ToBase64String($b), 'User')
```

4. Arranca el servidor desde la carpeta del repositorio:

```powershell
powershell -ExecutionPolicy Bypass -File tool\start_pocketbase.ps1 -PocketBaseDir C:\PocketBase -RegisterAtLogon
```

5. Autoriza el puerto solo para la red local, en PowerShell como administrador:

```powershell
New-NetFirewallRule -DisplayName 'Conn3ct PocketBase' -Direction Inbound -Protocol TCP -LocalPort 8090 -RemoteAddress LocalSubnet -Action Allow
```

La aplicación ya permite crear cuentas. La cuenta de administrador solo hace falta para abrir el panel, y PocketBase ofrece crearla en el primer arranque.

**Trasladar el servidor actual:** haz lo mismo, pero antes de arrancar copia también `pb_data` con ambos servidores detenidos y conserva el valor anterior de `SERAPH_INVITATION_PEPPER`.

**Sobre `backend/pb_collections.json`:** contiene las colecciones, reglas e índices actuales, sin registros ni secretos. Sirve para consultar el esquema o comparar otro servidor, no para instalar: no incluye la tabla interna que limita los intentos de registro, así que importarlo en lugar de usar las migraciones deja el registro sin funcionar. Tras añadir una migración, vuelve a exportarlo.

## 9. Compilar

```powershell
flutter build windows --release --dart-define=POCKETBASE_URL=http://IP_DE_LA_LAPTOP:8090
flutter build apk --release --dart-define=POCKETBASE_URL=http://IP_DE_LA_LAPTOP:8090
```

- Windows: distribuye completa la carpeta `build/windows/x64/runner/Release/`. Para equipos sin el entorno de Visual C++, añade `msvcp140.dll`, `vcruntime140.dll` y `vcruntime140_1.dll` desde `VC/Redist/MSVC` de las Build Tools.
- Android: `build/app/outputs/flutter-apk/app-release.apk`. Está firmado con la clave de depuración, válida para instalarlo a mano. Un APK compilado en otro equipo no actualizará al anterior; para publicarlo hace falta una clave propia.

## 10. Ejecución y mantenimiento

**Arrancar el servidor:** `powershell -ExecutionPolicy Bypass -File tool\start_pocketbase.ps1`. Con `-RegisterAtLogon` crea un acceso directo en la carpeta Inicio de Windows; borrarlo desactiva el arranque automático.

**Actualizar el servidor:** detén PocketBase, copia `pb_data`, `pb_hooks` y `pb_migrations` a un respaldo, copia los archivos de `backend/` y vuelve a arrancar. Actualiza el servidor antes que las aplicaciones.

**Pruebas:**

```powershell
flutter analyze
flutter test
```

Las dos pruebas siguientes crean cuentas y mensajes. Úsalas solo con un PocketBase temporal, nunca con el real:

```powershell
node backend/test/integration.mjs http://127.0.0.1:8097
$env:SERAPH_TEST_SERVER='http://127.0.0.1:8097'; flutter test test/live_server_test.dart
```

**Problemas frecuentes:**

| Síntoma | Causa probable |
|---|---|
| Aviso «Sin conexión con el servidor» en todos los dispositivos | PocketBase detenido o laptop apagada o suspendida |
| Funciona en la laptop y no en los demás | Cortafuegos, otra red Wi-Fi o servidor escuchando solo en `127.0.0.1` |
| Dejó de funcionar tras reiniciar el router | Cambió la IP de la laptop: actualízala en **Servidor** o resérvala en el router |

**Limitaciones conocidas:**

- El tráfico en la red local va sin cifrar (HTTP). Úsalo solo en redes de confianza.
- La base de datos está dentro de OneDrive, que puede bloquear o duplicar archivos de SQLite. Conviene moverla.
- No hay notificaciones con la aplicación cerrada, confirmaciones de lectura ni cola sin conexión.
