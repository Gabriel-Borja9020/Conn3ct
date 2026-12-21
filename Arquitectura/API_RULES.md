# API_RULES.md
# Política de autorización de PocketBase

## 1. Principios

Las API Rules se aplican en PocketBase y son la autoridad de acceso para las operaciones nativas. Las comprobaciones visuales en Flutter no cuentan como seguridad.

No copiar reglas de ejemplo sin adaptarlas a los nombres reales de colecciones y relaciones. Primero inspeccionar el esquema y probar la semántica de filtros de la versión de PocketBase utilizada.

## 2. Requisitos por recurso

### Usuarios
- El usuario puede leer/actualizar únicamente los campos permitidos de su propio perfil.
- Los listados de descubrimiento deben exponer solo datos públicos.
- El correo y los campos de autenticación no deben aparecer en consultas públicas.
- No permitir que un cliente cambie campos administrativos o de rol.

Si el esquema mezcla perfil público y autenticación en una misma colección, diseñar las reglas cuidadosamente y comprobar que ninguna respuesta exponga campos privados. Considerar una proyección pública solo con aprobación del propietario.

### Invitaciones
- No permitir lectura pública de códigos ni hashes.
- No permitir que Flutter cree, consuma o revoque invitaciones directamente si eso elude la lógica atómica.
- La validación/consumo debe pasar por endpoint de servidor.

### Conversaciones
- Listar/ver solo si el usuario autenticado es miembro.
- Crear únicamente mediante flujo que valide participantes y evite duplicados.
- No permitir que un usuario agregue arbitrariamente miembros a una conversación existente.
- No permitir cambios de propiedad o participantes desde cliente.

### Conversation members
- Leer solo los registros correspondientes a conversaciones donde el usuario es miembro, con cuidado de no revelar datos adicionales.
- Actualizar únicamente el estado de lectura propio.
- No permitir cambiar `user`, `conversation` ni campos de privilegios.
- Validar que el miembro que actualiza el recibo es el usuario autenticado.

### Messages
- Leer solo mensajes de conversaciones donde el usuario autenticado es miembro.
- Crear solo si el usuario autenticado es miembro.
- El remitente debe derivarse de la identidad autenticada o validarse estrictamente contra ella.
- Si las API Rules no pueden garantizar de forma robusta la autoría y la idempotencia, usar endpoint personalizado.
- Impedir modificación o borrado no autorizado.
- Suscripciones realtime deben respetar el mismo aislamiento.

## 3. Matriz de permisos esperada

| Operación | Usuario miembro | Usuario ajeno | No autenticado |
|---|---:|---:|---:|
| Leer conversación | Sí | No | No |
| Leer mensajes | Sí | No | No |
| Suscribirse a mensajes | Sí | No | No |
| Enviar mensaje | Sí, validado | No | No |
| Actualizar su recibo de lectura | Sí, solo propio | No | No |
| Cambiar participantes | No desde cliente | No | No |
| Leer correo de otro usuario | No | No | No |

## 4. Reglas y endpoints personalizados

Usar endpoints personalizados cuando:
- Se requiera transacción entre varias escrituras.
- Se consuma una invitación.
- Se garantice unicidad de conversación individual.
- Se valide autoría e idempotencia con garantías que las reglas nativas no ofrezcan.
- Se necesite una operación compuesta que no deba quedar parcialmente aplicada.

Los endpoints deben:
- Exigir autenticación cuando corresponda.
- Derivar la identidad del contexto autenticado.
- Validar cada relación y permiso en servidor.
- Validar y limitar entradas.
- Responder con errores coherentes sin filtrar detalles internos.
- No aceptar del cliente campos de autoridad como rol, sender o estado de invitación.

## 5. Pruebas obligatorias
Crear pruebas de integración para cada fila de la matriz. Las pruebas deben intentar acceder usando IDs reales de otro usuario, no solo probar la interfaz.
