# Seraph Conn3ct — Documentación del proyecto

Esta carpeta contiene la especificación funcional y técnica para desarrollar el MVP de **Seraph Conn3ct** con Flutter para Android y Windows, y PocketBase como backend.

Para saber cómo funciona la versión actual, lee `DOCUMENTACION_TECNICA.md`. Los documentos siguientes son la especificación original.

## Orden de lectura

1. `PROJECT_SPEC.md` — alcance y criterios generales.
2. `ARCHITECTURE.md` — arquitectura y organización del código.
3. `DATABASE.md` — contrato con el esquema de PocketBase existente.
4. `SECURITY.md` — requisitos de seguridad.
5. `API_RULES.md` — política de acceso de PocketBase.
6. `REALTIME.md` — mensajería en tiempo real y presencia.
7. `OFFLINE_SYNC.md` — cola local y sincronización.
8. `UI_UX.md` — experiencia Android y Windows.
9. `TESTING.md` — pruebas y criterios de aceptación.
10. `CONTACTS_SPEC.txt` — modelo de datos de los contactos.

## Esquema de la base de datos

Las migraciones de `backend/pb_migrations` crean y actualizan las colecciones. Cualquier cambio del esquema se hace con una migración nueva y sigue la política de `DATABASE.md` §6.
