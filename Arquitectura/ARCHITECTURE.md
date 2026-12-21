# ARCHITECTURE.md
# Arquitectura de Seraph Conn3ct

## 1. Decisión general

Adoptar una arquitectura híbrida:

- Usar la API nativa de PocketBase y sus API Rules para operaciones CRUD cuya autorización pueda expresarse y probarse de forma segura mediante reglas.
- Usar endpoints personalizados de servidor para operaciones sensibles, compuestas, privilegiadas o que requieran atomicidad y validaciones que no puedan garantizarse correctamente con las reglas nativas.

No enviar todas las operaciones indiscriminadamente a endpoints personalizados ni permitir operaciones sensibles únicamente porque la interfaz las oculte.

## 2. Vista de capas

```text
Flutter UI
   |
   v
Presentation (widgets + Riverpod providers/notifiers)
   |
   v
Application / Domain (casos de uso, entidades, validaciones)
   |
   v
Repositories (contratos)
   |
   v
Data sources
   |----------------------|
   v                      v
PocketBase SDK        Local database
   |                      |
   v                      v
PocketBase API         Offline queue
   |
   v
API Rules / custom server routes
   |
   v
PocketBase database and file storage
```

## 3. Operaciones nativas y personalizadas

### API nativa, siempre sujeta a API Rules
Puede utilizarse para:
- Leer y actualizar el perfil propio.
- Listar conversaciones propias.
- Consultar mensajes de conversaciones en las que el usuario es miembro.
- Suscribirse a eventos realtime autorizados.
- Leer perfiles públicos mediante una vista/colección y reglas que no expongan campos privados.

La implementación exacta depende del esquema real y debe verificarse con pruebas negativas.

### Endpoints personalizados
Reservar para:
- Validar y consumir invitaciones.
- Registrar cuentas después de validar la invitación.
- Crear conversaciones individuales sin duplicados.
- Enviar mensajes si la validación de remitente, membresía, idempotencia o actualización compuesta no puede garantizarse con seguridad mediante API Rules.
- Operaciones administrativas internas que nunca se expongan a clientes no autorizados.
- Cualquier operación que requiera una transacción o control atómico no disponible de forma adecuada en el flujo cliente.

El servidor debe derivar al usuario desde el contexto autenticado de la petición. Nunca aceptar un `sender` arbitrario como autoridad.

## 4. Organización sugerida de Flutter

La estructura final debe respetar el esquema existente y crecer por funcionalidad. Punto de partida:

```text
lib/
  app/
    app.dart
    router/
    theme/
  core/
    config/
    errors/
    network/
    storage/
    utils/
    widgets/
  features/
    auth/
      data/
      domain/
      presentation/
    profile/
      data/
      domain/
      presentation/
    users/
      data/
      domain/
      presentation/
    conversations/
      data/
      domain/
      presentation/
    messages/
      data/
      domain/
      presentation/
    presence/
      data/
      domain/
      presentation/
```

No crear capas o abstracciones vacías sin uso. Mantener los límites claros y proporcionales al tamaño del MVP.

## 5. Riverpod
- Usar Riverpod para inyección de dependencias y estado.
- Separar estado de interfaz del acceso a datos.
- Evitar llamadas directas a PocketBase desde widgets.
- Manejar estados loading/data/error explícitamente.
- Cancelar o liberar suscripciones cuando corresponda.
- Evitar providers globales mutables que mezclen sesiones de usuarios.

## 6. GoRouter
- Centralizar rutas.
- Proteger rutas autenticadas con el estado de sesión.
- Gestionar redirecciones al iniciar, cerrar o expirar sesión.
- No confundir guardas de navegación con autorización de backend.

## 7. Repositorios
Los widgets no deben conocer detalles de PocketBase ni de la base local. Los repositorios coordinan las fuentes remotas y locales y traducen errores técnicos a errores de dominio comprensibles.

## 8. Configuración y secretos
- Las URL públicas del backend y configuración no secreta pueden estar en la aplicación.
- No incluir superuser credentials, tokens administrativos, claves privadas ni secretos de servidor.
- Las variables privadas se configuran en el entorno del servidor.
- No asumir que ofuscar el binario protege un secreto incluido en él.

## 9. Adaptación de plataforma
Usar layouts adaptativos:
- Android: navegación y composición orientadas a pantalla estrecha.
- Windows: navegación lateral/lista de conversaciones y panel de chat cuando el ancho lo permita.
- Reutilizar lógica y componentes de dominio; adaptar composición y navegación visual.

## 10. Gestión de errores
Definir errores de dominio para:
- No autenticado / sesión expirada.
- Sin permisos.
- Recurso inexistente.
- Sin conexión.
- Timeout.
- Validación.
- Conflicto/idempotencia.
- Error inesperado.

No mostrar stack traces, tokens ni detalles internos al usuario.
