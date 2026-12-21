# TESTING.md
# Estrategia de pruebas y criterios de aceptación

## 1. Pirámide de pruebas
- Unitarias: lógica de dominio, validaciones, estados y casos de uso.
- Widget tests: estados de pantalla, interacción y layouts.
- Integración: repositorios, PocketBase y persistencia local.
- Seguridad: permisos positivos y negativos con usuarios distintos.
- Plataforma: Android y Windows.

## 2. Usuarios de prueba
Preparar al menos:
- Usuario A.
- Usuario B.
- Usuario C, ajeno a la conversación A-B.
- Invitación válida.
- Invitación expirada.
- Invitación consumida.

No usar cuentas ni datos reales en pruebas.

## 3. Pruebas de autenticación e invitación
- Registro con invitación válida.
- Rechazo sin invitación.
- Rechazo de código incorrecto.
- Rechazo de invitación expirada.
- Rechazo de invitación consumida.
- Dos consumos concurrentes: solo uno debe tener éxito.
- Rate limiting de intentos.
- Persistencia, expiración y cierre de sesión.

## 4. Pruebas de autorización / IDOR
Con A y B en una conversación y C fuera:
- A puede leer conversación y mensajes.
- B puede leer conversación y mensajes.
- C no puede leerlos usando IDs conocidos.
- C no puede suscribirse a sus eventos.
- C no puede enviar mensajes.
- A no puede modificar el marcador de lectura de B.
- A no puede cambiar participantes ni permisos.
- Ningún usuario puede consultar correos privados de otros.

## 5. Pruebas de mensajería
- Envío correcto.
- Recepción realtime.
- Historial paginado.
- Orden estable.
- Remitente falsificado rechazado.
- Mensaje demasiado largo rechazado.
- Reintento con mismo `client_message_id` no duplica.
- Recibo de lectura actualizado por el miembro correcto.

## 6. Pruebas offline
- Red desconectada antes de enviar.
- Cierre de aplicación con mensajes pendientes.
- Reinicio y recuperación de cola.
- Conexión recuperada y envío automático.
- Timeout después de que servidor persistió el mensaje.
- Reintento idempotente.
- Cambio de cuenta con mensajes pendientes.
- Suscripciones restauradas sin duplicados.

## 7. Pruebas de presencia
- Actividad actual se muestra conectada según umbral.
- Expiración pasa a desconectado.
- Cierre abrupto no deja presencia conectada indefinidamente.
- Dos dispositivos: cerrar uno no desconecta al usuario si el otro sigue activo.
- No se puede modificar la presencia de otro usuario.

## 8. Pruebas de interfaz
- Estados loading, empty, error y offline.
- Android: pantalla estrecha y teclado.
- Windows: ventana redimensionada y navegación por teclado.
- Paginación de usuarios en bloques de cinco.
- Historial largo sin cargar todo de golpe.

## 9. Criterio de salida
No declarar terminado un módulo hasta:
- Pruebas relevantes implementadas.
- Casos negativos de autorización superados.
- Errores tratados.
- Revisión de formato/análisis estático sin errores bloqueantes.
- Comportamiento documentado.
