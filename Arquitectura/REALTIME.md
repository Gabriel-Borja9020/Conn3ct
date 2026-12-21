# REALTIME.md
# Mensajería en tiempo real y presencia

## 1. Suscripciones
- Suscribirse únicamente a recursos que el usuario tenga permiso de consultar.
- Liberar suscripciones al salir de la pantalla, cerrar sesión o cambiar de cuenta.
- Reconectar tras pérdida de red.
- Tras reconectar, consultar cambios/historial desde el último punto confirmado; no asumir que se recibieron todos los eventos durante la desconexión.
- Manejar eventos duplicados y fuera de orden.

## 2. Flujo de envío
1. El usuario redacta el mensaje.
2. La aplicación genera un `client_message_id` único.
3. Guarda el mensaje en la cola local como pendiente.
4. Intenta enviarlo mediante la API elegida.
5. El servidor autentica al usuario y valida membresía.
6. El servidor establece el remitente.
7. El servidor guarda el mensaje de forma idempotente.
8. La aplicación recibe confirmación y cambia el estado a enviado.
9. El evento realtime actualiza las otras sesiones y participantes.

## 3. Historial
- Cargar mensajes por páginas.
- Usar orden cronológico estable.
- Al abrir una conversación, cargar el tramo más reciente y permitir recuperar mensajes anteriores.
- No descargar el historial completo.
- Deduplicar por ID de servidor y clave de cliente.

## 4. Estado de lectura
- Guardar un marcador de lectura por miembro, por ejemplo `last_read_at` o el campo equivalente existente.
- Al entrar en una conversación y avanzar la lectura, actualizar solo el marcador del usuario autenticado.
- El servidor debe comprobar membresía y propiedad del marcador.
- Calcular visualmente qué mensajes están cubiertos por el marcador del otro participante.
- Distinguir entregado/enviado de leído. No presentar un evento realtime como recibo de lectura.

## 5. Presencia
- `last_seen_at` o equivalente se actualiza mediante heartbeat/actividad.
- Definir un umbral de expiración configurable en servidor.
- Considerar varias sesiones/dispositivos por usuario.
- No depender solo del evento de cierre de sesión.
- No permitir que un usuario establezca arbitrariamente la presencia de otro.
- Documentar que la presencia es aproximada y puede retrasarse.

## 6. Reconexión
Al recuperar conectividad:
1. Comprobar sesión.
2. Reconectar suscripciones.
3. Recuperar cambios/historial desde el último estado confirmado.
4. Procesar la cola offline.
5. Deduplicar mensajes.
6. Actualizar estados de interfaz.
7. Evitar múltiples suscripciones simultáneas a la misma conversación.

## 7. Limitaciones
PocketBase Realtime utiliza suscripciones basadas en eventos. No asumir que eso equivale a presencia completa, entrega garantizada ni notificaciones push cuando la aplicación está cerrada.
