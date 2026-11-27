# 01. Cron de Facturación Diaria (`cron/cron_facturacion.php`)

## Propósito
El script `cron/cron_facturacion.php` se ejecuta diariamente a las **09:00 AM** (invocado por `cron/cron_diario.php` o de manera independiente por CLI) y cumple dos funciones principales:
1. Cambiar a estado **Adeudo (`estado = 2`)** a los clientes activos (`estado = 1`) cuya fecha de `proximo_pago` sea menor o igual al día actual (`CURDATE()`).
2. Cuando el sistema opera bajo el modelo de suspensión por **`factura`**, generar automáticamente la factura mensual del cliente.

---

## Lógica de Día de Corte y Días de Gracia por Comunidad

### Consulta SQL Implementada
El cron realiza un `LEFT JOIN` con la tabla `comunidades` para obtener tanto el `dia_corte` como los `dias_gracia` configurados en la comunidad del cliente:

```sql
SELECT c.id, c.nombre_completo, c.id_paquete, c.id_servicio_extra, c.dia_corte, c.proximo_pago,
       c.id_comunidad,
       com.dia_corte as com_dia_corte, com.dias_gracia as com_dias_gracia,
       p.precio as precio_plan, p.nombre_plan,
       s.precio as precio_srv, s.nombre as nombre_srv
FROM clientes c
LEFT JOIN comunidades com ON c.id_comunidad = com.id
LEFT JOIN paquetes p ON c.id_paquete = p.id
LEFT JOIN servicios_extra s ON c.id_servicio_extra = s.id
WHERE c.activo = 1 AND c.estado IN (1, 2) AND c.proximo_pago <= CURDATE()
```

### Reglas de Prioridad

1. **Día de Corte (`$diaCorte`)**:
   - Si la comunidad del cliente tiene un `dia_corte` definido (`com_dia_corte > 0`), se utiliza ese día.
   - Si la comunidad no define día de corte (`NULL`), se utiliza el `dia_corte` individual del cliente (`c.dia_corte`).
   - Si el mes actual tiene menos días que el día de corte (por ejemplo, día 31 en febrero o noviembre), se ajusta automáticamente al último día del mes (`date('t')`).

2. **Días de Gracia (`$diasGraciaCli`)**:
   - Si la comunidad tiene `dias_gracia` configurado (`com_dias_gracia !== null`), se utiliza ese valor (incluso si es `0`).
   - Si `com_dias_gracia` es `NULL` (o el cliente no pertenece a ninguna comunidad), se utiliza el valor global `$diasGracia` de la tabla `config_cortes`.

3. **Cálculo de Fechas de la Factura**:
   - `fecha_emision = YYYY-MM-{diaCorte}`
   - `fecha_vencimiento = fecha_emision + $diasGraciaCli days`

---

## Ejemplos Prácticos

### Ejemplo 1: Comunidad A con Día de Corte 15 y 3 Días de Gracia
* **Configuración Global**: `dias_gracia = 7`
* **Comunidad A**: `dia_corte = 15`, `dias_gracia = 3`
* **Cliente**: Juan Pérez (pertenece a Comunidad A, `proximo_pago = 2026-11-15`)
* **Resultado al ejecutarse el 15 de noviembre**:
  * `fecha_emision`: `2026-11-15`
  * `fecha_vencimiento`: `2026-11-18` (`2026-11-15 + 3 días`)
  * Se ignoran los 7 días globales porque la Comunidad A define sus propios 3 días de gracia.

### Ejemplo 2: Cliente sin Comunidad (o Comunidad con Días de Gracia en Blanco)
* **Configuración Global**: `dias_gracia = 5`
* **Comunidad B**: `dia_corte = 20`, `dias_gracia = NULL`
* **Cliente**: María López (pertenece a Comunidad B, `proximo_pago = 2026-11-20`)
* **Resultado al ejecutarse el 20 de noviembre**:
  * `fecha_emision`: `2026-11-20`
  * `fecha_vencimiento`: `2026-11-25` (`2026-11-20 + 5 días globales`)

