# OFFLINE_SYNC.md
# Mensajes pendientes y sincronización

## 1. Objetivo
Permitir redactar y conservar mensajes cuando no hay conexión, y enviarlos automáticamente cuando se recupere.

## 2. Persistencia
Usar almacenamiento local persistente, no solo memoria. La tecnología concreta se seleccionará tras verificar compatibilidad Android/Windows, transacciones, mantenimiento y protección de datos.

## 3. Datos mínimos de una entrada local
Los nombres definitivos deben alinearse con el modelo del proyecto:

- Identificador local.
- `client_message_id` único.
- Conversación destino.
- Contenido.
- Fecha local de creación.
- Estado: `pending`, `sending`, `sent` o `failed`.
- ID del mensaje remoto, cuando exista.
- Contador/fecha del último intento, si se necesita.

## 4. Idempotencia
- Generar el ID de cliente una sola vez por mensaje.
- Reutilizarlo en todos los reintentos.
- El servidor debe reconocer solicitudes repetidas y devolver el resultado existente sin crear duplicados.
- La unicidad debe estar garantizada en servidor/base de datos, no solo en Flutter.

## 5. Máquina de estados

```text
pending -> sending -> sent
                 \-> pending (fallo temporal)
                 \-> failed (fallo permanente)
```

- `pending`: guardado localmente y esperando envío.
- `sending`: intento en curso.
- `sent`: servidor confirmó persistencia.
- `failed`: error permanente o intervención necesaria.

Un timeout no prueba que el servidor no guardó el mensaje. En ese caso, reintentar con el mismo ID idempotente.

## 6. Política de reintentos
- Reintentos automáticos ante fallos transitorios.
- Backoff progresivo con límite.
- No reintentar indefinidamente errores permanentes como falta de permisos o conversación inexistente.
- No bloquear la interfaz mientras se sincroniza.
- Limitar concurrencia para mantener orden razonable.

## 7. Orden y consistencia
- Mostrar fecha local como referencia de redacción, pero usar fecha del servidor para el orden oficial una vez confirmado.
- No asumir que el reloj del dispositivo es confiable.
- Resolver conflictos usando la respuesta del servidor.
- Al reconectar, recuperar historial y eventos para cubrir el intervalo desconectado.

## 8. Cierre de sesión y cambio de cuenta
Definir una política que evite que los mensajes pendientes de una cuenta se envíen desde otra. La cola debe estar aislada por usuario y limpiarse o conservarse de forma controlada al cerrar sesión.

## 9. Pruebas
Probar cierre de aplicación con mensajes pendientes, reinicio del dispositivo, pérdida de conexión durante envío, timeout después de persistencia remota, reintentos duplicados, sesión expirada y cambio de cuenta.
