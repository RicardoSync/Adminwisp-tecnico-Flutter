# 01 — Pantalla de Inicio (Dashboard del Técnico)

- **Ruta:** `/api/api_tecnico_inicio_v2.php`
- **Método:** `GET` o `POST`
- **Autenticación:** Requerida (`subdominio`, `token`, `id_tecnico`)

Retorna el conteo de todas las órdenes de trabajo asignadas al técnico (tickets y contratos) agrupadas por estado, además de los tickets urgentes y contratos pendientes próximos.

## Ejemplo cURL

```bash
curl -G "https://demo.miwispro.com/api/api_tecnico_inicio_v2.php" \
  --data-urlencode "subdominio=demo" \
  --data-urlencode "token=Y2QFLyfmtsgaGSe8" \
  --data-urlencode "id_tecnico=5"
```

## Respuesta Exitosa (`200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "data": {
    "tecnico": {
      "id": 5,
      "nombre_usuario": "tecnico_juan",
      "rol": "tecnico"
    },
    "resumen_general": {
      "total_ordenes_pendientes": 6,
      "tickets_pendientes": 4,
      "tickets_emergencia": 1,
      "contratos_pendientes": 2,
      "total_completados": 18
    },
    "tickets": {
      "pendientes": 4,
      "emergencia": 1,
      "prioridad": 1,
      "normal": 2,
      "resuelto": 12,
      "cancelado": 0,
      "total": 16
    },
    "contratos": {
      "pendiente": 2,
      "instalado": 6,
      "cancelado": 0,
      "total": 8
    },
    "tickets_urgentes": [
      {
        "id": 42,
        "prioridad": "emergencia",
        "fecha_inicio": "2026-11-27 09:15:00",
        "descripcion": "Sin servicio desde la mañana, LOS rojo en ONU",
        "nombre_cliente": "María López",
        "telefono_cliente": "4921234567",
        "direccion_cliente": "Calle Hidalgo #45",
        "coordenadas_cliente": "23.8611,-103.3922"
      }
    ],
    "proximas_instalaciones": [
      {
        "id": 19,
        "folio": "CNT-20261127-0019",
        "nombre_completo": "Carlos Méndez",
        "telefono": "4929876543",
        "direccion": "Av. Juárez #120",
        "coordenadas": "23.8650,-103.3901",
        "nombre_comunidad": "Centro",
        "nombre_paquete": "Plan 50MB Fibra",
        "fecha_instalacion_programada": "2026-11-27"
      }
    ]
  }
}
```

