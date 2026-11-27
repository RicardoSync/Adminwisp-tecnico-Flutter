# Documentación de APIs v2 - App Móvil de Administrador

Este directorio contiene la documentación técnica completa, especificaciones de endpoints, ejemplos en cURL y respuestas JSON para la nueva versión de la **App Móvil de Administrador (v2)**.

---

## 🔒 Arquitectura de Seguridad y Multitenancy

Todas las APIs operan bajo el esquema multitenant dinámico de la plataforma y requieren los siguientes parámetros de cabecera o petición:

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Identificador del tenant/empresa (ej: `demo` para `demo.miwispro.com`). Enruta automáticamente a la base de datos correspondiente. |
| `token` | `string` | **Sí** | Token dinámico configurado en el sistema (`configuracion.token_app_movil`). Obtenido tras iniciar sesión. |
| `id_usuario` | `int` | **Sí\*** | ID del administrador logueado que ejecuta la acción. Valida existencia, activo=1 y rol estrictamente administrador. |

> *\* `id_usuario` no es requerido en el endpoint inicial de Login.*

---

## 📱 Mapeo de Pantallas vs APIs v2

| Pantalla | Funcionalidad Requerida | Endpoint API v2 | Archivo en `/api/` |
| :--- | :--- | :--- | :--- |
| **0. Autenticación** | Login de administrador, verificación de rol y obtención de token | `POST /api/api_admin_login_v2.php` | `api_admin_login_v2.php` |
| **1. Pantalla Principal** | Total recaudado mes (pagos + ventas - gastos), conteo de clientes (activos, suspendidos, adeudo, bajas), últimos 5 pagos y estado de WhatsApp en tiempo real | `GET /api/api_admin_dashboard_v2.php` | `api_admin_dashboard_v2.php` |
| **2. Pantalla Clientes** | Lista de clientes con info reducida (limitado a 10 consultas, paginado y con filtros) | `GET /api/api_admin_clientes_v2.php` | `api_admin_clientes_v2.php` |
| **2. Pantalla Clientes** | Datos completos de un cliente por su ID | `GET /api/api_admin_clientes_v2.php?id={id}` | `api_admin_clientes_v2.php` |
| **2. Pantalla Clientes** | Catálogos para alta/edición: routers con IP, tipos conexión (pppoe, dhcp, mac), comunidades, antenas, paquetes, servicios extra, cajas NAP y puertos disponibles | `GET /api/api_admin_cliente_catalogos_v2.php` | `api_admin_cliente_catalogos_v2.php` |
| **2. Pantalla Clientes** | Crear cliente (validación de conflictos, auto número, provisión MikroTik y bienvenida WhatsApp) | `POST /api/api_admin_cliente_crear_v2.php` | `api_admin_cliente_crear_v2.php` |
| **2. Pantalla Clientes** | Editar cliente (GET para pre-llenar formulario y POST para guardar) | `GET / POST /api/api_admin_cliente_editar_v2.php` | `api_admin_cliente_editar_v2.php` |
| **2. Pantalla Clientes** | Eliminar cliente (baja lógica y retiro de colas/secrets en MikroTik) | `POST /api/api_admin_cliente_eliminar_v2.php` | `api_admin_cliente_eliminar_v2.php` |
| **3. Pantalla Pagos** | Listado de pagos con filtro por día, del más reciente al más viejo (limitado a 10 consultas) | `GET /api/api_admin_pagos_v2.php` | `api_admin_pagos_v2.php` |
| **3. Pantalla Pagos** | Información completa de un pago por su ID | `GET /api/api_admin_pagos_v2.php?id={id}` | `api_admin_pagos_v2.php` |
| **3. Pantalla Pagos** | Listado de facturas limitado a 10 consultas, con filtros por estado/fecha y detalle por ID | `GET /api/api_admin_facturas_v2.php` | `api_admin_facturas_v2.php` |
| **4. Pantalla de Cobro** | Catálogo de cobro, consulta de deuda y registro de cobro con feria, reactivación MikroTik, PDF y WhatsApp | `GET / POST /api/api_admin_cobro_v2.php` | `api_admin_cobro_v2.php` |
| **4. Pantalla de Cobro** | Consultar, programar (con reactivación MikroTik y WhatsApp) o eliminar promesa de pago de un cliente | `GET / POST / DELETE /api/api_admin_promesa_v2.php` | `api_admin_promesa_v2.php` |
| **5. Pantalla MikroTik** | Listado de routers con su estado de conexión y métricas de salud (sin exponer password) | `GET /api/api_admin_mikrotik_v2.php` | `api_admin_mikrotik_v2.php` |
| **5. Pantalla MikroTik** | Detalles de un router e historial de consumo de las últimas 3 horas (Mbps, Kbps, deltas y picos) | `GET /api/api_admin_mikrotik_v2.php?id={id}` | `api_admin_mikrotik_v2.php` |
| **5. Pantalla MikroTik** | Reinicio remoto de router MikroTik | `POST /api/api_admin_mikrotik_reinicio_v2.php` | `api_admin_mikrotik_reinicio_v2.php` |
| **6. Pantalla Usuarios** | Lista de usuarios con rol y permisos asignados | `GET /api/api_admin_usuarios_v2.php` | `api_admin_usuarios_v2.php` |
| **6. Pantalla Usuarios** | CRUD completo de usuarios con asignación de roles ('admin', 'tecnico', 'vendedor') y permisos | `POST /api/api_admin_usuarios_v2.php` | `api_admin_usuarios_v2.php` |

---

## 📑 Índice de Documentos

1. [00 - Inicio de Sesión / Autenticación](00_autenticacion_login.md)
2. [01 - Pantalla Principal (Dashboard y Métricas)](01_pantalla_principal.md)
3. [02 - Pantalla Clientes (Lista, Detalle, Catálogos, CRUD)](02_pantalla_clientes.md)
   - [Catálogos de Clientes](api_admin_cliente_catalogos_v2.md) (`api_admin_cliente_catalogos_v2.php`)
   - [Crear Cliente](api_admin_cliente_crear_v2.md) (`api_admin_cliente_crear_v2.php`)
   - [Editar Cliente](api_admin_cliente_editar_v2.md) (`api_admin_cliente_editar_v2.php`)
   - [Eliminar Cliente](api_admin_cliente_eliminar_v2.md) (`api_admin_cliente_eliminar_v2.php`)
4. [03 - Pantalla Pagos y Facturas](03_pantalla_pagos_facturas.md)
5. [04 - Pantalla de Cobro (Cajero v2 Administrativo)](04_pantalla_cobro.md)
   - [Promesa de Pago](api_admin_promesa_v2.md) (`api_admin_promesa_v2.php`)
6. [05 - Pantalla MikroTik (Estado, Consumo 3h y Reinicio)](05_pantalla_mikrotik.md)
7. [06 - Pantalla de Usuarios y Permisos (CRUD)](06_pantalla_usuarios.md)

---

## 🛡️ Garantía de No Modificación de APIs Anteriores

Las APIs existentes (`api_admin_dashboard.php`, `api_admin_clientes.php`, `api_admin_historial_pagos.php`, `app_cajero_*`, `get_*.php`, etc.) se conservan **100% íntegras y sin ninguna modificación**. Toda la funcionalidad de la versión 2 reside en los nuevos scripts `*_v2.php` y su bootstrap independiente `admin_bootstrap_v2.php`.

