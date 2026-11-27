# 04 - Pantalla de Cobro (Cajero v2 Administrativo)

La aplicación del Administrador v2 cuenta con acceso directo al motor de cobros en tiempo real. Puede utilizarse tanto el endpoint administrativo `api/api_admin_cobro_v2.php` como el endpoint oficial de cajero `api/app_cajero_registrar_pago_v2.php`, pasando el `id_usuario` del administrador.

---

## 1. Métodos de Pago y Verificación de Deuda

- **Ruta:** `GET /api/api_admin_cobro_v2.php` (o `GET /api/app_cajero_metodos_pago_v2.php`)
- **Parámetro opcional:** `id_cliente` (retorna el estado de cuenta del cliente a cobrar).

### Ejemplo cURL

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_cobro_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1&id_cliente=225"
```

### Respuesta

```json
{
  "success": true,
  "subdominio": "demo",
  "metodos_pago": [
    { "id": 1, "nombre": "Efectivo" },
    { "id": 2, "nombre": "Transferencia BBVA" },
    { "id": 3, "nombre": "OXXO" },
    { "id": 4, "nombre": "Terminal" }
  ],
  "cliente": {
    "id": 225,
    "nombre_completo": "Abraham Adame Guevara",
    "telefono": "6565764827",
    "saldo_actual": "0.00",
    "nombre_plan": "Basico",
    "precio_plan": "350.00",
    "precio_servicio": "0.00",
    "total_mensualidad": "350.00",
    "estado": 1,
    "estado_texto": "Activo",
    "dia_corte": 15,
    "proximo_pago": "2026-12-15",
    "facturas_pendientes": []
  }
}
```

---

## 2. Registrar Cobro con Feria, PDF y WhatsApp

- **Ruta:** `POST /api/api_admin_cobro_v2.php` (o `POST /api/app_cajero_registrar_pago_v2.php`)
- **Content-Type:** `application/json`

### Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Tenant / empresa. |
| `token` | `string` | **Sí** | Token de la sesión. |
| `id_usuario` | `int` | **Sí** | ID del administrador que cobra. |
| `id_cliente` | `int` | **Sí** | ID del cliente a quien se le cobra. |
| `monto` | `float` | **Sí** | Monto a abonar / cobrar. |
| `metodo` | `string` | No | Nombre del método (Default: `'Efectivo'`). |
| `referencia` | `string` | No | Folio de autorización, número de transferencia o nota. |
| `monto_recibido` | `float` | No | Efectivo entregado para calcular cambio/feria automáticamente. |
| `enviar_whatsapp` | `int` | No | `1` para enviar recibo por WhatsApp, `0` para omitir. Default: `1`. |

### Ejemplo cURL

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_cobro_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 1,
    "id_cliente": 225,
    "monto": 350.00,
    "monto_recibido": 500.00,
    "metodo": "Efectivo",
    "referencia": "",
    "enviar_whatsapp": 1
  }'
```

### Respuesta Exitosa (HTTP 200)

```json
{
  "success": true,
  "mensaje": "Pago cobrado y registrado con éxito",
  "subdominio": "demo",
  "data": {
    "id_pago": 1417,
    "id_cliente": 225,
    "nombre_cliente": "Abraham Adame Guevara",
    "monto_pagado": "350.00",
    "monto_recibido": "500.00",
    "cambio_feria": "150.00",
    "metodo_pago": "Efectivo",
    "referencia": "",
    "fecha_pago": "2026-11-13 12:15:30",
    "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=1417&auth_token=1b21acf9ed92445",
    "mikrotik_reactivado": true,
    "mikrotik_detalle": "Servicio reactivado en MikroTik",
    "whatsapp_enviado": true,
    "whatsapp_detalle": "Enviado exitosamente"
  }
}
```

