# API: Catálogos para Alta y Edición de Clientes v2

- **Ruta:** `/api/api_admin_cliente_catalogos_v2.php`
- **Método HTTP:** `GET` (o `POST`)
- **Autenticación Requerida:** Sí (Rol Administrador)
- **Formato de Respuesta:** `application/json; charset=utf-8`

Este endpoint centraliza todos los catálogos requeridos por la App Móvil para desplegar los selectores y formularios de **Creación** y **Edición** de clientes, evitando múltiples llamadas dispersas al servidor. Adicionalmente, verifica en tiempo real el estado de red de los routers MikroTik y calcula la disponibilidad de puertos libres en cajas NAP.

---

## 🔒 Parámetros de Autenticación y Multitenancy

| Parámetro | Tipo | Requerido | Ubicación | Descripción |
| :--- | :--- | :---: | :--- | :--- |
| `subdominio` | `string` | **Sí** | Query / Body | Subdominio o slug de la empresa/WISP (ej: `demo`). |
| `token` | `string` | **Sí** | Query / Body | Token de sesión administrativa (`configuracion.token_app_movil`). |
| `id_usuario` | `int` | **Sí** | Query / Body | ID del usuario administrador que realiza la consulta. |

---

## 📥 Parámetros Opcionales de Consulta

| Parámetro | Tipo | Requerido | Ubicación | Descripción |
| :--- | :--- | :---: | :--- | :--- |
| `id_caja_nap` | `int` | No | Query / Body | Si se envía un ID válido (> 0), el endpoint calcula y retorna el arreglo `puertos_disponibles` con los números de puertos no ocupados para esa caja en específico. |
| `exclude_cliente_id` | `int` | No | Query / Body | Usado principalmente en la **pantalla de edición**. Excluye al cliente actual del conteo de puertos ocupados, permitiendo que conserve su puerto asignado sin que aparezca como bloqueado. |

---

## 📤 Estructura de Datos Retornada (`data`)

1. **`mikrotiks`**: Arreglo de routers MikroTik configurados en el WISP.
   - `id` (`int`): ID del router.
   - `nombre` (`string`): Nombre identificador.
   - `ip_address` (`string`): Dirección IP o hostname del router.
   - `puerto_api` (`int`): Puerto API RouterOS (generalmente `8728` o personalizado).
   - `activo` (`int`): `1` si está activo en el sistema.
   - `is_online` (`bool`): `true` si el socket API respondió en menos de 2 segundos.
   - `estado_red` (`string`): `'En Línea'` o `'Desconectado'`.
   > *Nota de seguridad:* Las contraseñas de API (`password_api`) nunca son expuestas en la respuesta.

2. **`tipos_conexion`**: Métodos de autenticación y enlace admitidos:
   - `pppoe`: Autenticación con usuario secret y contraseña en MikroTik.
   - `dhcp`: Arrendamiento dinámico o reservado por servidor DHCP MikroTik.
   - `estatica`: Control de ancho de banda mediante Simple Queue e IP fija.
   - `mac-address`: Enlace directo por dirección física MAC (Hotspot/ARP/Queue).

3. **`paquetes`**: Planes de internet configurados:
   - `id`, `nombre_plan`, `velocidad_subida`, `velocidad_bajada`, `precio`, `burst_limit`, `burst_threshold`, `burst_time`, `limit_at`.

4. **`servicios_extra`**: Servicios complementarios:
   - `id`, `nombre`, `precio`, `descripcion`.

5. **`comunidades`**: Sectores o poblados activos:
   - `id`, `nombre`.

6. **`antenas`**: Antenas y Puntos de Acceso (APs):
   - `id`, `id_mikrotik`, `nombre`, `modelo`, `ip_address`, `tipo`, `nombre_router`.

7. **`cajas_nap`**: Cajas de distribución de fibra óptica con resumen de puertos:
   - `id`, `nombre`, `coordenadas`, `color_fibra`, `total_puertos`, `puertos_ocupados`, `puertos_libres`, `id_comunidad`, `nombre_comunidad`, `estado`.

8. **`puertos_disponibles`**: `null` por defecto, o arreglo de puertos `[{"puerto": 1, "disponible": true}, ...]` cuando se envía `id_caja_nap`.

9. **`dias_corte`**: Días de corte comunes predeterminados: `[1, 5, 10, 15, 20, 25]`.

---

## 💻 Ejemplos de Petición cURL

### 1. Obtener todos los catálogos generales

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_cliente_catalogos_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1"
```

### 2. Consultar puertos libres de una Caja NAP (ID 1) excluyendo el cliente en edición (ID 45)

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_cliente_catalogos_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&id_caja_nap=1&exclude_cliente_id=45"
```

---

## 📋 Ejemplo de Respuesta Exitosa (`HTTP 200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "data": {
    "mikrotiks": [
      {
        "id": 1,
        "nombre": "MikroTik Principal - RB5009",
        "ip_address": "10.66.77.33",
        "puerto_api": 8730,
        "activo": 1,
        "is_online": true,
        "estado_red": "En Línea"
      },
      {
        "id": 2,
        "nombre": "MikroTik Torre Norte",
        "ip_address": "192.168.88.1",
        "puerto_api": 8728,
        "activo": 1,
        "is_online": false,
        "estado_red": "Desconectado"
      }
    ],
    "tipos_conexion": [
      {
        "id": "pppoe",
        "nombre": "PPPoE (Usuario y Contraseña)",
        "descripcion": "Autenticación con usuario secret y contraseña en MikroTik",
        "requiere_ip": false,
        "requiere_pppoe": true,
        "requiere_mac": false
      },
      {
        "id": "dhcp",
        "nombre": "DHCP (Lease Dinámico / Reservado)",
        "descripcion": "Asignación de dirección IP por servidor DHCP en MikroTik",
        "requiere_ip": true,
        "requiere_pppoe": false,
        "requiere_mac": false
      },
      {
        "id": "estatica",
        "nombre": "IP Estática (Simple Queue)",
        "descripcion": "Control de ancho de banda mediante cola estática simple e IP fija",
        "requiere_ip": true,
        "requiere_pppoe": false,
        "requiere_mac": false
      },
      {
        "id": "mac-address",
        "nombre": "MAC Address (Queue + ARP/Hotspot)",
        "descripcion": "Enlace directo por dirección física MAC del dispositivo receptor",
        "requiere_ip": true,
        "requiere_pppoe": false,
        "requiere_mac": true
      }
    ],
    "comunidades": [
      {
        "id": 1,
        "nombre": "Centro Histórico"
      },
      {
        "id": 2,
        "nombre": "Colonia Las Huertas"
      }
    ],
    "antenas": [
      {
        "id": 1,
        "id_mikrotik": 1,
        "nombre": "Sectorial Norte Ubiquiti LiteBeam",
        "modelo": "LBE-5AC-Gen2",
        "ip_address": "10.10.1.20",
        "tipo": "AP",
        "nombre_router": "MikroTik Principal - RB5009"
      }
    ],
    "paquetes": [
      {
        "id": 1,
        "nombre_plan": "Básico 20M",
        "velocidad_subida": "5M",
        "velocidad_bajada": "20M",
        "precio": "350.00",
        "burst_limit": "0/0",
        "burst_threshold": "0/0",
        "burst_time": "0/0",
        "limit_at": "0/0"
      },
      {
        "id": 2,
        "nombre_plan": "Familiar 50M",
        "velocidad_subida": "10M",
        "velocidad_bajada": "50M",
        "precio": "500.00",
        "burst_limit": "15M/60M",
        "burst_threshold": "8M/40M",
        "burst_time": "16/16",
        "limit_at": "5M/20M"
      }
    ],
    "servicios_extra": [
      {
        "id": 1,
        "nombre": "IP Pública Fija",
        "precio": "150.00",
        "descripcion": "Dirección IP pública dedicada"
      }
    ],
    "cajas_nap": [
      {
        "id": 1,
        "nombre": "NAP-01-Centro",
        "coordenadas": "23.8622990,-103.3911130",
        "color_fibra": "Azul",
        "total_puertos": 16,
        "puertos_ocupados": 5,
        "puertos_libres": 11,
        "id_comunidad": 1,
        "nombre_comunidad": "Centro Histórico",
        "estado": "activo"
      }
    ],
    "puertos_disponibles": [
      { "puerto": 1, "disponible": true },
      { "puerto": 2, "disponible": true },
      { "puerto": 3, "disponible": true },
      { "puerto": 4, "disponible": true },
      { "puerto": 6, "disponible": true }
    ],
    "dias_corte": [1, 5, 10, 15, 20, 25]
  }
}
```

---

## ⚠️ Códigos de Error

| Código HTTP | Causa | Formato del JSON |
| :---: | :--- | :--- |
| `401 Unauthorized` | Token de acceso faltante o no coincide con `token_app_movil`. | `{"success": false, "error": "Token de autenticación inválido o expirado"}` |
| `403 Forbidden` | El `id_usuario` no existe, está inactivo o su rol no es administrador. | `{"success": false, "error": "Acceso restringido: requiere privilegios de administrador"}` |
| `500 Server Error` | Excepción no controlada o error de consulta SQL. | `{"success": false, "error": "Error interno al obtener catálogos de clientes: ..."}` |

