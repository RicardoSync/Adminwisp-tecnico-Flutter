# API: Editar Cliente v2

- **Ruta:** `/api/api_admin_cliente_editar_v2.php`
- **Métodos HTTP:** 
  - `GET` (o `POST` con `action=obtener`): Obtener datos precargados para el formulario de edición.
  - `POST` (o `PUT`): Guardar las modificaciones del cliente y sincronizar con MikroTik.
- **Autenticación Requerida:** Sí (Rol Administrador)
- **Formato de Respuesta:** `application/json; charset=utf-8`

Este endpoint soporta el ciclo de vida completo de edición de clientes desde la aplicación móvil: primero provee la información actual del suscriptor limpia y sin contraseñas sensibles expuestas, y posteriormente procesa y valida los cambios guardándolos en base de datos y aplicando las actualizaciones pertinentes en el router MikroTik correspondiente.

---

## 🔒 Parámetros de Autenticación y Multitenancy

| Parámetro | Tipo | Requerido | Ubicación | Descripción |
| :--- | :--- | :---: | :--- | :--- |
| `subdominio` | `string` | **Sí** | Query / Body | Subdominio o identificador de empresa (ej: `demo`). |
| `token` | `string` | **Sí** | Query / Body | Token administrativo (`configuracion.token_app_movil`). |
| `id_usuario` | `int` | **Sí** | Query / Body | ID del usuario administrador logueado. |
| `id` / `id_cliente` | `int` | **Sí** | Query / Body | ID numérico del cliente a editar (> 0). |

---

## 📋 Modalidad 1: GET — Pre-llenar Formulario de Edición

Cuando se invoca mediante petición `GET` (o enviando `action=obtener` sin campos de guardado), el endpoint extrae todos los atributos comerciales y de red del cliente.

### Ejemplo cURL (GET)

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_cliente_editar_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&id=327"
```

### Respuesta Exitosa (`HTTP 200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "mensaje": "Datos del cliente para formulario de edición",
  "data": {
    "id": 327,
    "numero_cliente": "045",
    "nombre_completo": "Juan Pérez López",
    "dni_rfc": "PELJ890101",
    "codigo_pais": "52",
    "telefono": "4921234567",
    "direccion": "Calle Hidalgo 123",
    "coordenadas": "23.8622990,-103.3911130",
    "tipo_conexion": "pppoe",
    "ip_cliente": "",
    "mac": "",
    "pppoe_usuario": "juanperez",
    "pppoe_password": "SecretPassword123*",
    "id_mikrotik": 1,
    "nombre_router": "MikroTik Principal - RB5009",
    "id_paquete": 2,
    "nombre_plan": "Familiar 50M",
    "precio_plan": "500.00",
    "id_servicio_extra": null,
    "id_comunidad": 1,
    "id_ap": null,
    "id_caja_nap": 1,
    "puerto_nap": 3,
    "dia_corte": 15,
    "proximo_pago": "2026-12-15",
    "promesa_pago_hasta": "",
    "estado": 1,
    "saldo_actual": "0.00"
  }
}
```

---

## 💾 Modalidad 2: POST / PUT — Guardar Modificaciones

Recibe los campos actualizados. Si algún parámetro opcional no se envía en la petición, el sistema conserva el valor que el cliente ya tenía previamente en base de datos.

### Parámetros Aceptados en el Body

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `id` / `id_cliente` | `int` | **Sí** | ID del cliente a modificar. |
| `nombre` / `nombre_completo` | `string` | No | Nombre del cliente (si se envía vacío genera error 400). |
| `tel` / `telefono` | `string` | No | Teléfono de contacto. |
| `tipo_conexion` | `string` | No | `'pppoe'`, `'estatica'`, `'dhcp'` o `'mac-address'`. |
| `id_mikrotik` | `int` | No | ID del router MikroTik. |
| `id_paquete` | `int` | No | ID del plan de internet. |
| `ip_cliente` | `string` | Condicional | Requerida si `tipo_conexion` es `'estatica'`. |
| `mac` | `string` | Condicional | Requerida si `tipo_conexion` es `'mac-address'`. |
| `pppoe_usuario` | `string` | Condicional | Requerido si `tipo_conexion` es `'pppoe'`. |
| `pppoe_password` | `string` | Condicional | Requerido si `tipo_conexion` es `'pppoe'`. |
| `numero_cliente` | `string` | No | Clave o código de suscriptor. |
| `dni` / `dni_rfc` | `string` | No | Identificación oficial o RFC. |
| `codigo_pais` | `string` | No | Prefijo internacional telefónico (default `'52'`). |
| `dir` / `direccion` | `string` | No | Domicilio del cliente. |
| `coordenadas` | `string` | No | Latitud y longitud GPS. |
| `dia_corte` | `int` | No | Día de corte mensual (`1`, `5`, `10`, `15`, `20`, `25`). |
| `prox_pago` | `string` | No | Fecha del próximo pago (`YYYY-MM-DD`). |
| `promesa_pago` | `string` | No | Fecha de prórroga / promesa (`YYYY-MM-DD`). |
| `estado` | `int` | No | Estado del servicio: `1` Activo, `2` Adeudo, `3` Suspendido, `0` Baja. |
| `id_servicio_extra` | `int` | No | Servicio adicional asignado. |
| `id_comunidad` | `int` | No | Comunidad o localidad. |
| `id_ap` | `int` | No | Antena / AP emisor. |
| `id_caja_nap` | `int` | No | Caja NAP asignada. |
| `puerto_nap` | `int` | No | Puerto dentro de la caja NAP. |
| `sincronizar_mikrotik` | `int` | No | `1` (default): Sincroniza en caliente los cambios en MikroTik. `0`: Solo base de datos. |

---

## 🛡️ Detección de Conflictos en Edición

El endpoint verifica si la nueva IP, MAC o usuario PPPoE colisiona con **otro** cliente en el mismo router MikroTik, excluyendo inteligentemente al propio cliente que se está editando (`exclude_id = $idCliente`). Si otro cliente ya posee ese recurso, se responde con `HTTP 409 Conflict`.

---

## 🔄 Sincronización Automática con MikroTik

Si `sincronizar_mikrotik=1`:
- **PPPoE:** Si el usuario PPPoE cambió de nombre, actualiza el secret previo o lo recrea con el nuevo nombre, perfil y contraseña.
- **Simple Queue:** Modifica los límites de velocidad de subida/bajada y ráfagas (burst) de la cola según el nuevo paquete asignado.
- **Router Offline:** Si el router no está accesible, la base de datos se actualiza exitosamente y el objeto de respuesta indicará `"mikrotik_sincronizado": false` con el mensaje descriptivo del fallo.

---

## 💻 Ejemplo cURL (POST)

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_cliente_editar_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 1,
    "id": 327,
    "nombre": "Juan Pérez López Actualizado",
    "tel": "4929876543",
    "tipo_conexion": "pppoe",
    "pppoe_usuario": "juanperez_nuevo",
    "pppoe_password": "NuevaPassword2026*",
    "id_mikrotik": 1,
    "id_paquete": 3,
    "dia_corte": 20,
    "sincronizar_mikrotik": 1
  }'
```

---

## 📋 Ejemplos de Respuestas

### ✅ Guardado Exitoso (`HTTP 200 OK`)

```json
{
  "success": true,
  "mensaje": "Cliente actualizado correctamente",
  "subdominio": "demo",
  "data": {
    "id_cliente": 327,
    "numero_cliente": "045",
    "nombre_completo": "Juan Pérez López Actualizado",
    "tipo_conexion": "pppoe",
    "ip_cliente": "",
    "pppoe_usuario": "juanperez_nuevo",
    "estado": 1,
    "mikrotik_sincronizado": true,
    "mikrotik_mensaje": "Secret PPPoE actualizado correctamente"
  }
}
```

### ❌ Cliente Inexistente (`HTTP 404 Not Found`)

```json
{
  "success": false,
  "error": "El cliente no existe o se encuentra inactivo"
}
```

### ❌ Conflicto de Red con Otro Suscriptor (`HTTP 409 Conflict`)

```json
{
  "success": false,
  "error": "La IP '10.10.55.221' ya se encuentra asignado al cliente 'Abraham Adame Guevara' (ID: 225) en este MikroTik."
}
```

