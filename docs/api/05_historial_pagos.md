# 05 - Pantalla Historial de Pagos: Cronología y Filtros Avanzados

Permite al cajero consultar el historial de pagos registrados en orden cronológico inverso (del más reciente al más antiguo). Cuenta con filtros dinámicos por **cliente**, **día exacto** o **rango de fechas**, además de paginación y enlaces para descargar o reimprimir el recibo PDF de cada transacción.

---

## 📌 Endpoint

- **URL:** `/api/app_cajero_historial_v2.php`
- **Métodos permitidos:** `GET` o `POST`

---

## 📥 Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio del tenant (ej: `demo`). |
| `token` | `string` | **Sí** | Token dinámico de la app móvil. |
| `id_usuario` | `int` | **Sí** | ID del cajero autenticado. |
| `id_cliente` | `int` | Opcional | Filtrar los pagos correspondientes a un cliente específico. |
| `fecha` | `string` | Opcional | Filtrar pagos de un día exacto (formato `YYYY-MM-DD`, ej: `2026-11-12`). |
| `fecha_inicio` | `string` | Opcional | Fecha inicial de un rango (formato `YYYY-MM-DD`, ej: `2026-11-01`). |
| `fecha_fin` | `string` | Opcional | Fecha final de un rango (formato `YYYY-MM-DD`, ej: `2026-11-30`). |
| `limit` | `int` | Opcional | Límite de registros por página (por defecto `50`, máx `200`). |
| `offset` | `int` | Opcional | Desplazamiento de registros para paginación (por defecto `0`). |

---

## 📤 Respuestas

### ✅ Éxito (HTTP 200 OK)
```json
{
  "success": true,
  "paginacion": {
    "total_registros": 4,
    "total_recaudado": "1450.00",
    "limit": 50,
    "offset": 0,
    "retornados": 4
  },
  "data": [
    {
      "id": 185,
      "id_cliente": 45,
      "numero_cliente": "CLI-0045",
      "nombre_cliente": "María Elena Fuentes",
      "nombre_plan": "Plan Residencial 30M",
      "monto_pagado": "300.00",
      "metodo_pago": "Efectivo",
      "fecha_pago": "2026-11-12 18:02:15",
      "periodo_cubierto": "2026-12-15",
      "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=185&auth_token=sec_abc123"
    },
    {
      "id": 182,
      "id_cliente": 45,
      "numero_cliente": "CLI-0045",
      "nombre_cliente": "María Elena Fuentes",
      "nombre_plan": "Plan Residencial 30M",
      "monto_pagado": "350.00",
      "metodo_pago": "Efectivo",
      "fecha_pago": "2026-11-12 17:45:10",
      "periodo_cubierto": "2026-12-12",
      "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=182&auth_token=sec_abc123"
    },
    {
      "id": 181,
      "id_cliente": 29,
      "numero_cliente": "CLI-0029",
      "nombre_cliente": "Carlos Méndez García",
      "nombre_plan": "Plan Básico 20M",
      "monto_pagado": "300.00",
      "metodo_pago": "Efectivo",
      "fecha_pago": "2026-11-12 16:10:02",
      "periodo_cubierto": "2026-12-10",
      "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=181&auth_token=sec_abc123"
    },
    {
      "id": 180,
      "id_cliente": 12,
      "numero_cliente": "CLI-0012",
      "nombre_cliente": "Roberto Santos",
      "nombre_plan": "Plan Estándar 50M",
      "monto_pagado": "500.00",
      "metodo_pago": "Transferencia SPEI",
      "fecha_pago": "2026-11-12 09:30:45",
      "periodo_cubierto": "2026-12-05",
      "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=180&auth_token=sec_abc123"
    }
  ]
}
```

---

## 💻 Ejemplos de Petición cURL

### 1. Historial Completo del Cajero (Más recientes primero)
```bash
curl -X GET "https://demo.miwispro.com/api/app_cajero_historial_v2.php?subdominio=demo&token=tok_app_9a8b7c6d5e4f3a2b1c&id_usuario=8"
```

### 2. Filtrar por Cliente Específico
```bash
curl -X GET "https://demo.miwispro.com/api/app_cajero_historial_v2.php?subdominio=demo&token=tok_app_9a8b7c6d5e4f3a2b1c&id_usuario=8&id_cliente=45"
```

### 3. Filtrar por Fecha Exacta
```bash
curl -X GET "https://demo.miwispro.com/api/app_cajero_historial_v2.php?subdominio=demo&token=tok_app_9a8b7c6d5e4f3a2b1c&id_usuario=8&fecha=2026-11-12"
```

### 4. Filtrar por Rango de Fechas
```bash
curl -X GET "https://demo.miwispro.com/api/app_cajero_historial_v2.php?subdominio=demo&token=tok_app_9a8b7c6d5e4f3a2b1c&id_usuario=8&fecha_inicio=2026-11-01&fecha_fin=2026-11-15"
```

