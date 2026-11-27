# 07 — Perfil y Ajustes del Técnico

- **Ruta:** `/api/api_tecnico_perfil_v2.php`
- **Método:** `GET` (consultar perfil) / `POST` (cambiar contraseña)

## A) Consultar Perfil, Empresa y Estadísticas (`GET`)

```bash
curl -G "https://demo.miwispro.com/api/api_tecnico_perfil_v2.php" \
  --data-urlencode "subdominio=demo" \
  --data-urlencode "token=Y2QFLyfmtsgaGSe8" \
  --data-urlencode "id_tecnico=5"
```

### Respuesta (`200 OK`)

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
    "empresa": {
      "nombre": "Aurora WISP",
      "moneda": "$",
      "telefono": "4920001122",
      "direccion": "Av. Principal #10",
      "email_contacto": "soporte@demo.com",
      "logo_url": "https://demo.miwispro.com/assets/img/logo.png"
    },
    "estadisticas": {
      "tickets_resueltos": 12,
      "tickets_totales": 16,
      "contratos_instalados": 6,
      "contratos_totales": 8
    },
    "reglas_app": {
      "min_fotos_ticket": 1,
      "min_fotos_instalacion": 3
    }
  }
}
```

## B) Cambiar Contraseña (`POST`)

```bash
curl -X POST "https://demo.miwispro.com/api/api_tecnico_perfil_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "token": "Y2QFLyfmtsgaGSe8",
    "id_tecnico": 5,
    "action": "cambiar_password",
    "password_actual": "MiPassword123",
    "password_nueva": "NuevaClave2026*"
  }'
```

