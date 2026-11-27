# 05 — Catálogos Filtrados para Instalación

- **Ruta:** `/api/api_tecnico_catalogos_instalacion_v2.php`
- **Método:** `GET` o `POST`

Retorna los paquetes activos **filtrados estrictamente por la comunidad del contrato** (`comunidad_paquete`), separados en `paquetes_pppoe` y `paquetes_simple_queue`, junto con los nodos MikroTik activos, antenas AP y cajas NAP de esa comunidad.

También permite pedir la siguiente IP libre sugerida (`action=siguiente_ip`).

## Parámetros

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio`, `token`, `id_tecnico` | — | **Sí** | Credenciales del técnico. |
| `id_contrato` | `int` | Recomendado | Usa automáticamente la comunidad del contrato para filtrar paquetes, APs y NAPs. |
| `id_comunidad` | `int` | Opcional | Alternativa si no se envía `id_contrato`. |
| `verificar_estado` | `0` / `1` | No | `1` verifica conectividad TCP al puerto API de cada MikroTik (`is_online`). Default `0` (más rápido). |
| `id_caja_nap` | `int` | No | Si se envía, devuelve `puertos_disponibles` de esa caja NAP. |
| `action` | `string` | No | Si es `siguiente_ip`, requiere `id_mikrotik` o `id_paquete` y devuelve la siguiente IP disponible en el pool. |

## Ejemplo cURL 1: Obtener Catálogos Filtrados del Contrato

```bash
curl -G "https://demo.miwispro.com/api/api_tecnico_catalogos_instalacion_v2.php" \
  --data-urlencode "subdominio=demo" \
  --data-urlencode "token=Y2QFLyfmtsgaGSe8" \
  --data-urlencode "id_tecnico=5" \
  --data-urlencode "id_contrato=19"
```

## Respuesta (`200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "data": {
    "contrato": {
      "id": 19,
      "folio": "CNT-20261127-0019",
      "id_comunidad": 3,
      "nombre_comunidad": "Centro",
      "id_paquete": 7,
      "dia_corte": 15
    },
    "filtrado_por_comunidad": true,
    "id_comunidad": 3,
    "tipos_conexion": [
      { "id": "pppoe", "nombre": "PPPoE (Usuario y Contraseña)", "requiere_ip": false, "requiere_pppoe": true },
      { "id": "estatica", "nombre": "Simple Queue (IP Estática)", "requiere_ip": true, "requiere_pppoe": false }
    ],
    "paquetes_pppoe": [
      {
        "id": 7,
        "nombre_plan": "Plan 50MB PPPoE",
        "velocidad_subida": "20M",
        "velocidad_bajada": "50M",
        "precio": "450.00",
        "is_pppoe": 1,
        "tipo_conexion": "pppoe",
        "id_router": 2,
        "nombre_router": "Nodo Centro"
      }
    ],
    "paquetes_simple_queue": [
      {
        "id": 4,
        "nombre_plan": "Plan 20MB Residencial",
        "velocidad_subida": "10M",
        "velocidad_bajada": "20M",
        "precio": "300.00",
        "is_pppoe": 0,
        "tipo_conexion": "estatica",
        "id_router": null,
        "nombre_router": null
      }
    ],
    "mikrotiks": [
      { "id": 2, "nombre": "Nodo Centro", "ip_address": "10.0.0.1", "puerto_api": 8728, "activo": 1, "is_online": null }
    ],
    "mikrotiks_pppoe": [
      { "id": 2, "nombre": "Nodo Centro", "ip_address": "10.0.0.1", "puerto_api": 8728, "activo": 1, "is_online": null }
    ],
    "antenas": [],
    "cajas_nap": [],
    "puertos_disponibles": null
  }
}
```

## Ejemplo cURL 2: Consultar Siguiente IP Libre Sugerida

```bash
curl -G "https://demo.miwispro.com/api/api_tecnico_catalogos_instalacion_v2.php" \
  --data-urlencode "subdominio=demo" \
  --data-urlencode "token=Y2QFLyfmtsgaGSe8" \
  --data-urlencode "id_tecnico=5" \
  --data-urlencode "action=siguiente_ip" \
  --data-urlencode "id_mikrotik=2" \
  --data-urlencode "id_paquete=4"
```

