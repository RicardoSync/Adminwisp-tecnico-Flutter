# 02 - Pantalla Clientes (Lista, Detalle, Catálogos, Alta, Edición y Baja)

Este módulo abarca el ciclo de vida completo de los clientes desde la perspectiva del Administrador en la App Móvil:
1. **Listado con información reducida** (limitado por defecto a 10 consultas, paginado y filtrable).
2. **Consulta detallada** por ID de cliente con todos sus datos técnicos y comerciales.
3. **Catálogos auxiliares** para dar de alta/editar: routers MikroTik con IP, tipos de conexión (`pppoe`, `dhcp`, `estatica`, `mac-address`), comunidades, antenas AP, paquetes de internet, servicios extra y cajas NAP con disponibilidad de puertos.
4. **Creación de cliente** con validación de conflictos en MikroTik, generación de número y bienvenida WhatsApp.
5. **Edición de cliente** (GET para prellenar formulario y POST para guardar y sincronizar MikroTik).
6. **Eliminación de cliente** (baja lógica y retiro automático en MikroTik).

---

## 1. Listado de Clientes con Información Reducida

- **Ruta:** `GET /api/api_admin_clientes_v2.php`
- **Paginación:** 10 registros por defecto (`limit=10`).

### Parámetros

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `estado` | `string` | No | `'activos'` (1), `'adeudo'` (2), `'suspendidos'` (3), `'bajas'` (0), `'todos'`. Default: `'todos'`. |
| `query` / `search` | `string` | No | Búsqueda por nombre, teléfono, IP, usuario PPPoE, MAC o ID. |
| `page` | `int` | No | Número de página. Default: 1. |
| `limit` | `int` | No | Registros por página. Default: 10. |

### Ejemplo cURL

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_clientes_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&limit=10&page=1"
```

### Respuesta Exitosa

```json
{
  "success": true,
  "subdominio": "demo",
  "totales": {
    "activos": 253,
    "adeudo": 4,
    "suspendidos": 47,
    "bajas": 22,
    "total_activos": 304
  },
  "paginacion": {
    "pagina_actual": 1,
    "limite": 10,
    "total_registros": 304,
    "total_paginas": 31
  },
  "data": [
    {
      "id": 225,
      "numero_cliente": "045",
      "nombre_completo": "Abraham Adame Guevara",
      "dni_rfc": "ADGA850912",
      "telefono": "6565764827",
      "codigo_pais": "52",
      "direccion": "C. 1ero de Mayo 136",
      "tipo_conexion": "estatica",
      "ip_cliente": "10.10.55.221",
      "mac": "AA:BB:CC:11:22:33",
      "pppoe_usuario": "AbrahamA",
      "dia_corte": 15,
      "proximo_pago": "2026-12-15",
      "saldo_actual": "0.00",
      "estado": 1,
      "estado_texto": "Activo",
      "activo": 1,
      "nombre_plan": "Basico",
      "precio_plan": "350.00",
      "nombre_router": "MikroTik - Col. cuauhtemoc",
      "nombre_comunidad": "Col. Cuahuctemoc"
    }
  ]
}
```

---

## 2. Detalle Completo de Cliente por ID

- **Ruta:** `GET /api/api_admin_clientes_v2.php?id={id}`

Retorna todos los campos del cliente: datos de contacto, coordenadas GPS, credenciales PPPoE, router MikroTik asociado, plan, velocidades y burst, servicio extra, comunidad, antena AP y caja NAP con su puerto.

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_clientes_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&id=225"
```

---

## 3. Catálogos para Alta y Edición

> 📖 **Documentación detallada completa:** [api_admin_cliente_catalogos_v2.md](file:///var/www/html/Aurora/docs/api_admin/api_admin_cliente_catalogos_v2.md)

- **Ruta:** `GET /api/api_admin_cliente_catalogos_v2.php`
- **Parámetro opcional:** `id_caja_nap` (retorna los puertos disponibles de esa caja específica).
- **Parámetro opcional:** `exclude_cliente_id` (para edición, excluye el puerto del cliente en curso).

### Ejemplo cURL

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_cliente_catalogos_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&id_caja_nap=1"
```

### Contenido de la Respuesta

- `mikrotiks`: Listado de routers activos con `id`, `nombre`, `ip_address`, `puerto_api`, `is_online` (sin contraseña).
- `tipos_conexion`: `pppoe`, `dhcp`, `estatica`, `mac-address`.
- `paquetes`: Planes con precio, subida, bajada y ráfagas.
- `servicios_extra`: Catálogo de extras con precio.
- `comunidades`: Catálogo de comunidades.
- `antenas`: Antenas AP con modelo e IP.
- `cajas_nap`: Cajas con total de puertos, puertos ocupados y libres.
- `puertos_disponibles`: Puertos libres para la caja seleccionada.
- `dias_corte`: Días estándar `[1, 5, 10, 15, 20, 25]`.

---

## 4. Crear Cliente

> 📖 **Documentación detallada completa:** [api_admin_cliente_crear_v2.md](file:///var/www/html/Aurora/docs/api_admin/api_admin_cliente_crear_v2.md)

- **Ruta:** `POST /api/api_admin_cliente_crear_v2.php`
- **Content-Type:** `application/json`

### Parámetros Principales

```json
{
  "subdominio": "demo",
  "token": "Y2QFLyfmtsgaGSe8",
  "id_usuario": 1,
  "nombre": "Juan Pérez López",
  "tel": "4921234567",
  "codigo_pais": "52",
  "dir": "Calle Hidalgo 123",
  "coordenadas": "23.8622990,-103.3911130",
  "tipo_conexion": "pppoe",
  "pppoe_usuario": "juanperez",
  "pppoe_password": "SecretPassword123*",
  "id_mikrotik": 1,
  "id_paquete": 4,
  "id_comunidad": 2,
  "id_ap": 1,
  "id_caja_nap": 1,
  "puerto_nap": 3,
  "dia_corte": 15,
  "enviar_bienvenida": 1,
  "sincronizar_mikrotik": 1
}
```

### Respuesta Exitosa (HTTP 201)

```json
{
  "success": true,
  "mensaje": "Cliente registrado exitosamente",
  "data": {
    "id_cliente": 327,
    "numero_cliente": "046",
    "nombre_completo": "Juan Pérez López",
    "telefono": "4921234567",
    "tipo_conexion": "pppoe",
    "ip_cliente": "",
    "pppoe_usuario": "juanperez",
    "mikrotik_sincronizado": true,
    "mikrotik_mensaje": "Secret PPPoE creado correctamente",
    "whatsapp_bienvenida": true
  }
}
```

---

## 5. Editar Cliente

> 📖 **Documentación detallada completa:** [api_admin_cliente_editar_v2.md](file:///var/www/html/Aurora/docs/api_admin/api_admin_cliente_editar_v2.md)

- **Ruta:** `GET /api/api_admin_cliente_editar_v2.php?id={id}` -> **Pre-llenar Formulario**
- **Ruta:** `POST /api/api_admin_cliente_editar_v2.php` -> **Guardar Cambios**

### Ejemplo de Guardado (POST)

```json
{
  "subdominio": "demo",
  "token": "Y2QFLyfmtsgaGSe8",
  "id_usuario": 1,
  "id": 327,
  "nombre": "Juan Pérez López Actualizado",
  "tel": "4929876543",
  "tipo_conexion": "pppoe",
  "pppoe_usuario": "juanperez",
  "pppoe_password": "NuevaPassword2026*",
  "id_mikrotik": 1,
  "id_paquete": 5,
  "dia_corte": 20
}
```

---

## 6. Eliminar Cliente (Baja Lógica y MikroTik)

> 📖 **Documentación detallada completa:** [api_admin_cliente_eliminar_v2.md](file:///var/www/html/Aurora/docs/api_admin/api_admin_cliente_eliminar_v2.md)

- **Ruta:** `POST /api/api_admin_cliente_eliminar_v2.php`

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_cliente_eliminar_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 1,
    "id": 327,
    "forzar": 0
  }'
```

> **Nota:** Si el router MikroTik se encuentra apagado o sin red, la API responderá con `HTTP 409 Conflict` avisando que el router está fuera de línea. Si el administrador desea completar la baja en la base de datos de todas formas, basta enviar `"forzar": 1`.

