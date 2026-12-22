# Hoja de ruta maestra de Comtix

## 1. Alcance y procedencia

Este documento reconstruye una hoja de ruta a partir de requisitos, decisiones y contexto recuperados del proyecto. El prompt maestro original se describió como un documento de 23 páginas, 22 apartados, 7 fases y 16 entregables, pero su texto literal completo no está disponible en el contexto de esta reconstrucción.

Por tanto, esta hoja de ruta **no afirma reproducir literalmente** el documento original ni que las fases siguientes sean idénticas a las originales. Debe contrastarse con cualquier copia recuperada del documento fuente.

## 2. Objetivo del producto

Construir una solución de gestión comercial confiable, inicialmente consolidada en sus módulos locales y evolucionada hacia un servicio central Windows con clientes Android remotos, sincronización offline y controles de seguridad.

La prioridad rectora es integridad de datos y exactitud financiera.

## 3. Alcance funcional identificado

- Clientes y proveedores.
- Productos, SKU, precios y catálogo.
- Inventario, movimientos y correcciones.
- Compras, recepciones y pagos a proveedores.
- Ventas, POS, pedidos, pagos y devoluciones.
- Caja y Cuenta Casa.
- Pagos mixtos y transferencias.
- Precio de Costo, precios automáticos y rentabilidad.
- Códigos QR.
- Producción, recetas, insumos, consumo, costos y mermas.
- Reservas sin solapamientos, historial y notificaciones.
- Dashboard e informes.

## 4. Informes requeridos identificados

1. Análisis general.
2. Ventas Productos.
3. IPV Productos.
4. Pedidos Productos.
5. Ganancias Productos.
6. Movimientos Productos.
7. IPV Insumos.
8. Movimientos Insumos.
9. Reservas.
10. Historial Reservas.
11. Devueltos Productos.
12. Catálogo Productos.
13. Costo por Dólar.
14. Mapa de Calor Ventas.
15. «Mi día de ayer».

Los nombres se conservan como etiquetas de requisitos recuperados. Deben definirse fórmulas, filtros, moneda, zona horaria y criterios de inclusión antes de implementar cada informe.

## 5. Fases recomendadas de ejecución

Estas fases son una organización propuesta para continuar con seguridad, no una afirmación sobre la secuencia literal del prompt original.

### Fase 1 — Auditoría y consolidación
- Revisar estructura y estado Git.
- Identificar funcionalidad real y deuda técnica.
- Confirmar reglas comerciales.
- Mantener pruebas y documentación sincronizadas.

### Fase 2 — Arquitectura por capas
- Completar contratos de dominio.
- Migrar casos de uso y repositorios.
- Reducir dependencias directas de Drift en presentación.
- Validar cada módulo con pruebas.

### Fase 3 — Funcionalidad comercial
- Auditar POS, pedidos, caja y Cuenta Casa.
- Definir pagos mixtos y transferencias.
- Completar Precio de Costo, precios automáticos y rentabilidad.
- Verificar devoluciones y sus efectos en inventario.

### Fase 4 — Producción, reservas e informes
- Definir recetas, insumos, consumos, costos y mermas.
- Diseñar reservas y prevención transaccional de solapamientos.
- Completar informes con fórmulas y criterios documentados.
- Implementar notificaciones cuando se haya definido su alcance.

### Fase 5 — Servicio central Windows
- Definir ciclo de vida del servicio.
- Implementar almacenamiento central y API.
- Añadir autenticación, autorización, auditoría y observabilidad.
- Definir instalación, actualización y recuperación.

### Fase 6 — Android remoto y sincronización offline
- Implementar cliente remoto.
- Construir outbox persistente.
- Aplicar idempotencia, orden, reintentos y confirmaciones.
- Diseñar conflictos explícitos para operaciones comerciales.

### Fase 7 — Seguridad y distribución
- Integrar licencias offline.
- Respaldos cifrados y restauración verificada.
- Actualizaciones firmadas offline.
- Identidad de instalación y administración de dispositivos.
- Pruebas de instalación, actualización y recuperación.

## 6. Criterios de aceptación transversales

- Las operaciones financieras usan unidades menores enteras y cálculo decimal exacto.
- Los cambios de inventario son trazables y consistentes.
- Las migraciones preservan datos.
- Los flujos comerciales tienen pruebas de éxito, error y límites.
- Las operaciones sincronizadas son idempotentes.
- Los conflictos no se resuelven con sobrescritura ciega.
- La interfaz es profesional, minimalista, intuitiva y adaptable.
- La documentación distingue implementación, diseño y pendientes.

## 7. Riesgos

- Cambiar reglas sin conocer datos históricos.
- Duplicar movimientos o pagos durante reintentos.
- Confundir una operación offline pendiente con una operación confirmada.
- Introducir conflictos financieros mediante last-write-wins.
- Ampliar alcance sin cerrar fases.
- Publicar cambios no validados o mezclar trabajo no relacionado.

## 8. Método de ejecución

Trabajar por entregables pequeños. Antes de modificar, auditar y presentar el plan. Solicitar autorización explícita. Después de cada etapa, ejecutar pruebas esenciales, informar resultados y esperar aprobación para continuar.