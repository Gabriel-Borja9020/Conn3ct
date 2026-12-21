# UI_UX.md
# Experiencia de usuario y adaptación multiplataforma

## 1. Principios visuales
- Interfaz limpia, moderna y coherente.
- Jerarquía visual clara.
- Contraste suficiente y estados reconocibles.
- Componentes reutilizables sin forzar idéntico layout entre plataformas.
- Evitar animaciones excesivas y consumo innecesario de recursos.

## 2. Android
- Navegación optimizada para pantalla estrecha.
- Lista de conversaciones y pantalla de chat.
- Controles táctiles con áreas adecuadas.
- Teclado y área segura considerados.
- Gestos solo cuando exista alternativa accesible.

## 3. Windows
- Aprovechar el espacio de escritorio.
- Layout de dos paneles cuando el ancho lo permita: conversaciones y chat.
- Navegación por teclado y foco visible.
- Soporte de redimensionamiento.
- Diálogos y menús apropiados para escritorio.
- No presentar una interfaz móvil ampliada como solución final.

## 4. Pantallas mínimas
- Inicio/splash y restauración de sesión.
- Registro/invitación.
- Inicio de sesión.
- Lista de conversaciones.
- Búsqueda de usuarios.
- Perfil propio.
- Perfil público de otro usuario.
- Conversación/chat.
- Ajustes básicos.
- Estados de error y conexión.

## 5. Estados de interfaz
Cada pantalla con carga remota debe contemplar:
- Cargando.
- Datos disponibles.
- Vacío.
- Error recuperable.
- Error no recuperable.
- Sin conexión cuando aplique.

## 6. Chat
- Burbujas diferenciadas por remitente.
- Fecha/hora legible.
- Indicador pendiente/enviado/error.
- Indicador de lectura según el marcador confirmado.
- Emojis.
- Scroll estable al recibir mensajes.
- Carga paginada del historial.
- Reintento de mensajes fallidos.

## 7. Búsqueda
- Búsqueda por ID público.
- Paginación de cinco resultados.
- Indicador de carga incremental.
- Mensaje de resultado vacío.
- Debounce para evitar solicitudes por cada pulsación.
- No exponer correo ni datos privados.

## 8. Accesibilidad y calidad
- Contraste y tamaño de texto razonables.
- Etiquetas semánticas.
- Foco visible en Windows.
- Estados no comunicados únicamente por color.
- Pruebas de tamaños de ventana y escalado.
