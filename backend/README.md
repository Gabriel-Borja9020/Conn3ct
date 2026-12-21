# Lógica de dominio del backend

Paquete Dart independiente con funciones para ordenar y paginar mensajes ya obtenidos y calcular contactos en común. Los nombres de campos de `Message.fromRecord` siguen los descritos en `Arquitectura/DATABASE.md`.

## Comprobación

Desde esta carpeta, ejecuta `dart pub get`, `dart analyze` y `dart test`.

## Alcance

El paquete trabaja con datos suministrados por quien lo integra. `messagePage` ordena en memoria los registros recibidos y usa fecha e ID como cursor. La paginación de consultas a la base de datos sigue pendiente. No inicia un servidor ni conecta con PocketBase.

`mutualContacts` calcula la intersección de amistades aceptadas. La obtención de esas amistades y su integración con el servidor quedan pendientes.
