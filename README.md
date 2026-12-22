# Comtix — Gestión Comercial

Comtix es una aplicación de gestión comercial multiplataforma desarrollada con Flutter y Dart. Administra operaciones comerciales mediante una interfaz adaptable y persistencia SQLite con Drift.

## Estado del proyecto

**Etapa:** consolidación y evolución gradual de la arquitectura.

| Área | Estado conocido al 22-12-2026 |
|---|---|
| Clientes, Proveedores, Productos e Inventario | Implementados; arquitectura por capas aplicada progresivamente |
| Compras y Ventas | Funcionalidad implementada; migración arquitectónica en evolución |
| Dashboard | Implementado; sujeto a validación continua |
| Reportes y Configuración | En desarrollo y consolidación |
| Servicio central Windows | Pendiente |
| API REST y WebSocket | Pendientes |
| Android remoto | Arquitectura aprobada; implementación pendiente |
| Sincronización offline | Diseño aprobado; implementación pendiente |
| Licenciamiento, respaldos cifrados y actualizaciones firmadas | Pendientes de integración |

Los estados son una fotografía documental y deben contrastarse con el código, las pruebas y el estado Git antes de cada publicación.

## Tecnologías

- Flutter y Dart.
- Material UI.
- Riverpod para estado y dependencias.
- GoRouter para navegación.
- SQLite y Drift.
- Decimal para cálculos decimales exactos.
- UUID para identificadores.
- Flutter Test para pruebas automatizadas.

## Plataformas

- Android.
- Windows.

Identificador Android: `com.comtix.gestioncomercial`.

## Módulos

| Módulo | Funcionalidad conocida |
|---|---|
| Clientes | Registro, edición, búsqueda y activación |
| Proveedores | Registro, edición, búsqueda y activación |
| Productos | Catálogo, SKU, precios por moneda y estado |
| Inventario | Existencias, movimientos, historial y correcciones compensatorias |
| Ventas | Ventas, pagos, devoluciones y detalle |
| Compras | Compras, recepciones y pagos a proveedores |
| Dashboard | Resumen de información comercial |
| Reportes | Resúmenes financieros y evolución de ventas |
| Configuración | Configuración y operaciones auxiliares |

La disponibilidad concreta de cada operación depende de su flujo de interfaz y de las reglas implementadas.

## Organización del código

El código se organiza por funcionalidades dentro de `lib/features/`, con separación progresiva:

- `domain/`: entidades, contratos, reglas y objetos de valor.
- `application/`: casos de uso y consultas.
- `data/`: persistencia, repositorios y mapeadores.
- `presentation/`: pantallas, componentes y proveedores de estado.

La separación por capas está aplicada en varios módulos y continúa evolucionando en Compras, Ventas, Reportes y Configuración.

Otras carpetas:
- `lib/app/`: configuración, rutas y navegación.
- `lib/core/`: infraestructura compartida y base de datos.
- `test/`: pruebas automatizadas.
- `android/` y `windows/`: configuración de plataformas.

## Base de datos e integridad

La persistencia utiliza SQLite mediante Drift. La versión conocida del esquema es **23**.

- Windows: `database/gestion_comercial.sqlite` dentro de la raíz del proyecto.
- Android: almacenamiento privado de la aplicación.
- Las migraciones deben ser incrementales y conservar los datos existentes.

Convenciones:
- Importes monetarios almacenados como enteros en unidades menores.
- Cantidades de inventario representadas en milésimas.
- Cálculos decimales exactos mediante `Decimal`.
- Redondeo controlado, incluyendo HALF_UP donde corresponde.
- Transacciones y restricciones de integridad.
- Movimientos de inventario trazables.

No se debe utilizar `double` para cálculos monetarios ni recrear la base de datos de un usuario para incorporar una actualización de esquema.

## Preparación y ejecución

Se requiere Flutter SDK compatible con la versión de Dart declarada en `pubspec.yaml`.

```powershell
flutter pub get
flutter doctor
flutter devices
flutter run
```

Para Windows:

```powershell
flutter run -d windows
```

## Validación conocida

Al 22-12-2026 se informó:
- `flutter analyze --no-pub`: sin problemas.
- `flutter test --no-pub`: 602 pruebas superadas.

Para repetir la validación:

```powershell
flutter analyze --no-pub
flutter test --no-pub
dart format --set-exit-if-changed .
```

El resultado debe registrarse nuevamente después de cambios. No se debe asumir que una ejecución histórica representa el estado futuro del repositorio.

## Arquitectura objetivo

La evolución aprobada contempla:
- Servicio central independiente en Windows.
- Clientes Android conectados mediante red local o conexión remota segura.
- API REST sobre HTTPS y WebSockets seguros.
- SQLite central con Drift.
- Usuarios individuales, sesiones y controles de acceso.
- Cola offline persistente y sincronización con el servidor como fuente de verdad.
- Copias de seguridad cifradas y recuperación.
- Actualizaciones firmadas instalables offline.
- Licenciamiento comercial offline mediante Comtix License Manager.
- Identidad criptográfica de instalaciones y administración de dispositivos.

Estos elementos son arquitectura objetivo, no funcionalidades terminadas mientras no estén implementadas y validadas.

## Documentación

- `docs/PROJECT_STATUS.md`: estado y prioridades.
- `docs/IMPLEMENTED_FEATURES.md`: alcance funcional.
- `docs/ARCHITECTURE.md`: arquitectura actual y objetivo.
- `docs/DATABASE_AND_BUSINESS_RULES.md`: persistencia y reglas comerciales.
- `docs/TESTING_AND_QUALITY.md`: pruebas y calidad.
- `docs/MASTER_ROADMAP.md`: hoja de ruta reconstruida.
- `docs/TECHNICAL_CONTRACT.md`: contrato técnico de sincronización.
- `docs/MASTER_CONTINUATION_PROMPT.md`: contexto para continuar el trabajo.
- `docs/auditoria_fase1.md` y `docs/fase2_inventario.md`: documentos históricos conservados.

## Criterios de desarrollo

1. Priorizar integridad de datos y exactitud de cálculos.
2. Proteger reglas comerciales y migraciones mediante pruebas.
3. Evitar cambios destructivos sobre datos existentes.
4. Migrar módulos gradualmente y validar cada etapa.
5. Mantener una interfaz profesional, minimalista, intuitiva y adaptable.
6. Separar claramente lo implementado, lo diseñado y lo pendiente.