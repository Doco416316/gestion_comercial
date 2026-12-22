# Contrato técnico de Comtix

**Estado:** principios y decisiones de arquitectura aprobados; contratos de detalle pendientes de congelar.

Este documento define una base de diseño. No implica que el servidor, API o sincronización estén implementados.

## 1. Decisiones aprobadas

- Servicio central independiente en Windows.
- Android como cliente remoto.
- Modelo de usuarios individual.
- Funcionamiento offline mediante cola persistente (`queue`).
- API REST sobre HTTPS.
- WebSockets seguros para eventos.
- SQLite central mediante Drift.
- Licenciamiento comercial offline mediante Comtix License Manager.
- Respaldos cifrados y recuperación.
- Actualizaciones firmadas instalables sin conexión.
- Identidad criptográfica de instalaciones.

## 2. Convenciones preliminares

- Prefijo API: `/api/v1`.
- JSON codificado en UTF-8.
- Identificadores UUID.
- Tiempos serializados en ISO 8601 UTC.
- Dinero en enteros de unidades menores.
- Inventario en enteros de milésimas.
- Cálculo decimal exacto.
- Listados paginados mediante cursor cuando corresponda.

Estas convenciones son una propuesta de contrato y deben congelarse junto con los esquemas y versiones.

## 3. Recursos y endpoints conceptuales

Familias preliminares:
- Autenticación y sesiones.
- Dispositivos e identidad de instalación.
- Envío de operaciones de sincronización.
- Consulta de estado de operaciones.
- Descarga incremental de cambios.
- Consulta y resolución de conflictos.

Canal WebSocket conceptual: `/api/v1/sync/events`.

Los nombres, métodos HTTP, códigos de error, scopes, límites y esquemas definitivos quedan pendientes de especificación.

## 4. Sobre de operación offline

Cada operación encolada debe incluir, como mínimo conceptual:
- `operation_id`
- `idempotency_key`
- `device_id`
- `aggregate_id`
- `base_version`
- `created_at`
- `payload`
- `attempt_count`

La identidad del usuario y los permisos efectivos deben obtenerse y validarse en el servidor a partir de la sesión autenticada; no confiar en valores declarados por el cliente.

## 5. Estados de sincronización

Estados conceptuales:
- `pending`
- `sending`
- `awaiting_confirmation`
- `confirmed`
- `rejected`
- `conflict`
- `cancelled`

Una respuesta perdida no debe causar duplicación: consultar o reenviar con la misma clave de idempotencia. Aplicar reintentos con backoff exponencial y jitter, respetando dependencias y orden del agregado.

## 6. Consistencia y conflictos

- El servidor es la fuente de verdad para operaciones sincronizadas.
- No usar last-write-wins para dinero, pagos, saldos o inventario.
- Usar versión base y detección de concurrencia.
- Resolver conflictos mediante reglas del dominio y trazabilidad.
- No marcar una operación financiera offline como contabilizada antes de su aceptación central.
- Las dependencias entre operaciones deben preservar el orden requerido.

## 7. Seguridad

- TLS/HTTPS y validación de certificado/identidad del servidor.
- Autenticación y autorización del lado servidor.
- Tokens con expiración y renovación segura.
- Secretos protegidos en Android Keystore.
- Cifrado de datos sensibles locales y backups.
- Identidad de dispositivo/instalación.
- Auditoría de acciones relevantes.
- Separación entre identidad de usuario y dispositivo.
- No reasignar una cola pendiente a otro usuario automáticamente.

## 8. Decisiones aún pendientes

Antes de implementar producción deben definirse:
- Métodos y esquemas exactos de endpoints.
- Autenticación, scopes y ciclo de vida de tokens.
- Certificados, confianza y renovación.
- Modelo de versiones y concurrencia.
- Retención y compactación de eventos.
- Límites de tamaño, paginación y cuotas.
- Catálogo de errores y política de reintentos.
- Estrategia de conflictos por agregado.
- Cifrado local y gestión de claves.
- Protocolo de actualización y recuperación.

No iniciar implementación distribuida completa hasta aprobar estos contratos de detalle.