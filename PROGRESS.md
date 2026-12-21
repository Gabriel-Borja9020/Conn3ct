# Progreso de Seraph Conn3ct

## Versión visual 0.2.0

- El logo PNG del propietario aparece en grande en la bienvenida y sustituye el icono y título anteriores. Se conservan el original y una copia recortada en `assets/branding/`.
- `flutter analyze` y las 11 pruebas pasaron. Se verificó la compilación Windows Release con el logo incluido.
- Distribución Windows en `build/distribution/SeraphConn3ct-v0.2.0-ui-preview/`.
- Esta versión es una vista previa visual. Se conserva la lectura básica de PocketBase y el backend completo continúa pendiente.

## Etapas completadas

### Etapa 1 — Estructura Flutter

- Inicializado Git en la raíz y guardada la documentación base.
- Generado el proyecto para Android y Windows.
- Añadidos Riverpod y GoRouter, tema inicial, ruta de bienvenida y prueba de interfaz.
- Verificados `dart format`, `flutter analyze` sin incidencias y `flutter test` con una prueba aprobada.
- Entorno utilizado: Flutter 3.50.3 y Dart 3.14.3.

## Etapa actual

Etapa 2 en curso. Se verificó un módulo de dominio independiente en `backend/`.

Se añadió una vista previa del formulario de registro con tema claro, botones azules y navegación desde la bienvenida. Incluye correo, contraseña y confirmación, con opción de mostrar u ocultar los campos de contraseña. El botón muestra un aviso de vista previa y todavía no crea cuentas.

Se añadió **Explorar chat de muestra** desde la bienvenida. La vista adapta la lista y el chat al ancho disponible y permite escribir mensajes temporales en memoria. Los datos se pierden al reiniciar la aplicación y no se envían a PocketBase.

El chat de muestra ahora permite buscar por nombre, conservar borradores al cambiar de conversación, escribir varias líneas e insertar emojis. Los borradores se conservan mientras la pantalla está abierta.

Se integró `unicode_emojis` 0.6.0 con un panel de emojis por categorías, búsqueda, recientes y variantes de tono de piel. El catálogo se muestra en el chat de muestra. La búsqueda incluye términos frecuentes en español y nombres Unicode en inglés. Los recientes duran mientras la pantalla está abierta.

El análisis Flutter pasó y se aprobaron 11 pruebas. Se compiló una distribución Windows Release en `build/distribution/SeraphConn3ct-emoji/` para conservar abierta la versión anterior. La primera biblioteca visual evaluada requería enlaces simbólicos de Windows, por lo que se eligió un catálogo Dart sin ese requisito.

`flutter analyze` pasó sin incidencias y las 10 pruebas de Flutter pasaron. Se recompilaron correctamente Windows Debug y Release con estas mejoras.

Se añadió el SDK PocketBase 0.26.0, un proveedor Riverpod y una URL base configurable mediante `POCKETBASE_URL`. La consulta de salud con el SDK desde `tool/check_pocketbase.dart` respondió correctamente en `http://127.0.0.1:8090`.

Se integró **Abrir conversaciones** con la lectura paginada de `conversations` y `messages` mediante el SDK. La pantalla permite actualizar y reintentar cargas. La consulta local de conversaciones respondió con cero registros visibles. Las pruebas de interfaz usan un repositorio simulado.

El JSON disponible no declara fecha de creación para `messages`. Por eso la vista ordena por ID y lo indica en pantalla. El envío, las actualizaciones en tiempo real y el historial cronológico siguen pendientes.

`flutter analyze` pasó sin incidencias y las 9 pruebas de Flutter pasaron.

Se recompiló Windows en modos Debug y Release después de integrar la lectura de conversaciones. Ambas compilaciones terminaron correctamente. La carpeta distribuible es `build/windows/x64/runner/Release/` completa.

La comprobación de salud inicial verificó la comunicación básica con el servidor.

`flutter analyze` pasó sin incidencias y `flutter test` aprobó 5 pruebas. También se completó `flutter build windows --debug` y se generó `build/windows/x64/runner/Debug/seraph_conn3ct.exe`.

`dart format`, `flutter analyze` y `flutter test` finalizaron correctamente. Las 3 pruebas de interfaz pasaron, incluida la del aviso al pulsar **Crear cuenta**.

- `lib/messaging.dart` convierte registros de mensajes y pagina en memoria por fecha e ID.
- `lib/contacts.dart` calcula contactos compartidos a partir de amistades suministradas.
- `test/messaging_test.dart` cubre orden, continuación, límites, fechas y contactos compartidos.
- `dart format --output=none --set-exit-if-changed lib test`, `dart analyze` y `dart test` pasaron en `backend/` con 4 pruebas aprobadas.

## Pendientes y limitaciones

- Por decisión del propietario, se pospone la conexión del formulario de registro e inicio de sesión. Se conserva la conexión básica y la lectura de conversaciones de PocketBase.

- La bienvenida permite abrir la vista previa del registro, el chat de muestra y la lectura de conversaciones de PocketBase. La creación de cuentas, los contactos y el envío de mensajes siguen pendientes.
- La compilación Windows en modo debug fue verificada. Android sigue pendiente de verificación nativa.
- La documentación menciona un backend previo cuya implementación no está presente en esta raíz.
- El paquete `backend/` no inicia un servidor. La lectura paginada de conversaciones y mensajes ya está disponible en Flutter.
- No están implementados el registro, las sesiones, los permisos, las rutas del servidor ni la sincronización. No se considera un backend listo para producción.

## Decisiones técnicas

- El registro será abierto a cualquier persona sin invitación. Las invitaciones para agregar contactos quedan como función independiente. Se actualizaron las especificaciones del producto, sin cambios en el servidor.

- Se utiliza `material_ui` conforme a la indicación del analizador de la versión instalada de Flutter.
- Se conserva `pb_schema.json` sin modificaciones.
- La estructura inicial se limita a componentes que ya tienen uso.
- La lógica de dominio recibe datos ya obtenidos y no decide permisos de acceso.

## Próximos pasos

1. Priorizar las mejoras de interfaz y la lógica de mensajería que puedan desarrollarse independientemente.
2. Retomar la conexión del formulario de cuentas cuando el propietario lo decida.
3. Verificar la integración con PocketBase y las pruebas de aceptación antes de cerrar la etapa. No crear etiqueta de etapa mientras siga incompleta.
