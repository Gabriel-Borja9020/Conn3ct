# Lógica de dominio del backend

Paquete Dart independiente con funciones para ordenar y paginar mensajes ya obtenidos y calcular contactos en común. Los nombres de campos de `Message.fromRecord` siguen los descritos en `Arquitectura/DATABASE.md`.

## Comprobación

Desde esta carpeta, ejecuta `dart pub get`, `dart analyze` y `dart test`.

## Alcance

El paquete trabaja con datos suministrados por quien lo integra. `messagePage` ordena en memoria los registros recibidos y usa fecha e ID como cursor. La paginación de consultas a la base de datos sigue pendiente. No inicia un servidor ni conecta con PocketBase.

`mutualContacts` calcula la intersección de amistades aceptadas. La obtención de esas amistades y su integración con el servidor quedan pendientes.

## Prueba de integración

`node backend/test/integration.mjs http://127.0.0.1:8097` comprueba mensajes, interacciones, presencia, fotos y permisos con tres usuarios. Crea datos: úsala solo con un PocketBase temporal.

## PocketBase local

Para instalar un servidor vacío, copia `pb_hooks/` y `pb_migrations/` completas junto a `pocketbase.exe`: las migraciones crean toda la base de datos. Los pasos están en `Arquitectura/DOCUMENTACION_TECNICA.md` §8. `pb_collections.json` es solo una consulta del esquema.

`pb_hooks/` contiene los hooks del servidor local: `POST /api/seraph/register` implementa el registro abierto sin invitación (con validación y creación atómica) y, si recibe `invitation_code`, valida y consume la invitación en la misma transacción y crea el contacto y la conversación directa con quien invitó; `POST /api/seraph/invitations/create` permite a cualquier usuario autenticado emitir una invitación personal de 9 dígitos válida 24 horas (con límite de 10 por hora); `POST /api/seraph/contacts/request` crea de forma idempotente el contacto y la conversación directa entre dos usuarios visibles; `GET /api/seraph/conversations` lista las conversaciones del usuario con el perfil público de la otra persona; `POST /api/seraph/messages/send` envía mensajes comprobando la pertenencia a la conversación; se conservan las rutas administrativas de invitaciones y `GET /api/seraph/users/search` y `GET /api/seraph/users/{publicId}` implementan el descubrimiento de perfiles públicos. Las colecciones `conversations` y `messages` ya permiten suscripciones en tiempo real a sus participantes mediante las reglas de lista existentes, sin migraciones nuevas.

`pb_migrations/1797873000_restore_users_delete_rule.js` restaura `deleteRule = null` y `createRule = null` en `users` para que los clientes no puedan borrar cuentas ni saltarse las validaciones del endpoint de registro. `pb_migrations/1797874000_contacts_unique_pair_index.js` añade un índice único al par de usuarios de `contacts` y `pb_migrations/1797874100_add_messages_created_field.js` añade `created` a `messages` para ordenar el historial cronológicamente.
