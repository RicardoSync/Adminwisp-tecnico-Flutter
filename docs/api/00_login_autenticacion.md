# 00 - API de Autenticación / Login de Cajero

Permite a los cajeros, vendedores o administradores identificarse en la app móvil mediante sus credenciales y subdominio para obtener su sesión de trabajo, el `token_app_movil` y la configuración de su empresa (moneda, logo, nombre comercial).

---

## 📌 Endpoint

- **URL:** `/api/app_cajero_login_v2.php`
- **Métodos permitidos:** `POST` (admite JSON body o `application/x-www-form-urlencoded`)

---

## 📥 Parámetros de Entrada

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio` | `string` | **Sí** | Subdominio asignado al WISP (ej: `demo`). |
| `usuario` | `string` | **Sí** | Nombre de usuario o username registrado. |
| `password` | `string` | **Sí** | Contraseña del usuario. |

---

## 📤 Respuestas

### ✅ Éxito (HTTP 200 OK)
```json
{
  "success": true,
  "mensaje": "Inicio de sesión exitoso",
  "data": {
    "token": "tok_app_9a8b7c6d5e4f3a2b1c",
    "id_usuario": 8,
    "nombre_usuario": "cajero_central",
    "rol": "vendedor",
    "subdominio": "demo",
    "empresa": {
      "nombre": "Redes del Norte WISP",
      "moneda": "$",
      "logo": "uploads/logos/logo_empresa.png"
    }
  }
}
```

### ❌ Credenciales Inválidas (HTTP 401 Unauthorized)
```json
{
  "success": false,
  "error": "Credenciales incorrectas o usuario inactivo"
}
```

### ❌ Rol no autorizado (HTTP 403 Forbidden)
```json
{
  "success": false,
  "error": "Acceso no autorizado: Su rol (cliente) no cuenta con permisos para operar la caja."
}
```

---

## 💻 Ejemplo de Petición cURL

```bash
curl -X POST "https://demo.miwispro.com/api/app_cajero_login_v2.php" \
  -H "Content-Type: application/json" \
  -d '{
    "subdominio": "demo",
    "usuario": "cajero_central",
    "password": "Password123!"
  }'
```

