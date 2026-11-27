# 02. Crons de Corte por Factura y por Fecha (`cron_cortes.php`, `cron_cortes_factura.php`, `cron_cortes_fecha.php`)

## Propósito
El orquestador `cron/cron_cortes.php` es invocado cada minuto por `cron/cron_master.php`, valida que el sistema de cortes esté activo y que la hora actual se encuentre dentro de la ventana horaria configurada en `config_cortes.hora_ejecucion` (y que no se haya ejecutado ya en el día actual).

Dependiendo del campo `tipo_suspension` en `config_cortes`, incluye uno de los dos motores de selección SQL:
* **`cron/cron_cortes_factura.php`** (cuando `tipo_suspension == 'factura'`)
* **`cron/cron_cortes_fecha.php`** (cuando `tipo_suspension == 'fecha'`)

---

## 1. Corte por Fecha de Próximo Pago (`cron/cron_cortes_fecha.php`)

### Consulta SQL Implementada
```sql
SELECT
    c.id,
    c.nombre_completo,
    c.ip_cliente,
    c.mac,
    c.telefono,
    c.id_mikrotik,
    COALESCE(com.dia_corte, c.dia_corte) AS dia_corte,
    COALESCE(com.dias_gracia, $diasGracia) AS dias_gracia_aplicados,
    com.nombre AS nombre_comunidad,
    c.proximo_pago,
    c.tipo_conexion,
    c.pppoe_usuario,
    c.saldo_actual,
    m.ip_address,
    m.usuario_api,
    m.password_api,
    m.puerto_api,
    'vencimiento_gracia' AS motivo_corte
FROM clientes c
INNER JOIN mikrotiks m ON c.id_mikrotik = m.id
LEFT JOIN comunidades com ON c.id_comunidad = com.id
WHERE
    c.estado IN (1, 2)
    AND c.activo = 1
    AND (c.promesa_pago_hasta IS NULL OR c.promesa_pago_hasta < CURDATE())
    AND DATE_ADD(c.proximo_pago, INTERVAL COALESCE(com.dias_gracia, $diasGracia) DAY) <= CURDATE()
```

### Cómo Funciona `COALESCE(com.dias_gracia, $diasGracia)`
* Si el cliente pertenece a una comunidad con `dias_gracia = 3`, MySQL evalúa:
  `DATE_ADD(c.proximo_pago, INTERVAL 3 DAY) <= CURDATE()`
* Si la comunidad tiene `dias_gracia = 0` (corte el mismo día de pago sin gracia), MySQL evalúa:
  `DATE_ADD(c.proximo_pago, INTERVAL 0 DAY) <= CURDATE()`
* Si la comunidad tiene `dias_gracia IS NULL` o el cliente no tiene comunidad, MySQL usa `$diasGracia` (el valor global de `config_cortes`).

---

## 2. Corte por Factura (`cron/cron_cortes_factura.php`)

### Consulta SQL Implementada
```sql
SELECT
    c.id,
    c.nombre_completo,
    c.ip_cliente,
    c.mac,
    c.telefono,
    c.id_mikrotik,
    COALESCE(com.dia_corte, c.dia_corte) AS dia_corte,
    COALESCE(com.dias_gracia, $diasGracia) AS dias_gracia_aplicados,
    com.nombre AS nombre_comunidad,
    c.proximo_pago,
    c.tipo_conexion,
    c.pppoe_usuario,
    c.saldo_actual,
    m.ip_address,
    m.usuario_api,
    m.password_api,
    m.puerto_api,
    CASE
        WHEN EXISTS (
            SELECT 1 FROM facturas f
            WHERE f.id_cliente = c.id
              AND f.estado IN ('pendiente','vencida')
              AND f.saldo_pendiente > 0
              AND f.fecha_vencimiento <= CURDATE()
        )                                                                                                   THEN 'factura_vencida'
        WHEN DATE_ADD(c.proximo_pago, INTERVAL COALESCE(com.dias_gracia, $diasGracia) DAY) <= CURDATE() AND c.saldo_actual > 0 THEN 'saldo_y_gracia_vencida'
        WHEN DATE_ADD(c.proximo_pago, INTERVAL COALESCE(com.dias_gracia, $diasGracia) DAY) <= CURDATE()       THEN 'vencimiento_gracia'
        ELSE 'desconocido'
    END AS motivo_corte
FROM clientes c
INNER JOIN mikrotiks m ON c.id_mikrotik = m.id
LEFT JOIN comunidades com ON c.id_comunidad = com.id
WHERE
    c.estado IN (1, 2)
    AND c.activo = 1
    AND (c.promesa_pago_hasta IS NULL OR c.promesa_pago_hasta < CURDATE())
    AND (
        EXISTS (
            SELECT 1 FROM facturas f
            WHERE f.id_cliente = c.id
              AND f.estado IN ('pendiente', 'vencida')
              AND f.saldo_pendiente > 0
              AND f.fecha_vencimiento <= CURDATE()
        )
        OR DATE_ADD(c.proximo_pago, INTERVAL COALESCE(com.dias_gracia, $diasGracia) DAY) <= CURDATE()
    )
```

### Doble Respaldo de Días de Gracia por Comunidad
1. **Por Factura (`f.fecha_vencimiento <= CURDATE()`)**: Al emitirse la factura en `cron_facturacion.php` (o manualmente en `FacturaController.php`), `fecha_vencimiento` ya fue calculada sumando `com.dias_gracia` a la fecha de emisión.
2. **Por Fecha de Próximo Pago (`DATE_ADD(c.proximo_pago, INTERVAL COALESCE(com.dias_gracia, $diasGracia) DAY) <= CURDATE()`)**: Si un cliente tiene adeudo o su fecha de próximo pago venció sin factura emitida, el corte también respeta estrictamente `com.dias_gracia`.

---

## 3. Ejecución Manual / Prueba por Consola (CLI)

Puedes ejecutar o forzar cualquiera de los crons desde la terminal pasando el subdominio del tenant:

```bash
# Ejecución normal (respeta hora configurada y ejecución única diaria)
php /var/www/html/Aurora/cron/cron_cortes.php localhost

# Forzar ejecución inmediata para pruebas
php /var/www/html/Aurora/cron/cron_cortes.php localhost forzar
```

