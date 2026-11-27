# 05 - Pantalla MikroTik (Estado, Consumo 3h y Reinicio)

Este módulo gestiona la infraestructura de routers MikroTik:
1. **Listado de routers:** con estado en línea (`is_online`), métricas de CPU, RAM libre, uptime y versión (sin exponer password).
2. **Detalles del router e historial de consumo de las últimas 3 horas:** serie temporal de tráfico (Kbps, Mbps, bytes descargados/subidos) y resumen de picos y promedios para alimentar componentes de gráficas.
3. **Reinicio remoto de MikroTik:** ejecución segura del comando `/system reboot` vía API RouterOS.

---

## 1. Listado de Routers MikroTik

- **Ruta:** `GET /api/api_admin_mikrotik_v2.php`

### Ejemplo cURL

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_mikrotik_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1"
```

### Respuesta Exitosa

```json
{
  "success": true,
  "subdominio": "demo",
  "total_routers": 2,
  "routers_online": 1,
  "routers_offline": 1,
  "data": [
    {
      "id": 1,
      "nombre": "RB5009UG+S+",
      "ip_address": "10.66.77.33",
      "puerto_api": 8730,
      "activo": 1,
      "is_online": true,
      "estado_red": "En Línea",
      "cpu_load_percent": 17,
      "free_memory": "837.7 MB",
      "total_memory": "1 GB",
      "ram_usage_percent": 18.2,
      "uptime": "4h47m55s",
      "version": "7.21.5 (long-term)",
      "last_update": "2026-11-13 00:48:06",
      "clientes_asignados": 258,
      "clientes_activos": 217,
      "clientes_suspendidos": 37
    }
  ]
}
```

---

## 2. Detalles y Consumo de Tráfico (Últimas 3 Horas)

- **Ruta:** `GET /api/api_admin_mikrotik_v2.php?id={id_mikrotik}`

### Ejemplo cURL

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_mikrotik_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&id=1"
```

### Respuesta Exitosa

```json
{
  "success": true,
  "subdominio": "demo",
  "data": {
    "router": {
      "id": 1,
      "nombre": "RB5009UG+S+",
      "ip_address": "10.66.77.33",
      "puerto_api": 8730,
      "activo": 1,
      "is_online": true,
      "estado_red": "En Línea",
      "cpu_load_percent": 17,
      "free_memory": "837.7 MB",
      "total_memory": "1 GB",
      "ram_usage_percent": 18.2,
      "uptime": "4h47m55s",
      "version": "7.21.5 (long-term)",
      "last_update": "2026-11-13 00:48:06",
      "clientes": {
        "total": 258,
        "activos": 217,
        "suspendidos": 37,
        "adeudo": 4
      }
    },
    "consumo_3_horas": {
      "resumen": {
        "periodo": "Últimas 3 Horas",
        "puntos_registrados": 36,
        "pico_download": "84.50 Mbps",
        "pico_download_mbps": 84.50,
        "pico_upload": "18.20 Mbps",
        "pico_upload_mbps": 18.20,
        "promedio_download": "42.15 Mbps",
        "promedio_download_mbps": 42.15,
        "promedio_upload": "8.40 Mbps",
        "promedio_upload_mbps": 8.40,
        "total_descargado": "18.45 GB",
        "total_subido": "4.12 GB",
        "total_descargado_gb": 18.45,
        "total_subido_gb": 4.12
      },
      "serie": [
        {
          "fecha": "2026-11-13 09:30:00",
          "hora": "09:30",
          "down_mbps": 38.45,
          "up_mbps": 7.12,
          "down_kbps": 38450.00,
          "up_kbps": 7120.00,
          "bytes_down": 1441875000,
          "bytes_up": 267000000,
          "velocidad_down": "38.45 Mbps",
          "velocidad_up": "7.12 Mbps",
          "conexiones": 142
        }
      ]
    }
  }
}
```

---

## 3. Reinicio Remoto de MikroTik

Admite dos opciones de invocación:
- Opción A: `POST /api/api_admin_mikrotik_reinicio_v2.php?id={id_mikrotik}`
- Opción B: `POST /api/api_admin_mikrotik_v2.php` con `"accion": "reiniciar"`, `"id": {id_mikrotik}`

### Ejemplo cURL

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_mikrotik_reinicio_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 1,
    "id_mikrotik": 1
  }'
```

### Respuesta Exitosa (HTTP 200)

```json
{
  "success": true,
  "mensaje": "Orden de reinicio enviada correctamente al router MikroTik",
  "subdominio": "demo",
  "id_mikrotik": 1,
  "nombre": "RB5009UG+S+",
  "ip_address": "10.66.77.33"
}
```

