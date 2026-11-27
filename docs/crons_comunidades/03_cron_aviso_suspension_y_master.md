# 03. Cron de Aviso de Suspensión (`cron_aviso_suspension.php`) y Orquestadores (`cron_diario.php`, `cron_master.php`)

## 1. Cron de Aviso de Suspensión Inminente (`cron/cron_aviso_suspension.php`)

### Propósito
Envía una notificación preventiva por WhatsApp **1 día antes** de que se ejecute el corte real del servicio a aquellos clientes que presentan adeudo.

### Adaptación a Días de Gracia por Comunidad
Anteriormente, el aviso calculaba el día previo al corte usando únicamente `$diasGracia` global. Ahora realiza un `LEFT JOIN comunidades com ON c.id_comunidad = com.id` y evalúa:

```sql
AND (
    -- Caso A (con factura): Factura vence mañana (ya incluye los días de gracia de la comunidad)
    EXISTS (
        SELECT 1 FROM facturas f 
        WHERE f.id_cliente = c.id 
          AND f.estado IN ('pendiente', 'vencida') 
          AND f.saldo_pendiente > 0 
          AND f.fecha_vencimiento = DATE_ADD(CURDATE(), INTERVAL 1 DAY)
    )
    -- Caso B (por fecha): Próximo pago + días de gracia de la comunidad (o global) cae mañana
    OR DATE_ADD(c.proximo_pago, INTERVAL COALESCE(com.dias_gracia, $diasGracia) DAY) = DATE_ADD(CURDATE(), INTERVAL 1 DAY)
)
```

### Ejemplo
* **Comunidad A**: `dia_corte = 15`, `dias_gracia = 3`.
* El corte real será el día **18 del mes** (`15 + 3`).
* El día **17 del mes** a las 09:00 AM, `cron_aviso_suspension.php` detecta que `2026-11-15 + 3 días = 2026-11-18 = CURDATE() + 1 día` y envía el aviso de suspensión inminente exactamente 24 horas antes del corte de esa comunidad.

---

## 2. Orquestador Diario (`cron/cron_diario.php`) y Maestro (`cron/cron_master.php`)

### Flujo de Ejecución en `cron/cron_master.php`
`cron_master.php` se ejecuta cada minuto desde el `crontab` del servidor Linux e itera sobre todos los tenants registrados en `includes/tenants.json`:

1. **Cada minuto**:
   - `cron_procesar_cola.php` (despacha mensajes de WhatsApp encolados).
   - `cron_cortes.php` (verifica si es la hora de corte configurada en el tenant y ejecuta `cron_cortes_factura.php` o `cron_cortes_fecha.php`).
2. **Todos los días a las 09:00 AM**:
   - `cron_diario.php`, el cual ejecuta en secuencia:
     1. `cron_facturacion.php` (pasa a adeudo y crea facturas con el día de corte y días de gracia de cada comunidad).
     2. `cron_aviso_previo.php` (envía recordatorio preventivo $N$ días antes de `proximo_pago`).
     3. `cron_aviso_suspension.php` (envía alerta 1 día antes del vencimiento de los días de gracia de la comunidad).

