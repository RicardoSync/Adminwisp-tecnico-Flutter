# API: Eliminar Cliente v2 (Baja Lógica y Retiro de MikroTik)

- **Ruta:** `/api/api_admin_cliente_eliminar_v2.php`
- **Método HTTP:** `POST` (o `DELETE`)
- **Content-Type Aceptado:** `application/json` o `application/x-www-form-urlencoded`
- **Autenticación Requerida:** Sí (Rol Administrador)
- **Formato de Respuesta:** `application/json; charset=utf-8`

Este endpoint ejecuta la baja formal de un cliente en el sistema. Para garantizar la consistencia entre la base de datos y la red física, realiza:
1. **Comprobación de conectividad con el router MikroTik asignado.**
2. **Retiro físico de recursos en MikroTik:** Elimina la Simple Queue o el Secret PPPoE asociado al cliente.
3. **Mecanismo de protección contra routers fuera de línea:** Si el router está apagado o inaccesible, previene la baja accidental y emite un código `HTTP 409 Conflict`.
4. **Opción de baja forzada:** Mediante el parámetro `forzar=1`, el administrador puede proceder con la baja en la base de datos aunque el router físico no responda.
5. **Baja lógica segura:** El registro se marca como inactivo (`activo = 0`), preservando la integridad del historial de pagos y facturas.
6. **Auditoría completa:** Registra la baja en la tabla de logs del sistema (`cron_logs`).

---

## 🔒 Parámetros de Autenticación y Multitenancy

| Parámetro | Tipo | Requerido | Ubicación | Descripción |
| :--- | :--- | :---: | :--- | :--- |
| `subdominio` | `string` | **Sí** | Query / Body | Subdominio o identificador de empresa (ej: `demo`). |
| `token` | `string` | **Sí** | Query / Body | Token administrativo (`configuracion.token_app_movil`). |
| `id_usuario` | `int` | **Sí** | Query / Body | ID del usuario administrador logueado. |

---

## 📥 Parámetros de la Petición

| Parámetro | Tipo | Requerido | Default | Descripción |
| :--- | :--- | :---: | :---: | :--- |
| `id` / `id_cliente` | `int` | **Sí** | - | ID numérico del cliente que se desea dar de baja. |
| `forzar` | `int` | No | `0` | Si es `0` y el router MikroTik asignado está fuera de línea, la operación se cancela con error 409. Si se envía `1`, se concreta la baja en la base de datos independientemente del estado del router. |

---

## 🛡️ Flujo de Operación y Protección de Red

```
[Cliente a Eliminar]
         │
         ▼
¿Existe y está activo en BD?
  ├── No ───> Retorna HTTP 404 (No existe o ya dado de baja)
  └── Sí
         │
         ▼
¿Tiene Router MikroTik asignado?
  ├── No ───> Baja lógica directa en BD
  └── Sí
         │
         ▼
¿Router MikroTik responde a la API?
  ├── No ───> ¿forzar == 1?
  │             ├── No ───> Retorna HTTP 409 Conflict (router_offline: true)
  │             └── Sí ───> Baja en BD con nota "Baja forzada: MikroTik offline"
  └── Sí ───> Retira Simple Queue o Secret PPPoE en MikroTik
                 │
                 ▼
         Baja lógica en BD (activo = 0)
                 │
                 ▼
         Registro en cron_logs
                 │
                 ▼
         Retorna HTTP 200 OK
```

---

## 💻 Ejemplos cURL

### Ejemplo 1: Eliminación Estándar (Verificando MikroTik)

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

### Ejemplo 2: Eliminación Forzada (MikroTik apagado o fuera de servicio)

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_cliente_eliminar_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 1,
    "id": 327,
    "forzar": 1
  }'
```

---

## 📋 Ejemplos de Respuestas

### ✅ Eliminación Exitosa con MikroTik en Línea (`HTTP 200 OK`)

```json
{
  "success": true,
  "mensaje": "Cliente dado de baja exitosamente del sistema",
  "subdominio": "demo",
  "id_cliente": 327,
  "nombre_completo": "Juan Pérez López",
  "mikrotik_retirado": true,
  "mikrotik_detalle": "Retirado de MikroTik exitosamente"
}
```

### ⚠️ Conflicto por Router MikroTik Fuera de Línea (`HTTP 409 Conflict`)

Ocurre cuando el router no responde al socket API y no se envió `"forzar": 1`. Esto previene dejar colas huérfanas en el hardware:

```json
{
  "success": false,
  "router_offline": true,
  "error": "No se puede eliminar el cliente porque el router MikroTik 'MikroTik Principal - RB5009' está fuera de línea: Conexión rechazada o tiempo de espera agotado. Envíe 'forzar=1' si desea dar de baja al cliente únicamente en el sistema.",
  "sugerencia": "Asegúrese de que el router esté encendido o pase forzar=1 para continuar."
}
```

### ✅ Eliminación Exitosa Forzada (`HTTP 200 OK`)

Cuando se envía `"forzar": 1` ante un router inalcanzable:

```json
{
  "success": true,
  "mensaje": "Cliente dado de baja exitosamente del sistema",
  "subdominio": "demo",
  "id_cliente": 327,
  "nombre_completo": "Juan Pérez López",
  "mikrotik_retirado": false,
  "mikrotik_detalle": "MikroTik fuera de línea. Baja forzada en base de datos."
}
```

### ❌ Cliente No Encontrado o Ya Inactivo (`HTTP 404 Not Found`)

```json
{
  "success": false,
  "error": "El cliente no existe o ya fue dado de baja previamente"
}
```

### ❌ Parámetro Inválido (`HTTP 400 Bad Request`)

```json
{
  "success": false,
  "error": "El parámetro 'id' (o 'id_cliente') es obligatorio y debe ser numérico"
}
```

