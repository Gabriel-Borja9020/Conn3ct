# SECURITY.md
# Requisitos de seguridad

## 1. Modelo de amenazas

Considerar, como mínimo:
- Usuario autenticado malicioso.
- Usuario no autenticado.
- Manipulación de peticiones desde un cliente modificado.
- Enumeración de usuarios o invitaciones.
- Acceso IDOR a conversaciones, mensajes y archivos.
- Reutilización de invitaciones.
- Duplicación de mensajes por reintentos.
- Robo de sesión en un dispositivo.
- Exposición accidental de datos privados.
- Abuso de endpoints y denegación de servicio por solicitudes excesivas.

## 2. Autenticación y sesión
- Usar el mecanismo de autenticación de PocketBase.
- Persistir la sesión con almacenamiento apropiado y seguro para cada plataforma.
- Limpiar datos locales sensibles al cerrar sesión o cambiar de cuenta.
- Gestionar expiración y renovación conforme al SDK/versión elegidos.
- No registrar tokens en logs.
- No tratar el control de navegación Flutter como control de acceso.

## 3. Autorización
- Denegar por defecto.
- Aplicar API Rules en servidor.
- Verificar pertenencia a conversación en cada operación protegida.
- Evitar que conocer un ID permita acceder a un recurso.
- Separar perfil público de información privada.
- No exponer correo, credenciales, tokens ni datos administrativos en listados públicos.

## 4. Mensajes
- El remitente se deriva del usuario autenticado en el servidor.
- Validar que el usuario es miembro de la conversación.
- Validar longitud y tipo de contenido.
- Rechazar campos sensibles inesperados o ignorarlos explícitamente.
- Usar idempotencia para reintentos.
- No permitir modificar remitente, conversación o fecha de creación después del envío, salvo flujo autorizado y auditado.

## 5. Invitaciones
- Código de nueve dígitos generado con CSPRNG.
- Vigencia de 24 horas.
- Un solo uso.
- Guardar hash con un mecanismo apropiado; no almacenar código en claro.
- Comparación segura cuando aplique.
- Consumo atómico.
- Rate limiting por IP y otros identificadores disponibles.
- Respuestas que no faciliten enumeración.
- No aceptar una decisión de validez enviada por Flutter.

## 6. Transporte y perímetro
- HTTPS obligatorio en producción.
- Redirigir HTTP a HTTPS y configurar HSTS cuando corresponda.
- Mantener PocketBase y el panel administrativo fuera de exposición pública innecesaria.
- Proteger rutas administrativas mediante red privada/VPN y controles adicionales.
- Configurar límites de tamaño, frecuencia y conexiones en proxy y servidor.
- Mantener sistema operativo, PocketBase y dependencias actualizados.

## 7. Secretos
Nunca incluir en Flutter:
- Credenciales de superusuario.
- Tokens administrativos.
- Claves privadas de firma.
- Secretos de integración del servidor.
- Credenciales de base de datos.

Las credenciales administrativas solo deben existir en el entorno controlado del servidor.

## 8. Almacenamiento local
- Proteger credenciales y tokens mediante almacenamiento seguro disponible en cada plataforma.
- Evaluar cifrado de la base local que contenga mensajes pendientes.
- No almacenar datos privados innecesarios.
- Limpiar cachés y colas de una cuenta al cerrar sesión, según la política definida.
- Evitar backups automáticos no deseados de datos sensibles en el dispositivo.

## 9. Archivos
Para la etapa de adjuntos:
- Máximo inicial de 10 MB.
- Lista permitida de formatos.
- Validar MIME y contenido real.
- Almacenar en ubicación privada.
- Verificar autorización al descargar.
- No confiar en nombre ni extensión proporcionados por el cliente.

## 10. Backups y recuperación
- Copias automáticas y externas al servidor principal.
- Incluir base de datos y archivos necesarios.
- Cifrar copias y restringir acceso.
- Definir retención y frecuencia.
- Probar restauración periódicamente.
- Documentar RPO/RTO objetivo antes de producción.

## 11. Logs y privacidad
- No registrar contraseñas, tokens, códigos de invitación ni contenido de mensajes salvo necesidad explícita y política aprobada.
- Registrar eventos de seguridad sin recopilar datos excesivos.
- Restringir acceso y retención de logs.

## 12. Regla de desarrollo
Toda operación sensible debe probarse con:
- Usuario autorizado.
- Usuario autenticado no autorizado.
- Usuario no autenticado.
- Petición manipulada con IDs ajenos.
