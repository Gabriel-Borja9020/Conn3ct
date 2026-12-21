# PROJECT_SPEC.md
# Seraph Conn3ct — Especificación del producto

## Cambio solicitado el 2026-12-20

El registro y el descubrimiento tendrán nuevos requisitos de invitación y contactos. La solicitud y las decisiones pendientes se conservan en [cambio inesperado.md](../cambio%20inesperado.md). Esta solicitud sustituye la visibilidad general para cualquier usuario autenticado como objetivo futuro. La implementación queda pendiente de planificación.

## 1. Visión

Seraph Conn3ct es una aplicación de mensajería instantánea multiplataforma cuyo objetivo es demostrar una implementación limpia, mantenible y segura de comunicación entre usuarios.

Se utilizará una única base de código Flutter para:
- Android.
- Windows.

La interfaz deberá adaptarse a las convenciones y dimensiones de cada plataforma; no se limitará a estirar una pantalla móvil en escritorio.

## 2. Objetivo del MVP

Entregar una versión funcional en la que dos usuarios puedan:

1. Crear una cuenta mediante una invitación válida.
2. Iniciar y cerrar sesión.
3. Consultar y editar su perfil básico dentro de los permisos definidos.
4. Buscar usuarios y consultar perfiles públicos.
5. Crear o abrir una conversación individual.
6. Enviar y recibir mensajes de texto en tiempo real.
7. Consultar el historial.
8. Ver el estado básico de lectura.
9. Ver el estado de conexión y la última actividad disponible.
10. Enviar mensajes sin conexión, conservarlos localmente y sincronizarlos al recuperar conectividad.

## 3. Alcance funcional obligatorio

### 3.1 Autenticación y cuentas
- Registro únicamente mediante invitación validada por el servidor.
- Inicio y cierre de sesión.
- Persistencia segura de sesión.
- Recuperación y tratamiento de sesiones expiradas.
- Perfil básico.
- No exponer correo ni credenciales en consultas de perfiles públicos.

### 3.2 Invitaciones
- Código aleatorio de nueve dígitos.
- Vigencia de 24 horas desde su creación.
- Un solo uso.
- Validación exclusivamente en servidor.
- Almacenamiento del hash del código, no del código en texto claro.
- Consumo atómico para impedir reutilización concurrente.
- Posibilidad de revocación y registro de expiración/consumo.
- Protección contra intentos automatizados y enumeración.

La generación y consumo de invitaciones deben usar una fuente criptográficamente segura y lógica de servidor. No se permitirá que el cliente marque una invitación como utilizada ni que decida su validez.

### 3.3 Usuarios y descubrimiento
Cada usuario tendrá:
- Nombre visible.
- Identificador público único (`public_id`, sujeto al nombre real del campo en el esquema existente).
- Perfil visible según la configuración de privacidad.

El correo electrónico y los datos de autenticación serán privados.

La búsqueda:
- Permitirá buscar por identificador público.
- Podrá permitir búsqueda por nombre visible si el propietario confirma ese comportamiento.
- Devolverá únicamente campos públicos.
- Tendrá paginación de cinco registros por página.
- No descargará la colección completa.
- Aplicará filtros y límites en el servidor.

### 3.4 Conversaciones
- Conversaciones individuales entre dos usuarios.
- Listado de conversaciones del usuario autenticado.
- Vista previa del último mensaje y fecha de actividad.
- No crear conversaciones duplicadas para el mismo par de usuarios.
- Solo los miembros podrán consultar la conversación y sus mensajes.
- La creación debe validar ambos participantes en servidor o mediante reglas equivalentes verificables.

### 3.5 Mensajería
- Envío y recepción de texto en tiempo real.
- Historial paginado.
- Fecha y hora.
- Estado básico de envío.
- Estado de lectura por participante.
- Identidad del remitente derivada de la identidad autenticada; nunca confiar en un remitente arbitrario enviado por el cliente.
- Validación de longitud y contenido en servidor.
- Manejo de errores y reintentos controlados.

### 3.6 Presencia
La interfaz podrá mostrar:
- Conectado.
- Desconectado.
- Última actividad, cuando exista.

La presencia será aproximada y basada en actividad/heartbeat y expiración de un umbral configurado. No se debe considerar que un usuario está desconectado únicamente porque no se recibió un evento de cierre de sesión.

Debe contemplarse que una misma cuenta puede tener más de un dispositivo o sesión activa. El estado global será conectado mientras exista al menos una sesión/dispositivo considerado activo.

### 3.7 Conectividad y funcionamiento offline
- Indicador de desconexión.
- Detección de recuperación de conectividad.
- Reconexión de suscripciones realtime.
- Cola local persistente para mensajes pendientes.
- Reintento de sincronización al recuperar conexión.
- Prevención de duplicados mediante identificador único generado por el cliente y validado por servidor.
- Estados de mensaje diferenciados: pendiente, enviado y error.
- No mostrar un mensaje como enviado al servidor antes de recibir confirmación.

### 3.8 Experiencia
- Diseño adaptable a Android y Windows.
- Emojis en mensajes de texto.
- Estados de carga.
- Estados vacíos.
- Manejo de errores comprensible.
- Indicador de conectividad.
- Navegación coherente con cada plataforma.
- Accesibilidad básica: escalado de texto razonable, foco y navegación por teclado en Windows.

## 4. Funciones fuera del MVP inicial

Se consideran ampliaciones posteriores, salvo aprobación expresa:
- Reacciones a mensajes.
- Mensajes fijados.
- Notas compartidas.
- Adjuntos e imágenes.
- Notificaciones push cuando la aplicación está cerrada.
- Conversaciones grupales.
- Llamadas de voz o video.

No implementar estas funciones como parte del MVP sin actualizar esta especificación.

## 5. Protección de archivos — etapa posterior

Cuando se habiliten imágenes o archivos:
- Tamaño máximo inicial: 10 MB por archivo.
- Lista permitida de tipos MIME y extensiones.
- Validación del contenido real en servidor.
- Almacenamiento privado.
- Autorización de descarga por pertenencia a la conversación.
- Nombres de archivo seguros.
- Límites de frecuencia y cuota.

El límite de 10 MB no debe interpretarse como autorización para aceptar cualquier formato.

## 6. Plataforma y tecnologías

- Flutter: interfaz multiplataforma.
- Dart: lenguaje.
- Riverpod: estado e inyección de dependencias.
- GoRouter: navegación.
- PocketBase SDK: acceso al backend.
- PocketBase: autenticación, base de datos, API Rules y realtime.
- Persistencia local: seleccionar una solución compatible con Android y Windows después de evaluar cifrado, transacciones y soporte de plataforma.

Las versiones concretas deberán fijarse en el repositorio y mantenerse compatibles. No usar dependencias obsoletas ni actualizar versiones mayores sin revisar compatibilidad.

## 7. Principios no negociables

1. Seguridad aplicada en backend, no solo en Flutter.
2. Menor privilegio.
3. No confiar en identificadores o roles sensibles enviados por el cliente.
4. No incluir secretos administrativos en el binario.
5. Separación entre presentación, dominio y datos.
6. Código testeable y manejo explícito de errores.
7. No modificar el esquema existente sin autorización.
8. No introducir funcionalidades no solicitadas.
9. No simular éxito cuando el servidor no lo ha confirmado.
10. Documentar decisiones técnicas relevantes.

## 8. Criterios de aceptación del MVP

El MVP se considera aceptable cuando:
- Un usuario sin invitación válida no puede registrarse.
- Una invitación expirada o consumida no puede reutilizarse.
- Dos usuarios pueden autenticarse y encontrarse.
- Pueden abrir una conversación individual sin duplicados.
- Pueden intercambiar mensajes en tiempo real.
- Los mensajes persisten y el historial se recupera.
- Un usuario ajeno no puede consultar conversación ni mensajes.
- El remitente no puede falsificarse desde el cliente.
- Los recibos de lectura funcionan según la política definida.
- La aplicación conserva mensajes pendientes offline y los sincroniza sin duplicarlos.
- La interfaz se adapta correctamente a Android y Windows.
- Los estados de carga, vacío, error y desconexión están implementados.
- Las pruebas de seguridad y sincronización documentadas en `TESTING.md` pasan.
