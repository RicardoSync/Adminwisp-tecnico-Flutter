# 06 — Instalar Contrato (Mínimo 3 Fotos + MikroTik + WhatsApp)

- **Ruta:** `/api/api_tecnico_contrato_instalar_v2.php`
- **Método:** `POST`
- **Content-Type:** `multipart/form-data` (recomendado) o `application/json` (con `evidencias_base64[]`)

Ejecuta el alta completa del servicio desde campo:
1. Verifica que el contrato esté `pendiente` y asignado al técnico.
2. Valida **mínimo 3 fotos reales de instalación** (si falla cualquier regla, elimina archivos temporales y no crea registros).
3. Valida paquete activo perteneciente a la comunidad del contrato y coherente con `tipo_conexion` (`pppoe` vs `estatica`).
4. Valida conflictos de IP o usuario PPPoE en el MikroTik (`HTTP 409`).
5. Calcula `proximo_pago` tomando `dia_corte` del contrato + **1 mes** respetando siempre ese día de corte.
6. Crea el cliente con `numero_cliente` consecutivo, marca el contrato como `instalado` guardando las fotos, sincroniza en MikroTik y envía mensaje de bienvenida por WhatsApp.

## Parámetros

| Parámetro | Tipo | Requerido | Descripción |
| :--- | :--- | :---: | :--- |
| `subdominio`, `token`, `id_tecnico` | — | **Sí** | Credenciales del técnico. |
| `id_contrato` | `int` | **Sí** | ID del contrato a instalar. |
| `tipo_conexion` | `string` | **Sí** | `'pppoe'` o `'estatica'` (también acepta `'simplequeue'` y lo normaliza a `'estatica'`). |
| `id_paquete` | `int` | **Sí** | ID del paquete activo de la comunidad del contrato. |
| `id_mikrotik` (o `id_nodo`) | `int` | **Sí*** | ID del nodo MikroTik. (*En PPPoE, si se omite, toma `paquete.id_router` si existe). |
| `pppoe_usuario` | `string` | **Si PPPoE** | Usuario del Secret PPPoE. |
| `pppoe_password` | `string` | **Si PPPoE** | Contraseña del Secret PPPoE. |
| `ip_cliente` (o `remote_address`) | `string` | **Si SimpleQueue** | Obligatoria en `'estatica'`. En `'pppoe'` es **OPCIONAL**: si viene vacía o no se envía, **NO** se manda `remote-address` a MikroTik y el router asigna IP del pool. |
| `evidencias[]` (o `fotos[]`) | `file[]` | **Sí (≥3)** | **Mínimo 3 fotografías** válidas (`jpg`, `jpeg`, `png`, `webp`). |
| `coordenadas` | `string` | No | GPS real capturado en sitio (`lat,lng`). Si se omite, conserva la del contrato. |
| `id_ap`, `id_caja_nap`, `puerto_nap` | `int` | No | Infraestructura opcional conectada en campo. |
| `observaciones_instalacion` | `string` | No | Notas técnicas de la instalación. |

## Ejemplo cURL 1: Instalación por PPPoE (sin remote-address)

```bash
curl -X POST "https://demo.miwispro.com/api/api_tecnico_contrato_instalar_v2.php" \
  -F "subdominio=demo" \
  -F "token=Y2QFLyfmtsgaGSe8" \
  -F "id_tecnico=5" \
  -F "id_contrato=19" \
  -F "tipo_conexion=pppoe" \
  -F "id_paquete=7" \
  -F "id_mikrotik=2" \
  -F "pppoe_usuario=cmendez_pppoe" \
  -F "pppoe_password=Clave2026*" \
  -F "coordenadas=23.865120,-103.390150" \
  -F "observaciones_instalacion=ONU instalada en sala, potencia -18.5 dBm." \
  -F "evidencias[]=@/ruta/foto1_fachada.jpg" \
  -F "evidencias[]=@/ruta/foto2_onu.jpg" \
  -F "evidencias[]=@/ruta/foto3_speedtest.jpg"
```

## Ejemplo cURL 2: Instalación por Simple Queue (IP Estática)

```bash
curl -X POST "https://demo.miwispro.com/api/api_tecnico_contrato_instalar_v2.php" \
  -F "subdominio=demo" \
  -F "token=Y2QFLyfmtsgaGSe8" \
  -F "id_tecnico=5" \
  -F "id_contrato=20" \
  -F "tipo_conexion=estatica" \
  -F "id_paquete=4" \
  -F "id_mikrotik=2" \
  -F "ip_cliente=192.168.50.24" \
  -F "evidencias[]=@/ruta/foto1.jpg" \
  -F "evidencias[]=@/ruta/foto2.jpg" \
  -F "evidencias[]=@/ruta/foto3.jpg"
```

## Respuesta Exitosa (`200 OK`)

```json
{
  "success": true,
  "subdominio": "demo",
  "mensaje": "Instalación completada exitosamente. Cliente creado y contrato marcado como instalado.",
  "data": {
    "id_contrato": 19,
    "folio": "CNT-20261127-0019",
    "estado_contrato": "instalado",
    "fecha_instalacion_real": "2026-11-27 12:30:00",
    "cliente": {
      "id_cliente": 215,
      "numero_cliente": "215",
      "nombre_completo": "Carlos Méndez Ruiz",
      "telefono": "4929876543",
      "tipo_conexion": "pppoe",
      "id_mikrotik": 2,
      "nombre_mikrotik": "Nodo Centro",
      "id_paquete": 7,
      "nombre_paquete": "Plan 50MB PPPoE",
      "ip_cliente": null,
      "pppoe_usuario": "cmendez_pppoe",
      "dia_corte": 15,
      "proximo_pago": "2026-12-15"
    },
    "mikrotik": {
      "sincronizado": true,
      "mensaje": "Cliente PPPoE sincronizado correctamente"
    },
    "whatsapp_bienvenida": {
      "success": true,
      "msg": "Mensaje de bienvenida enviado/encolado"
    },
    "total_evidencias": 3,
    "evidencias": [
      { "ruta": "assets/uploads/contratos/contrato_inst_...jpg", "url": "https://demo.miwispro.com/assets/uploads/contratos/contrato_inst_...jpg" },
      { "ruta": "assets/uploads/contratos/contrato_inst_...jpg", "url": "https://demo.miwispro.com/assets/uploads/contratos/contrato_inst_...jpg" },
      { "ruta": "assets/uploads/contratos/contrato_inst_...jpg", "url": "https://demo.miwispro.com/assets/uploads/contratos/contrato_inst_...jpg" }
    ]
  }
}
```

