# Pruebas y calidad

## 1. Última validación comunicada

**Fecha:** 22 de diciembre de 2026.

- `flutter analyze --no-pub`: sin problemas reportados.
- `flutter test --no-pub`: 602 pruebas superadas.
- Código de salida reportado: correcto.

Este resultado es una fotografía de esa ejecución. No demuestra que cambios posteriores estén validados. No se afirma que CI remoto haya pasado.

## 2. Comandos recomendados

Desde la raíz del repositorio:

```powershell
flutter analyze --no-pub
flutter test --no-pub
dart format --set-exit-if-changed .
```

Para ejecutar un conjunto específico:

```powershell
flutter test test/features/customers
flutter test test/features/purchases
flutter test test/features/sales
```

Ajustar las rutas según los archivos existentes. No asumir que una carpeta de pruebas existe solo porque existe el módulo.

## 3. Estrategia de pruebas

### Dominio
- Validación de entidades y objetos de valor.
- Reglas de negocio.
- Límites, estados y transiciones inválidas.

### Aplicación
- Casos de uso.
- Reglas de autorización cuando correspondan.
- Errores y resultados esperados.

### Datos
- Repositorios Drift.
- Mapeadores.
- Transacciones.
- Restricciones, triggers y migraciones.

### Presentación
- Renderizado y navegación.
- Validación de formularios.
- Estados vacíos, error y carga.
- Accesibilidad y comportamiento responsive.

### Integración
- Flujos completos de compra, venta, pagos, devoluciones e inventario.
- Persistencia tras reinicio.
- Migraciones desde esquemas previos.
- Sincronización, reintentos y conflictos cuando exista el backend.

## 4. Prioridades de calidad

La integridad de datos y exactitud de cálculos tienen prioridad sobre velocidad o incorporación de funciones. Toda modificación financiera o de inventario debe contar con pruebas de regresión específicas.

Evitar pruebas redundantes que no aporten cobertura de riesgos. Mantener pruebas deterministas, aisladas y sin depender de datos reales.

## 5. CI

Se conoce un workflow `.github/workflows/flutter-ci.yml` con validaciones de formato, análisis y pruebas; contempla push a `main`, `develop` y `feature/**`, y pull requests hacia `main` y `develop`. La versión de Flutter configurada se reportó como stable 3.47.9.

Verificar el archivo y el resultado real en GitHub antes de cambiar esta descripción. La existencia del workflow no implica que una ejecución concreta haya pasado.

## 6. Evidencia

Al cerrar una etapa, registrar:
- Commit o referencia exacta revisada.
- Versión de Flutter/Dart.
- Comandos ejecutados.
- Resultado y código de salida.
- Cantidad de pruebas.
- Pruebas omitidas o limitaciones.
- Cambios pendientes.

No declarar validado un cambio que no se haya probado.