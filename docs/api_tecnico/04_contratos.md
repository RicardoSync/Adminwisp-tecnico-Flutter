# 04 — Lista y Detalle de Contratos Asignados

- **Ruta:** `/api/api_tecnico_contratos_v2.php`
- **Método:** `GET` o `POST`

Devuelve los contratos/órdenes de instalación asignados al técnico autenticado (`contratos.id_tecnico = id_tecnico`).

## Parámetros

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio`, `token`, `id_tecnico` | — | **Sí** | Credenciales del técnico. |
| `id_contrato` | `int` | No | Si se envía, devuelve únicamente el detalle completo de ese contrato (y datos del cliente si ya está instalado). |
| `estado` | `string` | No | Para listado: `todos` (default), `pendiente`, `instalado`, `cancelado`. |
| `buscar` (o `q`) | `string` | No | Filtra por folio, nombre, teléfono, dirección o comunidad. |

## Ejemplo cURL (Listado)

```bash
curl -G "https://demo.miwispro.com/api/api_tecnico_contratos_v2.php" \
  --data-urlencode "subdominio=demo" \
  --data-urlencode "token=Y2QFLyfmtsgaGSe8" \
  --data-urlencode "id_tecnico=5" \
  --data-urlencode "estado=pendiente"
```

## Respuesta Exitosa (`200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "filtro": "pendiente",
  "total": 1,
  "conteos": {
    "pendiente": 1,
    "instalado": 4,
    "cancelado": 0,
    "total": 5
  },
  "data": [
    {
      "id": 19,
      "folio": "CNT-20261127-0019",
      "estado": "pendiente",
      "nombre_completo": "Carlos Méndez Ruiz",
      "dni_rfc": "MERC900101XXX",
      "codigo_pais": "52",
      "telefono": "4929876543",
      "telefono_secundario": "",
      "email": "carlos@correo.com",
      "direccion": "Av. Juárez #120, Col. Centro",
      "coordenadas": "23.8650,-103.3901",
      "id_comunidad": 3,
      "nombre_comunidad": "Centro",
      "id_paquete": 7,
      "nombre_paquete": "Plan 50MB PPPoE",
      "precio_paquete": "450.00",
      "velocidad_subida": "20M",
      "velocidad_bajada": "50M",
      "is_pppoe_paquete": 1,
      "id_router_paquete": 2,
      "tipo_conexion_sugerido": "pppoe",
      "id_servicio_extra": null,
      "nombre_servicio_extra": null,
      "costo_instalacion": "500.00",
      "dia_corte": 15,
      "fecha_contrato": "2026-11-27",
      "fecha_instalacion_programada": "2026-11-27",
      "fecha_instalacion_real": null,
      "observaciones": "Casa portón blanco frente a la tienda",
      "id_cliente_instalado": null,
      "id_tecnico": 5,
      "nombre_tecnico": "tecnico_juan",
      "evidencias": []
    }
  ]
}
```

