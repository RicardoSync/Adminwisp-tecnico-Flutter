# 00 - Autenticación y Login del Administrador v2

Este endpoint permite al administrador identificarse con sus credenciales y subdominio para obtener el `token_app_movil` y su `id_usuario`, requeridos para consumir el resto de las APIs administrativas v2.

---

## 📌 Especificación del Endpoint

- **Ruta:** `POST /api/api_admin_login_v2.php`
- **Métodos permitidos:** `POST` (admite JSON body o `application/x-www-form-urlencoded`)
- **Autenticación previa requerida:** No

---

## 📥 Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Identificador del tenant (ej: `demo`, `localhost`). |
| `usuario` / `username` | `string` | **Sí** | Nombre de usuario del administrador. |
| `password` / `pass` | `string` | **Sí** | Contraseña de acceso. |

---

## 💻 Ejemplo de Petición (cURL)

```bash
curl -X POST "http://localhost/Aurora/api/api_admin_login_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "usuario": "admin_principal",
    "password": "PasswordSeguro2026*"
  }'
```

---

## 📤 Respuestas del Endpoint

### ✅ Respuesta Exitosa (HTTP 200)

```json
{
  "success": true,
  "mensaje": "Inicio de sesión exitoso",
  "data": {
    "token": "Y2QFLyfmtsgaGSe8",
    "id_usuario": 1,
    "nombre_usuario": "admin_principal",
    "rol": "admin",
    "subdominio": "demo",
    "empresa": {
      "nombre": "DM Internet SA de CV",
      "moneda": "$",
      "logo": "assets/img/logo.jpeg"
    }
  }
}
```

### ❌ Errores Comunes

- **HTTP 400 Bad Request:** Falta alguno de los campos requeridos (`subdominio`, `usuario`, `password`).
- **HTTP 401 Unauthorized:** Credenciales incorrectas o usuario inactivo (`activo = 0`).
- **HTTP 403 Forbidden:** El usuario no cuenta con rol de Administrador.
- **HTTP 404 Not Found:** Subdominio no registrado en `tenants.json`.
- **HTTP 500 Internal Server Error:** La base de datos no tiene configurado un `token_app_movil`.

