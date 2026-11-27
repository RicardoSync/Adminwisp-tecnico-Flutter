# 01 - Pantalla Principal (Dashboard y Métricas)

Esta API alimenta la pantalla principal del administrador en la aplicación móvil con los 4 pilares solicitados:
1. **Total recaudado en el mes** (ingresos netos exactamente como en el dashboard web: pagos + ventas directas - gastos).
2. **Número de clientes:** activos, suspendidos, adeudo y cancelados/bajas.
3. **Últimos 5 pagos** con enlace público a recibo PDF.
4. **Estado de conexión de WhatsApp** en tiempo real (Evolution API / WAHA).

---

## 📌 Especificación del Endpoint

- **Ruta:** `GET /api/api_admin_dashboard_v2.php`
- **Métodos permitidos:** `GET`, `POST`
- **Autenticación requerida:** Sí (`subdominio`, `token`, `id_usuario`)

---

## 📥 Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio de la empresa / tenant. |
| `token` | `string` | **Sí** | Token de seguridad obtenido en el login. |
| `id_usuario` | `int` | **Sí** | ID del administrador autenticado. |

---

## 💻 Ejemplo de Petición (cURL)

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_dashboard_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1"
```

---

## 📤 Respuesta Exitosa (HTTP 200)

```json
{
  "success": true,
  "subdominio": "demo",
  "data": {
    "empresa": {
      "nombre": "DM Internet SA de CV",
      "moneda": "$",
      "direccion": "Colon 96",
      "telefono": "4921424524",
      "logo": "assets/img/logo.jpeg"
    },
    "total_recaudado_mes": {
      "total_neto": "49150.85",
      "pagos_mes": "49150.85",
      "cant_pagos": 118,
      "ventas_mes": "0.00",
      "cant_ventas": 0,
      "gastos_mes": "0.00",
      "cant_gastos": 0,
      "pagos_hoy": "1250.00"
    },
    "clientes_resumen": {
      "activos": 253,
      "suspendidos": 47,
      "adeudo": 4,
      "bajas": 22,
      "total_activos_sistema": 304,
      "total_historico": 326
    },
    "ultimos_5_pagos": [
      {
        "id_pago": 1416,
        "id_cliente": 170,
        "nombre_cliente": "Otoniel Galan Villagrana",
        "telefono_cliente": "4921311256",
        "monto_pagado": "900.00",
        "metodo_pago": "Transferencia BBVA",
        "fecha_pago": "2026-11-11 16:10:52",
        "periodo_cubierto": "2026-12-01",
        "nombre_plan": "Plus",
        "cajero": "MiguelG",
        "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=1416&auth_token=1b21acf9ed92445"
      }
    ],
    "estado_whatsapp": {
      "activo": true,
      "estado": "open",
      "estado_texto": "Conectado",
      "instancia": "instancia_A5_dminternet",
      "detalles": "Instancia en línea y vinculada"
    },
    "proximos_vencer": [
      {
        "id_cliente": 10,
        "nombre_cliente": "Sonia Alvarado Palacios",
        "telefono": "4981168712",
        "proximo_pago": "2026-11-15",
        "nombre_plan": "Plan5M-Residencial",
        "precio_plan": "350.05",
        "saldo_actual": "0.00"
      }
    ]
  }
}
```

---

## 🎨 Interpretación de Valores para la UI

- **Estado de WhatsApp:**
  - `estado: "open"` -> Badge Verde (**Conectado**)
  - `estado: "close"` -> Badge Rojo (**Desconectado**)
  - `estado: "connecting"` -> Badge Azul (**Conectando**)
  - `estado: "not_configured"` -> Badge Amarillo (**Sin Configurar**)
- **Clientes Resumen:**
  - `activos`: Clientes con servicio regular al corriente (`estado = 1`).
  - `suspendidos`: Clientes con corte en MikroTik por falta de pago (`estado = 3`).
  - `adeudo`: Clientes con factura vencida pero servicio aún activo por periodo de gracia (`estado = 2`).
  - `bajas`: Clientes cancelados o inactivos (`activo = 0` o cancelados).

