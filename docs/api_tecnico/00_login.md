# 00 — Login de Técnico v2

- **Ruta:** `/api/api_tecnico_login_v2.php`
- **Método:** `POST`
- **Content-Type:** `application/json` o `application/x-www-form-urlencoded`

Autentica a un usuario con rol `tecnico` y devuelve el `token` del sistema, su `id_tecnico` y los datos de la empresa.

## Parámetros

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio del tenant (ej. `demo`). |
| `usuario` | `string` | **Sí** | Nombre de usuario del técnico. |
| `password` | `string` | **Sí** | Contraseña del técnico. |
| `lat`, `lon`, `dispositivo` | `string/float` | No | Telemetría opcional de inicio de sesión. |

## Ejemplo cURL

```bash
curl -X POST "https://demo.miwispro.com/api/api_tecnico_login_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "usuario": "tecnico_juan",
    "password": "MiPassword123",
    "dispositivo": "Android 14 - Samsung A54"
  }'
```

## Respuesta Exitosa (`200 OK`)

```json
{
  "success": true,
  "mensaje": "Inicio de sesión exitoso",
  "data": {
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 5,
    "id_tecnico": 5,
    "nombre_usuario": "tecnico_juan",
    "rol": "tecnico",
    "subdominio": "demo",
    "empresa": {
      "nombre": "Aurora WISP",
      "moneda": "$",
      "logo": "assets/img/logo.png",
      "logo_url": "https://demo.miwispro.com/assets/img/logo.png"
    }
  }
}
```

