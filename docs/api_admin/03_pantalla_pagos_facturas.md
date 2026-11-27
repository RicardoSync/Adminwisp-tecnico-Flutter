# 03 - Pantalla Pagos y Facturas

Este módulo cubre:
1. **Listado de todos los pagos:** ordenados del más reciente al más antiguo (`fecha_pago DESC, id DESC`), con filtro por día, limitado por defecto a 10 consultas por página.
2. **Información completa de cada pago por su ID** con desglose de importes, método de pago, referencia, cajero y enlace público firmado al recibo en PDF.
3. **Listado de facturas:** limitado a 10 consultas por página, con filtros por estado (`pendiente`, `pagada`, `vencida`, `anulada`), filtros de fecha y consulta por ID.

---

## 1. Listado de Pagos con Filtro por Día (Limit 10)

- **Ruta:** `GET /api/api_admin_pagos_v2.php`
- **Orden:** Del más reciente al más viejo (`fecha_pago DESC, id DESC`).

### Parámetros

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `dia` / `fecha` | `string` | No | Día específico (ej: `2026-11-13` o `'hoy'`). |
| `fecha_inicio` | `string` | No | Inicio de rango (YYYY-MM-DD). |
| `fecha_fin` | `string` | No | Fin de rango (YYYY-MM-DD). |
| `id_cliente` | `int` | No | Filtrar pagos de un cliente específico. |
| `id_cajero` | `int` | No | Filtrar cobros de un cajero/usuario. |
| `query` | `string` | No | Búsqueda por cliente, cajero o método. |
| `page` | `int` | No | Número de página (default 1). |
| `limit` | `int` | No | Registros por página (default 10). |

### Ejemplo cURL (Filtro por Día)

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_pagos_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&dia=2026-11-11"
```

### Respuesta Exitosa

```json
{
  "success": true,
  "subdominio": "demo",
  "filtros": {
    "dia": "2026-11-11",
    "fecha_inicio": null,
    "fecha_fin": null,
    "id_cliente": null,
    "id_cajero": null,
    "query": null
  },
  "resumen": {
    "total_recaudado": "1250.00",
    "total_registros": 2,
    "moneda": "$"
  },
  "paginacion": {
    "pagina_actual": 1,
    "limite": 10,
    "total_registros": 2,
    "total_paginas": 1
  },
  "data": [
    {
      "id_pago": 1416,
      "id_cliente": 170,
      "nombre_cliente": "Otoniel Galan Villagrana",
      "telefono_cliente": "4921311256",
      "monto_pagado": "900.00",
      "cargos_extra": "0.00",
      "metodo_pago": "Transferencia BBVA",
      "fecha_pago": "2026-11-11 16:10:52",
      "periodo_cubierto": "2026-12-01",
      "nombre_plan": "Plus",
      "id_cajero": 1,
      "cajero": "MiguelG",
      "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=1416&auth_token=1b21acf9ed92445"
    }
  ]
}
```

---

## 2. Información Detallada de un Pago por su ID

- **Ruta:** `GET /api/api_admin_pagos_v2.php?id={id_pago}`

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_pagos_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&id=1416"
```

### Respuesta Exitosa

```json
{
  "success": true,
  "subdominio": "demo",
  "data": {
    "id_pago": 1416,
    "id_cliente": 170,
    "nombre_cliente": "Otoniel Galan Villagrana",
    "telefono_cliente": "4921311256",
    "codigo_pais": "52",
    "direccion_cliente": "B Juarez",
    "coordenadas_cliente": "23.8622990,-103.3911130",
    "tipo_conexion": "estatica",
    "ip_cliente": "192.168.5.45",
    "monto_pagado": "900.00",
    "cargos_extra": "0.00",
    "metodo_pago": "Transferencia BBVA",
    "referencia": "TRF-9823145",
    "fecha_pago": "2026-11-11 16:10:52",
    "periodo_cubierto": "2026-12-01",
    "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=1416&auth_token=1b21acf9ed92445",
    "id_paquete": 6,
    "nombre_plan": "Plus",
    "precio_plan": "900.00",
    "velocidad_bajada": "10M",
    "velocidad_subida": "2M",
    "id_cajero": 1,
    "cajero": "MiguelG",
    "rol_cajero": "admin"
  }
}
```

---

## 3. Listado de Facturas (Limit 10) y Detalle por ID

- **Listado Paginado:** `GET /api/api_admin_facturas_v2.php`
- **Detalle de Factura:** `GET /api/api_admin_facturas_v2.php?id={id_factura}`

### Parámetros de Filtro

- `estado`: `'pendiente'`, `'pagada'`, `'vencida'`, `'anulada'`, `'todas'`.
- `dia` / `fecha`: Fecha de emisión específica (YYYY-MM-DD o `'hoy'`).
- `fecha_inicio`, `fecha_fin`: Rango de fechas.
- `id_cliente`: Facturas de un cliente específico.
- `page`: Número de página (default: 1).
- `limit`: Límite de consultas (default: 10).

### Ejemplo cURL (Listado de Facturas)

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_facturas_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&limit=10&estado=pendiente"
```

### Respuesta Exitosa

```json
{
  "success": true,
  "subdominio": "demo",
  "filtros": {
    "estado": "pendiente",
    "dia": null,
    "fecha_inicio": null,
    "fecha_fin": null,
    "id_cliente": null,
    "query": null
  },
  "resumen": {
    "total_facturado": "410350.95",
    "total_pagado": "396750.90",
    "total_pendiente": "13600.05",
    "total_registros": 42,
    "moneda": "$"
  },
  "paginacion": {
    "pagina_actual": 1,
    "limite": 10,
    "total_registros": 42,
    "total_paginas": 5
  },
  "data": [
    {
      "id_factura": 1112,
      "id_cliente": 225,
      "nombre_cliente": "Abraham Adame Guevara",
      "telefono_cliente": "6565764827",
      "nombre_plan": "Basico",
      "monto_total": "350.00",
      "monto_pagado": "0.00",
      "saldo_pendiente": "350.00",
      "fecha_emision": "2026-11-15",
      "fecha_vencimiento": "2026-11-20",
      "estado": "pendiente",
      "descripcion": "Mensualidad de Servicio Noviembre 2026"
    }
  ]
}
```

