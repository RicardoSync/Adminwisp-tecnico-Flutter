# API: Promesa de Pago v2 (Consultar, Programar y Eliminar)

- **Ruta:** `/api/api_admin_promesa_v2.php`
- **Métodos HTTP:** `GET` (consultar), `POST` (programar o eliminar con `accion=eliminar`), `DELETE` (eliminar)
- **Content-Type Aceptado:** `application/json` o `application/x-www-form-urlencoded`
- **Autenticación Requerida:** Sí (Rol Administrador)
- **Formato de Respuesta:** `application/json; charset=utf-8`

Este endpoint permite gestionar promesas de pago de un suscriptor desde aplicaciones móviles o integraciones externas:
1. **Consultar promesa vigente (`GET`):** Devuelve si el cliente tiene una promesa de pago activa, su fecha límite y el estado actual del servicio.
2. **Programar promesa de pago (`POST`):** Guarda `promesa_pago_hasta` en la base de datos. Si el cliente se encuentra **suspendido (`estado = 3`)**, verifica conectividad con su router MikroTik, reactiva automáticamente el servicio y actualiza el estado del cliente a **Activo (`estado = 1`)**. Además envía la notificación de WhatsApp usando la plantilla `promesa_pago` (configurable con `enviar_whatsapp=1|0`).
3. **Eliminar promesa de pago (`DELETE` o `POST` con `accion=eliminar`):** Limpia el campo `promesa_pago_hasta` (`NULL`).
4. **Auditoría:** Registra cada operación en la tabla `cron_logs`.

---

## 🔒 Parámetros de Autenticación y Multitenancy

| Parámetro | Tipo | Requerido | Ubicación | Descripción |
| :--- | :--- | :---: | :--- | :--- |
| `subdominio` | `string` | **Sí** | Query / Body / Header `X-Subdomain` | Subdominio o identificador de empresa (ej: `demo`). |
| `token` | `string` | **Sí** | Query / Body / Header `X-Token` | Token administrativo (`configuracion.token_app_movil`). |
| `id_usuario` | `int` | **Sí** | Query / Body | ID del usuario administrador logueado (`activo = 1`, rol `admin`). |

---

## 📥 Parámetros por Modalidad

### 1. Consultar Promesa (`GET`)

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `id_cliente` / `id` | `int` | **Sí** | ID numérico del cliente activo. |

### 2. Programar Promesa de Pago (`POST`)

| Parámetro | Tipo | Requerido | Default | Descripción |
| :--- | :--- | :---: | :---: | :--- |
| `id_cliente` / `id` | `int` | **Sí** | - | ID numérico del cliente activo. |
| `fecha_promesa` | `string` | **Sí** | - | Fecha límite de la promesa en formato `YYYY-MM-DD`. Debe ser igual o mayor a la fecha actual. |
| `enviar_whatsapp` | `int` | No | `1` | `1` para enviar notificación de WhatsApp (plantilla `promesa_pago`), `0` para omitirla. |

### 3. Eliminar Promesa de Pago (`DELETE` o `POST` con `accion=eliminar`)

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `id_cliente` / `id` | `int` | **Sí** | ID numérico del cliente activo. |
| `accion` | `string` | Solo si usa `POST` | Enviar `"eliminar"` para borrar la promesa usando `POST`. Con `DELETE` no es necesario. |

---

## 💻 Ejemplos cURL

### Ejemplo 1: Consultar Promesa de Pago (`GET`)

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_promesa_v2.php?subdominio=demo&token=TU_TOKEN&id_usuario=1&id_cliente=45"
```

### Ejemplo 2: Programar Promesa de Pago (`POST` JSON)

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_promesa_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "TU_TOKEN",
    "id_usuario": 1,
    "id_cliente": 45,
    "fecha_promesa": "2026-11-28",
    "enviar_whatsapp": 1
  }'
```

### Ejemplo 3: Eliminar Promesa de Pago (`DELETE`)

```bash
curl -X DELETE "http://localhost/Aurora/api/api_admin_promesa_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "TU_TOKEN",
    "id_usuario": 1,
    "id_cliente": 45
  }'
```

*(También se puede eliminar vía `POST` enviando `"accion": "eliminar"` en el cuerpo JSON o formulario).*

---

## 📋 Ejemplos de Respuestas

### ✅ Consulta de Promesa (`GET` - `HTTP 200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "data": {
    "id_cliente": 45,
    "nombre_completo": "Juan Pérez López",
    "telefono": "521234567890",
    "estado": 1,
    "estado_texto": "Activo",
    "proximo_pago": "2026-12-01",
    "promesa_pago_hasta": "2026-11-28",
    "promesa_pago_formateada": "28/11/2026",
    "tiene_promesa_vigente": true
  }
}
```

### ✅ Promesa Registrada con Reactivación en MikroTik (`POST` - `HTTP 200 OK`)

```json
{
  "success": true,
  "mensaje": "Promesa de pago registrada con éxito",
  "subdominio": "demo",
  "data": {
    "id_cliente": 45,
    "nombre_completo": "Juan Pérez López",
    "telefono": "521234567890",
    "promesa_pago_hasta": "2026-11-28",
    "promesa_pago_formateada": "28/11/2026",
    "estado_anterior": 3,
    "estado_actual": 1,
    "estado_texto": "Activo",
    "router_status": "online",
    "mikrotik_reactivado": true,
    "mikrotik_detalle": "Servicio reactivado en MikroTik",
    "whatsapp_enviado": true,
    "whatsapp_detalle": "Enviado exitosamente"
  }
}
```

Valores posibles de `router_status`:
- `not_required`: El cliente no estaba suspendido (`estado != 3`), no requirió acción en MikroTik.
- `online`: El cliente estaba suspendido y se reactivó correctamente (estado actualizado a `1`).
- `offline`: El router MikroTik no respondió; la promesa se guardó en BD pero el servicio no pudo reactivarse automáticamente.
- `error`: El router respondió con error al ejecutar la reactivación.

### ✅ Promesa Eliminada (`DELETE` / `POST accion=eliminar` - `HTTP 200 OK`)

```json
{
  "success": true,
  "mensaje": "Promesa de pago eliminada correctamente",
  "subdominio": "demo",
  "data": {
    "id_cliente": 45,
    "nombre_completo": "Juan Pérez López",
    "promesa_anterior": "2026-11-28",
    "promesa_pago_hasta": null
  }
}
```

### ❌ Errores Comunes

- **`HTTP 400 Bad Request` (Parámetro faltante o fecha inválida):**
```json
{
  "success": false,
  "error": "El formato de 'fecha_promesa' es inválido. Debe ser YYYY-MM-DD (ejemplo: 2026-11-28)"
}
```

- **`HTTP 401 Unauthorized` (Token inválido):**
```json
{
  "success": false,
  "error": "Token de seguridad inválido, ausente o no configurado en el sistema"
}
```

- **`HTTP 403 Forbidden` (Rol no administrador):**
```json
{
  "success": false,
  "error": "Acceso denegado: El usuario ID 5 tiene rol 'vendedor' y se requiere rol de administrador"
}
```

- **`HTTP 404 Not Found` (Cliente inexistente o inactivo):**
```json
{
  "success": false,
  "error": "El cliente no existe o se encuentra inactivo"
}
```

