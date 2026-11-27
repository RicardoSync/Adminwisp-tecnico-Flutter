# 03 - Métodos de Pago Disponibles

Retorna el catálogo actualizado de métodos de pago activos en el sistema (por ejemplo: `Efectivo`, `Transferencia SPEI`, `Depósito OXXO`, `Tarjeta de Débito/Crédito`) para llenar el selector o dropdown en la pantalla de cobro.

---

## 📌 Endpoint

- **URL:** `/api/app_cajero_metodos_pago_v2.php` *(compatible también con `/api/get_metodos_pago.php`)*
- **Métodos permitidos:** `GET` o `POST`

---

## 📥 Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio del tenant (ej: `demo`). |
| `token` | `string` | **Sí** | Token dinámico de la app móvil. |

---

## 📤 Respuestas

### ✅ Éxito (HTTP 200 OK)
```json
{
  "success": true,
  "total": 3,
  "data": [
    {
      "id": 1,
      "nombre": "Efectivo",
      "descripcion": "Pago recibido en ventanilla o en campo en moneda nacional"
    },
    {
      "id": 2,
      "nombre": "Transferencia SPEI",
      "descripcion": "Transferencia bancaria directa a cuenta receptora"
    },
    {
      "id": 3,
      "nombre": "Depósito OXXO",
      "descripcion": "Comprobante de depósito en tienda de conveniencia"
    }
  ]
}
```

---

## 💻 Ejemplo de Petición cURL

```bash
curl -X GET "https://demo.miwispro.com/api/app_cajero_metodos_pago_v2.php?subdominio=demo&token=tok_app_9a8b7c6d5e4f3a2b1c"
```

