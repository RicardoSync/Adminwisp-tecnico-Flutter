# Documentación: Día de Corte y Días de Gracia Independientes por Comunidad

Esta carpeta documenta el funcionamiento de la configuración independiente de **Día de Corte** y **Días de Gracia** por **Comunidad**, así como su integración automática en los modales de clientes y en el motor de crons del sistema **Aurora ISP / MiWisPro**.

---

## Índice de Documentación

1. [01_cron_facturacion.md](./01_cron_facturacion.md) — Generación automática de facturas mensuales respetando el día de corte y los días de gracia de la comunidad (`cron/cron_facturacion.php`).
2. [02_cron_cortes_factura_y_fecha.md](./02_cron_cortes_factura_y_fecha.md) — Suspensión automática de clientes bajo modalidad por Factura (`cron/cron_cortes_factura.php`) y por Fecha (`cron/cron_cortes_fecha.php`), orquestados por `cron/cron_cortes.php`.
3. [03_cron_aviso_suspension_y_master.md](./03_cron_aviso_suspension_y_master.md) — Notificaciones preventivas de suspensión (`cron/cron_aviso_suspension.php`), `cron/cron_diario.php` y el orquestador `cron/cron_master.php`.

---

## 1. Esquema de Base de Datos (`comunidades`)

La tabla `comunidades` cuenta con dos columnas adicionales (gestionadas también de forma automática por `includes/auto_schema.php` y `DAO/ComunidadDAO.php`):

```sql
ALTER TABLE comunidades 
  ADD COLUMN dia_corte INT NULL DEFAULT NULL AFTER nombre,
  ADD COLUMN dias_gracia INT NULL DEFAULT NULL AFTER dia_corte;
```

* **`dia_corte`** (`1` a `31` o `NULL`): Define el día de cobro mensual para los clientes que pertenecen a la comunidad. Si es `NULL`, el día de corte se asigna manualmente por cliente.
* **`dias_gracia`** (`0` a `30` o `NULL`): Define los días de tolerancia posteriores al día de corte antes de ejecutar la suspensión o vencer la factura. Si es `NULL`, el sistema aplica automáticamente el valor global configurado en `config_cortes.dias_gracia`.

---

## 2. Comportamiento en Interfaz (Modales de Comunidad y Cliente)

### A. Crear / Editar Comunidad (`views/Comunidades/`)
* Permite definir **Día de Corte** y **Días de Gracia** para la comunidad.
* Al editar una comunidad existente, incluye la casilla **"Actualizar automáticamente el día de corte a todos los clientes activos de esta comunidad"**, la cual actualiza en bloque `clientes.dia_corte` y ajusta el día del mes en `clientes.proximo_pago` para todos los clientes activos de esa comunidad.

### B. Crear / Editar Cliente (`views/Clientes/modal_crear.php` y `modal_editar.php`)
* Al seleccionar una comunidad en el Paso 3 (**Servicios y Cobertura**), el sistema consulta `controllers/ComunidadController.php?action=get_comunidad_data` y lee los atributos de la comunidad:
  1. Asigna de forma **automática** el `#crear_dia_corte` o `#edit_dia_corte` con el día de corte de la comunidad seleccionada.
  2. Recalcula automáticamente la fecha de **Próximo Pago** (`#crear_prox_pago` / `#edit_prox_pago`).
  3. Actualiza el **Resumen del Paso 5** mostrando los días de gracia específicos de esa comunidad y la fecha exacta en que se ejecutará la suspensión.

---

## 3. Ejemplo Completo de Caso de Uso Real

Supongamos la siguiente configuración en el servidor:
* **Configuración Global (`config_cortes`)**: `dias_gracia = 5`, `hora_ejecucion = 22:00:00`.
* **Comunidad A**:
  * **Día de corte**: `15`
  * **Días de gracia**: `3`
  * **Total de clientes**: `25`

### Flujo Cronológico para los 25 Clientes de la Comunidad A (Mes de Noviembre)

| Fecha | Evento / Cron | Resultado para los 25 clientes de Comunidad A |
| :--- | :--- | :--- |
| **Al asignar / editar Comunidad A** | `ComunidadController.php` | Los 25 clientes quedan con `dia_corte = 15` y `proximo_pago = 2026-11-15`. |
| **15 de Noviembre (09:00 AM)** | `cron_facturacion.php` | 1. Pasa a los clientes no pagados a estado `2` (Adeudo).<br>2. Si el modo es por factura, emite la factura con:<br>• `fecha_emision = 2026-11-15`<br>• `fecha_vencimiento = 2026-11-18` (`15 + 3 días de gracia de Comunidad A`, ignorando los 5 días globales). |
| **17 de Noviembre (09:00 AM)** | `cron_aviso_suspension.php` | Detecta que mañana (`2026-11-18`) vence el plazo de gracia de 3 días de Comunidad A y encola el aviso de suspensión inminente por WhatsApp. |
| **18 de Noviembre (22:00 PM)** | `cron_cortes.php` (`factura` o `fecha`) | Evalúa `2026-11-15 + 3 días = 2026-11-18 <= CURDATE()` (o `f.fecha_vencimiento <= CURDATE()`). Suspende en MikroTik a los clientes de Comunidad A que no hayan pagado y cambia su estado a `3` (Suspendido). |

