# Estado del proyecto Comtix

**Fecha de referencia:** 22 de diciembre de 2026
**Repositorio:** `Doco416316/gestion_comercial`
**Rama de trabajo conocida:** `feature/phase-2-commercial-audit`
**HEAD conocido al preparar este documento:** `ff0ba3e`

## Resumen ejecutivo

Comtix es una aplicación Flutter/Dart de gestión comercial con persistencia SQLite mediante Drift. El trabajo se encuentra en una etapa de consolidación: existen módulos comerciales operativos y se está extendiendo la separación por capas, mientras se define la evolución hacia un servicio central Windows y clientes Android remotos.

La arquitectura distribuida, el servicio, la API, la sincronización y el licenciamiento constituyen objetivos aprobados o diseñados; no deben presentarse como implementados.

## Estado técnico conocido

| Elemento | Estado |
|---|---|
| Flutter | 3.47.9 stable |
| Dart | 3.13.7 |
| Estado de base de datos | schemaVersion 23 |
| Persistencia | SQLite + Drift |
| Estado estático | `flutter analyze --no-pub` limpio en la validación reportada |
| Pruebas | 602 superadas en la validación reportada |
| CI | Workflow Flutter configurado; resultado remoto no verificado aquí |

Las versiones de dependencias deben comprobarse en `pubspec.lock` antes de actualizar este documento.

## Estado funcional resumido

- Clientes, Proveedores, Productos e Inventario: implementados.
- Compras y Ventas: funcionalidad existente, con migración arquitectónica en progreso.
- Dashboard: implementado; continuar verificando comportamiento y cobertura.
- Reportes y Configuración: en consolidación.
- Producción, reservas y funciones comerciales adicionales: pendientes de auditoría e implementación.
- Servicio Windows, API, WebSocket y sincronización: pendientes de implementación.

## Arquitectura

La aplicación actual es principalmente local y utiliza Flutter, Riverpod, GoRouter, Drift y SQLite. La separación Domain/Application/Data/Presentation está aplicada de forma progresiva.

La arquitectura objetivo aprobada contempla un servicio Windows independiente, clientes Android remotos, API REST HTTPS, WebSockets seguros, base de datos central, cola offline persistente, licencias offline, respaldos cifrados y actualizaciones firmadas.

Decisiones técnicas confirmadas:
- Modelo de usuarios: individual.
- Conexión Android: remota.
- Funcionamiento sin conexión: cola persistente (`queue`).

## Integridad de datos

- Dinero: enteros en unidades menores.
- Inventario: cantidades en milésimas.
- Cálculos: `Decimal`, sin aritmética monetaria basada en `double`.
- Tasas de cambio: representación textual decimal.
- Compras: estados draft, confirmed y cancelled.
- Recepciones: solo para compras confirmadas e inmutables.
- Pagos a proveedores: solo para compras confirmadas.
- Devoluciones de ventas: parciales y múltiples, independientes de la cancelación según el flujo aprobado.
- Movimientos y correcciones de inventario: trazabilidad y restricciones de integridad.

## Prioridades inmediatas

1. Consolidar y documentar el estado real de los módulos.
2. Completar migraciones por capas sin alterar reglas comerciales.
3. Auditar acoplamientos directos a Drift desde presentación y servicios.
4. Mantener pruebas enfocadas en integridad monetaria, inventario y operaciones comerciales.
5. Congelar el contrato de sincronización antes de implementar el servicio.
6. Implementar la arquitectura distribuida por etapas, con pruebas de recuperación y conflictos.

## Estado Git

El estado Git observado durante la preparación documental incluía modificaciones y archivos no rastreados en varias áreas del proyecto. No se presume que esos cambios estén aprobados, preparados para commit o publicados. Deben revisarse individualmente antes de cualquier operación Git.

Este documento no autoriza `add`, `commit`, `push`, `reset`, `clean`, eliminación ni publicación.

## Limitaciones de esta fotografía

Este estado se basa en resultados y decisiones comunicados hasta la fecha indicada. No sustituye una auditoría del repositorio en el momento de cada cambio. El HEAD y los resultados de pruebas deben actualizarse después de nuevas modificaciones.