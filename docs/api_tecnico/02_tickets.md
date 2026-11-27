# 02 — Tickets (Lista y Detalle)

## A) Lista de Tickets Asignados

- **Ruta:** `/api/api_tecnico_tickets_v2.php`
- **Método:** `GET` o `POST`

### Parámetros

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio`, `token`, `id_tecnico` | — | **Sí** | Credenciales del técnico. |
| `estado` (o `prioridad`) | `string` | No | `todos` (default), `pendientes` (normal+prioridad+emergencia), `emergencia`, `prioridad`, `normal`, `resuelto`, `cancelado`. |
| `buscar` (o `q`) | `string` | No | Filtra por ID de ticket, nombre/teléfono/dirección del cliente o descripción. |

### Ejemplo cURL

```bash
curl -G "https://demo.miwispro.com/api/api_tecnico_tickets_v2.php" \
  --data-urlencode "subdominio=demo" \
  --data-urlencode "token=Y2QFLyfmtsgaGSe8" \
  --data-urlencode "id_tecnico=5" \
  --data-urlencode "estado=pendientes"
```

### Respuesta (`200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "filtro": "pendientes",
  "total": 2,
  "conteos": {
    "pendientes": 2,
    "emergencia": 1,
    "prioridad": 0,
    "normal": 1,
    "resuelto": 10,
    "cancelado": 0,
    "total": 12
  },
  "data": [
    {
      "id": 42,
      "prioridad": "emergencia",
      "estado_simple": "pendiente",
      "fecha_inicio": "2026-11-27 09:15:00",
      "fecha_final": null,
      "descripcion": "Sin internet, foco LOS en rojo",
      "evidencias": [],
      "cliente": {
        "id": 108,
        "nombre_completo": "María López",
        "telefono": "4921234567",
        "direccion": "Calle Hidalgo #45",
        "coordenadas": "23.8611,-103.3922",
        "ip_cliente": "192.168.10.44",
        "tipo_conexion": "pppoe",
        "pppoe_usuario": "mlopez",
        "estado": 1,
        "nombre_plan": "50MB PPPoE",
        "nombre_comunidad": "Centro",
        "nombre_mikrotik": "Nodo Centro"
      }
    }
  ]
}
```

---

## B) Detalle Completo de un Ticket

- **Ruta:** `/api/api_tecnico_ticket_detalle_v2.php`
- **Método:** `GET` o `POST`
- **Parámetros adicionales:** `id_ticket` (requerido).

Valida que el ticket pertenezca al técnico autenticado y retorna toda la ficha técnica del cliente (incluyendo `velocidad_subida`, `velocidad_bajada`, `precio_plan`, `dia_corte`, `proximo_pago` y evidencias con `url` pública).

