# 04 - Pantalla Registrar Pago: Cobro, Cambio / Feria, PDF y WhatsApp

Esta API procesa el cobro a un cliente. Realiza de forma atómica e inteligente las siguientes operaciones:
1. **Desglose de Pago y Amortización:** Distribuye el monto sobre facturas pendientes (`pendiente`, `vencida`) y recalcula el nuevo saldo y la próxima fecha de corte.
2. **Cálculo de Feria / Cambio:** Si el cliente pagó en efectivo con un billete superior (ej. entregó `$500.00` para pagar `$300.00`), la API valida y retorna automáticamente el cambio exacto (`$200.00`).
3. **Reactivación Automática MikroTik:** Si el saldo queda liquidado (`<= 0`) y el cliente estaba suspendido, se reactiva de inmediato en el router MikroTik correspondiente.
4. **Enlace Público al Recibo PDF:** Genera la URL pública para ver, descargar o imprimir el ticket PDF oficial.
5. **Envío Notificación WhatsApp:** Si el cliente tiene teléfono registrado y `enviar_whatsapp=1`, despacha el mensaje con la plantilla de confirmación y el enlace directo al PDF del recibo.

---

## 📌 Endpoint

- **URL:** `/api/app_cajero_registrar_pago_v2.php`
- **Métodos permitidos:** `POST` (JSON body o `application/x-www-form-urlencoded`) o `GET`

---

## 📥 Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio del tenant (ej: `demo`). |
| `token` | `string` | **Sí** | Token dinámico de la app móvil (`token_app_movil`). |
| `id_usuario` | `int` | **Sí** | ID del cajero o vendedor que realiza el cobro. |
| `id_cliente` | `int` | **Sí** | ID del cliente al que se le aplica el pago (admite también `id`). |
| `monto` | `float` | **Sí** | Cantidad monetaria que se abonará al servicio (debe ser `> 0`). |
| `metodo` | `string` | Opcional | Método de pago (ej: `Efectivo`, `Transferencia`). Por defecto: `Efectivo`. |
| `monto_recibido` | `float` | Opcional | Cantidad en efectivo entregada por el cliente para calcular la feria (admite también `efectivo_recibido`). |
| `referencia` | `string` | Opcional | Folio de transferencia, notas o detalles de la transacción. |
| `enviar_whatsapp` | `int` | Opcional | `1` para enviar recibo por WhatsApp (por defecto), `0` para no enviar. |

---

## 🧮 Ejemplo de Caso de Uso: Pago con Feria / Cambio

> El cliente debe **$300.00** de su mensualidad y entrega un billete de **$500.00** en efectivo.
> - Se envía `monto: 300.00`
> - Se envía `monto_recibido: 500.00`
> - La API retorna `cambio: 200.00` y registra el pago exacto de `$300.00`.

---

## 📤 Respuestas

### ✅ Cobro Exitoso (HTTP 200 OK)
```json
{
  "success": true,
  "mensaje": "Pago registrado exitosamente. Servicio reactivado en MikroTik.",
  "data": {
    "id_pago": 185,
    "url_recibo_pdf": "https://demo.miwispro.com/controllers/GenerarTicket.php?id=185&auth_token=sec_abc123",
    "monto_pagado": "300.00",
    "monto_recibido": "500.00",
    "cambio": "200.00",
    "nuevo_saldo": "0.00",
    "proximo_pago": "2026-12-15",
    "internet_reactivado": true,
    "whatsapp_enviado": true
  }
}
```

### ❌ Efectivo Recibido Insuficiente (HTTP 400 Bad Request)
Si el cliente pretendía pagar `$300.00` pero solo entregó `$200.00`:
```json
{
  "success": false,
  "error": "El monto entregado en efectivo ($200.00) no puede ser menor al monto a pagar ($300.00)"
}
```

### ❌ Cliente no encontrado o inactivo (HTTP 404 Not Found)
```json
{
  "success": false,
  "error": "Cliente no encontrado o está inactivo en el sistema"
}
```

---

## 💻 Ejemplos de Petición

### 1. Petición en formato JSON (Recomendado para apps móviles)

```bash
curl -X POST "https://demo.miwispro.com/api/app_cajero_registrar_pago_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "tok_app_9a8b7c6d5e4f3a2b1c",
    "id_usuario": 8,
    "id_cliente": 45,
    "monto": 300.00,
    "monto_recibido": 500.00,
    "metodo": "Efectivo",
    "referencia": "Cobro en mostrador central",
    "enviar_whatsapp": 1
  }'
```

### 2. Petición Multipart / Form-Data

```bash
curl -X POST "https://demo.miwispro.com/api/app_cajero_registrar_pago_v2.php" \
  -F "subdominio=demo" \
  -F "token=tok_app_9a8b7c6d5e4f3a2b1c" \
  -F "id_usuario=8" \
  -F "id_cliente=45" \
  -F "monto=300.00" \
  -F "monto_recibido=500.00" \
  -F "metodo=Efectivo" \
  -F "enviar_whatsapp=1"
```

