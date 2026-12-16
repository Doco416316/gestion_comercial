# Comtix — Gestión Comercial

Comtix es una aplicación de gestión comercial desarrollada con Flutter y Dart. Está orientada a administrar las operaciones habituales de un negocio mediante una interfaz adaptable y persistencia local en SQLite con Drift.

## Tecnologías

- Flutter y Dart.
- Material UI para la interfaz.
- Riverpod para gestión de estado y dependencias.
- GoRouter para navegación.
- SQLite y Drift para persistencia.
- Decimal para cálculos monetarios exactos.
- UUID para identificadores.
- Pruebas automatizadas con Flutter Test.

## Plataformas

- Android.
- Windows.

Identificador de aplicación Android: `com.comtix.gestioncomercial`.

## Módulos

| Módulo | Funcionalidad |
|---|---|
| Clientes | Registro, edición, búsqueda y activación de clientes. |
| Proveedores | Registro, edición, búsqueda y activación de proveedores. |
| Productos | Catálogo, SKU, precios por moneda y estado de productos. |
| Inventario | Existencias, movimientos, historial y correcciones compensatorias. |
| Ventas | Registro y consulta de ventas, pagos, devoluciones y detalle. |
| Compras | Operaciones de compra, recepciones y pagos a proveedores. |
| Dashboard | Resumen de información comercial. |
| Reportes | Resúmenes financieros y evolución de ventas. |
| Configuración | Administración de datos y operaciones de respaldo y exportación. |

La disponibilidad de cada operación depende de su flujo de interfaz y de las reglas implementadas en el módulo correspondiente.

## Organización del código

El código se organiza por funcionalidades dentro de `lib/features/`, con separación progresiva de responsabilidades:

- `domain/`: entidades, contratos, reglas y objetos de valor.
- `application/`: casos de uso y consultas.
- `data/`: adaptadores de persistencia, repositorios y mapeadores.
- `presentation/`: pantallas, componentes y proveedores de estado.

La separación por capas ya está aplicada en Clientes, Proveedores, Productos e Inventario. Otros módulos conservan partes de su estructura anterior mientras avanzan gradualmente hacia la arquitectura objetivo.

Otras carpetas importantes:

- `lib/app/`: configuración de la aplicación, rutas y navegación.
- `lib/core/`: infraestructura compartida y base de datos.
- `test/`: pruebas unitarias, de integración y de widgets.
- `android/` y `windows/`: configuración específica de cada plataforma.

## Base de datos e integridad

La persistencia utiliza SQLite mediante Drift.

- Versión actual del esquema: **23**.
- Las migraciones son incrementales y deben conservar los datos existentes.
- En Windows, la base de datos se almacena en el directorio `database` de la raíz del proyecto.
- En Android, se utiliza el almacenamiento local de la aplicación.

Convenciones de integridad:

- Los importes monetarios se almacenan como enteros en unidades menores.
- Las cantidades de inventario se representan en milésimas.
- Los cálculos decimales utilizan `Decimal` para evitar errores de precisión binaria.
- Las operaciones comerciales están protegidas mediante transacciones y restricciones de integridad en SQLite.
- Los movimientos de inventario y las correcciones conservan su trazabilidad.

No se debe recrear la base de datos de un usuario para incorporar una actualización de esquema.

## Preparación del entorno

Se requiere Flutter SDK compatible con la versión de Dart declarada en `pubspec.yaml`.

Desde la raíz del proyecto:

```bash
flutter pub get
```

Para comprobar el entorno:

```bash
flutter doctor
flutter devices
```

## Ejecutar

```bash
flutter run
```

Para ejecutar en una plataforma concreta, selecciona el dispositivo correspondiente.

## Validación

Análisis estático:

```bash
flutter analyze
```

Pruebas completas:

```bash
flutter test
```

Pruebas de un módulo:

```bash
flutter test test/features/inventory
```

Los cambios en reglas comerciales, persistencia o migraciones deben acompañarse de pruebas que verifiquen tanto el comportamiento esperado como la integridad de los datos.

## Arquitectura objetivo

La evolución aprobada del proyecto contempla una arquitectura con:

- Un servicio central independiente en Windows.
- Clientes Android conectados a través de la red local.
- API REST local sobre HTTPS y comunicación mediante WebSockets seguros.
- SQLite centralizado con Drift.
- Gestión de usuarios, roles, permisos, sesiones y auditoría.
- Copias de seguridad y recuperación.
- Actualizaciones firmadas que puedan instalarse sin conexión.
- Licenciamiento comercial offline mediante Comtix License Manager.
- Identidad criptográfica de instalaciones y administración de dispositivos.

Estos elementos constituyen la arquitectura objetivo; no deben considerarse funcionalidades terminadas mientras no estén implementadas y validadas.

## Criterios de desarrollo

1. Priorizar la integridad de los datos y la exactitud de los cálculos.
2. Mantener las reglas comerciales y las migraciones de base de datos protegidas por pruebas.
3. Evitar cambios destructivos sobre datos existentes.
4. Migrar los módulos gradualmente, validando cada etapa antes de continuar.
5. Mantener una interfaz profesional, minimalista, intuitiva y adaptable.