# 06 - Pantalla de Usuarios y Permisos (CRUD)

Este módulo gestiona la seguridad y los operadores del sistema mediante un CRUD completo:
1. **Listado de usuarios** con rol asignado y permisos activos.
2. **Creación de usuarios** con cifrado seguro (`BCRYPT`), validación de duplicados y asignación de roles (`admin`, `tecnico`, `vendedor`) o permisos personalizados.
3. **Edición de usuario:** cambio de nombre, actualización de contraseña (opcional), rol y permisos.
4. **Eliminación lógica de usuarios:** previene auto-eliminación del administrador en sesión.

---

## 1. Listado de Usuarios

- **Ruta:** `GET /api/api_admin_usuarios_v2.php`
- **Filtros opcionales:** `rol` (`'admin'`, `'tecnico'`, `'vendedor'`, `'personalizado'`), `query` (búsqueda).

### Ejemplo cURL

```bash
curl -X GET "http://localhost/Aurora/api/api_admin_usuarios_v2.php?subdominio=demo&token=Y2QFLyfmtsgaGSe8&id_usuario=1"
```

### Respuesta Exitosa

```json
{
  "success": true,
  "subdominio": "demo",
  "total_usuarios": 15,
  "roles_catalogo": [
    {
      "rol": "admin",
      "nombre": "Administrador",
      "descripcion": "Acceso total a todas las funciones y configuraciones del sistema"
    },
    {
      "rol": "tecnico",
      "nombre": "Técnico de Campo",
      "descripcion": "Gestión de tickets, soporte en campo, antenas y diagnósticos"
    },
    {
      "rol": "vendedor",
      "nombre": "Cajero / Vendedor",
      "descripcion": "Operación de caja, cobro a clientes, recibos y consultas básicas"
    },
    {
      "rol": "personalizado",
      "nombre": "Personalizado",
      "descripcion": "Rol flexible con selección granular de permisos específicos"
    }
  ],
  "data": [
    {
      "id": 1,
      "nombre_usuario": "MiguelG",
      "rol": "admin",
      "activo": 1,
      "permisos": []
    },
    {
      "id": 10,
      "nombre_usuario": "Eduardo",
      "rol": "tecnico",
      "activo": 1,
      "permisos": []
    },
    {
      "id": 12,
      "nombre_usuario": "Caja2",
      "rol": "vendedor",
      "activo": 1,
      "permisos": [
        { "codigo": "finanzas_caja", "modulo": "Finanzas", "descripcion": "Caja / cobrar acceso" }
      ]
    }
  ]
}
```

---

## 2. Detalle de Usuario por ID

- **Ruta:** `GET /api/api_admin_usuarios_v2.php?id={id_usuario}`

Retorna el perfil del usuario, su rol actual y todos los permisos asignados en la tabla `usuario_permisos`.

---

## 3. Crear Usuario

- **Ruta:** `POST /api/api_admin_usuarios_v2.php`
- **Content-Type:** `application/json`

### Parámetros

```json
{
  "subdominio": "demo",
  "token": "Y2QFLyfmtsgaGSe8",
  "id_usuario": 1,
  "accion": "crear",
  "nombre_usuario": "tecnico_norte",
  "password": "PasswordSegura2026*",
  "rol": "tecnico",
  "permisos": ["tickets_lista", "tickets_evidencias", "clientes_lista"]
}
```

### Respuesta Exitosa (HTTP 201)

```json
{
  "success": true,
  "mensaje": "Usuario registrado exitosamente",
  "subdominio": "demo",
  "data": {
    "id": 23,
    "nombre_usuario": "tecnico_norte",
    "rol": "tecnico",
    "activo": 1,
    "permisos": [
      { "codigo": "clientes_lista", "modulo": "Clientes", "descripcion": "Lista de clientes" },
      { "codigo": "tickets_evidencias", "modulo": "Tickets", "descripcion": "Gestor de evidencias" },
      { "codigo": "tickets_lista", "modulo": "Tickets", "descripcion": "Lista de tickets acceso" }
    ]
  }
}
```

---

## 4. Editar Usuario

- **Ruta:** `POST /api/api_admin_usuarios_v2.php`
- **Content-Type:** `application/json`

### Parámetros

```json
{
  "subdominio": "demo",
  "token": "Y2QFLyfmtsgaGSe8",
  "id_usuario": 1,
  "id": 23,
  "accion": "editar",
  "nombre_usuario": "tecnico_norte_actualizado",
  "password": "NuevaPassword2026*",
  "rol": "tecnico",
  "permisos": ["tickets_lista", "clientes_lista", "ap_vista"]
}
```

> **Nota:** El parámetro `password` es opcional; si no se envía o viene vacío, se conserva intacta la contraseña anterior.

---

## 5. Eliminar Usuario (Baja Lógica)

- **Ruta:** `POST /api/api_admin_usuarios_v2.php`

```json
{
  "subdominio": "demo",
  "token": "Y2QFLyfmtsgaGSe8",
  "id_usuario": 1,
  "id": 23,
  "accion": "eliminar"
}
```

### Respuesta Exitosa (HTTP 200)

```json
{
  "success": true,
  "mensaje": "Usuario eliminado exitosamente del sistema",
  "subdominio": "demo",
  "id_usuario": 23,
  "nombre_usuario": "tecnico_norte_actualizado"
}
```

