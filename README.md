# Seraph Conn3ct

**Comunicación privada, sencilla y en tiempo real.**

Seraph Conn3ct es una aplicación de mensajería multiplataforma desarrollada con **Flutter**, con soporte para Android y Windows y un backend propio basado en **PocketBase**.

<p align="center">
  <a href="https://github.com/Gabriel-Borja9020/Conn3ct/releases/latest">
    <img src="https://img.shields.io/github/v/release/Gabriel-Borja9020/Conn3ct?style=flat-square&label=Última%20versión" alt="Última versión">
  </a>
  <img src="https://img.shields.io/badge/Flutter-3.50.3-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-3.14.3-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart">
  <img src="https://img.shields.io/badge/Backend-PocketBase-B8DBE4?style=flat-square" alt="PocketBase">
  <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20Windows-16A34A?style=flat-square" alt="Plataformas">
</p>

---

## Explora el proyecto

| Recurso | Descripción |
|---|---|
| [Descargar aplicación](https://github.com/Gabriel-Borja9020/Conn3ct/releases/latest) | Instaladores para Windows y Android. |
| [Documentación técnica](Arquitectura/DOCUMENTACION_TECNICA.md) | Arquitectura, instalación, compilación y mantenimiento. |
| [Especificaciones originales](Arquitectura/README.md) | Diseño y especificaciones del proyecto. |
| [Progreso del desarrollo](PROGRESS.md) | Estado y continuidad del desarrollo. |

## Características

### Comunicación
- Mensajería directa en tiempo real.
- Historial de conversaciones.
- Reacciones con emojis.
- Mensajes fijados.
- Estado de conexión y presencia de contactos.

### Usuarios y contactos
- Registro abierto o mediante código de invitación.
- Búsqueda de usuarios por identificador público.
- Solicitudes de contacto y creación de conversaciones directas.
- Perfiles personalizables con fotografía y biografía.
- Invitaciones personales con códigos de 9 dígitos y vigencia de 24 horas.

### Seguridad y configuración
- Autenticación mediante PocketBase.
- Persistencia de sesión en almacenamiento seguro.
- Validación de operaciones sensibles en el servidor.
- Configuración de la dirección del servidor desde la aplicación.

## Capturas de pantalla

<!-- Agrega aquí capturas reales de la aplicación cuando estén disponibles. -->

## Tecnologías

| Componente | Versión | Función |
|---|---|---|
| Flutter / Dart | 3.50.3 / 3.14.3 | Aplicación multiplataforma |
| PocketBase | 0.43.3 | Backend y base de datos |
| `pocketbase` | 0.26 | SDK |
| `flutter_riverpod` | 3.5 | Estado e inyección |
| `go_router` | 18.2 | Navegación |
| `flutter_secure_storage` | 11.2 | Almacenamiento seguro |
| `image_picker` | 1.2 | Selección de imágenes |
| `http` | 1.7 | Comunicación HTTP |
| `unicode_emojis` / `material_ui` | 0.6 / 1.1 | Interfaz |

## Arquitectura general

```mermaid
flowchart TB
    A["Aplicación Flutter"]
    subgraph B["PocketBase"]
        C["API nativa"]
        D["Rutas personalizadas /api/seraph/*"]
        F["Suscripciones en tiempo real"]
        E[("Base de datos SQLite")]
    end
    A --> C
    A --> D
    F -->|"Eventos"| A
    C --> E
    D --> E
    E -->|"Cambios"| F
```

## Instalación y desarrollo

### Requisitos

- Flutter 3.50.3 y Dart 3.14.3.
- Git.
- Windows: Visual Studio Build Tools 2022 con herramientas de C++.
- Android: Android SDK 36 y JDK 17 o posterior.

### Preparar el proyecto

```bash
git clone https://github.com/Gabriel-Borja9020/Conn3ct.git
cd Conn3ct
flutter pub get
```

### Ejecutar la aplicación

**Windows**

```bash
flutter run -d windows
```

**Android**

```bash
flutter run
```

Selecciona un dispositivo Android conectado o un emulador.

### Comprobar el código

```bash
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test
```

## Conexión con PocketBase

El cliente utiliza la siguiente dirección predeterminada:

```text
http://127.0.0.1:8090
```

Puedes configurar el servidor de dos maneras:

- **Desde la aplicación:** botón `Servidor` en la pantalla de bienvenida.
- **Durante la compilación:** mediante `POCKETBASE_URL`.

Ejemplo:

```bash
flutter run -d windows --dart-define=POCKETBASE_URL=http://127.0.0.1:8090
```

En un teléfono, `127.0.0.1` apunta al propio teléfono. Usa la IP del equipo donde se ejecuta PocketBase, por ejemplo `http://192.168.1.10:8090`.

Para ejecutar PocketBase en una red local, utiliza:

```powershell
.\tool\start_pocketbase.ps1 -PocketBaseDir C:\PocketBase
```

Cambia `C:\PocketBase` por la carpeta donde está tu `pocketbase.exe`.

**Importante:** el servidor necesita sus hooks, migraciones y configuración inicial. Consulta la [documentación técnica](Arquitectura/DOCUMENTACION_TECNICA.md) antes de instalarlo o actualizarlo.

## Problemas frecuentes

| Síntoma | Posible solución |
|---|---|
| Sin conexión en todos los dispositivos | Comprueba que PocketBase esté funcionando y que la laptop no esté apagada o suspendida. |
| Funciona en la laptop, pero no en otros dispositivos | Revisa el cortafuegos, la conexión Wi-Fi y que PocketBase escuche en la interfaz de red correcta. |
| Dejó de funcionar después de reiniciar el router | Comprueba si cambió la IP de la laptop y actualiza la dirección en `Servidor`. |

## Documentación técnica

Para conocer los detalles de implementación, configuración y mantenimiento, consulta:

**[DOCUMENTACIÓN TÉCNICA →](Arquitectura/DOCUMENTACION_TECNICA.md)**

Incluye:

- Arquitectura y responsabilidades.
- Comunicación con PocketBase y endpoints personalizados.
- Autenticación, invitaciones y permisos.
- Migraciones, hooks y estructura de datos.
- Instalación y configuración del servidor.
- Compilación y distribución para Windows y Android.
- Pruebas, respaldos y mantenimiento.

---

<p align="center">
  <strong>Seraph Conn3ct</strong><br>
  Comunicación sin complicaciones.
</p>
