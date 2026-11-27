# Documentación de APIs v2 - App Móvil de Cajero

Este módulo contiene la documentación técnica y ejemplos prácticos de las APIs diseñadas para la nueva versión de la **App Móvil de Cajero (Cobros en Punto de Venta / Campo)**.

---

## 🔒 Arquitectura de Seguridad y Multitenancy

Todas las APIs operan bajo el esquema multitenant dinámico de la plataforma y requieren los siguientes parámetros de cabecera o petición:

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Identificador del tenant/empresa (ej: `demo` para `demo.miwispro.com`). Enruta automáticamente a la base de datos correspondiente. |
| `token` | `string` | **Sí** | Token dinámico configurado en el sistema (`configuracion.token_app_movil`). Obtenido tras iniciar sesión. |
| `id_usuario` | `int` | **Sí\*** | ID del cajero o vendedor logueado que ejecuta la acción (para auditoría, comisiones y estadísticas individuales). |

> *\* `id_usuario` no es requerido en el endpoint inicial de Login ni en el catálogo de Métodos de Pago.*

---

## 📱 Mapeo de Pantallas vs APIs

| Pantalla | Funcionalidad Requerida | Endpoint API v2 | Archivo en `/api/` |
| :--- | :--- | :--- | :--- |
| **0. Autenticación** | Iniciar sesión con usuario/contraseña, obtener token y tenant | `POST /api/app_cajero_login_v2.php` | `app_cajero_login_v2.php` |
| **1. Pantalla Principal** | Total mes, total día, núm. pagos mes/día y últimos movimientos | `GET /api/app_cajero_dashboard_v2.php` | `app_cajero_dashboard_v2.php` |
| **2. Buscar Cliente** | Buscar por nombre/id/teléfono y ver información detallada | `GET /api/app_cajero_buscar_cliente_v2.php` | `app_cajero_buscar_cliente_v2.php` |
| **3. Registrar Pago** | Consultar métodos de pago disponibles | `GET /api/app_cajero_metodos_pago_v2.php` | `app_cajero_metodos_pago_v2.php` |
| **3. Registrar Pago** | Cobrar, calcular cambio/feria, reactivar MikroTik, generar PDF y enviar WhatsApp | `POST /api/app_cajero_registrar_pago_v2.php` | `app_cajero_registrar_pago_v2.php` |
| **4. Historial Pagos** | Listado de pagos del más reciente al más antiguo con filtros de fecha y cliente | `GET /api/app_cajero_historial_v2.php` | `app_cajero_historial_v2.php` |

---

## 📑 Índice de Documentación Detallada

1. [00 - Inicio de Sesión / Login](00_login_autenticacion.md)
2. [01 - Pantalla Principal (Dashboard y Métricas)](01_pantalla_principal.md)
3. [02 - Pantalla Buscar Cliente y Detalle](02_buscar_cliente.md)
4. [03 - Métodos de Pago Disponibles](03_metodos_pago.md)
5. [04 - Pantalla Registrar Pago (Feria, PDF y WhatsApp)](04_registrar_pago.md)
6. [05 - Pantalla Historial de Pagos y Filtros](05_historial_pagos.md)

---

## 🛡️ Compatibilidad con la App Anterior (v1)

Las APIs originales (`app_cajero_stats.php`, `app_cajero_buscar_cliente.php`, `app_cajero_historial.php`, `registrar_pago.php`, `get_metodos_pago.php`) permanecen **100% intactas y sin modificaciones**, garantizando que la versión previa de la app móvil siga operando sin interrupciones.

