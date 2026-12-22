# DATABASE.md
# Contrato de integración con el esquema PocketBase existente

## 1. Estado del esquema

El propietario del proyecto indica que las colecciones, campos y relaciones ya están definidas. Este documento NO reemplaza ese esquema ni autoriza a reconstruirlo.

Antes de implementar:
1. Obtener el export/configuración real de PocketBase o una descripción completa de colecciones, campos, tipos, relaciones, índices y API Rules.
2. Comparar el esquema real con los requisitos de `PROJECT_SPEC.md`.
3. Registrar aquí los nombres reales.
4. No crear ni renombrar campos por suposiciones.
5. Solicitar aprobación antes de cualquier migración estructural.

## 2. Áreas que el esquema debe cubrir

Verificar que el esquema existente soporte:

| Área | Datos/capacidad requeridos |
|---|---|
| Usuarios | Identidad de autenticación y perfil público separado de datos privados. |
| Invitaciones | Hash del código, expiración, consumo, revocación y trazabilidad mínima. |
| Conversaciones | Identidad estable y tipo individual. |
| Miembros | Relación usuario-conversación y datos de lectura por participante. |
| Mensajes | Conversación, remitente, contenido, fecha y clave idempotente. |
| Presencia | Última actividad y/o mecanismo de sesiones/dispositivos activos. |

Estos son requisitos semánticos, no nombres obligatorios de colecciones o campos.

## 3. Validaciones de integridad

Revisar:
- Unicidad de identificadores públicos.
- Restricción de una conversación individual por pareja de participantes.
- Unicidad de la clave idempotente de mensaje dentro del ámbito definido.
- Integridad de relaciones.
- Índices para búsquedas, orden cronológico y consultas por miembro.
- Reglas que eviten registros huérfanos.
- Coherencia entre remitente y membresía de conversación.

PocketBase usa SQLite; verificar las posibilidades reales de índices y restricciones con la versión instalada y el esquema actual.

## 4. Lectura y paginación

- Consultar conversaciones del usuario autenticado.
- Consultar mensajes solo después de verificar membresía.
- Ordenar historial de forma estable por fecha y un desempate determinista.
- Paginar historial; no descargar todos los mensajes.
- Paginar usuarios en bloques de cinco.
- Evitar expandir relaciones que puedan filtrar información privada.

## 5. Registro del esquema real

Esquema base: exportación del propietario `pb_schema.json` (SHA-256 `5C378A1412501FA70759D933DB332200DC3A0E1ED24CC8BBEDF4B6B6DA35CE24`), importada en PocketBase local y registrada en `backend/pb_migrations/1797798494_collections_snapshot.js`. La migración de Etapa 2 `backend/pb_migrations/1797798500_stage2_auth_invitations.js` ajusta reglas e índices de `users` e `invitations` y crea la tabla auxiliar del limitador de intentos para instancias nuevas. `backend/pb_migrations/1797805000_stage2_auth_invitations_existing.js` aplica los mismos cambios de forma idempotente sobre una instancia existente que ya contiene las colecciones del propietario y `1797804395_updated_invitations.js`.

| Colección real | Propósito | Campos relevantes | Relaciones | Reglas tras Etapa 2 |
|---|---|---|---|---|
| `users` | Cuentas de usuario (auth) | `id`, `email`, `password`, `tokenKey`, `emailVisibility`, `verified`, `public_id` (obligatorio, máx. 20), `display_name` (obligatorio, máx. 40), `avatar`, `bio` (máx. 160), `discoverable` (obligatorio, siempre `true`), `created`, `updated` | — | `listRule`/`viewRule`/`updateRule`: `id = @request.auth.id`; `createRule`/`deleteRule`: `null` (denegado). Índice único parcial `idx_users_public_id` sobre `public_id` no vacío. Hook bloquea cambios de cliente en `public_id`, `email`, `verified` y `emailVisibility`, valida `display_name` (1–40) y `bio` (vacía o 4–160) y rechaza `discoverable = false`. |
| `invitations` | Invitaciones de un solo uso | `id`, `code_hash` (HMAC-SHA256), `created_by` (texto obligatorio, máx. 1000), `expires_at`, `used_at`, `revoked`, `created`, `updated` | — (`created_by` es texto, no relación) | Todas las reglas `null` (denegado a clientes). Índices `idx_invitations_code_hash` (único) e `idx_invitations_expires_at`. Alta/revocación solo por rutas de servidor con superusuario. |
| `conversations` | Conversaciones | `id`, `participants` (relación múltiple, máx. 10), `last_activity`, `last_message` | `participants` → `users`; `last_message` → `messages` | Sin cambios en Etapa 2 (esquema del propietario): `listRule`/`viewRule` = `participants.id ?= @request.auth.id`; create/update/delete `null`. |
| `conversation_members` | Membresía y lectura | `id`, `last_read_at` | `conversation` → `conversations`; `user` → `users` | Sin cambios en Etapa 2: todas `null` (denegado). |
| `messages` | Mensajes | `id`, `content` (máx. 4005), `edited_at` | `conversation` → `conversations`; `sender` → `users` | Sin cambios en Etapa 2: `listRule`/`viewRule` = `conversation.participants.id ?= @request.auth.id`; create/update/delete `null`. |

Notas de Etapa 2:

- **Códigos de invitación**: 9 dígitos generados con CSPRNG; solo se almacena su HMAC-SHA256 con el secreto de servidor `SERAPH_INVITATION_PEPPER` (mínimo 32 caracteres). El código en claro se devuelve una única vez al superusuario. Vigencia de 24 horas, un solo uso, revocable, con validación y consumo atómicos en transacción mediante `POST /api/seraph/register`.
- **Rutas de servidor** (`backend/pb_hooks/seraph.pb.js`): `POST /api/seraph/register` (público, protegido por invitación y limitado a 30 intentos/15 min por IP), `POST /api/seraph/invitations` y `POST /api/seraph/invitations/{id}/revoke` (solo superusuario).
- **Limitador de intentos**: tabla `seraph_rate_limits` en `auxiliary.db`, fuera del esquema de la API.
- **Decisión del propietario `invitations.created_by` (opción D)**: el propietario aprobó convertir `created_by` de relación a `users` en un campo de texto obligatorio (`max: 1000`). El hook guarda el ID del registro `_superusers` que creó la invitación, manteniendo la trazabilidad sin inventar un usuario. `pb_schema.json` (exportación original) no se modificó; el cambio queda aplicado en `backend/pb_migrations/1797798494_collections_snapshot.js`.
- **Aplicación local aprobada**: el propietario aprobó la aplicación el 2026-12-20 y quedó aplicada a su instancia local de PocketBase 0.43.3 (`http://127.0.0.1:8090`) con respaldo previo `backup_stage2_20261220-163200` y el secreto `SERAPH_INVITATION_PEPPER` configurado en el entorno del usuario. No se ha aplicado a ninguna otra instancia compartida o de producción; hacerlo requiere aprobación explícita (ver §6).
- **Compatibilidad verificada**: las migraciones y hooks se probaron con PocketBase 0.40.6 y 0.43.3 (base nueva y copia de la base existente del propietario), con 24/24 comprobaciones de integración en ambos casos.
- **Limitaciones**: las reglas de `conversations`, `conversation_members` y `messages` siguen siendo las del esquema del propietario y presentan las carencias señaladas en `PROGRESS.md`; se abordarán en etapas posteriores con aprobación expresa.

Notas de Etapa 3:

- **Sin migración de esquema**: las reglas e índices de `users` de Etapa 2 ya eran suficientes. `discoverable` sigue siendo un campo booleano obligatorio y, por decisión del propietario, el perfil es obligatorio y siempre visible: el hook rechaza `discoverable = false` para clientes no superusuario.
- **Rutas de servidor** (`backend/pb_hooks/seraph_users.pb.js`, con `$apis.requireAuth("users")`):
  - `GET /api/seraph/users/search?q=<public_id>&page=<n>`: normaliza la consulta (recorta, minúsculas, quita `@` inicial), valida `^[a-z0-9_]{1,20}$` (400 si es inválida), filtra `discoverable = true` y coincidencia parcial de `public_id`, ordena por `public_id`, pagina de 5 en 5 y devuelve `{items, page, per_page, has_more}`.
  - `GET /api/seraph/users/{publicId}`: normaliza `@`/mayúsculas, valida `^[a-z0-9_]{3,20}$` y devuelve 404 si el perfil no existe o no es visible.
  - Ambas rutas devuelven solo la proyección pública `{id, public_id, display_name, bio}`; nunca correo, autenticación, verificación ni datos administrativos.
- **Edición de perfil propio**: el cliente usa la actualización nativa de `users` enviando solo `display_name` y `bio`; el hook `onRecordUpdateRequest` de `seraph.pb.js` aplica solo a `users` para no superusuarios, recorta y valida los campos y bloquea los campos sensibles.
- **Aplicación local aprobada**: hooks de Etapa 3 copiados a la instancia local del propietario el 2026-12-20 con respaldo previo `backup_stage3_20261220-174639`; el servidor se reinició y las rutas nuevas rechazan llamadas anónimas con 401. No se aplicó a ningún otro entorno.
- **Compatibilidad verificada**: 39/39 comprobaciones de integración en una instancia temporal nueva de PocketBase 0.43.3.
- **Limitaciones**: sin avatar y sin búsqueda por nombre visible en esta etapa; las carencias de `conversations`, `conversation_members` y `messages` siguen pendientes de etapas posteriores.

Notas de la versión 5:

- `users.avatar` ya existía, pero con un límite de 10 bytes que impedía cualquier subida. Se reutiliza con 5 MB y miniatura de 200×200.
- `presence` es la única colección nueva. No se reutilizó `users` porque sus reglas solo permiten leer el registro propio y abrirlas expondría el correo a los contactos.
- El modelo vigente completo está en `DOCUMENTACION_TECNICA.md` §6.

## 6. Política de cambios

Toda migración debe:
- Tener motivo documentado.
- Ser compatible con los datos existentes o incluir migración explícita.
- Tener respaldo previo.
- Poder probarse en un entorno separado.
- Incluir procedimiento de reversión cuando sea viable.
- Ser aprobada por el propietario antes de ejecutarse.

