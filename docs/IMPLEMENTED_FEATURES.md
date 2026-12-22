# Funcionalidades implementadas y alcance conocido

**Fecha de referencia:** 22 de diciembre de 2026

Este inventario separa la funcionalidad conocida de los diseños y requisitos pendientes. No equivale a una auditoría exhaustiva de cada pantalla, permiso, transición o caso límite.

## Módulos existentes

### Clientes

Funcionalidad conocida: registro, edición, consulta, búsqueda y activación/desactivación.

La migración arquitectónica incluye entidades, enums, errores, repositorio de dominio, objetos de valor, casos de uso, repositorio Drift y mapeadores. El contrato de búsqueda aprobado utiliza coincidencia `contains` en nombre, nombre comercial, tipo y número de documento, teléfono y correo electrónico. La política de validación de correo es `current`; la unicidad documental se define por `type_number`.

Persisten acoplamientos heredados que requieren revisión: alias de proveedores antiguos y acceso directo a la tabla de clientes desde el repositorio de ventas.

### Proveedores

Módulo existente para registro, edición, búsqueda y activación. Verificar sus contratos y pruebas antes de ampliar funcionalidades.

### Productos

Catálogo de productos, SKU, precios por moneda y estado. La integridad de las relaciones con inventario y movimientos debe mantenerse en cualquier cambio.

### Inventario

Control de existencias, movimientos, historial y correcciones compensatorias. Tipos de movimiento conocidos:
- `entry`
- `exit`
- `positive_adjustment`
- `negative_adjustment`
- `customer_return`
- `supplier_return`

Las correcciones deben conservar trazabilidad y no reescribir movimientos históricos.

### Compras

Existen flujos de compras, recepciones y pagos a proveedores. Los estados conocidos son `draft`, `confirmed` y `cancelled`. Las recepciones se admiten únicamente para compras confirmadas y son inmutables; los pagos a proveedores se restringen a compras confirmadas.

La migración a capas está en progreso. Deben verificarse los límites transaccionales y las relaciones entre compra, recepción, inventario y pago.

### Ventas

Existen flujos de venta, detalle, pagos y devoluciones. Se han añadido protecciones de integridad de inventario y devoluciones. El diseño aprobado para devoluciones permite múltiples devoluciones parciales e importes pendientes, separadas de la cancelación de la venta.

La migración a capas está en progreso. Se debe revisar el acceso directo a Drift y la coordinación entre venta, pago, devolución e inventario.

### Dashboard

Existe un resumen comercial. Su consistencia depende de las fuentes de datos de los módulos y debe validarse al cambiar contratos o proveedores.

### Reportes

Existen repositorios y presentación para resumen financiero y evolución de ventas. El alcance completo de informes requerido por el producto aún no está acreditado como terminado.

### Configuración

Existe funcionalidad de configuración, incluyendo trabajo relacionado con tasas de cambio. No asumir que respaldos, restauración, licencias o administración integral estén terminados.

## Requisitos funcionales identificados que requieren auditoría

- Punto de venta (POS).
- Pedidos y su ciclo de vida.
- Cuenta Casa.
- Pagos mixtos y transferencias.
- Precio de Costo y cálculo de rentabilidad.
- Precios automáticos y catálogo.
- Códigos QR.
- Producción, recetas, insumos, consumo, costos y mermas.
- Reservas con prevención de solapamientos, historial y notificaciones.
- Informes de gestión especificados en `MASTER_ROADMAP.md`.

La inclusión en esta lista significa requisito identificado, no implementación confirmada.

## Funcionalidades de plataforma pendientes

- Servicio Windows independiente.
- API REST HTTPS.
- WebSockets seguros.
- Android como cliente remoto.
- Cola offline persistente y sincronización.
- Resolución de conflictos.
- Gestión de sesiones, roles, permisos y auditoría.
- Licenciamiento offline.
- Respaldos cifrados y recuperación.
- Actualizaciones firmadas.
- Identidad criptográfica de instalaciones.

## Criterio para actualizar este inventario

Cambiar el estado de una funcionalidad solo después de revisar código, pruebas y flujo real. Registrar explícitamente si está implementada, parcial, diseñada o pendiente. Una entidad o pantalla aislada no demuestra que un flujo comercial esté completo.