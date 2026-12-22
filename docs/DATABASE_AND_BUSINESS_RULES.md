# Base de datos e invariantes comerciales

## 1. Persistencia

Comtix utiliza SQLite mediante Drift. La versión conocida del esquema es **23**.

Ubicación conocida:
- Windows: `<raíz-del-proyecto>\database\gestion_comercial.sqlite`.
- Android: almacenamiento privado de la aplicación.

La base de datos de Windows no debe ubicarse en OneDrive ni en carpetas sincronizadas de Documentos. La ruta debe resolverse desde la raíz del proyecto y la carpeta `database` debe existir o crearse según la lógica aprobada.

Las migraciones deben ser incrementales, transaccionales cuando corresponda y conservar datos. Está prohibido resolver una migración recreando la base de datos del usuario.

## 2. Convenciones numéricas

- Dinero: enteros en unidades menores de la moneda.
- Inventario: enteros en milésimas de unidad.
- Operaciones decimales: `Decimal`.
- Redondeo: política explícita; HALF_UP donde está definido.
- Tasas de cambio: almacenamiento textual decimal.
- Límites: validar conversiones y rangos de SQLite/Int64; no asumir que BigInt puede persistirse sin comprobar límites.

No usar `double` para cálculos monetarios ni convertir repetidamente entre decimal binario y decimal exacto.

## 3. Inventario

Los cambios de existencias deben corresponder a movimientos identificables y trazables. Tipos conocidos:
- `entry`
- `exit`
- `positive_adjustment`
- `negative_adjustment`
- `customer_return`
- `supplier_return`

Las validaciones deben impedir saldos inválidos y conservar coherencia entre movimientos y balance. Las correcciones se registran mediante movimientos compensatorios; no se reescribe el historial.

Los atributos de producto que afectan la interpretación histórica —por ejemplo unidad o seguimiento de inventario— deben protegerse cuando existan movimientos.

## 4. Compras

Estados conocidos:
- `draft`
- `confirmed`
- `cancelled`

Reglas:
- Una recepción solo corresponde a una compra confirmada.
- Las recepciones confirmadas son inmutables.
- Los pagos a proveedores solo se registran para compras confirmadas.
- Confirmación, recepción y actualización de inventario deben respetar límites transaccionales e invariantes.
- Cancelar no debe borrar evidencia histórica.

## 5. Ventas y devoluciones

Las ventas mantienen estados `draft`, `confirmed` y `cancelled`, con modalidades de contado/crédito según el flujo existente.

Los pagos se representan en unidades menores y deben validarse como enteros positivos donde corresponda.

Decisión funcional aprobada para devoluciones: opción A, cancelación y devoluciones independientes. Se permiten devoluciones parciales y múltiples, con importe pendiente cuando corresponda. El efecto en inventario debe ser consistente, trazable y no duplicarse.

## 6. Clientes y proveedores

Los registros deben mantener consistencia documental y comercial. Contrato de búsqueda de clientes aprobado:
- Coincidencia `contains`.
- Campos: nombre, nombre comercial, tipo de documento, número de documento, teléfono y correo electrónico.
- Unicidad documental: `type_number`.
- Política de validación de correo: `current`.

La política de validación no debe endurecerse sin revisar datos históricos y compatibilidad.

## 7. Migraciones relevantes conocidas

| Versión | Cambio conocido |
|---|---|
| 20 | Incorporación de devoluciones de ventas |
| 21 | Validación de balance de inventario y triggers |
| 22 | Corrección de trigger de restauración de balance |
| 23 | Recreación del trigger de pagos de venta para exigir importes positivos en unidades menores |

La descripción es resumida. Antes de modificar migraciones, inspeccionar `app_database.dart` y las pruebas de migración actuales.

## 8. Pruebas obligatorias para cambios de datos

Según el cambio, cubrir:
- Migración desde versiones anteriores y conservación de datos.
- Límites numéricos y redondeo.
- Duplicados y restricciones.
- Rollback ante fallos.
- Compras confirmadas/canceladas, recepciones y pagos.
- Ventas, pagos, devoluciones parciales/múltiples y cancelación.
- Movimientos, balances y compensaciones de inventario.
- Idempotencia y concurrencia cuando se incorpore sincronización.

No modificar datos reales durante una auditoría. Usar bases de prueba aisladas.