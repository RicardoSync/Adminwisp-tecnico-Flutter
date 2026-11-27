# 01 - Pantalla Principal: Dashboard y Métricas de Recaudación

Proporciona las métricas financieras clave en tiempo real para el cajero autenticado:
- Total recaudado en el mes actual por el cajero
- Total recaudado en el día de hoy por el cajero
- Cantidad de transacciones/recibos del mes y del día
- Los últimos 10 movimientos registrados con enlaces directos al recibo PDF

---

## 📌 Endpoint

- **URL:** `/api/app_cajero_dashboard_v2.php` *(alias disponible: `/api/app_cajero_stats_v2.php`)*
- **Métodos permitidos:** `GET` o `POST`

---

## 📥 Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio del tenant (ej: `demo`). |
| `token` | `string` | **Sí** | Token dinámico de la app móvil (`token_app_movil`). |
| `id_usuario` | `int` | **Sí** | ID del usuario/cajero autenticado. |

---

## 📤 Respuestas

### ✅ Éxito (HTTP 200 OK)
```json
{
  "success": true,
  "data": {
    "cajero": {
      "id_usuario": 8,
      "nombre_usuario": "cajero_central",
      "rol": "vendedor"
    },
    "moneda": "$",
    "dia": {
      "total_recaudado": "1450.00",
      "numero_pagos": 4,
      "fecha": "2026-11-12"
    },
    "mes": {
      "total_recaudado": "28350.00",
      "numero_pagos": 72,
      "mes": 11,
      "anio": 2026
    },
    "ultimos_movimientos": [
      {
        "id": 182,
        "id_cliente": 45,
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
        "nombre_cliente": "Carlos Méndez García",
        "nombre_plan": "Plan Básico 20M",
        "monto_pagado": "300.00",
        "metodo_pago": "Efectivo",
        "fecha_pago": "2026-11-12 16:10:02",
        "periodo_cubierto": "2026-12-10",
        "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=181&auth_token=sec_abc123"
      }
    ]
  }
}
```

### ❌ Parámetros Faltantes (HTTP 400 Bad Request)
```json
{
  "success": false,
  "error": "El parámetro 'id_usuario' es requerido y debe ser numérico"
}
```

### ❌ Token Inválido (HTTP 401 Unauthorized)
```json
{
  "success": false,
  "error": "Token de seguridad inválido, ausente o no configurado en el sistema"
}
```

---

## 💻 Ejemplo de Petición cURL

```bash
curl -X GET "https://demo.miwispro.com/api/app_cajero_dashboard_v2.php?subdominio=demo&token=tok_app_9a8b7c6d5e4f3a2b1c&id_usuario=8"
```

