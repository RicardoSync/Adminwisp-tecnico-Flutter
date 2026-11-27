# 03 — Resolver Ticket (Mínimo 1 Foto de Evidencia)

- **Ruta:** `/api/api_tecnico_ticket_resolver_v2.php`
- **Método:** `POST`
- **Content-Type:** `multipart/form-data` (recomendado) o `application/json` (con `evidencias_base64[]`)

Marca un ticket asignado al técnico como `resuelto`, anexa el comentario de solución con la fecha/hora exacta del servidor y guarda las evidencias fotográficas.

> [!IMPORTANT]
> **Regla obligatoria:** Se debe subir **mínimo 1 fotografía válida** de evidencia. Si no se envía ninguna imagen válida, el endpoint responde `HTTP 400` y no cierra el ticket.

## Parámetros

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio`, `token`, `id_tecnico` | — | **Sí** | Credenciales del técnico. |
| `id_ticket` | `int` | **Sí** | ID del ticket a resolver. |
| `solucion` (o `descripcion` / `comentario`) | `string` | No | Notas del trabajo realizado. |
| `evidencias[]` (o `fotos[]` / `evidencia` / `foto`) | `file` | **Sí (≥1)** | Imagen(es) en formato `jpg`, `jpeg`, `png` o `webp`. |
| `evidencias_base64[]` | `string[]` | Alternativo | Arreglo de imágenes `data:image/jpeg;base64,...`. |

## Ejemplo cURL (`multipart/form-data`)

```bash
curl -X POST "https://demo.miwispro.com/api/api_tecnico_ticket_resolver_v2.php" \
  -F "subdominio=demo" \
  -F "token=Y2QFLyfmtsgaGSe8" \
  -F "id_tecnico=5" \
  -F "id_ticket=42" \
  -F "solucion=Se reemplazó conector mecánico en roseta, potencia -19dBm estable." \
  -F "evidencias[]=@/ruta/foto_reparacion.jpg"
```

## Respuesta Exitosa (`200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "mensaje": "El ticket #42 se ha marcado como resuelto exitosamente",
  "data": {
    "id_ticket": 42,
    "prioridad": "resuelto",
    "fecha_solucion": "2026-11-27 12:15:30",
    "descripcion_actualizada": "Sin internet...\n\n[SOLUCIÓN 2026-11-27 12:15:30 por tecnico_juan]:\nSe reemplazó conector mecánico...",
    "fotos_subidas": 1,
    "evidencias": [
      {
        "ruta": "assets/uploads/tickets/ticket_res_6747...jpg",
        "url": "https://demo.miwispro.com/assets/uploads/tickets/ticket_res_6747...jpg"
      }
    ]
  }
}
```

