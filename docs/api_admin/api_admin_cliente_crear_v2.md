# API: Crear Cliente v2

- **Ruta:** `/api/api_admin_cliente_crear_v2.php`
- **Método HTTP:** `POST`
- **Content-Type Aceptado:** `application/json` o `application/x-www-form-urlencoded` / `multipart/form-data`
- **Autenticación Requerida:** Sí (Rol Administrador)
- **Formato de Respuesta:** `application/json; charset=utf-8`

Este endpoint permite registrar nuevos clientes en el sistema desde la App Móvil de Administrador. Realiza de forma integral:
1. **Validación estricta de conflictos de red en MikroTik** (IP, Dirección MAC o Usuario PPPoE duplicados).
2. **Asignación automática de número de cliente** consecutivo con relleno a 3 dígitos si no se envía manualmente.
3. **Validación de unicidad** del número de cliente si se introduce de forma manual.
4. **Aprovisionamiento automático en MikroTik:** Crea en tiempo real el PPP Secret o la Simple Queue según el tipo de conexión elegida.
5. **Envío de mensaje de bienvenida por WhatsApp** utilizando la plantilla institucional del sistema.
6. **Bitácora de auditoría** en la tabla de logs del sistema (`cron_logs`).

---

## 🔒 Parámetros de Autenticación y Multitenancy

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio del tenant/empresa (ej: `demo`). |
| `token` | `string` | **Sí** | Token dinámico de la app (`configuracion.token_app_movil`). |
| `id_usuario` | `int` | **Sí** | ID del usuario administrador logueado. |

---

## 📥 Parámetros del Formulario de Alta

### Datos Principales y de Contacto

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `nombre` / `nombre_completo` | `string` | **Sí** | Nombre completo del cliente o razón social. |
| `tel` / `telefono` | `string` | **Sí** | Teléfono de contacto (10 dígitos en México). |
| `codigo_pais` | `string` | No | Código internacional del país. Default: `'52'` (México). |
| `numero_cliente` | `string` | No | Si se omite, se calcula automáticamente desde `configuracion.siguiente_numero_cliente` (ej: `046`) y se incrementa el contador. Si se envía, se valida que no esté en uso. |
| `dni` / `dni_rfc` | `string` | No | RFC, CURP o Identificación oficial del suscriptor. |
| `dir` / `direccion` | `string` | No | Dirección del domicilio de instalación. |
| `coordenadas` | `string` | No | Latitud y longitud separadas por coma (ej: `23.8622990,-103.3911130`). |

### Configuración Técnica y de Red

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `tipo_conexion` | `string` | **Sí** | Tipo de enlace: `'pppoe'`, `'estatica'`, `'dhcp'`, o `'mac-address'`. Default: `'estatica'`. |
| `id_mikrotik` | `int` | **Sí** | ID del router MikroTik donde se aprovisionará el servicio. |
| `id_paquete` | `int` | **Sí** | ID del plan de internet a contratar. |
| `ip_cliente` | `string` | **Condicional** | Obligatorio si `tipo_conexion` es `'estatica'` o `'dhcp'`. Dirección IP asignada en la red local. |
| `mac` | `string` | **Condicional** | Obligatorio si `tipo_conexion` es `'mac-address'`. Formato `AA:BB:CC:DD:EE:FF`. |
| `pppoe_usuario` | `string` | **Condicional** | Obligatorio si `tipo_conexion` es `'pppoe'`. Nombre de usuario para el Secret de RouterOS. |
| `pppoe_password` | `string` | **Condicional** | Obligatorio si `tipo_conexion` es `'pppoe'`. Contraseña del Secret en RouterOS. |

### Infraestructura, Facturación y Disparadores

| Parámetro | Tipo | Requerido | Default | Descripción |
| :--- | :--- | :---: | :---: | :--- |
| `id_servicio_extra` | `int` | No | `null` | ID de servicio adicional (ej: IP pública, renta de equipo). |
| `id_comunidad` | `int` | No | `null` | ID de la localidad o sector donde reside el cliente. |
| `id_ap` | `int` | No | `null` | ID de la antena o Punto de Acceso inalámbrico emisor. |
| `id_caja_nap` | `int` | No | `null` | ID de la caja NAP de fibra óptica. |
| `puerto_nap` | `int` | No | `null` | Número de puerto asignado en la caja NAP. |
| `dia_corte` | `int` | No | `25` | Día del mes para el corte de servicio (`1`, `5`, `10`, `15`, `20`, `25`). |
| `prox_pago` | `string` | No | Hoy | Fecha límite del primer cobro (`YYYY-MM-DD`). |
| `promesa_pago` | `string` | No | `null` | Fecha de promesa de pago si aplica (`YYYY-MM-DD`). |
| `enviar_bienvenida` | `int` | No | `1` | `1`: Envía automáticamente mensaje WhatsApp de bienvenida. `0`: Omite el envío. |
| `sincronizar_mikrotik` | `int` | No | `1` | `1`: Crea de inmediato la regla/secret en el router. `0`: Solo guarda en la base de datos. |

---

## 🛡️ Validaciones de Conflicto de Red (HTTP 409)

Antes de registrar al cliente, el sistema valida que no exista colisión de recursos de red en el mismo router MikroTik:
- **IP Duplicada:** Si `ip_cliente` ya pertenece a otro cliente activo en ese router.
- **Usuario PPPoE:** Si `pppoe_usuario` ya existe en ese router.
- **Dirección MAC:** Si `mac` ya está registrada para ese router.
- **Número de Cliente:** Si el `numero_cliente` ingresado manualmente ya pertenece a otro cliente en la empresa.

---

## 💻 Ejemplos cURL

### Ejemplo 1: Crear Cliente PPPoE con Envío WhatsApp y Sincronización MikroTik

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_cliente_crear_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 1,
    "nombre": "Carlos Mendoza Ruiz",
    "tel": "4921112233",
    "codigo_pais": "52",
    "dir": "Av. Universidad 405",
    "coordenadas": "23.861100,-103.392200",
    "tipo_conexion": "pppoe",
    "pppoe_usuario": "cmendoza",
    "pppoe_password": "ClaveSegura2026*",
    "id_mikrotik": 1,
    "id_paquete": 2,
    "id_comunidad": 1,
    "id_caja_nap": 1,
    "puerto_nap": 4,
    "dia_corte": 15,
    "enviar_bienvenida": 1,
    "sincronizar_mikrotik": 1
  }'
```

### Ejemplo 2: Crear Cliente con IP Estática

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_cliente_crear_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 1,
    "nombre": "Mariana Gómez Flores",
    "tel": "4929988776",
    "tipo_conexion": "estatica",
    "ip_cliente": "10.10.55.180",
    "id_mikrotik": 1,
    "id_paquete": 1,
    "id_ap": 1,
    "dia_corte": 25,
    "sincronizar_mikrotik": 1
  }'
```

---

## 📋 Ejemplo de Respuestas

### ✅ Éxito (`HTTP 201 Created`)

```json
{
  "success": true,
  "mensaje": "Cliente registrado exitosamente",
  "data": {
    "id_cliente": 328,
    "numero_cliente": "046",
    "nombre_completo": "Carlos Mendoza Ruiz",
    "telefono": "4921112233",
    "tipo_conexion": "pppoe",
    "ip_cliente": "",
    "pppoe_usuario": "cmendoza",
    "mikrotik_sincronizado": true,
    "mikrotik_mensaje": "Secret PPPoE creado correctamente",
    "whatsapp_bienvenida": true
  }
}
```

### ❌ Error de Validación (`HTTP 400 Bad Request`)

```json
{
  "success": false,
  "error": "El usuario y contraseña PPPoE son requeridos"
}
```

### ❌ Conflicto de Red (`HTTP 409 Conflict`)

```json
{
  "success": false,
  "error": "El usuario PPPoE 'cmendoza' ya se encuentra asignado al cliente 'Carlos Mendoza Anterior' en este MikroTik."
}
```
o por colisión de IP:
```json
{
  "success": false,
  "error": "La IP '10.10.55.180' ya se encuentra asignado al cliente 'Roberto Sánchez' en este MikroTik."
}
```
o por número de cliente manual repetido:
```json
{
  "success": false,
  "error": "El número de cliente '046' ya está asignado a 'Carlos Mendoza Ruiz'"
}
```

