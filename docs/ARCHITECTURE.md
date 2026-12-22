# Arquitectura de Comtix

## 1. Arquitectura actual

Comtix es una aplicación Flutter/Dart organizada por funcionalidades. La persistencia local se realiza mediante SQLite y Drift. Riverpod gestiona estado y dependencias, y GoRouter gestiona navegación.

Estructura principal:
- `lib/app/`: composición de la aplicación, rutas y navegación.
- `lib/core/`: infraestructura compartida, base de datos y utilidades.
- `lib/features/`: módulos funcionales.
- `test/`: pruebas.

La separación por capas evoluciona hacia:
- **Domain:** entidades, reglas, errores, contratos y objetos de valor.
- **Application:** casos de uso y coordinación de operaciones.
- **Data:** repositorios concretos, persistencia y mapeadores.
- **Presentation:** pantallas, componentes y proveedores de estado.

La migración es gradual. No todos los módulos tienen todavía los mismos límites arquitectónicos.

## 2. Estado de la migración

Clientes, Proveedores, Productos e Inventario cuentan con trabajo de separación por capas. Compras, Ventas, Reportes y Configuración están en proceso de consolidación.

Los repositorios de dominio deben evitar depender de Drift. La capa de presentación no debe consultar directamente tablas. Los proveedores pueden conectar presentación con casos de uso o repositorios mediante contratos estables.

Se conocen puntos heredados por revisar:
- Alias de proveedores legacy de clientes.
- Acceso directo a `_db.customers` desde el repositorio de ventas.
- Imports y dependencias que sobrevivan a la migración.

## 3. Arquitectura objetivo aprobada

La dirección aprobada es una arquitectura centralizada con:

1. Servicio Windows independiente.
2. API REST sobre HTTPS.
3. WebSockets seguros para eventos y notificaciones de sincronización.
4. SQLite central mediante Drift.
5. Cliente Windows y cliente Android.
6. Android conectado de forma remota, no limitado conceptualmente a una sesión local.
7. Cola offline persistente en el cliente.
8. Licenciamiento comercial offline mediante Comtix License Manager.
9. Respaldos cifrados y recuperación.
10. Actualizaciones firmadas instalables sin conexión.
11. Identidad criptográfica por instalación/dispositivo.

La base de datos central será la fuente de verdad para operaciones sincronizadas.

## 4. Usuarios y sesiones

La decisión de producto actual es un modelo de usuarios individual. No se debe introducir complejidad multiempresa o multiusuario sin una decisión nueva.

La arquitectura debe mantener identidad de instalación, autenticación, sesiones y permisos de forma segura. La separación entre identidad del usuario e identidad del dispositivo debe mantenerse.

## 5. Sincronización offline

El cliente conserva una cola persistente de operaciones pendientes. Cada operación debe tener identidad estable, clave de idempotencia, agregado afectado, versión base y marca temporal. La cola debe conservar orden y dependencias.

Estados conceptuales:
- `pending`
- `sending`
- `awaiting_confirmation`
- `confirmed`
- `rejected`
- `conflict`
- `cancelled`

No se debe considerar contabilizada una operación financiera o de inventario solo porque fue creada localmente. La aceptación del servidor confirma su efecto central.

No usar last-write-wins para dinero, pagos, existencias o movimientos. Los conflictos deben resolverse mediante reglas explícitas del dominio y trazabilidad.

## 6. Seguridad

La solución debe contemplar:
- HTTPS con certificados y validación de identidad del servidor.
- Autenticación y expiración/renovación de credenciales.
- Almacenamiento protegido de secretos en Android Keystore.
- Protección de datos locales y de copias de seguridad.
- Autorización del lado del servidor.
- Registro de auditoría.
- No confiar en el usuario o permisos enviados en el payload del cliente.
- No reasignar automáticamente una cola local al cambiar de usuario.

## 7. Migración gradual

La estrategia aprobada es transición gradual:
1. Consolidar reglas y contratos de dominio.
2. Migrar repositorios y casos de uso por módulo.
3. Reducir dependencias directas de Drift fuera de Data.
4. Asegurar pruebas de regresión.
5. Definir y congelar contratos de API.
6. Construir servicio central.
7. Integrar cola offline y sincronización.
8. Incorporar seguridad, licencias, backups y distribución.

Cada etapa debe ser verificable y reversible. No realizar una reescritura global que ponga en riesgo la integridad de datos.