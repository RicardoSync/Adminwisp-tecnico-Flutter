# 02 - Pantalla Buscar Cliente: Consulta y Ficha del Cliente

Permite localizar a un cliente mediante una búsqueda flexible (por **Nombre**, **ID numérico**, **Teléfono**, **RFC** o **Número de Cliente**) y retorna toda la ficha técnica para confirmar la identidad del cliente antes de registrar el cobro:
- Nombre y teléfono
- Comunidad o sector
- Paquete contratado (nombre, precio, velocidad)
- Servicios adicionales agregados
- Total mensual contratado
- Saldo actual (deuda o saldo a favor)
- Próximo corte y estado del servicio (`Activo` o `Suspendido`)
- Información del último pago realizado

---

## 📌 Endpoint

- **URL:** `/api/app_cajero_buscar_cliente_v2.php`
- **Métodos permitidos:** `GET` o `POST`

---

## 📥 Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio del tenant (ej: `demo`). |
| `token` | `string` | **Sí** | Token dinámico de la app móvil. |
| `query` | `string` | **Sí\*** | Término de búsqueda: nombre completo, id, teléfono o número de cliente. |
| `id_cliente` | `int` | **Opcional\*** | Si se desea consultar un cliente en específico directamente por su ID. |
| `id_usuario` | `int` | Opcional | ID del cajero para registrar la consulta en la auditoría del sistema. |

> *\* Se debe enviar al menos `query` o `id_cliente`.*

---

## 📤 Respuestas

### ✅ Éxito (HTTP 200 OK)
```json
{
  "success": true,
  "total_encontrados": 1,
  "data": [
    {
      "id": 45,
      "numero_cliente": "CLI-0045",
      "nombre_completo": "María Elena Fuentes",
      "dni_rfc": "FUM780912ABC",
      "telefono": "5512345678",
      "direccion": "Calle Hidalgo #14, Colonia Centro",
      "comunidad": "Santa Rosa",
      "paquete": {
        "id": 3,
        "nombre": "Plan Residencial 30M",
        "precio": "350.00",
        "bajada": 30,
        "subida": 10
      },
      "servicio_extra": {
        "id": 1,
        "nombre": "IP Pública Fija",
        "precio": "50.00"
      },
      "precio_mensual_total": "400.00",
      "saldo_actual": "400.00",
      "dia_corte": 15,
      "proximo_pago": "2026-11-15",
      "estado_servicio": "Activo",
      "estado_codigo": 1,
      "servicio_vencido": false,
      "tipo_conexion": "pppoe",
      "ip_cliente": "192.168.10.45",
      "ultimo_pago": {
        "fecha": "2026-10-14 11:22:30",
        "monto": "400.00",
        "metodo": "Efectivo",
        "periodo_cubierto": "2026-11-15"
      }
    }
  ]
}
```

---

## 💻 Ejemplo de Petición cURL

### Búsqueda por Nombre o Teléfono:
```bash
curl -X GET "https://demo.miwispro.com/api/app_cajero_buscar_cliente_v2.php?subdominio=demo&token=tok_app_9a8b7c6d5e4f3a2b1c&query=Elena"
```

### Búsqueda por ID Directo del Cliente:
```bash
curl -X GET "https://demo.miwispro.com/api/app_cajero_buscar_cliente_v2.php?subdominio=demo&token=tok_app_9a8b7c6d5e4f3a2b1c&id_cliente=45"
```

