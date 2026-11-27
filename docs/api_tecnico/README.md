# Documentación App Móvil de Técnicos v2 (Aurora WISP)

Guía completa para construir la aplicación móvil de técnicos (Flutter, React Native, Kotlin, Swift, etc.) y consumir la suite de APIs `api_tecnico_*_v2.php`.

---

## 1. Mapa de Pantallas y Endpoints

| # | Pantalla en la App | Endpoints que consume | Regla clave |
| :---: | :--- | :--- | :--- |
| **0** | **Login** | `POST /api/api_tecnico_login_v2.php` | Solo usuarios activos con `rol = 'tecnico'`. Guarda `token`, `id_tecnico` y `subdominio`. |
| **1** | **Inicio (Dashboard)** | `GET/POST /api/api_tecnico_inicio_v2.php` | Muestra tarjetas con conteo de tickets (`pendientes`, `emergencia`, `prioridad`, `normal`, `resuelto`) y contratos (`pendiente`, `instalado`), más lista de urgentes/próximas instalaciones. |
| **2** | **Tickets / Reportes** | `GET/POST /api/api_tecnico_tickets_v2.php` | Filtros por estado (`todos`, `pendientes`, `emergencia`, `prioridad`, `normal`, `resuelto`, `cancelado`) y búsqueda. |
| **3** | **Detalle y Resolver Ticket** | `GET/POST /api/api_tecnico_ticket_detalle_v2.php`<br>`POST /api/api_tecnico_ticket_resolver_v2.php` | Para marcar como `resuelto` es **obligatorio subir mínimo 1 foto de evidencia**. |
| **4** | **Contratos / Instalaciones** | `GET/POST /api/api_tecnico_contratos_v2.php` | Lista de contratos asignados al técnico (`pendiente`, `instalado`, `cancelado`). Al tocar uno, muestra todos los datos del cliente/prospecto. |
| **5** | **Instalar Contrato** | `GET/POST /api/api_tecnico_catalogos_instalacion_v2.php`<br>`POST /api/api_tecnico_contrato_instalar_v2.php` | **Mínimo 3 fotos de instalación** obligatorias. Paquetes filtrados estrictamente por la comunidad del cliente. Soporta **PPPoE** (IP `remote_address` opcional) y **Simple Queue** (IP obligatoria). Al confirmar: crea cliente, sube a MikroTik y envía bienvenida por WhatsApp. |
| **6** | **Ajustes / Perfil** | `GET/POST /api/api_tecnico_perfil_v2.php` | Muestra perfil del técnico, datos de la empresa, estadísticas y permite cambiar contraseña (`action=cambiar_password`). |

---

## 2. Autenticación y Multitenancy

Todas las peticiones (excepto Login) requieren autenticar el tenant y el técnico. Puedes enviar las credenciales por **Query String**, **Form-Data**, **JSON body** o **Headers HTTP**:

| Parámetro | Header alternativo | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :---: | :--- |
| `subdominio` | `X-Subdomain` | `string` | **Sí** | Subdominio de la empresa (ej: `demo`). |
| `token` | `X-Token` | `string` | **Sí** | Token devuelto por el Login (`configuracion.token_app_movil`). |
| `id_tecnico` (o `id_usuario`) | — | `int` | **Sí** | ID del técnico autenticado. |

> [!TIP]
> En peticiones `multipart/form-data` (cuando se suben fotos en **Resolver Ticket** o **Instalar Contrato**), envía `subdominio`, `token` e `id_tecnico` como campos de texto del formulario o en headers `X-Subdomain` / `X-Token`.

---

## 3. Reglas de Subida de Fotografías (Evidencias)

Tanto `api_tecnico_ticket_resolver_v2.php` (**mínimo 1 foto**) como `api_tecnico_contrato_instalar_v2.php` (**mínimo 3 fotos**) aceptan imágenes de dos maneras:

1. **Recomendado (`multipart/form-data`)**:
   - Campo múltiple: `evidencias[]`, `fotos[]` o `imagenes[]` (también soporta campo individual `evidencia`, `foto`, `imagen`).
   - Formatos aceptados: `jpg`, `jpeg`, `png`, `webp`.
   - El servidor valida cabecera real de imagen (`getimagesize`) y tipo MIME interno (`finfo_file`).
   - **Recomendación para la app**: comprimir las fotos en el dispositivo antes de subir (ej. máx 1280px de ancho, calidad JPEG 75–80%) para evitar demoras en redes móviles rurales.
2. **Alternativo (`base64` en JSON o POST)**:
   - Array `evidencias_base64[]` o `fotos_base64[]` con cadenas `data:image/jpeg;base64,...`.

---

## 4. Flujo Recomendado para la Pantalla 5 (Instalar Contrato)

1. El técnico abre un contrato `pendiente` desde la Pantalla 4 (`api_tecnico_contratos_v2.php?id_contrato=X`).
2. Al presionar **"Iniciar Instalación"**, la app consulta:
   ```
   GET /api/api_tecnico_catalogos_instalacion_v2.php?id_contrato=X&verificar_estado=1
   ```
3. La app muestra:
   - **Paso 1 — Evidencias fotográficas (obligatorio mínimo 3 fotos)**: selector de cámara/galería con contador (`0/3 mínimo`). Bloquear el botón final hasta tener al menos 3 fotos.
   - **Paso 2 — Tipo de Conexión**: selector entre **PPPoE** (`pppoe`) y **Simple Queue** (`estatica`). Se puede preseleccionar con `tipo_conexion_sugerido` del contrato.
   - **Paso 3 — Configuración de Red (dinámica según tipo)**:
     - **Si elige `pppoe`**:
       - Mostrar selector de **Paquete PPPoE** usando `data.paquetes_pppoe` (ya vienen filtrados por la comunidad del cliente).
       - Al elegir un paquete PPPoE, autoseleccionar su nodo MikroTik (`paquete.id_router`) en el selector de **Nodo MikroTik** (`data.mikrotiks_pppoe` o `data.mikrotiks`).
       - Pedir **Usuario PPPoE** (`pppoe_usuario`) y **Contraseña PPPoE** (`pppoe_password`).
       - Mostrar campo opcional **IP Sugerida / Remote Address** (`ip_cliente`) con botón "Sugerir IP libre" (`?action=siguiente_ip&id_mikrotik=...&id_paquete=...`). **Importante**: si el técnico deja este campo vacío, **NO enviarlo** (o enviarlo vacío) para que MikroTik asigne IP dinámica del pool del profile.
     - **Si elige `estatica` (Simple Queue)**:
       - Mostrar selector de **Paquete Simple Queue** usando `data.paquetes_simple_queue` (filtrados por comunidad).
       - Mostrar selector de **Nodo MikroTik** (`data.mikrotiks`).
       - Pedir **Dirección IP del Cliente** (`ip_cliente`, obligatoria) con botón opcional "Sugerir IP libre".
   - **Paso 4 — Datos opcionales de campo**: capturar GPS actual del teléfono (`coordenadas`), Antena AP (`id_ap` de `data.antenas`), Caja NAP y puerto (`id_caja_nap`, `puerto_nap`), y `observaciones_instalacion`.
4. Al confirmar, la app envía `POST multipart/form-data` a `/api/api_tecnico_contrato_instalar_v2.php`.
5. La app muestra el resumen devuelto: Número de cliente creado, fecha de próximo pago (`dia_corte` del contrato + 1 mes), estado de sincronización en MikroTik y estado del mensaje de bienvenida por WhatsApp.

---

## 5. Códigos de Respuesta HTTP

| Código | Significado | Acción recomendada en la App |
| :---: | :--- | :--- |
| `200` | Éxito | Procesar `data` y actualizar estado/UI. |
| `400` | Error de validación (faltan fotos, IP inválida, paquete fuera de comunidad, etc.) | Mostrar `error` al técnico para que corrija el formulario. |
| `401` | Token inválido o credenciales incorrectas | Redirigir a la pantalla de Login. |
| `403` | Usuario sin rol `tecnico` o ticket/contrato asignado a otro técnico | Mostrar alerta de acceso denegado. |
| `404` | Subdominio, ticket, contrato o recurso no encontrado | Mostrar mensaje de recurso no encontrado. |
| `409` | Conflicto (IP o usuario PPPoE ya existe en ese MikroTik, o contrato/ticket ya procesado) | Mostrar `error` exacto para cambiar IP/usuario o refrescar lista. |
| `500` | Error interno del servidor | Mostrar mensaje genérico y permitir reintentar. |

---

## 6. Índice de Endpoints Detallados

- [00 — Login y Autenticación](00_login.md)
- [01 — Pantalla de Inicio (Dashboard)](01_inicio.md)
- [02 — Lista y Detalle de Tickets](02_tickets.md)
- [03 — Resolver Ticket (mínimo 1 foto)](03_resolver_ticket.md)
- [04 — Lista y Detalle de Contratos](04_contratos.md)
- [05 — Catálogos Filtrados para Instalación](05_catalogos_instalacion.md)
- [06 — Instalar Contrato (mínimo 3 fotos + MikroTik + WhatsApp)](06_instalar_contrato.md)
- [07 — Perfil y Ajustes del Técnico](07_perfil_ajustes.md)

